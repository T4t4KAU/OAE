class_name ChallengeEnemyController
extends ControllerBase

@export var attack_range := 78.0

var _target: Combatant
var _target_refresh_remaining := 0.0

func _physics_process(delta: float) -> void:
	_target_refresh_remaining = maxf(0.0, _target_refresh_remaining - delta)

func get_command(combatant: Combatant) -> CombatCommand:
	var command := _reusable_command.reset()
	if _target_refresh_remaining <= 0.0 or _target == null \
			or not is_instance_valid(_target) or not _target.is_alive:
		_target = _find_player(combatant)
		# Give identical enemies slightly different scan periods so their roster
		# queries do not all land on the same physics frame.
		_target_refresh_remaining = 0.10 + float(combatant.get_instance_id() % 7) * 0.011
	var target := _target
	if target == null:
		return command
	var offset := target.global_position - combatant.global_position
	command.aim_direction = offset.normalized() if not offset.is_zero_approx() else Vector2(combatant.facing, 0.0)
	var vertical_attack_offset := offset.y
	if combatant.flight_enabled:
		var vertical_error := offset.y - combatant.flight_hover_offset
		if absf(vertical_error) > 18.0:
			command.vertical_move_axis = signf(vertical_error)
		vertical_attack_offset = vertical_error
	if absf(offset.x) > attack_range:
		command.move_axis = signf(offset.x)
	elif absf(vertical_attack_offset) < 70.0:
		command.primary_attack_pressed = true
	if not combatant.flight_enabled and offset.y < -70.0 and combatant.is_on_floor():
		command.jump_pressed = true
		command.jump_held = true
	elif not combatant.flight_enabled and offset.y > 90.0:
		command.drop_through_pressed = true
	return command

func _find_player(combatant: Combatant) -> Combatant:
	var nearest: Combatant
	var nearest_distance := INF
	for candidate in Combatant.get_active_roster():
		if not candidate is Combatant or not candidate.is_alive or candidate.team_id == combatant.team_id:
			continue
		var distance := combatant.global_position.distance_squared_to(candidate.global_position)
		if distance < nearest_distance:
			nearest = candidate
			nearest_distance = distance
	return nearest
