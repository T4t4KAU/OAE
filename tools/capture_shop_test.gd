extends SceneTree

const MENU_SCENE := preload("res://game/ui/main_menu.tscn")
const OUTPUT_PATH := "/tmp/oae_shop_zh.png"

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var settings = root.get_node("GameSettings")
	var original_language: String = settings.language
	settings.set_language(settings.LANGUAGE_ZH, false)
	var menu := MENU_SCENE.instantiate() as MainMenu
	root.add_child(menu)
	current_scene = menu
	await process_frame
	menu._on_shop_button_pressed()
	menu._on_shop_gun_button_pressed()
	menu._select_weapon("rezok_scarh")
	await process_frame
	await RenderingServer.frame_post_draw
	var error := root.get_texture().get_image().save_png(OUTPUT_PATH)
	if error != OK:
		push_error("Could not save shop capture: %s" % error_string(error))
		quit(1)
	settings.set_language(original_language, false)
	print("Shop capture saved to %s" % OUTPUT_PATH)
	quit()
