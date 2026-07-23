class_name MainMenu
extends Control

const ARENA_SCENE_PATH := "res://game/arena/arena_match.tscn"
const CHALLENGE_SCENE_PATH := "res://game/challenge/challenge_match.tscn"

@onready var arena_button: Button = %ArenaButton
@onready var challenge_button: Button = %ChallengeButton
@onready var shop_button: Button = %ShopButton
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
var industrial_map_button: Button
var chinese_map_button: Button
var challenge_map_back_button: Button

func _ready() -> void:
	get_tree().paused = false
	Input.set_custom_mouse_cursor(null, Input.CURSOR_ARROW)
	transition.visible = false
	settings_overlay.visible = false
	shop_overlay.visible = false
	_build_challenge_map_overlay()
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
	if challenge_map_overlay.visible and event.is_action_pressed("pause_game") and not event.is_echo():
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
		industrial_map_button.text = game_settings.text("challenge_map_industrial")
		chinese_map_button.text = game_settings.text("challenge_map_chinese")
		challenge_map_back_button.text = game_settings.text("settings_back")
	_update_language_buttons()
	if shop_overlay.visible:
		_refresh_shop()

func _update_language_buttons() -> void:
	chinese_button.button_pressed = game_settings.language == game_settings.LANGUAGE_ZH
	english_button.button_pressed = game_settings.language == game_settings.LANGUAGE_EN

func _set_main_buttons_disabled(disabled: bool) -> void:
	arena_button.disabled = disabled
	challenge_button.disabled = disabled
	shop_button.disabled = disabled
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
	panel.position = Vector2(330, 145)
	panel.size = Vector2(620, 430)
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color("101a31")
	panel_style.border_color = Color("4adce8")
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(8)
	panel_style.set_content_margin_all(34.0)
	panel.add_theme_stylebox_override("panel", panel_style)
	challenge_map_overlay.add_child(panel)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 18)
	panel.add_child(content)
	challenge_map_title = Label.new()
	challenge_map_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	challenge_map_title.add_theme_font_size_override("font_size", 28)
	challenge_map_title.add_theme_color_override("font_color", Color("7debf2"))
	content.add_child(challenge_map_title)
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
