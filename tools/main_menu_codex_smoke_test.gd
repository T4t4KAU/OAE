extends SceneTree

const MENU_SCENE := preload("res://game/ui/main_menu.tscn")

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var menu := MENU_SCENE.instantiate() as MainMenu
	root.add_child(menu)
	current_scene = menu
	await process_frame

	assert(menu.codex_button != null)
	assert(menu.codex_button.text.length() > 0)
	menu._on_codex_button_pressed()
	await process_frame
	assert(menu.codex_overlay.visible)
	assert(menu._codex_entries.size() >= 70)

	var human_count := 0
	var robot_count := 0
	var used_count := 0
	var unused_count := 0
	var has_samurai := false
	var has_crimson_warrior := false
	var has_reserve_unit := false
	var battle_mecha_usage := {}
	var seen_paths := {}
	for entry in menu._codex_entries:
		assert(not seen_paths.has(entry.path))
		seen_paths[entry.path] = true
		if entry.kind == "human":
			human_count += 1
		else:
			robot_count += 1
		if entry.used:
			used_count += 1
		else:
			unused_count += 1
			has_reserve_unit = true
		has_samurai = has_samurai or entry.name_zh == "光剑武士"
		has_crimson_warrior = has_crimson_warrior or entry.name_zh == "赤红战士"
		if str(entry.path).contains("/robots_mechs/battle_mecha/"):
			assert(entry.kind == "robot")
			battle_mecha_usage[entry.name_zh] = entry.used
	assert(human_count > 0 and robot_count > 0)
	assert(used_count > 0 and unused_count > 0)
	assert(has_samurai and has_crimson_warrior and has_reserve_unit)
	assert(battle_mecha_usage.size() == 3)
	assert(battle_mecha_usage.get("掠夺者", false))
	assert(not battle_mecha_usage.get("绯刃执行者", true))
	assert(not battle_mecha_usage.get("翠盾重装者", true))
	assert(menu.codex_grid.get_child_count() == menu._codex_entries.size())

	var first_card := menu.codex_grid.get_child(0) as PanelContainer
	var first_portrait := first_card.get_child(0).get_child(0) as TextureRect
	assert(first_portrait.texture is AtlasTexture)
	var region := (first_portrait.texture as AtlasTexture).region
	assert(region.size.x == region.size.y)

	menu._set_codex_filter("human")
	assert(_visible_codex_card_count(menu) == human_count)
	menu._set_codex_filter("robot")
	assert(_visible_codex_card_count(menu) == robot_count)
	menu._set_codex_filter("used")
	assert(_visible_codex_card_count(menu) == used_count)
	menu._set_codex_filter("unused")
	assert(_visible_codex_card_count(menu) == unused_count)

	menu._on_codex_back_button_pressed()
	assert(not menu.codex_overlay.visible)
	assert(not menu.codex_button.disabled)
	print(
		"MAIN MENU CODEX SMOKE TEST PASSED: %d characters, %d humans, %d machines, %d deployed"
		% [menu._codex_entries.size(), human_count, robot_count, used_count]
	)
	quit()

func _visible_codex_card_count(menu: MainMenu) -> int:
	var count := 0
	for card in menu.codex_grid.get_children():
		count += int((card as Control).visible)
	return count
