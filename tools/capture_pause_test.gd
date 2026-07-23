extends SceneTree

const OUTPUT_PATH := "/tmp/oae_a3_5_pause.png"

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var packed_scene := load("res://game/arena/arena_match.tscn") as PackedScene
	var arena := packed_scene.instantiate()
	root.add_child(arena)
	for _frame in 90:
		await physics_frame
	arena.get_node("PauseUI").set_paused(true)
	for _frame in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	var error := root.get_texture().get_image().save_png(OUTPUT_PATH)
	arena.get_node("PauseUI").set_paused(false)
	Input.set_custom_mouse_cursor(null, Input.CURSOR_ARROW)
	if error != OK:
		push_error("Could not save pause capture: %s" % error_string(error))
		quit(1)
		return
	print("Pause capture saved to %s" % OUTPUT_PATH)
	quit()
