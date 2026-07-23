class_name PlayerController
extends ControllerBase

var _dash_was_pressed := false

func get_command(combatant: Combatant) -> CombatCommand:
	var command := _reusable_command.reset()
	command.move_axis = Input.get_axis("move_left", "move_right")
	command.jump_pressed = Input.is_action_just_pressed("jump")
	command.jump_held = Input.is_action_pressed("jump")
	command.jump_released = Input.is_action_just_released("jump")
	command.drop_through_pressed = Input.is_action_just_pressed("drop_down")
	var dash_down := Input.is_action_pressed("dash")
	command.dash_pressed = dash_down and not _dash_was_pressed
	_dash_was_pressed = dash_down
	command.primary_attack_pressed = Input.is_action_just_pressed("primary_attack")
	command.primary_attack_held = Input.is_action_pressed("primary_attack")
	command.block_held = Input.is_action_pressed("block")
	command.reload_pressed = Input.is_action_just_pressed("reload")
	command.switch_weapon_pressed = Input.is_action_just_pressed("weapon_switch")
	command.debug_self_damage_pressed = Input.is_action_just_pressed("debug_self_damage")
	command.reset_requested = Input.is_action_just_pressed("reset_position")
	var mouse_offset := combatant.get_global_mouse_position() - combatant.global_position
	if not mouse_offset.is_zero_approx():
		command.aim_direction = mouse_offset.normalized()
	elif not is_zero_approx(command.move_axis):
		command.aim_direction = Vector2(signf(command.move_axis), 0.0)
	return command
