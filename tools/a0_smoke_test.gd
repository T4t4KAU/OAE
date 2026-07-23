extends SceneTree

const MATCH_SCENE := preload("res://game/arena/arena_match.tscn")

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var expected_keys := {
		"move_left": [KEY_A, KEY_LEFT],
		"move_right": [KEY_D, KEY_RIGHT],
		"jump": [KEY_W, KEY_UP, KEY_SPACE],
		"drop_down": [KEY_S, KEY_DOWN],
		"dash": [KEY_SHIFT],
		"debug_self_damage": [KEY_K],
		"weapon_switch": [KEY_Q],
		"reload": [KEY_R],
		"reset_position": [KEY_BACKSPACE],
		"restart_match": [KEY_ENTER],
	}
	for action in expected_keys:
		for keycode in expected_keys[action]:
			var event := InputEventKey.new()
			event.physical_keycode = keycode
			if not InputMap.event_is_action(event, action):
				push_error("Input action '%s' is missing physical key %s" % [action, keycode])
				quit(1)
				return
	var mouse_actions := {
		"primary_attack": MOUSE_BUTTON_LEFT,
		"block": MOUSE_BUTTON_RIGHT,
	}
	for action in mouse_actions:
		var mouse_event := InputEventMouseButton.new()
		mouse_event.button_index = mouse_actions[action]
		if not InputMap.event_is_action(mouse_event, action):
			push_error("Input action '%s' is missing mouse button %s" % [action, mouse_actions[action]])
			quit(1)
			return

	var arena := MATCH_SCENE.instantiate()
	root.add_child(arena)
	for _frame in 360:
		await physics_frame

	var combatants := get_nodes_in_group("combatants")
	if combatants.size() != 4:
		push_error("A0 smoke test expected 4 combatants, found %d" % combatants.size())
		quit(1)
		return
	for combatant in combatants:
		if combatant.global_position.y > combatant.death_height:
			push_error("%s remained below the death height" % combatant.display_name)
			quit(1)
			return

	print("A0 smoke test passed: 4 shared combatants simulated for 360 physics frames.")
	quit()
