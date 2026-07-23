extends SceneTree

const OUTPUT_PATH := "/tmp/oae_a3_5_smoke.png"
const CLOSEUP_OUTPUT_PATH := "/tmp/oae_a3_5_primary_closeup.png"

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var packed_scene := load("res://game/arena/arena_match.tscn") as PackedScene
	var arena := packed_scene.instantiate()
	arena.rules = arena.rules.duplicate()
	arena.rules.countdown_duration = 99.0
	root.add_child(arena)
	for frame_index in 230:
		if frame_index >= 180:
			var player: Combatant = arena.combatants[0]
			player._equip_weapon_immediate(0)
			player.primary_gun.set_aim_direction(Vector2.RIGHT)
		await physics_frame
	var image := root.get_texture().get_image()
	var error := image.save_png(OUTPUT_PATH)
	if error != OK:
		push_error("Could not save smoke-test capture: %s" % error_string(error))
		quit(1)
		return
	var closeup := image.get_region(Rect2i(170, 590, 360, 220))
	closeup.resize(1440, 880, Image.INTERPOLATE_NEAREST)
	error = closeup.save_png(CLOSEUP_OUTPUT_PATH)
	if error != OK:
		push_error("Could not save primary-weapon close-up: %s" % error_string(error))
		quit(1)
		return
	print("Smoke-test capture saved to %s" % OUTPUT_PATH)
	print("Primary-weapon close-up saved to %s" % CLOSEUP_OUTPUT_PATH)
	Input.set_custom_mouse_cursor(null, Input.CURSOR_ARROW)
	quit()
