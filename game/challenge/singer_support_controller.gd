class_name SingerSupportController
extends ControllerBase

enum BeamMode { NONE, HEAL, DAMAGE, SHOOT }

const JET_SOUND := preload(
	"res://assets/user_provided/audio/futuristic_weapon_sfx_vol_1/Futuristic_plasma (1).wav"
)
const PULSE_INTERVAL := 1.0
const PULSE_SOUND_TIME := 0.18
const PULSE_EFFECT_TIME := 0.42
const PULSE_ANIMATION_DURATION := 0.62
const PULSE_AMOUNT := 100.0
const TARGET_HEIGHT := 145.0
# A pulse only starts after the singer has actually reached the small support
# zone above the target. These are deliberately tighter than the movement
# arrival bands so healing cannot occur while she is still descending.
# Healing is forgiving across the target's visible head/shoulder width, but
# remains strict vertically so a roof-separated or high-flying singer cannot
# resolve a pulse before reaching the correct altitude.
const HORIZONTAL_LOCK_RANGE := 42.0
const VERTICAL_LOCK_RANGE := 4.0
const VERTICAL_ARRIVAL_RANGE := 3.0
const VERTICAL_RELEASE_RANGE := 16.0
const VERTICAL_RESPONSE := 3.2
const FOLLOW_PRIORITY_DISTANCE := 560.0
const FOLLOW_CATCHUP_DISTANCE := 420.0
const FOLLOW_CATCHUP_MULTIPLIER := 1.45
const SUPPORT_ANCHOR_RANGE := 760.0
const HORIZONTAL_SHOT_RANGE := 720.0
const HORIZONTAL_SHOT_MIN_RANGE := 105.0
const HORIZONTAL_SHOT_HEIGHT_RANGE := 28.0
const HORIZONTAL_SHOT_STANDOFF := 240.0

var _combatant: Combatant
var _target: Combatant
var _beam_mode := BeamMode.NONE
var _pulse_elapsed := 0.0
var _pulse_effect_resolved := false
var _pulse_sound_played := false
var _jet_sound_play_count := 0
var _scan_remaining := 0.0
var _vertical_arrived := false
var _jet_audio: AudioStreamPlayer2D

func _ready() -> void:
	_combatant = get_parent() as Combatant
	_jet_audio = AudioStreamPlayer2D.new()
	_jet_audio.name = "SingerJetAudio"
	_jet_audio.stream = JET_SOUND
	_jet_audio.volume_db = -9.0
	_jet_audio.pitch_scale = 0.82
	_jet_audio.max_distance = 1400.0
	_jet_audio.max_polyphony = 1
	_combatant.add_child(_jet_audio)
	# Decode the short WAV when the ally is created, not on the exact frame in
	# which the player is hit and the first heal pulse begins.
	_jet_audio.volume_db = -80.0
	_jet_audio.play()
	get_tree().create_timer(0.08, true, false, true).timeout.connect(
		_finish_jet_sound_prewarm
	)

func _finish_jet_sound_prewarm() -> void:
	if _jet_audio == null:
		return
	if _jet_sound_play_count == 0:
		_jet_audio.stop()
	_jet_audio.volume_db = -9.0

func _physics_process(delta: float) -> void:
	_scan_remaining = maxf(0.0, _scan_remaining - delta)
	if _combatant == null or not is_instance_valid(_combatant) or not _combatant.is_alive:
		return
	if _beam_mode == BeamMode.SHOOT:
		_reset_pulse_state()
		return
	if not _is_valid_target(_target) or not _is_locked_above_target():
		_reset_pulse_state()
		return
	_pulse_elapsed += delta
	if not _pulse_sound_played and _pulse_elapsed >= PULSE_SOUND_TIME:
		_play_jet_sound()
		_pulse_sound_played = true
	if not _pulse_effect_resolved and _pulse_elapsed >= PULSE_EFFECT_TIME:
		_resolve_pulse()
		_pulse_effect_resolved = true
	if _pulse_elapsed >= PULSE_INTERVAL:
		_pulse_elapsed = fmod(_pulse_elapsed, PULSE_INTERVAL)
		_pulse_effect_resolved = false
		_pulse_sound_played = false

func get_command(combatant: Combatant) -> CombatCommand:
	_combatant = combatant
	var command := _reusable_command.reset()
	if _scan_remaining <= 0.0 or not _is_valid_target(_target):
		_select_target()
		_scan_remaining = 0.10 + float(combatant.get_instance_id() % 5) * 0.013
	if not _is_valid_target(_target):
		return command
	var desired_position := _get_desired_position()
	var offset := desired_position - combatant.global_position
	if absf(offset.x) > HORIZONTAL_LOCK_RANGE:
		var catchup_multiplier := FOLLOW_CATCHUP_MULTIPLIER \
			if _beam_mode == BeamMode.NONE \
				and absf(offset.x) > FOLLOW_CATCHUP_DISTANCE else 1.0
		command.move_axis = signf(offset.x) * catchup_multiplier
	command.vertical_move_axis = _get_smooth_vertical_axis(combatant, offset.y)
	# The singer is allowed to cross authored one-way roofs while descending
	# toward a player or teammate below. Without this request she lands on the
	# roof, remains hundreds of pixels outside the pulse lock, and appears to
	# "heal team 0" without ever resolving the effect.
	command.drop_through_pressed = offset.y > VERTICAL_ARRIVAL_RANGE
	if _beam_mode == BeamMode.SHOOT and _is_horizontal_shot_aligned():
		var target_offset := _target.global_position - combatant.global_position
		command.aim_direction = Vector2(signf(target_offset.x), 0.0)
		command.primary_attack_pressed = true
		command.primary_attack_held = true
	return command

func _get_smooth_vertical_axis(combatant: Combatant, vertical_offset: float) -> float:
	# Proportional arrival replaces the old binary up/down command. Full speed is
	# used while far away; near the desired altitude the requested velocity
	# shrinks continuously, allowing MovementComponent to brake before crossing
	# the target and preventing Idle/Rise/Fall animation oscillation.
	if _vertical_arrived:
		# Keep the hover pose latched across small target/body movement. Vertical
		# corrections inside the release band remain proportional, while the
		# velocity is settled exactly once the narrow pulse lock is reached.
		if absf(vertical_offset) <= VERTICAL_LOCK_RANGE:
			combatant.velocity.y = 0.0
			return 0.0
		if absf(vertical_offset) > VERTICAL_RELEASE_RANGE:
			_vertical_arrived = false
	if absf(vertical_offset) <= VERTICAL_ARRIVAL_RANGE \
			and absf(combatant.velocity.y) <= 24.0:
		# Stop the final low-speed overshoot instead of bouncing across the
		# 6.3-pixel lock forever. Position is not teleported; only the residual
		# approach velocity is settled once already inside the arrival band.
		combatant.velocity.y = 0.0
		_vertical_arrived = true
		return 0.0
	var desired_velocity := vertical_offset * VERTICAL_RESPONSE
	if desired_velocity < 0.0:
		desired_velocity = maxf(desired_velocity, -combatant.flight_speed)
		return desired_velocity / combatant.flight_speed
	desired_velocity = minf(desired_velocity, combatant.flight_descent_speed)
	return desired_velocity / combatant.flight_descent_speed

func _select_target() -> void:
	# The player is the singer's primary responsibility in and out of combat.
	# Check them before every other ally so a wounded support unit or a nearby
	# enemy can never take priority over player healing.
	var player := _find_player_anchor()
	if player != null and player.health.current_health < player.health.max_health:
		_set_target(player, BeamMode.HEAL)
		return
	var injured := _find_nearest_injured_ally()
	if injured != null:
		_set_target(injured, BeamMode.HEAL)
		return
	# Once all friendlies are healthy, never let a surviving enemy in a cleared
	# room pin the singer behind the player. Regroup before selecting offense.
	if player != null and absf(player.global_position.x - _combatant.global_position.x) \
			> FOLLOW_PRIORITY_DISTANCE:
		_set_target(player, BeamMode.NONE)
		return
	var airborne_enemy := _find_nearest_airborne_enemy()
	if airborne_enemy != null:
		_set_target(airborne_enemy, BeamMode.SHOOT)
		return
	var enemy := _find_nearest_enemy()
	if enemy != null:
		_set_target(enemy, BeamMode.DAMAGE)
		return
	_set_target(player, BeamMode.NONE)

func _set_target(next_target: Combatant, next_mode: BeamMode) -> void:
	if _target == next_target and _beam_mode == next_mode:
		return
	_target = next_target
	_beam_mode = next_mode if next_target != null else BeamMode.NONE
	_vertical_arrived = false
	_reset_pulse_state()
	if _beam_mode in [BeamMode.HEAL, BeamMode.DAMAGE] \
			and _combatant != null and is_instance_valid(_combatant):
		# A new heal has visual priority over the tail of an earlier gunshot.
		_combatant.primary_gun.shot_animation_remaining = 0.0

func _play_jet_sound() -> void:
	if _jet_audio == null or _beam_mode == BeamMode.NONE:
		return
	# The short plasma puff is pitched down to read as a compact hover-thruster
	# burst. It starts with Attack3's visible jet columns, once per pulse.
	_jet_audio.pitch_scale = 0.80 + randf() * 0.05
	_jet_audio.volume_db = -9.0
	_jet_audio.play()
	_jet_sound_play_count += 1

func _get_desired_position() -> Vector2:
	if not _is_valid_target(_target):
		return _combatant.global_position
	if _beam_mode in [BeamMode.HEAL, BeamMode.DAMAGE]:
		return _target.global_position + Vector2(0.0, -TARGET_HEIGHT)
	if _beam_mode == BeamMode.SHOOT:
		var side := signf(_combatant.global_position.x - _target.global_position.x)
		if is_zero_approx(side):
			side = -_target.facing
		if is_zero_approx(side):
			side = -1.0
		return _target.global_position + Vector2(side * HORIZONTAL_SHOT_STANDOFF, 0.0)
	var serial := int(_combatant.get_meta("support_serial", 1))
	var follow_distance := 105.0 + float(posmod(serial - 1, 3)) * 45.0
	return _target.global_position + Vector2(
		-_target.facing * follow_distance,
		-105.0
	)

func _resolve_pulse() -> void:
	if not _is_valid_target(_target) or not _is_locked_above_target():
		return
	# One visible energy spray is an area pulse, not a single-target transaction.
	# Every living wounded friendly inside the same narrow rectangle beneath the
	# singer receives the heal, including the player and multiple teammates.
	var healed_any := false
	for candidate in Combatant.get_active_roster():
		if not candidate is Combatant:
			continue
		var ally := candidate as Combatant
		if ally == _combatant or not ally.is_alive \
				or ally.team_id != _combatant.team_id \
				or ally.health.current_health >= ally.health.max_health \
				or not _is_combatant_in_energy_range(ally):
			continue
		ally.health.heal(PULSE_AMOUNT)
		healed_any = true
	if healed_any:
		_scan_remaining = 0.0
	if _beam_mode == BeamMode.DAMAGE:
		var info := DamageInfo.create(_combatant, PULSE_AMOUNT)
		info.damage_type = &"laser"
		_target.receive_damage(info)

func _is_combatant_in_energy_range(candidate: Combatant) -> bool:
	if not _is_valid_target(candidate):
		return false
	var desired_singer_position := candidate.global_position + Vector2(0.0, -TARGET_HEIGHT)
	var offset := desired_singer_position - _combatant.global_position
	return absf(offset.x) <= HORIZONTAL_LOCK_RANGE \
		and absf(offset.y) <= VERTICAL_LOCK_RANGE

func _find_nearest_injured_ally() -> Combatant:
	var nearest: Combatant
	var nearest_distance := INF
	for candidate in Combatant.get_active_roster():
		if candidate == _combatant or not candidate.is_alive \
				or candidate.team_id != _combatant.team_id \
				or candidate.health.current_health >= candidate.health.max_health:
			continue
		var distance := _combatant.global_position.distance_squared_to(candidate.global_position)
		if distance < nearest_distance:
			nearest = candidate
			nearest_distance = distance
	return nearest

func _find_nearest_enemy() -> Combatant:
	var nearest: Combatant
	var nearest_distance := INF
	var player := _find_player_anchor()
	for candidate in Combatant.get_active_roster():
		if candidate == _combatant or not candidate.is_alive \
				or candidate.team_id == _combatant.team_id:
			continue
		if player != null and absf(candidate.global_position.x - player.global_position.x) \
				> SUPPORT_ANCHOR_RANGE:
			continue
		var distance := _combatant.global_position.distance_squared_to(candidate.global_position)
		if distance < nearest_distance:
			nearest = candidate
			nearest_distance = distance
	return nearest

func _find_nearest_airborne_enemy() -> Combatant:
	var nearest: Combatant
	var nearest_distance := INF
	var player := _find_player_anchor()
	for candidate in Combatant.get_active_roster():
		if candidate == _combatant or not candidate.is_alive \
				or candidate.team_id == _combatant.team_id:
			continue
		# A freshly spawned ground unit may report is_on_floor=false for one
		# physics tick. Its street-level Y keeps that transient state from being
		# mistaken for an airborne target and triggering an unwanted shot.
		if not candidate.flight_enabled \
				and (candidate.is_on_floor() or candidate.global_position.y >= 650.0):
			continue
		if player != null and absf(candidate.global_position.x - player.global_position.x) \
				> SUPPORT_ANCHOR_RANGE:
			continue
		var distance := _combatant.global_position.distance_squared_to(candidate.global_position)
		if distance < nearest_distance:
			nearest = candidate
			nearest_distance = distance
	return nearest

func _find_player_anchor() -> Combatant:
	var nearest: Combatant
	var nearest_distance := INF
	for candidate in Combatant.get_active_roster():
		if candidate == _combatant or not candidate.is_alive \
				or candidate.team_id != _combatant.team_id \
				or not str(candidate.get_meta("support_type", "")).is_empty():
			continue
		var distance := _combatant.global_position.distance_squared_to(candidate.global_position)
		if distance < nearest_distance:
			nearest = candidate
			nearest_distance = distance
	return nearest

func _is_valid_target(candidate: Combatant) -> bool:
	return candidate != null and is_instance_valid(candidate) and candidate.is_alive

func _is_locked_above_target() -> bool:
	if not _is_valid_target(_target) \
			or _beam_mode not in [BeamMode.HEAL, BeamMode.DAMAGE]:
		return false
	var desired_position := _target.global_position + Vector2(0.0, -TARGET_HEIGHT)
	var offset := desired_position - _combatant.global_position
	return absf(offset.x) <= HORIZONTAL_LOCK_RANGE \
		and absf(offset.y) <= VERTICAL_LOCK_RANGE

func _is_horizontal_shot_aligned() -> bool:
	if not _is_valid_target(_target) or _beam_mode != BeamMode.SHOOT:
		return false
	var offset := _target.global_position - _combatant.global_position
	return absf(offset.x) >= HORIZONTAL_SHOT_MIN_RANGE \
		and absf(offset.x) <= HORIZONTAL_SHOT_RANGE \
		and absf(offset.y) <= HORIZONTAL_SHOT_HEIGHT_RANGE

func _reset_pulse_state() -> void:
	_pulse_elapsed = 0.0
	_pulse_effect_resolved = false
	_pulse_sound_played = false

func get_energy_animation_frame() -> int:
	# Play the complete six-frame spray during the active part of each one-second
	# cycle, then return to the authored hover idle for the remaining pause.
	return clampi(
		floori(_pulse_elapsed / PULSE_ANIMATION_DURATION * 6.0),
		0,
		5
	)

func is_energy_target_locked() -> bool:
	return _is_locked_above_target()

func is_energy_pulsing() -> bool:
	return _beam_mode != BeamMode.NONE and _is_locked_above_target() \
		and _pulse_elapsed < PULSE_ANIMATION_DURATION

func get_beam_mode() -> BeamMode:
	return _beam_mode

func get_jet_sound_play_count_for_test() -> int:
	return _jet_sound_play_count

func force_target_for_test(target: Combatant, mode: BeamMode) -> void:
	_target = target
	_beam_mode = mode if target != null else BeamMode.NONE
	_reset_pulse_state()
	_vertical_arrived = false
	_scan_remaining = 1.0
