extends SceneTree

const MENU_SCENE := preload("res://game/ui/main_menu.tscn")

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	assert(ProjectSettings.get_setting("application/run/main_scene") == "res://game/ui/main_menu.tscn")
	var game_settings = root.get_node("GameSettings")
	var original_language: String = game_settings.language
	game_settings.set_language(game_settings.LANGUAGE_ZH, false)
	var menu := MENU_SCENE.instantiate() as MainMenu
	root.add_child(menu)
	current_scene = menu
	await process_frame
	assert(menu.arena_button.text == "竞技模式")
	assert(menu.challenge_button.text == "挑战模式")
	assert(menu.shop_button.text == "武器商店")
	assert(menu.settings_button.text == "设置")
	assert(menu.exit_button.text == "退出游戏")
	assert(menu.arena_button.has_focus())
	game_settings.set_language(game_settings.LANGUAGE_EN, false)
	await process_frame
	assert(menu.arena_button.text == "ARENA MODE")
	assert(menu.challenge_button.text == "CHALLENGE MODE")
	assert(menu.shop_button.text == "WEAPON SHOP")
	assert(menu.settings_button.text == "SETTINGS")
	assert(menu.exit_button.text == "EXIT GAME")
	menu._on_challenge_button_pressed()
	assert(menu.challenge_map_overlay.visible)
	assert(menu.challenge_map_controls.text == game_settings.text("challenge_map_controls"))
	assert(menu.industrial_map_button.text.begins_with("EXPANDED INDUSTRIAL ZONE"))
	assert(menu.chinese_map_button.text.begins_with("CHINESE STREET NIGHT"))
	menu._close_challenge_map_selection()
	assert(not menu.challenge_map_overlay.visible)
	menu._on_settings_button_pressed()
	assert(menu.settings_overlay.visible)
	assert(menu.arena_button.disabled)
	assert(menu.challenge_button.disabled)
	assert(menu.shop_button.disabled)
	assert(menu.exit_button.disabled)
	menu._on_settings_back_button_pressed()
	assert(not menu.settings_overlay.visible)
	assert(not menu.arena_button.disabled)
	assert(not menu.challenge_button.disabled)
	assert(not menu.shop_button.disabled)
	assert(not menu.exit_button.disabled)
	await menu.enter_arena(true)
	await process_frame
	assert(current_scene != null)
	assert(current_scene.scene_file_path == "res://game/arena/arena_match.tscn")
	await physics_frame
	assert(current_scene.combatants.size() == 4)
	assert(current_scene.get_node("HUD/Subtitle").text == game_settings.text("arena_subtitle"))
	assert(current_scene.get_node("PauseUI/Overlay/Card/Heading").text == "GAME PAUSED")
	game_settings.set_language(original_language, false)
	print("Main menu smoke test passed: entry, bilingual settings, focus, and arena transition.")
	quit()
