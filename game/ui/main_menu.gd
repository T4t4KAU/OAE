class_name MainMenu
extends Control

const ARENA_SCENE_PATH := "res://game/arena/arena_match.tscn"
const CHALLENGE_SCENE_PATH := "res://game/challenge/challenge_match.tscn"
const CODEX_LIBRARY_ROOTS := [
	"res://assets/library/humans",
	"res://assets/library/robots_mechs",
]
const CODEX_EXTRA_PATHS := [
	"res://assets/craftpix/cyberpunk_characters/biker/Biker_idle.png",
	"res://assets/craftpix/cyberpunk_characters/punk/Punk_idle.png",
	"res://assets/craftpix/cyberpunk_characters/cyborg/Cyborg_idle.png",
	"res://assets/craftpix/enemies/antagonist/2/Idle.png",
	"res://assets/craftpix/enemies/city/1/Idle.png",
	"res://assets/craftpix/enemies/city/2/Idle.png",
	"res://assets/craftpix/enemies/city/3/Idle.png",
	"res://assets/craftpix/enemies/city/4/Idle.png",
	"res://assets/craftpix/enemies/city/5/Idle.png",
	"res://assets/craftpix/enemies/city/6/Idle.png",
]
const CODEX_USED_PATHS := [
	"res://assets/craftpix/cyberpunk_characters/biker/Biker_idle.png",
	"res://assets/craftpix/cyberpunk_characters/punk/Punk_idle.png",
	"res://assets/craftpix/cyberpunk_characters/cyborg/Cyborg_idle.png",
	"res://assets/craftpix/enemies/antagonist/2/Idle.png",
	"res://assets/craftpix/enemies/city/4/Idle.png",
	"res://assets/craftpix/enemies/city/5/Idle.png",
	"res://assets/craftpix/enemies/city/6/Idle.png",
	"res://assets/library/humans/chinese_street/2/Idle.png",
	"res://assets/library/humans/chinese_street_bosses/2/Idle.png",
	"res://assets/library/humans/chinese_street_bosses/3/Idle.png",
	"res://assets/library/humans/melee_character_layers/1 Biker/Idle.png",
	"res://assets/library/humans/melee_character_layers/2 Punk/Idle.png",
	"res://assets/library/humans/melee_character_layers/3 Cyborg/Idle.png",
	"res://assets/library/robots_mechs/chinese_street/4/Idle.png",
	"res://assets/library/robots_mechs/chinese_street/5/Idle.png",
	"res://assets/library/robots_mechs/chinese_street/6/Idle.png",
	"res://assets/library/robots_mechs/battle_mecha/1/Idle.png",
	"res://assets/library/robots_mechs/city_enemies/4/Idle.png",
	"res://assets/library/robots_mechs/city_enemies/5/Idle.png",
	"res://assets/library/robots_mechs/city_enemies/6/Idle.png",
	"res://assets/library/robots_mechs/robot_sprite_pack/1/Idle.png",
	"res://assets/library/robots_mechs/robot_sprite_pack/3/Idle.png",
]
const CODEX_GROUPS := {
	"player": ["竞技场", "Arena"],
	"industrial": ["工业区", "Industrial Zone"],
	"industrial_boss": ["工业区首领", "Industrial Boss"],
	"industrial_elite": ["工业区精英", "Industrial Elite"],
	"bar_street_bosses": ["酒吧街首领", "Bar Street Boss"],
	"battle_mecha": ["战斗机甲", "Battle Mecha"],
	"business_enemies": ["商务区", "Business District"],
	"chinese_street": ["唐人街", "Chinese Street"],
	"chinese_street_bosses": ["唐人街首领", "Chinese Street Boss"],
	"city_enemies": ["都市区", "City District"],
	"cyberpunk_police": ["赛博警署", "Cyber Police"],
	"homeless_characters": ["边缘街区", "Outer Streets"],
	"melee_character_layers": ["近战佣兵", "Melee Mercenary"],
	"police_transport": ["警用载具", "Police Vehicle"],
	"residential_bosses": ["住宅区首领", "Residential Boss"],
	"robot_sprite_pack": ["赤红军团", "Crimson Legion"],
	"sci_fi_antagonists": ["科技财团", "Tech Syndicate"],
	"seaport_enemies": ["港口区", "Seaport"],
	"townspeople": ["城镇居民", "Townspeople"],
	"traders": ["黑市商会", "Black Market"],
	"various_bosses": ["异域首领", "Outland Boss"],
}
const CODEX_HUMAN_CALLSIGNS := [
	"夜枭", "灰狐", "赤鸦", "铁拳", "霓虹客", "断刃",
	"寒星", "烈风", "幽影", "流火", "银蛇", "黑潮",
]
const CODEX_ROBOT_CALLSIGNS := [
	"哨兵", "执行者", "重装者", "追猎机", "破阵机", "浮游炮",
	"铁幕", "巡猎者",
]
const CODEX_SPECIAL_NAMES := {
	"res://assets/craftpix/cyberpunk_characters/biker/Biker_idle.png": ["街头骑手", "Street Biker"],
	"res://assets/craftpix/cyberpunk_characters/punk/Punk_idle.png": ["霓虹朋克", "Neon Punk"],
	"res://assets/craftpix/cyberpunk_characters/cyborg/Cyborg_idle.png": ["改造战士", "Augmented Fighter"],
	"res://assets/craftpix/enemies/antagonist/2/Idle.png": ["龙骑兵", "Dragoon"],
	"res://assets/craftpix/enemies/city/1/Idle.png": ["绿洲守卫者", "Oasis Guardian"],
	"res://assets/craftpix/enemies/city/2/Idle.png": ["火星特工", "Mars Operative"],
	"res://assets/craftpix/enemies/city/3/Idle.png": ["绿洲赤虎", "Oasis Red Tiger"],
	"res://assets/craftpix/enemies/city/4/Idle.png": ["蓝盾哨兵", "Blue Shield Sentry"],
	"res://assets/craftpix/enemies/city/5/Idle.png": ["悬浮追猎机", "Hover Hunter"],
	"res://assets/craftpix/enemies/city/6/Idle.png": ["重炮执行者", "Heavy Enforcer"],
	"res://assets/library/humans/chinese_street/2/Idle.png": ["光剑武士", "Lightblade Samurai"],
	"res://assets/library/humans/chinese_street_bosses/2/Idle.png": ["重型激光炮兵", "Heavy Laser Cannoneer"],
	"res://assets/library/humans/chinese_street_bosses/3/Idle.png": ["浮空歌姬", "Hover Singer"],
	"res://assets/library/robots_mechs/chinese_street/4/Idle.png": ["霓虹巡卫", "Neon Patrol"],
	"res://assets/library/robots_mechs/chinese_street/5/Idle.png": ["浮空侦察机", "Hover Scout"],
	"res://assets/library/robots_mechs/chinese_street/6/Idle.png": ["钢臂镇压者", "Steelarm Suppressor"],
	"res://assets/library/robots_mechs/battle_mecha/1/Idle.png": ["掠夺者", "Marauder"],
	"res://assets/library/robots_mechs/battle_mecha/2/Idle.png": ["绯刃执行者", "Crimson Blade Enforcer"],
	"res://assets/library/robots_mechs/battle_mecha/3/Idle.png": ["翠盾重装者", "Jade Shield Heavy"],
	"res://assets/library/robots_mechs/robot_sprite_pack/1/Idle.png": ["赤红战士", "Crimson Warrior"],
	"res://assets/library/robots_mechs/robot_sprite_pack/2/Idle.png": ["赤红猎杀者", "Crimson Reaper"],
	"res://assets/library/robots_mechs/robot_sprite_pack/3/Idle.png": ["赤红行者", "Crimson Walker"],
	"res://assets/library/humans/traders/6 Trader droid/Idle.png": ["商旅机·零六", "Trader Droid 06"],
}

@onready var arena_button: Button = %ArenaButton
@onready var challenge_button: Button = %ChallengeButton
@onready var shop_button: Button = %ShopButton
@onready var codex_button: Button = %CodexButton
@onready var settings_button: Button = %SettingsButton
@onready var exit_button: Button = %ExitButton
@onready var status_label: Label = %StatusLabel
@onready var mode_label: Label = %ModeLabel
@onready var title_label: Label = %Title
@onready var mode_description: Label = %ModeDescription
@onready var challenge_description: Label = %ChallengeDescription
@onready var settings_overlay: Control = %SettingsOverlay
@onready var settings_title: Label = %SettingsTitle
@onready var language_label: Label = %LanguageLabel
@onready var chinese_button: Button = %ChineseButton
@onready var english_button: Button = %EnglishButton
@onready var settings_status: Label = %SettingsStatus
@onready var settings_back_button: Button = %SettingsBackButton
@onready var shop_overlay: Control = %ShopOverlay
@onready var shop_title: Label = %ShopTitle
@onready var shop_balance: Label = %ShopBalance
@onready var shop_all_button: Button = %ShopAllButton
@onready var shop_melee_button: Button = %ShopMeleeButton
@onready var shop_gun_button: Button = %ShopGunButton
@onready var weapon_grid: GridContainer = %WeaponGrid
@onready var detail_icon: TextureRect = %DetailIcon
@onready var detail_name: Label = %DetailName
@onready var detail_rarity: Label = %DetailRarity
@onready var detail_description: Label = %DetailDescription
@onready var detail_level: Label = %DetailLevel
@onready var detail_power: Label = %DetailPower
@onready var detail_price: Label = %DetailPrice
@onready var shop_action_button: Button = %ShopActionButton
@onready var shop_status: Label = %ShopStatus
@onready var shop_back_button: Button = %ShopBackButton
@onready var transition: ColorRect = %Transition
@onready var game_settings = get_node("/root/GameSettings")
@onready var player_profile = get_node("/root/PlayerProfile")

var _transitioning := false
var _selected_weapon_id := ""
var _shop_filter := "all"
var challenge_map_overlay: Control
var challenge_map_title: Label
var challenge_map_controls: Label
var industrial_map_button: Button
var chinese_map_button: Button
var challenge_map_back_button: Button
var codex_overlay: Control
var codex_title: Label
var codex_summary: Label
var codex_grid: GridContainer
var codex_back_button: Button
var _codex_filter_buttons: Dictionary = {}
var _codex_entries: Array[Dictionary] = []
var _codex_preview_cache: Dictionary = {}
var _codex_cards: Dictionary = {}
var _codex_filter := "all"

func _ready() -> void:
	get_tree().paused = false
	Input.set_custom_mouse_cursor(null, Input.CURSOR_ARROW)
	transition.visible = false
	settings_overlay.visible = false
	shop_overlay.visible = false
	_build_challenge_map_overlay()
	_build_codex_overlay()
	game_settings.language_changed.connect(_apply_language)
	player_profile.profile_changed.connect(_refresh_shop)
	_apply_language()
	arena_button.grab_focus()

func enter_arena(skip_transition := false) -> void:
	await _enter_mode(ARENA_SCENE_PATH, "menu_loading", skip_transition)

func enter_challenge(skip_transition := false, map_id := "industrial") -> void:
	player_profile.selected_challenge_map = map_id
	await _enter_mode(CHALLENGE_SCENE_PATH, "menu_challenge_loading", skip_transition)

func _enter_mode(scene_path: String, loading_key: String, skip_transition: bool) -> void:
	if _transitioning:
		return
	_transitioning = true
	arena_button.disabled = true
	challenge_button.disabled = true
	shop_button.disabled = true
	codex_button.disabled = true
	settings_button.disabled = true
	exit_button.disabled = true
	status_label.text = game_settings.text(loading_key)
	if not skip_transition:
		transition.color = Color(0.015, 0.025, 0.055, 0.0)
		transition.visible = true
		var tween := create_tween()
		tween.tween_property(transition, "color:a", 1.0, 0.22)
		await tween.finished
	var error := get_tree().change_scene_to_file(scene_path)
	if error != OK:
		_transitioning = false
		arena_button.disabled = false
		challenge_button.disabled = false
		shop_button.disabled = false
		codex_button.disabled = false
		settings_button.disabled = false
		exit_button.disabled = false
		transition.visible = false
		status_label.text = game_settings.text("menu_load_failed") % error_string(error)
		arena_button.grab_focus()

func _on_arena_button_pressed() -> void:
	enter_arena()

func _on_challenge_button_pressed() -> void:
	_open_challenge_map_selection()

func _on_shop_button_pressed() -> void:
	_set_main_buttons_disabled(true)
	shop_overlay.visible = true
	shop_status.text = game_settings.text("shop_select_hint")
	if _selected_weapon_id.is_empty():
		_selected_weapon_id = str(player_profile.get_catalog()[0].id)
	_refresh_shop()
	var first_button := weapon_grid.get_child(0) as Button if weapon_grid.get_child_count() > 0 else null
	if first_button != null:
		first_button.grab_focus()

func _on_codex_button_pressed() -> void:
	if _codex_entries.is_empty():
		_build_codex_catalog()
	_set_main_buttons_disabled(true)
	codex_overlay.visible = true
	_refresh_codex()
	(_codex_filter_buttons.get(_codex_filter) as Button).grab_focus()

func _on_settings_button_pressed() -> void:
	_set_main_buttons_disabled(true)
	settings_overlay.visible = true
	settings_status.text = ""
	_update_language_buttons()
	(chinese_button if game_settings.language == game_settings.LANGUAGE_ZH else english_button).grab_focus()

func _on_chinese_button_pressed() -> void:
	game_settings.set_language(game_settings.LANGUAGE_ZH)
	settings_status.text = game_settings.text("settings_saved")
	chinese_button.grab_focus()

func _on_english_button_pressed() -> void:
	game_settings.set_language(game_settings.LANGUAGE_EN)
	settings_status.text = game_settings.text("settings_saved")
	english_button.grab_focus()

func _on_settings_back_button_pressed() -> void:
	settings_overlay.visible = false
	_set_main_buttons_disabled(false)
	settings_button.grab_focus()

func _on_shop_back_button_pressed() -> void:
	shop_overlay.visible = false
	_set_main_buttons_disabled(false)
	shop_button.grab_focus()

func _on_codex_back_button_pressed() -> void:
	codex_overlay.visible = false
	_set_main_buttons_disabled(false)
	codex_button.grab_focus()

func _on_shop_action_button_pressed() -> void:
	if _selected_weapon_id.is_empty():
		return
	var result: StringName
	if player_profile.is_owned(_selected_weapon_id):
		result = player_profile.upgrade_weapon(_selected_weapon_id)
	else:
		result = player_profile.purchase_weapon(_selected_weapon_id)
	match result:
		&"purchased":
			shop_status.text = game_settings.text("shop_purchased")
		&"upgraded":
			shop_status.text = game_settings.text("shop_upgraded")
		&"insufficient":
			shop_status.text = game_settings.text("shop_insufficient")
	_refresh_shop()

func _on_shop_all_button_pressed() -> void:
	_set_shop_filter("all")

func _on_shop_melee_button_pressed() -> void:
	_set_shop_filter("melee")

func _on_shop_gun_button_pressed() -> void:
	_set_shop_filter("gun")

func _on_exit_button_pressed() -> void:
	get_tree().quit()

func _unhandled_input(event: InputEvent) -> void:
	if codex_overlay.visible and event.is_action_pressed("pause_game") and not event.is_echo():
		_on_codex_back_button_pressed()
		get_viewport().set_input_as_handled()
	elif challenge_map_overlay.visible and event.is_action_pressed("pause_game") and not event.is_echo():
		_close_challenge_map_selection()
		get_viewport().set_input_as_handled()
	elif settings_overlay.visible and event.is_action_pressed("pause_game") and not event.is_echo():
		_on_settings_back_button_pressed()
		get_viewport().set_input_as_handled()
	elif shop_overlay.visible and event.is_action_pressed("pause_game") and not event.is_echo():
		_on_shop_back_button_pressed()
		get_viewport().set_input_as_handled()

func _apply_language(_language_code := "") -> void:
	title_label.text = game_settings.text("menu_title")
	mode_label.text = game_settings.text("menu_mode_select")
	arena_button.text = game_settings.text("menu_arena")
	mode_description.text = game_settings.text("menu_mode_description")
	challenge_button.text = game_settings.text("menu_challenge")
	challenge_description.text = game_settings.text("menu_challenge_description")
	shop_button.text = game_settings.text("menu_shop")
	codex_button.text = game_settings.text("menu_codex")
	settings_button.text = game_settings.text("menu_settings")
	exit_button.text = game_settings.text("menu_exit")
	status_label.text = game_settings.text("menu_hint")
	settings_title.text = game_settings.text("settings_title")
	language_label.text = game_settings.text("settings_language")
	chinese_button.text = game_settings.text("settings_chinese")
	english_button.text = game_settings.text("settings_english")
	settings_back_button.text = game_settings.text("settings_back")
	shop_title.text = game_settings.text("shop_title")
	shop_all_button.text = game_settings.text("shop_filter_all")
	shop_melee_button.text = game_settings.text("shop_filter_melee")
	shop_gun_button.text = game_settings.text("shop_filter_gun")
	shop_back_button.text = game_settings.text("shop_back")
	if challenge_map_title != null:
		challenge_map_title.text = game_settings.text("challenge_map_select")
		challenge_map_controls.text = game_settings.text("challenge_map_controls")
		industrial_map_button.text = game_settings.text("challenge_map_industrial")
		chinese_map_button.text = game_settings.text("challenge_map_chinese")
		challenge_map_back_button.text = game_settings.text("settings_back")
	if codex_title != null:
		codex_title.text = game_settings.text("codex_title")
		codex_back_button.text = game_settings.text("codex_back")
		for filter_id in _codex_filter_buttons:
			(_codex_filter_buttons[filter_id] as Button).text = game_settings.text("codex_filter_%s" % filter_id)
	_update_language_buttons()
	if shop_overlay.visible:
		_refresh_shop()
	if codex_overlay != null and codex_overlay.visible:
		_refresh_codex()

func _update_language_buttons() -> void:
	chinese_button.button_pressed = game_settings.language == game_settings.LANGUAGE_ZH
	english_button.button_pressed = game_settings.language == game_settings.LANGUAGE_EN

func _set_main_buttons_disabled(disabled: bool) -> void:
	arena_button.disabled = disabled
	challenge_button.disabled = disabled
	shop_button.disabled = disabled
	codex_button.disabled = disabled
	settings_button.disabled = disabled
	exit_button.disabled = disabled

func _build_challenge_map_overlay() -> void:
	challenge_map_overlay = Control.new()
	challenge_map_overlay.name = "ChallengeMapOverlay"
	challenge_map_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	challenge_map_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(challenge_map_overlay)
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.008, 0.012, 0.035, 0.9)
	challenge_map_overlay.add_child(dim)
	var panel := PanelContainer.new()
	panel.position = Vector2(290, 100)
	panel.size = Vector2(700, 520)
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color("101a31")
	panel_style.border_color = Color("4adce8")
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(8)
	panel_style.set_content_margin_all(34.0)
	panel.add_theme_stylebox_override("panel", panel_style)
	challenge_map_overlay.add_child(panel)
	var content := VBoxContainer.new()
	content.name = "Content"
	content.add_theme_constant_override("separation", 18)
	panel.add_child(content)
	challenge_map_title = Label.new()
	challenge_map_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	challenge_map_title.add_theme_font_size_override("font_size", 28)
	challenge_map_title.add_theme_color_override("font_color", Color("7debf2"))
	content.add_child(challenge_map_title)
	challenge_map_controls = Label.new()
	challenge_map_controls.custom_minimum_size = Vector2(0, 64)
	challenge_map_controls.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	challenge_map_controls.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	challenge_map_controls.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	challenge_map_controls.add_theme_font_size_override("font_size", 14)
	challenge_map_controls.add_theme_color_override("font_color", Color("a9b9cd"))
	content.add_child(challenge_map_controls)
	industrial_map_button = _create_map_button()
	industrial_map_button.pressed.connect(_select_challenge_map.bind("industrial"))
	content.add_child(industrial_map_button)
	chinese_map_button = _create_map_button()
	chinese_map_button.pressed.connect(_select_challenge_map.bind("chinese_street"))
	content.add_child(chinese_map_button)
	challenge_map_back_button = Button.new()
	challenge_map_back_button.custom_minimum_size = Vector2(0, 52)
	challenge_map_back_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	challenge_map_back_button.add_theme_font_size_override("font_size", 18)
	challenge_map_back_button.pressed.connect(_close_challenge_map_selection)
	content.add_child(challenge_map_back_button)
	challenge_map_overlay.visible = false

func _build_codex_overlay() -> void:
	codex_overlay = Control.new()
	codex_overlay.name = "CodexOverlay"
	codex_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	codex_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(codex_overlay)

	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.006, 0.012, 0.03, 0.96)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	codex_overlay.add_child(dim)

	var panel := PanelContainer.new()
	panel.name = "CodexPanel"
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.offset_left = 38.0
	panel.offset_top = 24.0
	panel.offset_right = -38.0
	panel.offset_bottom = -24.0
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color("0d172c")
	panel_style.border_color = Color("4adce8")
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(8)
	panel_style.set_content_margin_all(24.0)
	panel.add_theme_stylebox_override("panel", panel_style)
	codex_overlay.add_child(panel)

	var content := VBoxContainer.new()
	content.name = "Content"
	content.add_theme_constant_override("separation", 10)
	panel.add_child(content)

	codex_title = Label.new()
	codex_title.name = "CodexTitle"
	codex_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	codex_title.add_theme_font_size_override("font_size", 30)
	codex_title.add_theme_color_override("font_color", Color("7debf2"))
	content.add_child(codex_title)

	codex_summary = Label.new()
	codex_summary.name = "CodexSummary"
	codex_summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	codex_summary.add_theme_font_size_override("font_size", 15)
	codex_summary.add_theme_color_override("font_color", Color("a8b8d1"))
	content.add_child(codex_summary)

	var filters := HBoxContainer.new()
	filters.name = "Filters"
	filters.alignment = BoxContainer.ALIGNMENT_CENTER
	filters.add_theme_constant_override("separation", 8)
	content.add_child(filters)
	for filter_id in ["all", "used", "unused", "human", "robot"]:
		var filter_button := Button.new()
		filter_button.name = "%sFilter" % filter_id.capitalize()
		filter_button.custom_minimum_size = Vector2(132, 38)
		filter_button.toggle_mode = true
		filter_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		filter_button.add_theme_font_size_override("font_size", 15)
		filter_button.add_theme_stylebox_override("normal", shop_button.get_theme_stylebox("normal"))
		filter_button.add_theme_stylebox_override("hover", shop_button.get_theme_stylebox("hover"))
		filter_button.add_theme_stylebox_override("pressed", shop_button.get_theme_stylebox("pressed"))
		filter_button.add_theme_stylebox_override("focus", shop_button.get_theme_stylebox("focus"))
		filter_button.pressed.connect(_set_codex_filter.bind(filter_id))
		filters.add_child(filter_button)
		_codex_filter_buttons[filter_id] = filter_button

	var scroll := ScrollContainer.new()
	scroll.name = "CodexScroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.follow_focus = true
	content.add_child(scroll)

	codex_grid = GridContainer.new()
	codex_grid.name = "CodexGrid"
	codex_grid.columns = 5
	codex_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	codex_grid.add_theme_constant_override("h_separation", 10)
	codex_grid.add_theme_constant_override("v_separation", 10)
	scroll.add_child(codex_grid)

	codex_back_button = Button.new()
	codex_back_button.name = "CodexBackButton"
	codex_back_button.custom_minimum_size = Vector2(0, 42)
	codex_back_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	codex_back_button.add_theme_font_size_override("font_size", 17)
	codex_back_button.add_theme_stylebox_override("normal", settings_button.get_theme_stylebox("normal"))
	codex_back_button.add_theme_stylebox_override("hover", settings_button.get_theme_stylebox("hover"))
	codex_back_button.add_theme_stylebox_override("pressed", settings_button.get_theme_stylebox("pressed"))
	codex_back_button.add_theme_stylebox_override("focus", settings_button.get_theme_stylebox("focus"))
	codex_back_button.pressed.connect(_on_codex_back_button_pressed)
	content.add_child(codex_back_button)
	codex_overlay.visible = false

func _build_codex_catalog() -> void:
	var paths: Array[String] = []
	for root in CODEX_LIBRARY_ROOTS:
		for category in DirAccess.get_directories_at(root):
			var category_root := "%s/%s" % [root, category]
			for unit_folder in DirAccess.get_directories_at(category_root):
				var idle_path := "%s/%s/Idle.png" % [category_root, unit_folder]
				if FileAccess.file_exists(idle_path):
					paths.append(idle_path)
	for path in CODEX_EXTRA_PATHS:
		if FileAccess.file_exists(path):
			paths.append(path)
	paths.sort()

	_codex_entries.clear()
	var seen_images := {}
	for path in paths:
		var signature := FileAccess.get_sha256(path)
		if signature.is_empty():
			signature = path
		# The organized library intentionally mirrors some active Craftpix
		# sheets. Keep one card per actual bitmap so the codex has no clones.
		if seen_images.has(signature):
			continue
		seen_images[signature] = true
		_codex_entries.append(_make_codex_entry(path))

func _make_codex_entry(path: String) -> Dictionary:
	var kind := _codex_kind_for_path(path)
	var group_key := _codex_group_for_path(path)
	var group_names: Array = CODEX_GROUPS.get(group_key, [group_key.capitalize(), group_key.capitalize()])
	var unit_folder := path.get_base_dir().get_file()
	if path.contains("/cyberpunk_characters/"):
		unit_folder = path.get_base_dir().get_file()
	var number_text := unit_folder.get_slice(" ", 0)
	var unit_number := number_text.to_int()
	if unit_number <= 0:
		unit_number = absi(path.hash()) % 99 + 1
	var generated_names: Array
	if kind == "robot":
		var robot_callsign: String = CODEX_ROBOT_CALLSIGNS[(unit_number - 1) % CODEX_ROBOT_CALLSIGNS.size()]
		generated_names = [
			"%s·%s" % [group_names[0], robot_callsign],
			"%s %s-%02d" % [group_names[1], robot_callsign.to_upper(), unit_number],
		]
	else:
		var human_callsign: String = CODEX_HUMAN_CALLSIGNS[(unit_number - 1) % CODEX_HUMAN_CALLSIGNS.size()]
		generated_names = [
			"%s·%s" % [group_names[0], human_callsign],
			"%s Operative %02d" % [group_names[1], unit_number],
		]
	var names: Array = CODEX_SPECIAL_NAMES.get(path, generated_names)
	return {
		"path": path,
		"kind": kind,
		"group_zh": str(group_names[0]),
		"group_en": str(group_names[1]),
		"name_zh": str(names[0]),
		"name_en": str(names[1]),
		"used": path in CODEX_USED_PATHS,
	}

func _codex_kind_for_path(path: String) -> String:
	if path.contains("/robots_mechs/") \
			or path.contains("/enemies/city/4/") \
			or path.contains("/enemies/city/5/") \
			or path.contains("/enemies/city/6/") \
			or path.contains("/traders/6 Trader droid/"):
		return "robot"
	return "human"

func _codex_group_for_path(path: String) -> String:
	if path.contains("/cyberpunk_characters/"):
		return "player"
	if path.contains("/enemies/antagonist/"):
		return "industrial_elite"
	if path.contains("/craftpix/enemies/city/"):
		return "industrial"
	for root in CODEX_LIBRARY_ROOTS:
		if path.begins_with(root + "/"):
			return path.trim_prefix(root + "/").get_slice("/", 0)
	return "industrial"

func _set_codex_filter(filter_id: String) -> void:
	_codex_filter = filter_id
	_refresh_codex()

func _refresh_codex() -> void:
	if codex_grid == null:
		return
	var used_count := 0
	for entry in _codex_entries:
		if bool(entry.used):
			used_count += 1
	codex_summary.text = game_settings.text("codex_summary") % [
		_codex_entries.size(),
		used_count,
		_codex_entries.size() - used_count,
	]
	for filter_id in _codex_filter_buttons:
		(_codex_filter_buttons[filter_id] as Button).button_pressed = filter_id == _codex_filter
	for entry in _codex_entries:
		var path := str(entry.path)
		var card := _codex_cards.get(path) as Control
		if card == null:
			card = _create_codex_card(entry)
			_codex_cards[path] = card
			codex_grid.add_child(card)
		_update_codex_card(card, entry)
		card.visible = _codex_entry_matches_filter(entry)

func _codex_entry_matches_filter(entry: Dictionary) -> bool:
	match _codex_filter:
		"used":
			return bool(entry.used)
		"unused":
			return not bool(entry.used)
		"human", "robot":
			return str(entry.kind) == _codex_filter
		_:
			return true

func _create_codex_card(entry: Dictionary) -> Control:
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(206, 180)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.tooltip_text = str(entry.path).trim_prefix("res://")
	var card_style := StyleBoxFlat.new()
	card_style.bg_color = Color("111e35") if bool(entry.used) else Color("101729")
	card_style.border_color = Color("42dce8") if bool(entry.used) else Color("44526b")
	card_style.set_border_width_all(1)
	card_style.set_corner_radius_all(5)
	card_style.set_content_margin_all(8.0)
	card.add_theme_stylebox_override("panel", card_style)

	var content := VBoxContainer.new()
	content.name = "Content"
	content.add_theme_constant_override("separation", 3)
	card.add_child(content)

	var portrait := TextureRect.new()
	portrait.custom_minimum_size = Vector2(0, 92)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	portrait.texture = _get_codex_preview(str(entry.path))
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(portrait)

	var name_label := Label.new()
	name_label.name = "NameLabel"
	name_label.text = str(entry.name_zh) if game_settings.language == game_settings.LANGUAGE_ZH else str(entry.name_en)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_label.add_theme_font_size_override("font_size", 16)
	name_label.add_theme_color_override("font_color", Color("edf7ff"))
	content.add_child(name_label)

	var group_label := Label.new()
	group_label.name = "GroupLabel"
	var kind_name: String = game_settings.text("codex_kind_%s" % str(entry.kind))
	var group_name := str(entry.group_zh) if game_settings.language == game_settings.LANGUAGE_ZH else str(entry.group_en)
	group_label.text = "%s · %s" % [kind_name, group_name]
	group_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	group_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	group_label.add_theme_font_size_override("font_size", 12)
	group_label.add_theme_color_override("font_color", Color("90a5c0"))
	content.add_child(group_label)

	var status_label := Label.new()
	status_label.name = "StatusLabel"
	status_label.text = "● %s" % game_settings.text("codex_used" if bool(entry.used) else "codex_unused")
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.add_theme_font_size_override("font_size", 13)
	status_label.add_theme_color_override(
		"font_color",
		Color("58efc2") if bool(entry.used) else Color("e6b86b")
	)
	content.add_child(status_label)
	return card

func _update_codex_card(card: Control, entry: Dictionary) -> void:
	var name_label := card.get_node("Content/NameLabel") as Label
	var group_label := card.get_node("Content/GroupLabel") as Label
	var status_label := card.get_node("Content/StatusLabel") as Label
	name_label.text = str(entry.name_zh) \
		if game_settings.language == game_settings.LANGUAGE_ZH else str(entry.name_en)
	var kind_name: String = game_settings.text("codex_kind_%s" % str(entry.kind))
	var group_name := str(entry.group_zh) \
		if game_settings.language == game_settings.LANGUAGE_ZH else str(entry.group_en)
	group_label.text = "%s · %s" % [kind_name, group_name]
	status_label.text = "● %s" % game_settings.text(
		"codex_used" if bool(entry.used) else "codex_unused"
	)

func _get_codex_preview(path: String) -> Texture2D:
	if _codex_preview_cache.has(path):
		return _codex_preview_cache[path] as Texture2D
	var sheet := load(path) as Texture2D
	if sheet == null:
		return null
	var preview := AtlasTexture.new()
	preview.atlas = sheet
	var frame_size := sheet.get_height()
	preview.region = Rect2(0, 0, mini(frame_size, sheet.get_width()), frame_size)
	preview.filter_clip = true
	_codex_preview_cache[path] = preview
	return preview

func _create_map_button() -> Button:
	var button := Button.new()
	button.custom_minimum_size = Vector2(0, 94)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_size_override("font_size", 18)
	button.add_theme_stylebox_override("normal", challenge_button.get_theme_stylebox("normal"))
	button.add_theme_stylebox_override("hover", challenge_button.get_theme_stylebox("hover"))
	button.add_theme_stylebox_override("pressed", challenge_button.get_theme_stylebox("pressed"))
	button.add_theme_stylebox_override("focus", challenge_button.get_theme_stylebox("focus"))
	return button

func _open_challenge_map_selection() -> void:
	_set_main_buttons_disabled(true)
	challenge_map_overlay.visible = true
	industrial_map_button.grab_focus()

func _close_challenge_map_selection() -> void:
	challenge_map_overlay.visible = false
	_set_main_buttons_disabled(false)
	challenge_button.grab_focus()

func _select_challenge_map(map_id: String) -> void:
	challenge_map_overlay.visible = false
	enter_challenge(false, map_id)

func _select_weapon(weapon_id: String) -> void:
	_selected_weapon_id = weapon_id
	shop_status.text = ""
	for child in weapon_grid.get_children():
		if child is Button:
			(child as Button).button_pressed = str(child.get_meta("weapon_id", "")) == weapon_id
	_refresh_weapon_detail()

func _set_shop_filter(category: String) -> void:
	_shop_filter = category
	shop_all_button.button_pressed = category == "all"
	shop_melee_button.button_pressed = category == "melee"
	shop_gun_button.button_pressed = category == "gun"
	var selected: Dictionary = player_profile.get_weapon(_selected_weapon_id)
	if not selected.is_empty() and category != "all" and str(selected.category) != category:
		_selected_weapon_id = ""
	shop_status.text = ""
	_refresh_shop()

func _refresh_shop() -> void:
	if not is_node_ready():
		return
	shop_balance.text = game_settings.text("shop_balance") % player_profile.credits
	if _selected_weapon_id.is_empty():
		for candidate in player_profile.get_catalog():
			if _shop_filter == "all" or str(candidate.category) == _shop_filter:
				_selected_weapon_id = str(candidate.id)
				break
	for child in weapon_grid.get_children():
		weapon_grid.remove_child(child)
		child.queue_free()
	for weapon in player_profile.get_catalog():
		if _shop_filter != "all" and str(weapon.category) != _shop_filter:
			continue
		var weapon_id := str(weapon.id)
		var button := Button.new()
		button.custom_minimum_size = Vector2(176, 92)
		button.toggle_mode = true
		button.button_pressed = weapon_id == _selected_weapon_id
		button.expand_icon = true
		button.add_theme_constant_override("icon_max_width", 46)
		button.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		button.add_theme_font_size_override("font_size", 14)
		button.add_theme_stylebox_override("normal", shop_button.get_theme_stylebox("normal"))
		button.add_theme_stylebox_override("hover", shop_button.get_theme_stylebox("hover"))
		button.add_theme_stylebox_override("pressed", shop_button.get_theme_stylebox("pressed"))
		button.add_theme_stylebox_override("focus", shop_button.get_theme_stylebox("focus"))
		button.icon = load(str(weapon.icon_path)) as Texture2D
		button.set_meta("weapon_id", weapon_id)
		var name: String = player_profile.get_weapon_name(weapon, game_settings.language)
		var state: String = game_settings.text("shop_owned") % player_profile.get_weapon_level(weapon_id) \
			if player_profile.is_owned(weapon_id) else game_settings.text("shop_locked") % int(weapon.price)
		button.text = "%s\n%s" % [name, state]
		button.tooltip_text = player_profile.get_weapon_tooltip(weapon, game_settings.language)
		button.pressed.connect(_select_weapon.bind(weapon_id))
		weapon_grid.add_child(button)
	_refresh_weapon_detail()

func _refresh_weapon_detail() -> void:
	var weapon: Dictionary = player_profile.get_weapon(_selected_weapon_id)
	if weapon.is_empty():
		return
	detail_icon.texture = load(str(weapon.icon_path)) as Texture2D
	detail_name.text = player_profile.get_weapon_name(weapon, game_settings.language)
	var category_key := "shop_category_%s" % str(weapon.category)
	if str(weapon.category) == "gun":
		category_key = "shop_category_gun_%s" % str(weapon.get("technology", "traditional"))
	detail_rarity.text = "%s · %s" % [
		player_profile.get_rarity_name(weapon, game_settings.language),
		game_settings.text(category_key),
	]
	detail_rarity.modulate = _rarity_color(str(weapon.rarity_en))
	detail_description.text = player_profile.get_weapon_description(weapon, game_settings.language)
	var level: int = player_profile.get_weapon_level(_selected_weapon_id)
	var shown_level := maxi(1, level)
	detail_level.text = game_settings.text("shop_level") % [level, player_profile.MAX_WEAPON_LEVEL]
	detail_power.text = game_settings.text("shop_power") % player_profile.get_weapon_power(_selected_weapon_id)
	shop_action_button.disabled = false
	if level <= 0:
		detail_price.text = game_settings.text("shop_price") % int(weapon.price)
		shop_action_button.text = game_settings.text("shop_buy")
	elif level >= player_profile.MAX_WEAPON_LEVEL:
		detail_price.text = game_settings.text("shop_max")
		shop_action_button.text = game_settings.text("shop_max")
		shop_action_button.disabled = true
	else:
		var next_power := int(weapon.base_power) + int(ceil(int(weapon.base_power) * 0.12)) * shown_level
		detail_price.text = "%s\n%s" % [
			game_settings.text("shop_next_power") % next_power,
			game_settings.text("shop_upgrade_price") % player_profile.get_upgrade_cost(_selected_weapon_id),
		]
		shop_action_button.text = game_settings.text("shop_upgrade")

func _rarity_color(rarity: String) -> Color:
	match rarity:
		"EPIC":
			return Color("d990ff")
		"RARE":
			return Color("52d8ff")
		"REFINED":
			return Color("80f0b2")
		_:
			return Color("d7dfef")
