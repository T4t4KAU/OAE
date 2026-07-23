class_name BotController
extends ControllerBase

@export var reaction_interval := 0.16
@export var edge_look_ahead := 30.0
@export var jump_chance := 0.12
@export var melee_attack_range := 92.0
@export var gun_preferred_distance := 155.0
@export var gun_max_distance := 560.0

var _move_direction := 1.0
var _decision_remaining := 0.0
var _jump_remaining := 0.0
var _rng := RandomNumberGenerator.new()
var _target: Combatant
var _aim_error_radians := 0.0
var _line_clear := false
var _line_query := PhysicsRayQueryParameters2D.new()
var _edge_query := PhysicsRayQueryParameters2D.new()
var _line_exclusions: Array[RID] = []
var _edge_exclusions: Array[RID] = []

func configure(seed_value: int, initial_direction: float) -> void:
	_rng.seed = seed_value
	_move_direction = signf(initial_direction)
	_jump_remaining = _rng.randf_range(0.8, 2.2)

func _process(delta: float) -> void:
	_decision_remaining -= delta
	_jump_remaining -= delta

func get_command(combatant: Combatant) -> CombatCommand:
	var command := _reusable_command.reset()
	if _decision_remaining <= 0.0:
		_decision_remaining = reaction_interval
		_target = _find_nearest_target(combatant)
		_aim_error_radians = _rng.randf_range(-0.10, 0.10)
		_update_direction(combatant)
		_line_clear = _target != null and _has_clear_line(combatant, _target)

	command.move_axis = _move_direction
	command.aim_direction = Vector2(_move_direction, 0.0)
	if (_target == null or not is_instance_valid(_target) or not _target.is_alive) \
			and not str(combatant.get_meta("support_type", "")).is_empty():
		_apply_support_follow(combatant, command)
		return command
	if _target != null and is_instance_valid(_target) and _target.is_alive:
		var offset := _target.global_position - combatant.global_position
		var target_distance := offset.length()
		command.aim_direction = offset.normalized().rotated(_aim_error_radians)
		var wants_gun := target_distance > gun_preferred_distance or absf(offset.y) > 70.0
		var has_gun := combatant.get_current_weapon_category() == &"gun"
		if wants_gun != has_gun:
			command.switch_weapon_pressed = true
		elif has_gun:
			var gun := combatant.get_current_gun()
			if gun.magazine_ammo <= 0:
				command.reload_pressed = true
			elif target_distance <= gun_max_distance and _line_clear:
				command.primary_attack_pressed = true
				command.primary_attack_held = true
				command.block_held = target_distance > 220.0
			if target_distance < 180.0:
				command.move_axis = -signf(offset.x)
			elif target_distance < 360.0:
				command.move_axis = 0.0
		elif absf(offset.x) <= melee_attack_range and absf(offset.y) <= 58.0:
			command.move_axis = 0.0
			if _target.melee_weapon.is_in_dangerous_phase() and _rng.randf() < 0.45:
				command.block_held = true
			else:
				command.primary_attack_pressed = true
		if offset.y > 85.0:
			command.drop_through_pressed = true
		elif offset.y < -65.0 and combatant.is_on_floor():
			command.jump_pressed = true
			command.jump_held = true

	if combatant.is_on_floor() and _jump_remaining <= 0.0:
		command.jump_pressed = true
		command.jump_held = true
		_jump_remaining = _rng.randf_range(1.4, 3.4)
	return command

func _apply_support_follow(combatant: Combatant, command: CombatCommand) -> void:
	var anchor := _find_support_anchor(combatant)
	if anchor == null:
		command.move_axis = 0.0
		return
	var serial := int(combatant.get_meta("support_serial", 1))
	var follow_distance := 82.0 + float(posmod(serial - 1, 3)) * 42.0
	var desired_x := anchor.global_position.x - anchor.facing * follow_distance
	var offset := Vector2(desired_x - combatant.global_position.x, anchor.global_position.y - combatant.global_position.y)
	command.aim_direction = Vector2(signf(offset.x), 0.0) if not is_zero_approx(offset.x) \
		else Vector2(combatant.facing, 0.0)
	command.move_axis = signf(offset.x) if absf(offset.x) > 42.0 else 0.0
	if offset.y < -65.0 and combatant.is_on_floor():
		command.jump_pressed = true
		command.jump_held = true
	elif offset.y > 85.0:
		command.drop_through_pressed = true

func _find_support_anchor(combatant: Combatant) -> Combatant:
	var nearest: Combatant
	var nearest_distance := INF
	for candidate in Combatant.get_active_roster():
		if candidate == combatant or not candidate.is_alive \
				or candidate.team_id != combatant.team_id \
				or not str(candidate.get_meta("support_type", "")).is_empty():
			continue
		var distance := combatant.global_position.distance_squared_to(candidate.global_position)
		if distance < nearest_distance:
			nearest = candidate
			nearest_distance = distance
	return nearest

func _has_clear_line(combatant: Combatant, target: Combatant) -> bool:
	_line_query.from = combatant.global_position
	_line_query.to = target.global_position
	_line_query.collision_mask = 1
	_line_exclusions.clear()
	_line_exclusions.append(combatant.get_rid())
	_line_exclusions.append(target.get_rid())
	_line_query.exclude = _line_exclusions
	return combatant.get_world_2d().direct_space_state.intersect_ray(_line_query).is_empty()

func _find_nearest_target(combatant: Combatant) -> Combatant:
	var best: Combatant
	var best_distance := INF
	for candidate in Combatant.get_active_roster():
		if candidate == combatant or not candidate is Combatant or not candidate.is_alive:
			continue
		if combatant.team_id >= 0 and candidate.team_id == combatant.team_id:
			continue
		var distance := combatant.global_position.distance_squared_to(candidate.global_position)
		if distance < best_distance:
			best_distance = distance
			best = candidate
	return best

func _update_direction(combatant: Combatant) -> void:
	if combatant.is_on_wall():
		_move_direction *= -1.0
		return
	if _target != null and is_instance_valid(_target):
		var horizontal_offset := _target.global_position.x - combatant.global_position.x
		if absf(horizontal_offset) > 12.0:
			_move_direction = signf(horizontal_offset)
	if not combatant.is_on_floor():
		return

	var space := combatant.get_world_2d().direct_space_state
	var foot_origin := combatant.global_position + Vector2(_move_direction * edge_look_ahead, 16.0)
	_edge_query.from = foot_origin
	_edge_query.to = foot_origin + Vector2(0.0, 54.0)
	_edge_query.collision_mask = 1
	_edge_exclusions.clear()
	_edge_exclusions.append(combatant.get_rid())
	_edge_query.exclude = _edge_exclusions
	if space.intersect_ray(_edge_query).is_empty():
		_move_direction *= -1.0
	elif _rng.randf() < jump_chance:
		_jump_remaining = minf(_jump_remaining, 0.0)
