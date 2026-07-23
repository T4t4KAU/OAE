class_name CrimsonWalkerController
extends ControllerBase

enum AttackMode { NONE, SHOT, BURST, PIERCING_LASER, EVADE, SPECIAL }

const SPECIAL_TELEPORT_MAX_DISTANCE := 240.0

const ANIMATIONS := {
	AttackMode.SHOT: &"enemy_attack_1",
	# The source pack's promotional Attack2/Attack3 rows were exported as
	# Attack4.png/Attack7.png. Map gameplay names to the authored action, not to
	# the misleading numeric filename sequence.
	AttackMode.BURST: &"enemy_attack_4",
	AttackMode.PIERCING_LASER: &"enemy_attack_7",
	AttackMode.EVADE: &"enemy_attack_8",
	AttackMode.SPECIAL: &"enemy_special",
}
const DURATIONS := {
	AttackMode.SHOT: 0.48,
	AttackMode.BURST: 0.68,
	AttackMode.PIERCING_LASER: 0.72,
	AttackMode.EVADE: 0.62,
	AttackMode.SPECIAL: 0.72,
}
const BURST_HIT_TIMES := [0.22, 0.44]

var current_attack := AttackMode.NONE
var last_damage_dealt := 0.0

var _combatant: Combatant
var _target: Combatant
var _elapsed := 0.0
var _cooldown_remaining := 0.6
var _event_index := 0
var _attack_serial := 0
var _seed := 0
var _target_refresh_remaining := 0.0

func configure(seed_value: int) -> void:
	_seed = seed_value

func _physics_process(delta: float) -> void:
	if _combatant == null or not is_instance_valid(_combatant) or not _combatant.is_alive:
		return
	_cooldown_remaining = maxf(0.0, _cooldown_remaining - delta)
	_target_refresh_remaining = maxf(0.0, _target_refresh_remaining - delta)
	if current_attack == AttackMode.NONE:
		return
	_elapsed += delta
	_resolve_events()
	if _elapsed >= float(DURATIONS[current_attack]):
		_end_attack()

func get_command(combatant: Combatant) -> CombatCommand:
	_combatant = combatant
	if _target_refresh_remaining <= 0.0 or _target == null \
			or not is_instance_valid(_target) or not _target.is_alive:
		_target = _find_nearest_target()
		_target_refresh_remaining = 0.10 + float(posmod(_seed, 7)) * 0.011
	var command := _reusable_command.reset()
	if _target == null:
		return command
	var offset := _target.global_position - combatant.global_position
	command.aim_direction = Vector2(signf(offset.x), 0.0) if not is_zero_approx(offset.x) \
		else Vector2(combatant.facing, 0.0)
	if current_attack != AttackMode.NONE:
		if current_attack == AttackMode.SHOT and _event_index == 0 and _elapsed >= 0.2:
			combatant.primary_gun.gun_data.base_damage = 26.0
			combatant.primary_gun.projectile_pierces_enemies = false
			command.primary_attack_pressed = true
			_event_index = 1
		elif current_attack == AttackMode.EVADE and _elapsed < 0.42:
			command.move_axis = -signf(offset.x)
		return command
	if _cooldown_remaining > 0.0:
		if absf(offset.x) > 380.0:
			command.move_axis = signf(offset.x)
		return command
	var modes: Array[AttackMode] = [
		AttackMode.SHOT,
		AttackMode.BURST,
		AttackMode.PIERCING_LASER,
		AttackMode.EVADE,
	]
	if combatant.health.get_ratio() <= 0.4 and _attack_serial % 5 == 4:
		_begin_attack(AttackMode.SPECIAL)
	else:
		_begin_attack(modes[posmod(_attack_serial + _seed, modes.size())])
	_attack_serial += 1
	return command

func force_attack_for_test(mode: AttackMode) -> void:
	_begin_attack(mode)

func _begin_attack(mode: AttackMode) -> void:
	if mode == AttackMode.NONE or _combatant == null:
		return
	current_attack = mode
	_elapsed = 0.0
	_event_index = 0
	last_damage_dealt = 0.0
	_combatant.set_meta("boss_attack_animation", ANIMATIONS[mode])

func _end_attack() -> void:
	current_attack = AttackMode.NONE
	_elapsed = 0.0
	_event_index = 0
	_cooldown_remaining = 0.75
	if _combatant != null and is_instance_valid(_combatant):
		_combatant.remove_meta("boss_attack_animation")

func _resolve_events() -> void:
	match current_attack:
		AttackMode.BURST:
			if _event_index < BURST_HIT_TIMES.size() \
					and _elapsed >= BURST_HIT_TIMES[_event_index]:
				_combatant.feedback.play_enemy_attack_light()
				_damage_line(15.0, 760.0, 68.0, false)
				_event_index += 1
		AttackMode.PIERCING_LASER:
			if _event_index == 0 and _elapsed >= 0.34:
				_combatant.feedback.play_enemy_energy_attack()
				_damage_line(40.0, 2400.0, 72.0, false)
				_event_index = 1
		AttackMode.SPECIAL:
			if _event_index == 0 and _elapsed >= 0.36:
				if _target != null and is_instance_valid(_target):
					var side := -signf(_target.global_position.x - _combatant.global_position.x)
					if is_zero_approx(side):
						side = -_combatant.facing
					# Late-wave rooms live far beyond the first 2,400 pixels. The old
					# absolute clamp teleported this elite back into room 1, leaving an
					# invisible but alive enemy that permanently kept later gates locked.
					var room_index := clampi(
						floori(_combatant.global_position.x / ChallengeMap.ROOM_WIDTH),
						0,
						ChallengeMap.ROOM_COUNT - 1
					)
					var room_left := float(room_index) * ChallengeMap.ROOM_WIDTH
					var desired_x := _target.global_position.x + side * 90.0
					# Special is a short combat blink, not a room-wide teleport.
					# Clamp around the walker's current position first, then keep
					# the result inside the active room.
					var nearby_x := clampf(
						desired_x,
						_combatant.global_position.x - SPECIAL_TELEPORT_MAX_DISTANCE,
						_combatant.global_position.x + SPECIAL_TELEPORT_MAX_DISTANCE
					)
					_combatant.global_position.x = clampf(
						nearby_x,
						room_left + 72.0,
						room_left + ChallengeMap.ROOM_WIDTH - 72.0
					)
					_combatant.reset_physics_interpolation()
					_combatant.facing = -side
				_combatant.feedback.play_enemy_attack_heavy()
				_damage_line(30.0, 135.0, 110.0, true)
				_event_index = 1

func _damage_line(damage: float, horizontal_range: float, vertical_range: float, both_sides: bool) -> float:
	var damage_dealt := 0.0
	var laser_block_distance := _get_laser_block_distance(horizontal_range, vertical_range) \
		if current_attack == AttackMode.PIERCING_LASER else INF
	for candidate in Combatant.get_active_roster():
		if not candidate is Combatant:
			continue
		var target := candidate as Combatant
		if target == _combatant or not target.is_alive or target.team_id == _combatant.team_id:
			continue
		var offset := target.global_position - _combatant.global_position
		if absf(offset.x) > horizontal_range or absf(offset.y) > vertical_range:
			continue
		if absf(offset.x) > laser_block_distance:
			continue
		if not both_sides and not is_zero_approx(offset.x) and signf(offset.x) != _combatant.facing:
			continue
		var direction := signf(offset.x) if not is_zero_approx(offset.x) else _combatant.facing
		var info := DamageInfo.create(_combatant, damage, Vector2(direction * 180.0, -45.0), 0.1)
		info.damage_type = &"laser" if current_attack == AttackMode.PIERCING_LASER else &"physical"
		if target.receive_damage(info):
			last_damage_dealt += damage
			damage_dealt += damage
	return damage_dealt

func _get_laser_block_distance(horizontal_range: float, vertical_range: float) -> float:
	var nearest := INF
	for target in Combatant.get_active_roster():
		if target == _combatant or not target.is_alive \
				or target.team_id == _combatant.team_id \
				or target.enemy_visual_profile != "chinese_2" \
				or not target.is_blocking_ranged_attack_from(_combatant):
			continue
		var offset := target.global_position - _combatant.global_position
		if absf(offset.x) > horizontal_range or absf(offset.y) > vertical_range \
				or (not is_zero_approx(offset.x) and signf(offset.x) != _combatant.facing):
			continue
		nearest = minf(nearest, absf(offset.x))
	return nearest

func _find_nearest_target() -> Combatant:
	var nearest: Combatant
	var nearest_distance := INF
	for candidate in Combatant.get_active_roster():
		if not candidate is Combatant:
			continue
		var target := candidate as Combatant
		if target == _combatant or not target.is_alive or target.team_id == _combatant.team_id:
			continue
		var distance := _combatant.global_position.distance_squared_to(target.global_position)
		if distance < nearest_distance:
			nearest = target
			nearest_distance = distance
	return nearest
