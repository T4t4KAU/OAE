extends SceneTree

const MENU_PATH := "res://game/ui/main_menu.tscn"
const MENU_CAPTURE := "/tmp/oae_main_menu_zh.png"
const SETTINGS_CAPTURE := "/tmp/oae_settings_en.png"
const ARENA_CAPTURE := "/tmp/oae_arena_en.png"

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var game_settings = root.get_node("GameSettings")
	var original_language: String = game_settings.language
	game_settings.set_language(game_settings.LANGUAGE_ZH, false)
	var menu := (load(MENU_PATH) as PackedScene).instantiate() as MainMenu
	root.add_child(menu)
	current_scene = menu
	await process_frame
	await RenderingServer.frame_post_draw
	_save_capture(MENU_CAPTURE)
	game_settings.set_language(game_settings.LANGUAGE_EN, false)
	menu._on_settings_button_pressed()
	await process_frame
	await RenderingServer.frame_post_draw
	_save_capture(SETTINGS_CAPTURE)
	menu._on_settings_back_button_pressed()
	await menu.enter_arena(true)
	for frame_index in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	_save_capture(ARENA_CAPTURE)
	game_settings.set_language(original_language, false)
	print("UI captures saved to %s, %s, and %s" % [MENU_CAPTURE, SETTINGS_CAPTURE, ARENA_CAPTURE])
	quit()

func _save_capture(path: String) -> void:
	var error := root.get_texture().get_image().save_png(path)
	if error != OK:
		push_error("Could not save menu capture: %s" % error_string(error))
		quit(1)
