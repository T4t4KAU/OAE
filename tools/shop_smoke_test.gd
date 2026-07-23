extends SceneTree

const MENU_SCENE := preload("res://game/ui/main_menu.tscn")

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var settings = root.get_node("GameSettings")
	var profile = root.get_node("PlayerProfile")
	var original_language: String = settings.language
	var original_credits: int = profile.credits
	var original_levels: Dictionary = profile.weapon_levels.duplicate(true)
	var original_persistence: bool = profile.persistence_enabled
	var original_save_pending: bool = profile._save_pending
	profile.persistence_enabled = false
	profile._save_pending = false
	assert(not profile.persistence_enabled)
	settings.set_language(settings.LANGUAGE_ZH, false)
	profile.credits = 2000
	profile.weapon_levels = {profile.STARTER_WEAPON_ID: 1}
	assert(profile.get_catalog().size() == 24)
	assert(profile.is_owned(profile.STARTER_WEAPON_ID))
	assert(profile.get_weapon_level("blue_arc_katana") == 0)

	var menu := MENU_SCENE.instantiate() as MainMenu
	root.add_child(menu)
	current_scene = menu
	await process_frame
	menu._on_shop_button_pressed()
	await process_frame
	assert(menu.shop_overlay.visible)
	assert(menu.weapon_grid.get_child_count() == 24)
	assert(menu.arena_button.disabled and menu.challenge_button.disabled and menu.shop_button.disabled)
	menu._select_weapon("blue_arc_katana")
	var credits_before: int = profile.credits
	menu._on_shop_action_button_pressed()
	assert(profile.is_owned("blue_arc_katana"))
	assert(profile.get_weapon_level("blue_arc_katana") == 1)
	assert(profile.credits == credits_before - 280)
	menu._on_shop_action_button_pressed()
	assert(profile.get_weapon_level("blue_arc_katana") == 2)
	assert(profile.credits == credits_before - 280 - 140)
	assert(menu.detail_icon.texture != null)
	menu._on_shop_gun_button_pressed()
	assert(menu.weapon_grid.get_child_count() == 12)
	menu._select_weapon("rezok_m4a1")
	assert(menu.detail_icon.texture != null)
	menu._on_shop_melee_button_pressed()
	menu._select_weapon("blue_arc_katana")
	settings.set_language(settings.LANGUAGE_EN, false)
	await process_frame
	assert(menu.shop_title.text == "WEAPON SHOP / UPGRADE WORKSHOP")
	assert(menu.shop_action_button.text == "UPGRADE WEAPON")
	menu._on_shop_back_button_pressed()
	assert(not menu.shop_overlay.visible)
	assert(not menu.shop_button.disabled)

	profile.credits = original_credits
	profile.weapon_levels = original_levels
	profile._save_pending = original_save_pending
	profile.persistence_enabled = original_persistence
	settings.set_language(original_language, false)
	print("Shop smoke test passed: catalog, bilingual UI, purchase, upgrade, balance, and back navigation.")
	quit()
