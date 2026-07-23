class_name CombatantVisual
extends Sprite2D

const FRAME_SIZE := 48
const DASH_AFTERIMAGE := preload("res://game/combatants/dash_afterimage.gd")
const GOLDEN_AFTERIMAGE_SHADER := preload("res://game/combatants/golden_afterimage.gdshader")
const CHARACTER_FOLDERS: Array[String] = ["biker", "punk", "cyborg"]
const CHARACTER_PREFIXES: Array[String] = ["Biker", "Punk", "Cyborg"]
const VARIANT_TINTS: Array[Color] = [
	Color.WHITE,
	Color.WHITE,
	Color.WHITE,
	Color("c7b8ff"),
]

var combatant: Combatant
var current_animation := &""

@onready var weapon_overlay: Sprite2D = $WeaponOverlay

var _variant := 0
var _animation_elapsed := 0.0
var _texture_cache: Dictionary = {}
var _active_gun_profile := ""
var _afterimage_remaining := 0.0
var _dash_afterimage_pool: Array[Sprite2D] = []
var _dragon_afterimage_pool: Array[Sprite2D] = []
var _dash_pool_cursor := 0
var _dragon_pool_cursor := 0
var laser_extension: Line2D
var _laser_extension_key := ""
static var _golden_afterimage_material: ShaderMaterial

func _ready() -> void:
	combatant = get_parent() as Combatant
	_variant = posmod(combatant.visual_variant, CHARACTER_FOLDERS.size())
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	weapon_overlay.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_setup_cannoneer_laser_extension()
	_prewarm_profile_animations()
	if combatant.enemy_visual_profile == "chinese_2":
		_prewarm_afterimage_pool(true, 6)
	_set_animation(&"idle")
	if combatant.enemy_visual_profile == "chinese_boss_2":
		# Avoid first-shot texture I/O when the authored cannon attack starts.
		_get_enemy_texture(&"enemy_attack")

func _exit_tree() -> void:
	for afterimage in _dash_afterimage_pool:
		if is_instance_valid(afterimage):
			afterimage.queue_free()
	for afterimage in _dragon_afterimage_pool:
		if is_instance_valid(afterimage):
			afterimage.queue_free()
	_dash_afterimage_pool.clear()
	_dragon_afterimage_pool.clear()

func _physics_process(delta: float) -> void:
	if combatant == null:
		return
	visible = true
	_afterimage_remaining = maxf(0.0, _afterimage_remaining - delta)

	flip_h = combatant.facing < 0.0
	var next_animation := _choose_animation()
	var next_gun_profile := _get_current_gun_profile() if next_animation.begins_with("gun_") else ""
	if next_animation != current_animation or next_gun_profile != _active_gun_profile:
		_set_animation(next_animation)
	else:
		_animation_elapsed += delta
		_update_frame()
	var dragon_dashing: bool = combatant.enemy_visual_profile == "chinese_2" \
		and combatant.controller != null \
		and combatant.controller.has_method("is_dragon_dashing") \
		and bool(combatant.controller.call("is_dragon_dashing"))
	if (combatant.movement.is_dashing() or dragon_dashing) and _afterimage_remaining <= 0.0:
		_spawn_dash_afterimage(dragon_dashing)
		_afterimage_remaining = 0.075 if dragon_dashing else 0.055
	_update_cannoneer_laser_extension()

	var tint := VARIANT_TINTS[mini(combatant.visual_variant, VARIANT_TINTS.size() - 1)]
	if combatant._damage_flash_remaining > 0.0:
		self_modulate = Color(1.5, 1.5, 1.5, 1.0)
	elif combatant.has_meta("super_armor_active"):
		self_modulate = Color(1.32, 0.82, 0.42, 1.0)
	else:
		self_modulate = tint

func _choose_animation() -> StringName:
	if not combatant.enemy_visual_profile.is_empty():
		return _choose_enemy_animation()
	if not combatant.is_alive:
		return &"death"
	if combatant.is_in_hitstun():
		return &"hurt"
	if combatant.movement.is_dashing():
		return &"dash"
	if combatant.get_current_weapon_category() == &"melee" and combatant.melee_weapon.is_attacking():
		if combatant.melee_weapon.is_counter_attack():
			return &"melee_counter"
		return StringName("melee_attack_%d" % combatant.melee_weapon.get_combo_display_step())
	if not combatant.is_on_floor():
		if combatant.get_current_weapon_category() == &"gun":
			return &"gun_jump"
		# Falling is still part of the normal jump. The double-jump sheet is
		# reserved for an actual second jump, not used as a generic fall pose.
		return &"jump"
	if absf(combatant.velocity.x) > 20.0:
		if combatant.get_current_weapon_category() == &"melee":
			return &"melee_run"
		return &"gun_run" if combatant.get_current_weapon_category() == &"gun" else &"run"
	if combatant.get_current_weapon_category() == &"melee":
		return &"melee_idle"
	return &"gun_idle" if combatant.get_current_weapon_category() == &"gun" else &"idle"

func _set_animation(animation_name: StringName) -> void:
	current_animation = animation_name
	_animation_elapsed = 0.0
	if not combatant.enemy_visual_profile.is_empty():
		texture = _get_enemy_texture(animation_name)
		if texture == null:
			push_error("Missing enemy texture for %s/%s" % [combatant.enemy_visual_profile, animation_name])
			visible = false
			return
		var enemy_frame_size := _get_enemy_frame_size()
		hframes = maxi(1, texture.get_width() / enemy_frame_size)
		vframes = 1
		frame = 0
		weapon_overlay.visible = false
		_active_gun_profile = ""
		return
	var melee_state := _get_melee_state(animation_name)
	var uses_melee_layers := not melee_state.is_empty()
	var gun_state := _get_gun_state(animation_name)
	var uses_gun_body := not gun_state.is_empty()
	_active_gun_profile = _get_current_gun_profile() if uses_gun_body else ""
	if uses_melee_layers:
		texture = _get_melee_texture(melee_state)
	elif uses_gun_body:
		texture = _get_gun_texture(gun_state)
	else:
		texture = _get_texture(animation_name)
	if texture == null:
		current_animation = &"idle"
		texture = _get_texture(&"idle")
		uses_melee_layers = false
		uses_gun_body = false
	if texture == null:
		push_error("Missing CraftPix character texture for variant %d" % combatant.visual_variant)
		visible = false
		set_physics_process(false)
		return
	hframes = maxi(1, texture.get_width() / FRAME_SIZE)
	vframes = 1
	frame = 0
	weapon_overlay.visible = uses_melee_layers
	if uses_melee_layers:
		weapon_overlay.texture = _get_melee_weapon_texture(melee_state)
		weapon_overlay.hframes = maxi(1, weapon_overlay.texture.get_width() / FRAME_SIZE)
		weapon_overlay.vframes = 1
		weapon_overlay.frame = 0

func _update_frame() -> void:
	if combatant.enemy_visual_profile == "chinese_2" \
			and combatant.controller != null \
			and combatant.controller.has_method("is_dragon_slashing") \
			and bool(combatant.controller.call("is_dragon_slashing")) \
			and combatant.controller.has_method("get_dragon_animation_frame"):
		frame = clampi(int(combatant.controller.call("get_dragon_animation_frame")), 0, hframes - 1)
		return
	if current_animation == &"enemy_block":
		# Chinese-street samurai Attack frame 3 is the authored raised-sword pose.
		frame = mini(2, hframes - 1)
		return
	var is_attack := current_animation.begins_with("attack") \
		or current_animation.begins_with("melee_attack") \
		or current_animation == &"melee_counter" \
		or current_animation.begins_with("enemy_attack") \
		or current_animation == &"enemy_special"
	# The authored dash has six frames designed to fit the 0.24 s movement.
	# Playing it at the normal 8 fps only ever exposes its first two frames.
	var fps := 25.0 if current_animation == &"dash" else (12.0 if is_attack else 8.0)
	var next_frame := int(_animation_elapsed * fps)
	if is_attack or current_animation == &"hurt" or current_animation == &"death" \
			or current_animation == &"enemy_hurt" or current_animation == &"enemy_death":
		frame = mini(next_frame, hframes - 1)
	else:
		frame = posmod(next_frame, hframes)
	if weapon_overlay.visible:
		weapon_overlay.frame = mini(frame, weapon_overlay.hframes - 1)

func _get_melee_state(animation_name: StringName) -> String:
	if animation_name == &"melee_idle":
		return "idle"
	if animation_name == &"melee_run":
		return "run"
	if animation_name.begins_with("melee_attack") or animation_name == &"melee_counter":
		return "attack"
	return ""

func _get_melee_texture(state: String) -> Texture2D:
	var cache_key := "melee_body_%d_%s" % [_variant, state]
	if _texture_cache.has(cache_key):
		return _texture_cache[cache_key] as Texture2D
	var resource_path := "res://assets/craftpix/cyberpunk_melee/characters/%s/%s.png" % [
		CHARACTER_FOLDERS[_variant],
		state,
	]
	var loaded_texture := load(resource_path) as Texture2D
	_texture_cache[cache_key] = loaded_texture
	return loaded_texture

func _get_gun_state(animation_name: StringName) -> String:
	if animation_name == &"gun_idle":
		return "idle"
	if animation_name == &"gun_run":
		return "run"
	if animation_name == &"gun_jump":
		return "jump"
	return ""

func _get_gun_texture(state: String) -> Texture2D:
	var profile := _get_current_gun_profile()
	var cache_key := "gun_body_%s_%d_%s" % [profile, _variant, state]
	if _texture_cache.has(cache_key):
		return _texture_cache[cache_key] as Texture2D
	var resource_path := "res://assets/craftpix/cyberpunk_guns/%s/characters/%s/%s.png" % [
		profile,
		CHARACTER_FOLDERS[_variant],
		state,
	]
	var loaded_texture := load(resource_path) as Texture2D
	_texture_cache[cache_key] = loaded_texture
	return loaded_texture

func _get_current_gun_profile() -> String:
	var current_gun := combatant.get_current_gun()
	return current_gun.appearance.profile if current_gun != null else "secondary"

func _get_melee_weapon_texture(state: String) -> Texture2D:
	var cache_key := "melee_weapon_%s" % state
	if _texture_cache.has(cache_key):
		return _texture_cache[cache_key] as Texture2D
	var resource_path := "res://assets/craftpix/cyberpunk_melee/weapons/green_bayonet/%s.png" % state
	var loaded_texture := load(resource_path) as Texture2D
	_texture_cache[cache_key] = loaded_texture
	return loaded_texture

func _get_texture(animation_name: StringName) -> Texture2D:
	if _texture_cache.has(animation_name):
		return _texture_cache[animation_name] as Texture2D
	if animation_name == &"dash":
		var dash_texture := load(
			"res://assets/library/humans/main_character_extra_animations/%d/Dash.png" % (_variant + 1)
		) as Texture2D
		_texture_cache[animation_name] = dash_texture
		return dash_texture
	var folder := CHARACTER_FOLDERS[_variant]
	var prefix := CHARACTER_PREFIXES[_variant]
	var resource_path := "res://assets/craftpix/cyberpunk_characters/%s/%s_%s.png" % [
		folder,
		prefix,
		animation_name,
	]
	var loaded_texture := load(resource_path) as Texture2D
	_texture_cache[animation_name] = loaded_texture
	return loaded_texture

func _spawn_dash_afterimage(golden := false) -> void:
	if texture == null or not is_inside_tree():
		return
	var group_name := "dragon_slash_afterimages" if golden else "dash_afterimages"
	var pool := _dragon_afterimage_pool if golden else _dash_afterimage_pool
	var pool_limit := 6 if golden else 5
	var cursor := _dragon_pool_cursor if golden else _dash_pool_cursor
	var afterimage: Sprite2D
	if pool.size() < pool_limit:
		afterimage = _create_afterimage(golden, group_name)
		pool.append(afterimage)
	else:
		afterimage = pool[cursor]
		cursor = (cursor + 1) % pool_limit
	if golden:
		_dragon_afterimage_pool = pool
		_dragon_pool_cursor = cursor
	else:
		_dash_afterimage_pool = pool
		_dash_pool_cursor = cursor
	afterimage.z_index = z_index - 1
	afterimage.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var lifetime := 0.46 if golden else 0.22
	var start_scale := global_scale * (Vector2(1.45, 1.0) if golden else Vector2.ONE)
	var end_scale := start_scale * (Vector2(1.32, 1.0) if golden else Vector2.ONE * 1.06)
	var spawn_position := global_position - Vector2(combatant.facing * 18.0, 0.0) \
		if golden else global_position
	var color := Color(1.65, 1.12, 0.28, 0.86) if golden \
		else Color(0.85, 0.95, 1.0, 0.58)
	afterimage.call("activate", self, spawn_position, start_scale, end_scale, color, lifetime)

func _prewarm_afterimage_pool(golden: bool, count: int) -> void:
	var group_name := "dragon_slash_afterimages" if golden else "dash_afterimages"
	var pool := _dragon_afterimage_pool if golden else _dash_afterimage_pool
	while pool.size() < count:
		pool.append(_create_afterimage(golden, group_name))
	if golden:
		_dragon_afterimage_pool = pool
	else:
		_dash_afterimage_pool = pool

func _create_afterimage(golden: bool, group_name: String) -> Sprite2D:
	var afterimage := DASH_AFTERIMAGE.new() as Sprite2D
	afterimage.name = "DragonSlashAfterimage" if golden else "DashAfterimage"
	afterimage.add_to_group(group_name)
	if golden:
		if _golden_afterimage_material == null:
			_golden_afterimage_material = ShaderMaterial.new()
			_golden_afterimage_material.shader = GOLDEN_AFTERIMAGE_SHADER
		afterimage.material = _golden_afterimage_material
	var host := get_tree().current_scene
	if host == null:
		host = get_tree().root
	host.add_child(afterimage)
	return afterimage

func _setup_cannoneer_laser_extension() -> void:
	if combatant.enemy_visual_profile not in ["chinese_boss_2", "robot_boss_1", "robot_boss_3"]:
		return
	laser_extension = Line2D.new()
	laser_extension.name = "LaserExtension"
	laser_extension.width = 3.0
	laser_extension.default_color = Color("b9fff8")
	laser_extension.z_index = 3
	laser_extension.visible = false
	add_child(laser_extension)

func _update_cannoneer_laser_extension() -> void:
	if laser_extension == null:
		return
	var shows_cannoneer_beam := combatant.enemy_visual_profile == "chinese_boss_2" \
		and current_animation == &"enemy_attack" and frame in [3, 4]
	var shows_warrior_beam := combatant.enemy_visual_profile == "robot_boss_1" \
		and current_animation == &"enemy_attack_4" and frame in [3, 4]
	var shows_walker_beam := combatant.enemy_visual_profile == "robot_boss_3" \
		and current_animation == &"enemy_attack_7" and frame in [3, 4]
	var shows_beam := shows_cannoneer_beam or shows_warrior_beam or shows_walker_beam
	laser_extension.visible = shows_beam
	if not shows_beam:
		_laser_extension_key = ""
		return
	var direction := -1.0 if flip_h else 1.0
	var beam_y := 11.0 if shows_warrior_beam else (24.5 if shows_walker_beam else 5.0)
	var beam_endpoint := _get_laser_endpoint(direction, beam_y)
	var empowered_laser := bool(combatant.get_meta("empowered_laser_active", false))
	var extension_key := "%s:%d:%d:%d" % [
		current_animation,
		int(direction),
		roundi(beam_endpoint),
		int(empowered_laser),
	]
	if extension_key == _laser_extension_key:
		return
	_laser_extension_key = extension_key
	if shows_warrior_beam:
		laser_extension.width = 9.0 if empowered_laser else 3.0
		laser_extension.default_color = Color("fff4ba") if empowered_laser else Color("f4ffff")
		laser_extension.points = PackedVector2Array([
			Vector2(direction * 8.0, 11.0),
			Vector2(beam_endpoint, 11.0),
		])
		return
	if shows_walker_beam:
		laser_extension.width = 3.0
		laser_extension.default_color = Color("b9ffff")
		laser_extension.points = PackedVector2Array([
			Vector2(direction * 8.0, 24.5),
			Vector2(beam_endpoint, 24.5),
		])
		return
	# Attack2.png places the visible beam on local y=5 in the imported 96x96
	# frame. Draw one uninterrupted continuation over the authored beam
	# so there is no colour seam that reads as a second laser segment.
	laser_extension.points = PackedVector2Array([
		Vector2(direction * 8.0, 5.0),
		Vector2(beam_endpoint, 5.0),
	])
	laser_extension.width = 3.0
	laser_extension.default_color = Color("b9fff8")

func _get_laser_endpoint(direction: float, beam_y: float) -> float:
	var full_endpoint := direction * 2400.0
	var beam_world_y := to_global(Vector2(direction * 8.0, beam_y)).y
	var nearest_distance := absf(full_endpoint)
	for candidate in Combatant.get_active_roster():
		if not candidate is Combatant:
			continue
		var defender := candidate as Combatant
		if defender == combatant or not defender.is_alive \
				or defender.team_id == combatant.team_id \
				or defender.enemy_visual_profile != "chinese_2" \
				or not defender.is_blocking_attack_from(combatant):
			continue
		var local_position := to_local(defender.global_position)
		if signf(local_position.x) != direction or absf(defender.global_position.y - beam_world_y) > 90.0:
			continue
		var distance := absf(local_position.x)
		if distance < nearest_distance:
			nearest_distance = distance
			full_endpoint = local_position.x - direction * 20.0
	return full_endpoint

func _choose_enemy_animation() -> StringName:
	if not combatant.is_alive:
		return &"enemy_death"
	if combatant.is_in_hitstun():
		return &"enemy_hurt"
	var authored_boss_attack: StringName = combatant.get_meta("boss_attack_animation", &"")
	if not authored_boss_attack.is_empty():
		return authored_boss_attack
	if combatant.melee_weapon.equipped and combatant.melee_weapon.is_blocking():
		return &"enemy_block"
	var current_gun := combatant.get_current_gun()
	if combatant.melee_weapon.equipped and combatant.melee_weapon.is_attacking():
		return &"enemy_attack"
	if current_gun != null and current_gun.shot_animation_remaining > 0.0:
		return &"enemy_attack"
	if absf(combatant.velocity.x) > 20.0:
		return &"enemy_walk"
	return &"enemy_idle"

func _get_enemy_texture(animation_name: StringName) -> Texture2D:
	var cache_key := "enemy_%s_%s" % [combatant.enemy_visual_profile, animation_name]
	if _texture_cache.has(cache_key):
		return _texture_cache[cache_key] as Texture2D
	var file_name := "Idle.png"
	match animation_name:
		&"enemy_walk":
			file_name = "Walk.png"
		&"enemy_attack":
			if combatant.enemy_visual_profile == "chinese_boss_2":
				file_name = "Attack2.png"
			else:
				file_name = "Attack1.png" if _uses_numbered_enemy_attacks() else "Attack.png"
		&"enemy_attack_1", &"enemy_attack_2", &"enemy_attack_3", &"enemy_attack_4", \
		&"enemy_attack_5", &"enemy_attack_6", &"enemy_attack_7", &"enemy_attack_8":
			file_name = "Attack%d.png" % int(String(animation_name).get_slice("_", 2))
		&"enemy_special":
			file_name = "Special.png"
		&"enemy_block":
			file_name = "Attack.png"
		&"enemy_hurt":
			file_name = "Hurt.png"
		&"enemy_death":
			file_name = "Death.png"
	var profile_parts := combatant.enemy_visual_profile.split("_")
	var resource_path := ""
	if combatant.enemy_visual_profile.begins_with("chinese_boss_"):
		resource_path = "res://assets/library/humans/chinese_street_bosses/%d/%s" % [
			int(profile_parts[2]),
			file_name,
		]
	elif combatant.enemy_visual_profile.begins_with("robot_boss_"):
		resource_path = "res://assets/library/robots_mechs/robot_sprite_pack/%d/%s" % [
			int(profile_parts[2]),
			file_name,
		]
	elif profile_parts[0] == "chinese":
		var unit_id := int(profile_parts[1])
		var category := "humans" if unit_id <= 3 else "robots_mechs"
		resource_path = "res://assets/library/%s/chinese_street/%d/%s" % [category, unit_id, file_name]
	else:
		resource_path = "res://assets/craftpix/enemies/%s/%s/%s" % [
			profile_parts[0],
			profile_parts[1],
			file_name,
		]
	var loaded_texture := load(resource_path) as Texture2D
	_texture_cache[cache_key] = loaded_texture
	return loaded_texture

func _prewarm_profile_animations() -> void:
	# Move texture loading to character/wave creation so the first hit, death or
	# special attack never performs disk/resource work in the combat frame.
	if combatant.enemy_visual_profile.is_empty():
		for animation_name in [&"idle", &"run", &"jump", &"hurt", &"death", &"dash"]:
			_get_texture(animation_name)
		for melee_state in ["idle", "run", "attack"]:
			_get_melee_texture(melee_state)
			_get_melee_weapon_texture(melee_state)
		var folder := CHARACTER_FOLDERS[_variant]
		for gun_profile in ["primary", "secondary"]:
			for gun_state in ["idle", "run", "jump"]:
				var cache_key := "gun_body_%s_%d_%s" % [gun_profile, _variant, gun_state]
				_texture_cache[cache_key] = load(
					"res://assets/craftpix/cyberpunk_guns/%s/characters/%s/%s.png" % [
						gun_profile, folder, gun_state,
					]
				) as Texture2D
		return
	var animations: Array[StringName] = [
		&"enemy_idle", &"enemy_walk", &"enemy_hurt", &"enemy_death",
	]
	match combatant.enemy_visual_profile:
		"robot_boss_3":
			animations.append_array([
				&"enemy_attack_1", &"enemy_attack_4", &"enemy_attack_7",
				&"enemy_attack_8", &"enemy_special",
			])
		"robot_boss_1":
			animations.append_array([
				&"enemy_attack_1", &"enemy_attack_2", &"enemy_attack_3",
				&"enemy_attack_4", &"enemy_special",
			])
		_:
			animations.append(&"enemy_attack")
	for animation_name in animations:
		_get_enemy_texture(animation_name)

func _uses_large_enemy_frames() -> bool:
	return combatant.enemy_visual_profile.begins_with("antagonist_") \
		or combatant.enemy_visual_profile.begins_with("robot_boss_")

func _get_enemy_frame_size() -> int:
	if combatant.enemy_visual_profile.begins_with("chinese_boss_"):
		return 72
	return 96 if _uses_large_enemy_frames() else 48

func _uses_numbered_enemy_attacks() -> bool:
	return combatant.enemy_visual_profile.begins_with("antagonist_") \
		or combatant.enemy_visual_profile.begins_with("robot_boss_")
