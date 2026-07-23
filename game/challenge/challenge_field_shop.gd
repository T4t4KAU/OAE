class_name ChallengeFieldShop
extends CanvasLayer

const MEDKIT_TEXTURE := preload("res://assets/user_provided/consumables/cyberpunk_medkit.png")
const RIFLE_SUPPORT_TEXTURE := preload("res://assets/craftpix/cyberpunk_characters/punk/Punk_idle.png")
const SAMURAI_SUPPORT_TEXTURE := preload("res://assets/library/humans/chinese_street/2/Idle.png")
const CANNONEER_SUPPORT_TEXTURE := preload("res://assets/library/humans/chinese_street_bosses/2/Idle.png")
const SINGER_SUPPORT_TEXTURE := preload("res://assets/library/humans/chinese_street_bosses/3/Idle.png")

var challenge: ChallengeMatch
var game_settings
var player_profile
var is_open := false

var overlay: Control
var title_label: Label
var hint_label: Label
var balance_label: Label
var equipped_label: Label
var character_stats_label: Label
var weapon_grid: GridContainer
var medkit_button: Button
var health_label: Label
var support_button: Button
var samurai_button: Button
var cannoneer_button: Button
var singer_button: Button
var support_count_label: Label
var status_label: Label
var close_button: Button
var _refresh_pending := false
var _weapon_buttons: Dictionary = {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	challenge = get_parent() as ChallengeMatch
	game_settings = get_node("/root/GameSettings")
	player_profile = get_node("/root/PlayerProfile")
	_build_ui()
	overlay.visible = false
	game_settings.language_changed.connect(_apply_language)
	player_profile.profile_changed.connect(_on_profile_changed)
	_apply_language()

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("challenge_shop") and not event.is_echo():
		if is_open:
			close_shop()
		else:
			open_shop()
		get_viewport().set_input_as_handled()
	elif is_open and event.is_action_pressed("pause_game") and not event.is_echo():
		close_shop()
		get_viewport().set_input_as_handled()

func open_shop() -> bool:
	if is_open:
		return true
	if get_tree().paused or challenge == null or not challenge.can_open_field_shop():
		if status_label != null:
			status_label.text = game_settings.text("field_shop_unavailable")
		return false
	is_open = true
	overlay.visible = true
	get_tree().paused = true
	GameCursor.clear_cursor()
	_refresh()
	_refresh_pending = false
	var first_button := weapon_grid.get_child(0) as Button if weapon_grid.get_child_count() > 0 else close_button
	first_button.grab_focus()
	return true

func close_shop() -> void:
	if not is_open:
		return
	is_open = false
	overlay.visible = false
	get_tree().paused = false
	GameCursor.set_aim_cursor()

func _build_ui() -> void:
	overlay = Control.new()
	overlay.name = "Overlay"
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(overlay)

	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.008, 0.015, 0.035, 0.9)
	overlay.add_child(dim)

	var panel := PanelContainer.new()
	panel.name = "Card"
	panel.position = Vector2(112, 52)
	panel.size = Vector2(1056, 616)
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color("101a31")
	panel_style.border_color = Color("4adce8")
	panel_style.set_border_width_all(2)
	panel_style.corner_radius_top_left = 8
	panel_style.corner_radius_top_right = 8
	panel_style.corner_radius_bottom_left = 8
	panel_style.corner_radius_bottom_right = 8
	panel_style.content_margin_left = 26.0
	panel_style.content_margin_right = 26.0
	panel_style.content_margin_top = 22.0
	panel_style.content_margin_bottom = 22.0
	panel.add_theme_stylebox_override("panel", panel_style)
	overlay.add_child(panel)

	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 10)
	panel.add_child(content)

	var header := HBoxContainer.new()
	content.add_child(header)
	title_label = Label.new()
	title_label.add_theme_font_size_override("font_size", 28)
	title_label.add_theme_color_override("font_color", Color("7debf2"))
	header.add_child(title_label)
	var header_spacer := Control.new()
	header_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(header_spacer)
	balance_label = Label.new()
	balance_label.add_theme_font_size_override("font_size", 21)
	balance_label.add_theme_color_override("font_color", Color("ffd166"))
	header.add_child(balance_label)

	hint_label = Label.new()
	hint_label.add_theme_font_size_override("font_size", 14)
	hint_label.add_theme_color_override("font_color", Color("aabbd4"))
	content.add_child(hint_label)

	equipped_label = Label.new()
	equipped_label.add_theme_font_size_override("font_size", 17)
	equipped_label.add_theme_color_override("font_color", Color("65edbd"))
	content.add_child(equipped_label)
	character_stats_label = Label.new()
	character_stats_label.custom_minimum_size.y = 72.0
	character_stats_label.add_theme_font_size_override("font_size", 14)
	character_stats_label.add_theme_color_override("font_color", Color("d7e6ff"))
	character_stats_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(character_stats_label)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 202)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(scroll)
	weapon_grid = GridContainer.new()
	weapon_grid.columns = 4
	weapon_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	weapon_grid.add_theme_constant_override("h_separation", 8)
	weapon_grid.add_theme_constant_override("v_separation", 8)
	scroll.add_child(weapon_grid)

	var medical_row := HBoxContainer.new()
	medical_row.add_theme_constant_override("separation", 14)
	content.add_child(medical_row)
	medkit_button = Button.new()
	medkit_button.custom_minimum_size = Vector2(408, 48)
	medkit_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	medkit_button.add_theme_font_size_override("font_size", 17)
	_configure_button_icon(medkit_button, MEDKIT_TEXTURE, 32)
	medkit_button.pressed.connect(_on_medkit_pressed)
	medical_row.add_child(medkit_button)
	health_label = Label.new()
	health_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	health_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	health_label.add_theme_font_size_override("font_size", 16)
	health_label.add_theme_color_override("font_color", Color("8ef0c5"))
	medical_row.add_child(health_label)

	var support_row := HBoxContainer.new()
	support_row.add_theme_constant_override("separation", 14)
	content.add_child(support_row)
	support_button = Button.new()
	support_button.custom_minimum_size = Vector2(142, 48)
	support_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	support_button.add_theme_font_size_override("font_size", 13)
	_configure_button_icon(support_button, _first_frame_icon(RIFLE_SUPPORT_TEXTURE), 38)
	support_button.pressed.connect(_on_support_pressed.bind("rifle"))
	support_row.add_child(support_button)
	samurai_button = Button.new()
	samurai_button.custom_minimum_size = Vector2(142, 48)
	samurai_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	samurai_button.add_theme_font_size_override("font_size", 13)
	_configure_button_icon(samurai_button, _first_frame_icon(SAMURAI_SUPPORT_TEXTURE), 38)
	samurai_button.pressed.connect(_on_support_pressed.bind("samurai"))
	support_row.add_child(samurai_button)
	cannoneer_button = Button.new()
	cannoneer_button.custom_minimum_size = Vector2(150, 48)
	cannoneer_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	cannoneer_button.add_theme_font_size_override("font_size", 13)
	_configure_button_icon(cannoneer_button, _first_frame_icon(CANNONEER_SUPPORT_TEXTURE, 72), 38)
	cannoneer_button.pressed.connect(_on_support_pressed.bind("cannoneer"))
	support_row.add_child(cannoneer_button)
	singer_button = Button.new()
	singer_button.custom_minimum_size = Vector2(142, 48)
	singer_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	singer_button.add_theme_font_size_override("font_size", 13)
	_configure_button_icon(singer_button, _first_frame_icon(SINGER_SUPPORT_TEXTURE, 72), 38)
	singer_button.pressed.connect(_on_support_pressed.bind("singer"))
	support_row.add_child(singer_button)
	support_count_label = Label.new()
	support_count_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	support_count_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	support_count_label.add_theme_font_size_override("font_size", 16)
	support_row.add_child(support_count_label)
	close_button = Button.new()
	close_button.custom_minimum_size = Vector2(145, 48)
	close_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	close_button.add_theme_font_size_override("font_size", 17)
	close_button.pressed.connect(close_shop)
	support_row.add_child(close_button)

	status_label = Label.new()
	status_label.custom_minimum_size.y = 28.0
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.add_theme_font_size_override("font_size", 16)
	status_label.add_theme_color_override("font_color", Color("ffcf68"))
	content.add_child(status_label)

func _configure_button_icon(button: Button, icon_texture: Texture2D, max_width: int) -> void:
	button.icon = icon_texture
	button.expand_icon = true
	button.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.add_theme_constant_override("icon_max_width", max_width)

func _first_frame_icon(source_texture: Texture2D, frame_size := 48) -> AtlasTexture:
	var icon := AtlasTexture.new()
	icon.atlas = source_texture
	icon.region = Rect2(0, 0, frame_size, frame_size)
	return icon

func _apply_language(_language_code := "") -> void:
	if title_label == null:
		return
	title_label.text = game_settings.text("field_shop_title")
	hint_label.text = game_settings.text("field_shop_hint")
	close_button.text = game_settings.text("field_shop_close")
	_refresh()

func _refresh() -> void:
	if weapon_grid == null or challenge == null or challenge.player == null or player_profile == null:
		return
	balance_label.text = game_settings.text("field_shop_balance") % player_profile.credits
	equipped_label.text = game_settings.text("field_shop_equipped") % challenge.get_equipped_shop_weapon_name()
	character_stats_label.text = _get_character_stats_text()
	for weapon_variant in player_profile.get_catalog():
		var weapon: Dictionary = weapon_variant
		var weapon_id := str(weapon.id)
		var weapon_name: String = player_profile.get_weapon_name(weapon, game_settings.language)
		var button := _weapon_buttons.get(weapon_id) as Button
		if button == null:
			button = Button.new()
			button.custom_minimum_size = Vector2(238, 74)
			button.expand_icon = true
			button.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
			button.add_theme_constant_override("icon_max_width", 42)
			button.add_theme_font_size_override("font_size", 13)
			button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			button.icon = load(str(weapon.icon_path)) as Texture2D
			button.pressed.connect(_on_weapon_pressed.bind(weapon_id))
			_weapon_buttons[weapon_id] = button
			weapon_grid.add_child(button)
		var power: int = player_profile.get_weapon_power(weapon_id)
		if challenge.is_shop_weapon_equipped(weapon_id):
			button.text = game_settings.text("field_shop_active") % [weapon_name, power]
			button.disabled = true
		elif player_profile.is_owned(weapon_id):
			button.text = game_settings.text("field_shop_equip") % [weapon_name, power]
		else:
			button.text = game_settings.text("field_shop_buy") % [weapon_name, int(weapon.price)]
		button.tooltip_text = player_profile.get_weapon_tooltip(weapon, game_settings.language)
	var ally_count: int = challenge.get_active_support_count()
	var current_health := int(round(challenge.player.health.current_health))
	var maximum_health := int(round(challenge.player.health.max_health))
	medkit_button.text = game_settings.text("field_shop_medkit") % challenge.MEDKIT_COST
	medkit_button.tooltip_text = game_settings.text("field_shop_medkit_tip") % int(challenge.MEDKIT_HEAL_AMOUNT)
	medkit_button.disabled = current_health >= maximum_health
	health_label.text = game_settings.text("field_shop_health") % [
		current_health,
		maximum_health,
		int(challenge.MEDKIT_HEAL_AMOUNT),
	]
	var support_full := ally_count >= challenge.MAX_SUPPORT_ALLIES
	support_button.text = game_settings.text("field_shop_support_rifle") % challenge.SUPPORT_RIFLE_COST
	samurai_button.text = game_settings.text("field_shop_support_samurai") % challenge.SUPPORT_SAMURAI_COST
	cannoneer_button.text = game_settings.text("field_shop_support_cannoneer") % challenge.SUPPORT_CANNONEER_COST
	singer_button.text = game_settings.text("field_shop_support_singer") % challenge.SUPPORT_SINGER_COST
	support_button.tooltip_text = game_settings.text("field_shop_support_rifle_tip")
	samurai_button.tooltip_text = game_settings.text("field_shop_support_samurai_tip")
	cannoneer_button.tooltip_text = game_settings.text("field_shop_support_cannoneer_tip")
	singer_button.tooltip_text = game_settings.text("field_shop_support_singer_tip")
	support_button.disabled = support_full
	samurai_button.disabled = support_full
	cannoneer_button.disabled = support_full
	singer_button.disabled = support_full
	support_count_label.text = game_settings.text("field_shop_support_count") % [ally_count, challenge.MAX_SUPPORT_ALLIES]
	_refresh_pending = false

func _on_profile_changed() -> void:
	# Bounty changes happen during combat. Rebuilding every weapon button while
	# this hidden overlay is closed caused the visible hitch on each enemy death.
	if is_open:
		_refresh()
	else:
		_refresh_pending = true

func _get_character_stats_text() -> String:
	var player := challenge.player
	var primary := player.primary_gun.gun_data
	var secondary := player.gun_weapon.gun_data
	var melee := player.melee_weapon.data
	var marker_primary := "▶ " if player.current_weapon_index == 0 else ""
	var marker_secondary := "▶ " if player.current_weapon_index == 1 else ""
	var marker_melee := "▶ " if player.current_weapon_index == 2 else ""
	return game_settings.text("field_shop_character_stats") % [
		int(round(player.health.current_health)), int(round(player.health.max_health)),
		marker_primary, primary.display_name, primary.base_damage, primary.magazine_size,
		marker_secondary, secondary.display_name, secondary.base_damage, secondary.magazine_size,
		marker_melee, melee.display_name, melee.base_damage,
		int(round((1.0 - melee.block_damage_multiplier) * 100.0)),
	]

func _on_weapon_pressed(weapon_id: String) -> void:
	var weapon: Dictionary = player_profile.get_weapon(weapon_id)
	var weapon_name: String = player_profile.get_weapon_name(weapon, game_settings.language)
	var result: StringName = challenge.purchase_or_equip_weapon(weapon_id)
	match result:
		&"purchased_equipped":
			status_label.text = game_settings.text("field_shop_purchased") % weapon_name
		&"equipped":
			status_label.text = game_settings.text("field_shop_equipped_status") % weapon_name
		&"insufficient":
			status_label.text = game_settings.text("field_shop_insufficient")
	_refresh()

func _on_support_pressed(support_type := "rifle") -> void:
	var result: StringName = challenge.purchase_support(support_type)
	match result:
		&"hired":
			status_label.text = game_settings.text("field_shop_support_hired") % challenge.get_support_name(support_type)
		&"full":
			status_label.text = game_settings.text("field_shop_support_full")
		&"insufficient":
			status_label.text = game_settings.text("field_shop_insufficient")
	_refresh()

func _on_medkit_pressed() -> void:
	var health_before := challenge.player.health.current_health
	var result: StringName = challenge.purchase_medkit()
	match result:
		&"healed":
			var healed_amount := int(round(challenge.player.health.current_health - health_before))
			status_label.text = game_settings.text("field_shop_healed") % healed_amount
		&"full":
			status_label.text = game_settings.text("field_shop_health_full")
		&"insufficient":
			status_label.text = game_settings.text("field_shop_insufficient")
		_:
			status_label.text = game_settings.text("field_shop_unavailable")
	_refresh()

func _exit_tree() -> void:
	if get_tree() != null and is_open:
		get_tree().paused = false
