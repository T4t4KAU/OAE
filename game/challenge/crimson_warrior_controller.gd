class_name CrimsonWarriorController
extends ControllerBase

enum AttackMode { NONE, CHAINSAW, RUSH, ENERGY_SHOT, SCREEN_LASER, SPECIAL }

const ATTACK_DURATIONS := {
	AttackMode.CHAINSAW: 0.68,
	AttackMode.RUSH: 0.86,
	AttackMode.ENERGY_SHOT: 0.72,
	AttackMode.SCREEN_LASER: 1.05,
	AttackMode.SPECIAL: 0.82,
}
const ATTACK_ANIMATIONS := {
	AttackMode.CHAINSAW: &"enemy_attack_1",
	AttackMode.RUSH: &"enemy_attack_2",
	AttackMode.ENERGY_SHOT: &"enemy_attack_3",
	AttackMode.SCREEN_LASER: &"enemy_attack_4",
	AttackMode.SPECIAL: &"enemy_special",
}
const HEALTHY_ATTACKS := [AttackMode.CHAINSAW, AttackMode.ENERGY_SHOT]
const WOUNDED_ATTACKS := [AttackMode.CHAINSAW, AttackMode.ENERGY_SHOT, AttackMode.RUSH]
const CRITICAL_ATTACKS := [AttackMode.CHAINSAW, AttackMode.ENERGY_SHOT, AttackMode.RUSH]
const SCREEN_LASER_COOLDOWN := 4.2
const ATTACK_RECOVERY := 0.45
const RUSH_HIT_TIMES := [0.25, 0.43, 0.61]
const COMBO_HIT_THRESHOLD := 10
const COMBO_WINDOW := 3.0
const RANDOM_ARMOR_DURATION := 1.4
const COMBO_ARMOR_DURATION := 2.4
const ARMOR_COOLDOWN := 3.2

@export_range(0.0, 1.0, 0.01) var super_armor_chance := 0.18

var current_attack := AttackMode.NONE
var last_damage_dealt := 0.0

var _combatant: Combatant
var _target: Combatant
var _elapsed := 0.0
var _cooldown_remaining := 0.35
var _screen_laser_cooldown_remaining := 0.0
var _attack_serial := 0
var _event_index := 0
var _special_used := false
var _target_refresh_remaining := 0.0
var _super_armor_remaining := 0.0
var _super_armor_cooldown_remaining := 0.0
var _combo_window_remaining := 0.0
var _combo_hit_count := 0
var _retaliation_laser_pending := false
var _empowered_laser_active := false
var _rng := RandomNumberGenerator.new()
var _jump_cooldown_remaining := 0.0
var _jump_hold_remaining := 0.0

func _ready() -> void:
	_combatant = get_parent() as Combatant
	_rng.seed = 91009 + get_instance_id() * 31
	_combatant.movement.max_speed = 340.0
	_combatant.movement.ground_acceleration = 2350.0
	_combatant.movement.air_acceleration = 1250.0
	_combatant.movement.minimum_jump_velocity = -580.0
	_combatant.movement.maximum_jump_velocity = -980.0
	_combatant.movement.minimum_diagonal_jump_speed = 350.0
	_combatant.movement.maximum_diagonal_jump_speed = 480.0
	_combatant.movement.maximum_run_up_bonus_speed = 170.0

func _physics_process(delta: float) -> void:
	if _combatant == null or not is_instance_valid(_combatant) or not _combatant.is_alive:
		return
	_cooldown_remaining = maxf(0.0, _cooldown_remaining - delta)
	_screen_laser_cooldown_remaining = maxf(0.0, _screen_laser_cooldown_remaining - delta)
	_target_refresh_remaining = maxf(0.0, _target_refresh_remaining - delta)
	_super_armor_cooldown_remaining = maxf(0.0, _super_armor_cooldown_remaining - delta)
	_combo_window_remaining = maxf(0.0, _combo_window_remaining - delta)
	_jump_cooldown_remaining = maxf(0.0, _jump_cooldown_remaining - delta)
	_jump_hold_remaining = maxf(0.0, _jump_hold_remaining - delta)
	if _combo_window_remaining <= 0.0:
		_combo_hit_count = 0
	if _super_armor_remaining > 0.0:
		_super_armor_remaining = maxf(0.0, _super_armor_remaining - delta)
		if _super_armor_remaining <= 0.0:
			_set_super_armor(false)
	if current_attack == AttackMode.NONE:
		return
	_elapsed += delta
	_resolve_timed_events()
	if _elapsed >= float(ATTACK_DURATIONS[current_attack]):
		_end_attack()

func get_command(combatant: Combatant) -> CombatCommand:
	_combatant = combatant
	var command := _reusable_command.reset()
	if _target_refresh_remaining <= 0.0 or _target == null \
			or not is_instance_valid(_target) or not _target.is_alive:
		_target = _find_nearest_target()
		_target_refresh_remaining = 0.133
	if _target == null:
		return command
	var offset := _target.global_position - combatant.global_position
	command.aim_direction = offset.normalized() if not offset.is_zero_approx() else Vector2(combatant.facing, 0.0)
	if combatant.is_on_floor() and _jump_cooldown_remaining <= 0.0 \
			and (offset.y < -55.0 or (absf(offset.x) > 520.0 and _rng.randf() <= 0.18)):
		command.jump_pressed = true
		_jump_hold_remaining = 0.44
		_jump_cooldown_remaining = 2.2
	if _jump_hold_remaining > 0.0:
		command.jump_held = true
	if current_attack != AttackMode.NONE:
		if current_attack == AttackMode.RUSH and _elapsed < 0.62:
			command.move_axis = signf(offset.x)
		elif current_attack == AttackMode.ENERGY_SHOT and _event_index == 0 and _elapsed >= 0.34:
			combatant.primary_gun.gun_data.base_damage = 65.0
			combatant.feedback.play_enemy_energy_attack(false)
			# The authored muzzle sits well above the character-body origin.
			# Re-aim from that actual muzzle or a horizontal body-to-body vector
			# sends the shot over a same-floor target's hurtbox.
			if _target != null and is_instance_valid(_target):
				var muzzle := combatant.primary_gun.appearance.get_muzzle_global_position()
				var muzzle_to_target := _target.global_position - muzzle
				if not muzzle_to_target.is_zero_approx():
					command.aim_direction = muzzle_to_target.normalized()
			command.primary_attack_pressed = true
			_event_index = 1
		return command
	if _retaliation_laser_pending:
		_retaliation_laser_pending = false
		_empowered_laser_active = true
		_combatant.set_meta("empowered_laser_active", true)
		_begin_attack(AttackMode.SCREEN_LASER)
		return command
	if _cooldown_remaining > 0.0:
		if absf(offset.x) > 150.0:
			command.move_axis = signf(offset.x)
		return command
	_begin_attack(_choose_attack(offset.length(), combatant.health.get_ratio()))
	return command

func force_attack_for_test(mode: AttackMode) -> void:
	_begin_attack(mode)

func prepare_for_incoming_hit(info: DamageInfo) -> void:
	if _combatant == null or not _combatant.is_alive or info.is_environmental:
		return
	if _combo_window_remaining <= 0.0:
		_combo_hit_count = 0
		_combo_window_remaining = COMBO_WINDOW
	_combo_hit_count += 1
	if _combo_hit_count >= COMBO_HIT_THRESHOLD:
		_combo_hit_count = 0
		_combo_window_remaining = 0.0
		_activate_super_armor(COMBO_ARMOR_DURATION, true)
		return
	if _super_armor_remaining <= 0.0 and _super_armor_cooldown_remaining <= 0.0 \
			and _rng.randf() <= super_armor_chance:
		_activate_super_armor(RANDOM_ARMOR_DURATION, false)

func is_super_armor_active() -> bool:
	return _super_armor_remaining > 0.0

func has_retaliation_laser_pending() -> bool:
	return _retaliation_laser_pending

func _activate_super_armor(duration: float, retaliation_laser: bool) -> void:
	_super_armor_remaining = maxf(_super_armor_remaining, duration)
	_super_armor_cooldown_remaining = ARMOR_COOLDOWN
	_retaliation_laser_pending = _retaliation_laser_pending or retaliation_laser
	_set_super_armor(true)

func _set_super_armor(active: bool) -> void:
	if _combatant == null or not is_instance_valid(_combatant):
		return
	_combatant.knockback_immunity_override = active
	if active:
		_combatant.set_meta("super_armor_active", true)
	else:
		_combatant.remove_meta("super_armor_active")

func _choose_attack(distance: float, health_ratio: float) -> AttackMode:
	if health_ratio <= 0.35 and not _special_used:
		_special_used = true
		return AttackMode.SPECIAL
	var selection_serial := _attack_serial
	_attack_serial += 1
	if health_ratio <= 0.7 and _screen_laser_cooldown_remaining <= 0.0:
		var laser_frequency := 2 if health_ratio <= 0.35 else 3
		if selection_serial % laser_frequency == laser_frequency - 1:
			return AttackMode.SCREEN_LASER
	if distance < 135.0:
		return AttackMode.CHAINSAW if selection_serial % 2 == 0 else AttackMode.RUSH
	var available := HEALTHY_ATTACKS
	if health_ratio <= 0.35:
		available = CRITICAL_ATTACKS
	elif health_ratio <= 0.7:
		available = WOUNDED_ATTACKS
	return int(available[posmod(selection_serial, available.size())]) as AttackMode

func _begin_attack(mode: AttackMode) -> void:
	if mode == AttackMode.NONE or _combatant == null:
		return
	current_attack = mode
	_elapsed = 0.0
	_event_index = 0
	last_damage_dealt = 0.0
	_combatant.set_meta("boss_attack_animation", ATTACK_ANIMATIONS[mode])
	if mode == AttackMode.SCREEN_LASER:
		_screen_laser_cooldown_remaining = SCREEN_LASER_COOLDOWN
		# Start the two-second beam report with the visible charge/beam, not at
		# the late damage frame. CombatFeedback routes this to its own voice so
		# melee, explosions and global action throttling cannot steal it.
		_combatant.feedback.play_enemy_energy_attack(_empowered_laser_active)

func _end_attack() -> void:
	current_attack = AttackMode.NONE
	_elapsed = 0.0
	_event_index = 0
	_cooldown_remaining = maxf(_cooldown_remaining, ATTACK_RECOVERY)
	if _combatant != null and is_instance_valid(_combatant):
		_combatant.remove_meta("boss_attack_animation")
		_combatant.remove_meta("empowered_laser_active")
	_empowered_laser_active = false

func _resolve_timed_events() -> void:
	match current_attack:
		AttackMode.CHAINSAW:
			if _event_index == 0 and _elapsed >= 0.34:
				_combatant.feedback.play_crimson_warrior_melee()
				_damage_targets(45.0, 135.0, 85.0, Vector2(330.0, -90.0))
				_event_index = 1
		AttackMode.RUSH:
			if _event_index < RUSH_HIT_TIMES.size() \
					and _elapsed >= RUSH_HIT_TIMES[_event_index]:
				if _event_index == 0:
					_combatant.feedback.play_crimson_warrior_melee()
				_damage_targets(24.0, 105.0, 70.0, Vector2(35.0, -15.0))
				_event_index += 1
		AttackMode.SCREEN_LASER:
			if _event_index == 0 and _elapsed >= 0.82:
				var laser_damage := 140.0 if _empowered_laser_active else 100.0
				_damage_targets(laser_damage, 2400.0, 82.0, Vector2(520.0, -90.0))
				_event_index = 1
		AttackMode.SPECIAL:
			if _event_index == 0 and _elapsed >= 0.46:
				_combatant.feedback.play_crimson_warrior_melee()
				_damage_targets(80.0, 220.0, 220.0, Vector2(520.0, -180.0))
				_event_index = 1

func _damage_targets(
		damage: float,
		horizontal_range: float,
		vertical_range: float,
		knockback: Vector2,
		damage_type: StringName = &"physical",
		both_sides := false
	) -> float:
	var damage_dealt := 0.0
	var laser_block_distance := _get_laser_block_distance(horizontal_range, vertical_range) \
		if current_attack == AttackMode.SCREEN_LASER else INF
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
		if not both_sides and current_attack != AttackMode.SPECIAL and not is_zero_approx(offset.x) \
			and signf(offset.x) != _combatant.facing:
			continue
		var direction := signf(offset.x)
		if is_zero_approx(direction):
			direction = _combatant.facing
		var info := DamageInfo.create(
			_combatant,
			damage,
			Vector2(knockback.x * direction, knockback.y),
			0.16
		)
		info.damage_type = &"laser" if current_attack == AttackMode.SCREEN_LASER else damage_type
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
