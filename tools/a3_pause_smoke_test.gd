extends SceneTree

const MATCH_SCENE := preload("res://game/arena/arena_match.tscn")

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var arena := MATCH_SCENE.instantiate()
	arena.rules = arena.rules.duplicate()
	arena.rules.countdown_duration = 0.0
	root.add_child(arena)
	current_scene = arena
	for _frame in 4:
		await process_frame

	var pause_ui := arena.get_node("PauseUI")
	var time_before_pause: float = arena.match_remaining
	var escape_event := InputEventKey.new()
	escape_event.physical_keycode = KEY_ESCAPE
	escape_event.pressed = true
	if not escape_event.is_action("pause_game"):
		_fail("Escape key is not mapped to pause_game")
		return
	pause_ui._unhandled_input(escape_event)
	if not paused or not pause_ui.overlay.visible:
		_fail("Pausing did not freeze the tree and show the overlay")
		return
	if not pause_ui.resume_button.has_focus():
		_fail("Resume button did not receive focus when pause menu opened")
		return
	if pause_ui.menu_button.text.is_empty() or pause_ui.exit_button.text.is_empty():
		_fail("Pause menu navigation buttons are missing")
		return
	for _frame in 8:
		await process_frame
	if not is_equal_approx(arena.match_remaining, time_before_pause):
		_fail("Match timer advanced while paused")
		return

	pause_ui._on_resume_pressed()
	if paused or pause_ui.overlay.visible:
		_fail("Second pause toggle did not resume the game")
		return
	await process_frame
	if arena.match_remaining >= time_before_pause:
		_fail("Match timer did not resume")
		return

	pause_ui.set_paused(true)
	pause_ui._on_menu_pressed()
	await process_frame
	if current_scene == null or current_scene.scene_file_path != "res://game/ui/main_menu.tscn":
		_fail("Pause menu did not return to the main menu")
		return

	print("A3.7 pause smoke test passed: buttons, focus, frozen timer, resume, and main-menu exit.")
	quit()

func _fail(message: String) -> void:
	paused = false
	push_error("A3.5 pause smoke test failed: %s" % message)
	quit(1)
