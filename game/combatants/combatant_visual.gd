class_name CombatantVisual
extends Sprite2D

const FRAME_SIZE := 48
const DASH_AFTERIMAGE := preload("res://game/combatants/dash_afterimage.gd")
const GOLDEN_AFTERIMAGE_SHADER := preload("res://game/combatants/golden_afterimage.gdshader")
const CRIMSON_LASER_SHOT_TEXTURE := preload(
	"res://assets/user_provided/vfx/laser_shot_assets/LaserShot.png"
)
const SINGER_BEAM_EXTENSION_TEXTURE := preload(
	"res://assets/user_provided/vfx/singer_hover_beam_extension.png"
)
const CHARACTER_FOLDERS: Array[String] = ["biker", "punk", "cyborg"]
const CHARACTER_PREFIXES: Array[String] = ["Biker", "Punk", "Cyborg"]
const VARIANT_TINTS: Array[Color] = [
	Color.WHITE,
	Color.WHITE,
	Color.WHITE,
	Color("c7b8ff"),
]
const SINGER_VERTICAL_TRANSITION_DURATION := 0.48
const SINGER_VERTICAL_SETTLE_DURATION := 0.12
const SINGER_VERTICAL_FRAME_TIMELINE := [
	0, 0, 1, 1, 2, 2, 3, 3, 4, 4, 5, 5,
]
# Sneer frames move the entire character up inside their 72 px cells. Without
# compensation, switching from Idle to frame 0 (rise) or frame 0 back to Idle
# (descent) visibly teleports the sprite by 16 px even though its body moves
# smoothly. These offsets align every frame's hover-board bottom to y=55, the
# same authored anchor used by Idle.
const SINGER_VERTICAL_FRAME_Y_OFFSETS := [-16.0, -12.0, -4.0, 2.0, 1.0, 0.0]
const SINGER_FLAME_FRAME_COUNT := 4
const SINGER_FLAME_PLAYBACK_FPS := 24.0
# LaserShot.gif contains 0→1→2 once as its thin/medium/thick ignition, followed
# by 3→4→5→6 where cells 5/6 intentionally repeat 3/4. Keep ignition brief and
# then loop only the stable authored section; the GIF never runs backward.
const CRIMSON_LASER_STARTUP_SEQUENCE := [0, 1, 2]
const CRIMSON_LASER_ACTIVE_SEQUENCE := [3, 4, 5, 6]
const CRIMSON_LASER_STARTUP_FRAME_DURATION := 0.035
const CRIMSON_LASER_ACTIVE_FRAME_DURATION := 0.10
const CRIMSON_LASER_EFFECT_START_TIME := 0.24
const CRIMSON_LASER_CONTINUATION_WIDTHS := [4.0, 7.0, 11.0, 22.0, 22.0, 22.0, 22.0]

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
var crimson_laser_effect: Sprite2D
var crimson_laser_tail: Sprite2D
var crimson_laser_tail_texture: GradientTexture2D
var singer_beam_extension: Sprite2D
var _laser_extension_key := ""
var _singer_vertical_transition_active := false
var _singer_vertical_transition_direction := 0
var _singer_vertical_transition_elapsed := 0.0
var _singer_vertical_settle_remaining := 0.0
static var _golden_afterimage_material: ShaderMaterial

func _ready() -> void:
	combatant = get_parent() as Combatant
	_variant = posmod(combatant.visual_variant, CHARACTER_FOLDERS.size())
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	weapon_overlay.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_setup_cannoneer_laser_extension()
	_setup_singer_beam_extension()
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
	_update_singer_vertical_transition(delta)
	var next_animation := _choose_animation()
	var next_gun_profile := _get_current_gun_profile() if next_animation.begins_with("gun_") else ""
	if next_animation != current_animation or next_gun_profile != _active_gun_profile:
		_set_animation(next_animation)
	else:
		_animation_elapsed += delta
		_update_frame()
	_update_singer_frame_alignment()
	var dragon_dashing: bool = combatant.enemy_visual_profile == "chinese_2" \
		and combatant.controller != null \
		and combatant.controller.has_method("is_dragon_dashing") \
		and bool(combatant.controller.call("is_dragon_dashing"))
	if (combatant.movement.is_dashing() or dragon_dashing) and _afterimage_remaining <= 0.0:
		_spawn_dash_afterimage(dragon_dashing)
		_afterimage_remaining = 0.075 if dragon_dashing else 0.055
	_update_cannoneer_laser_extension()
	_update_singer_beam_extension()

	var tint := VARIANT_TINTS[mini(combatant.visual_variant, VARIANT_TINTS.size() - 1)]
	if combatant._damage_flash_remaining > 0.0:
		self_modulate = Color(1.5, 1.5, 1.5, 1.0)
	elif combatant.has_meta("super_armor_active") \
			and combatant.enemy_visual_profile == "robot_boss_1":
		self_modulate = Color(1.32, 0.82, 0.42, 1.0)
	else:
		self_modulate = tint

func _setup_singer_beam_extension() -> void:
	if combatant.enemy_visual_profile != "chinese_boss_3":
		return
	singer_beam_extension = Sprite2D.new()
	singer_beam_extension.name = "SingerBeamExtension"
	singer_beam_extension.texture = SINGER_BEAM_EXTENSION_TEXTURE
	singer_beam_extension.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	singer_beam_extension.centered = true
	singer_beam_extension.hframes = SINGER_FLAME_FRAME_COUNT
	# A 30 px flame starts at the exact same y=36 attachment as the authored
	# Attack3 jet, then tapers below the 72 px character cell.
	singer_beam_extension.position = Vector2(-16.5, 51.0)
	singer_beam_extension.visible = false
	add_child(singer_beam_extension)

func _update_singer_vertical_transition(delta: float) -> void:
	if combatant.enemy_visual_profile != "chinese_boss_3" or not combatant.flight_enabled:
		return
	var moving_direction := 0
	if combatant.velocity.y < -12.0:
		moving_direction = -1
	elif combatant.velocity.y > 12.0:
		moving_direction = 1
	if moving_direction != 0:
		if not _singer_vertical_transition_active:
			_singer_vertical_transition_active = true
			_singer_vertical_transition_elapsed = 0.0
		elif moving_direction != _singer_vertical_transition_direction:
			# Preserve the current visual phase when changing from rise to fall.
			_singer_vertical_transition_elapsed = maxf(
				0.0,
				SINGER_VERTICAL_TRANSITION_DURATION - _singer_vertical_transition_elapsed
			)
		_singer_vertical_transition_direction = moving_direction
		_singer_vertical_settle_remaining = SINGER_VERTICAL_SETTLE_DURATION
		_singer_vertical_transition_elapsed = minf(
			SINGER_VERTICAL_TRANSITION_DURATION,
			_singer_vertical_transition_elapsed + delta
		)
		return
	if not _singer_vertical_transition_active:
		return
	if _singer_vertical_transition_elapsed < SINGER_VERTICAL_TRANSITION_DURATION:
		# Finish the authored transition even after vertical velocity reaches 0;
		# this prevents rapid Special/Idle switching around the hover threshold.
		_singer_vertical_transition_elapsed = minf(
			SINGER_VERTICAL_TRANSITION_DURATION,
			_singer_vertical_transition_elapsed + delta
		)
	else:
		_singer_vertical_settle_remaining = maxf(
			0.0,
			_singer_vertical_settle_remaining - delta
		)
		if _singer_vertical_settle_remaining <= 0.0:
			_singer_vertical_transition_active = false

func _get_singer_vertical_transition_frame() -> int:
	var progress := clampf(
		_singer_vertical_transition_elapsed / SINGER_VERTICAL_TRANSITION_DURATION,
		0.0,
		1.0
	)
	var timeline_index := clampi(
		floori(progress * float(SINGER_VERTICAL_FRAME_TIMELINE.size())),
		0,
		SINGER_VERTICAL_FRAME_TIMELINE.size() - 1
	)
	var source_frame: int = int(SINGER_VERTICAL_FRAME_TIMELINE[timeline_index])
	return 5 - source_frame if _singer_vertical_transition_direction > 0 else source_frame

func _update_singer_frame_alignment() -> void:
	if combatant.enemy_visual_profile != "chinese_boss_3":
		return
	if current_animation == &"enemy_special":
		offset.y = SINGER_VERTICAL_FRAME_Y_OFFSETS[
			clampi(frame, 0, SINGER_VERTICAL_FRAME_Y_OFFSETS.size() - 1)
		]
	else:
		# Idle, horizontal movement and the downward pulse all use their own
		# authored y=55 anchor and must not inherit a transition correction.
		offset.y = 0.0

func _update_singer_beam_extension() -> void:
	if singer_beam_extension == null:
		return
	# Attack3 frames 2 and 3 contain the source sheet's solid jet. Continue it
	# with a quickly changing, source-coloured flame only while that jet exists.
	singer_beam_extension.visible = current_animation == &"enemy_attack_3" \
		and frame in [2, 3] and combatant.is_alive
	singer_beam_extension.position.x = 16.5 if flip_h else -16.5
	if singer_beam_extension.visible:
		singer_beam_extension.frame = posmod(
			floori(_animation_elapsed * SINGER_FLAME_PLAYBACK_FPS),
			SINGER_FLAME_FRAME_COUNT
		)
	else:
		singer_beam_extension.frame = 0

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
	var current_gun := combatant.get_current_gun()
	# Recoil changes velocity, but it is not a run. Preserve the held gun pose
	# during the firing window so the character visibly slides straight back.
	if current_gun != null and current_gun.shot_animation_remaining > 0.0:
		return &"gun_idle"
	if absf(combatant.velocity.x) > 20.0:
		if combatant.get_current_weapon_category() == &"melee":
			return &"melee_run"
		return &"gun_run" if combatant.get_current_weapon_category() == &"gun" else &"run"
	if combatant.get_current_weapon_category() == &"melee":
		return &"melee_idle"
	return &"gun_idle" if combatant.get_current_weapon_category() == &"gun" else &"idle"

func _set_animation(animation_name: StringName) -> void:
	# Never allow a stale/manual animation request to put a living enemy on its
	# Death sheet. Several robot Hurt sheets share Death's red silhouette, so
	# keeping this invariant here also protects future controller additions.
	if not combatant.enemy_visual_profile.is_empty() \
			and animation_name == &"enemy_death" and combatant.is_alive:
		animation_name = &"enemy_hurt" if combatant.is_in_hitstun() else &"enemy_idle"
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
			and combatant.controller.has_method("is_samurai_attack_staggered") \
			and bool(combatant.controller.call("is_samurai_attack_staggered")):
		# Attack.png frame 4 is still the cyan falling slash. A stagger/recovery
		# must hold frame 5, the clean sword-down pose from the source sheet.
		frame = mini(5, hframes - 1)
		return
	if combatant.enemy_visual_profile == "chinese_2" \
			and combatant.controller != null \
			and combatant.controller.has_method("is_dragon_slashing") \
			and bool(combatant.controller.call("is_dragon_slashing")) \
			and combatant.controller.has_method("get_dragon_animation_frame"):
		frame = clampi(int(combatant.controller.call("get_dragon_animation_frame")), 0, hframes - 1)
		return
	if combatant.enemy_visual_profile == "chinese_2" and combatant.melee_weapon.is_attacking():
		# The six-frame authored attack begins at frame 0 with the sword held low.
		# Frame 1 is the cyan upward arc and frame 4 is the cyan downward arc;
		# frame 5 is only the closing pose and must not replace the falling light.
		match combatant.melee_weapon.attack_state:
			MeleeWeapon.AttackState.WINDUP:
				frame = 0
			MeleeWeapon.AttackState.ACTIVE:
				frame = mini(1, hframes - 1)
			_:
				frame = mini(4, hframes - 1)
		return
	if current_animation == &"enemy_block":
		# Chinese-street samurai Attack frame 3 is the authored raised-sword pose.
		frame = mini(2, hframes - 1)
		return
	if combatant.enemy_visual_profile == "chinese_boss_3" \
			and current_animation == &"enemy_special":
		# Twelve precomputed timing steps play the six authored source frames
		# forward while rising and in reverse while descending.
		frame = clampi(_get_singer_vertical_transition_frame(), 0, hframes - 1)
		return
	if combatant.enemy_visual_profile == "chinese_boss_3" \
			and current_animation == &"enemy_attack_3" \
			and not combatant.has_meta("boss_attack_animation"):
		# Synchronize the six source frames with the controller's one-second
		# pulse. The heal/damage event follows the visible double-column jet.
		if combatant.controller != null \
				and combatant.controller.has_method("get_energy_animation_frame"):
			frame = clampi(
				int(combatant.controller.call("get_energy_animation_frame")),
				0,
				hframes - 1
			)
		else:
			frame = 0
		return
	if current_animation == &"enemy_hurt":
		# Robot Hurt.png commonly contains the same red silhouette as Death frame
		# 1. Show it only as a very brief impact flash, then return to the intact
		# pose instead of holding a death-looking frame for the full hitstun.
		frame = 1 if hframes > 1 \
			and _animation_elapsed >= 0.035 and _animation_elapsed < 0.10 else 0
		return
	var is_attack := current_animation.begins_with("attack") \
		or current_animation.begins_with("melee_attack") \
		or current_animation == &"melee_counter" \
		or current_animation.begins_with("enemy_attack") \
		or current_animation == &"enemy_walk_attack" \
		or current_animation == &"enemy_special"
	# The authored dash has six frames designed to fit the 0.24 s movement.
	# Playing it at the normal 8 fps only ever exposes its first two frames.
	var fps := 25.0 if current_animation == &"dash" else (12.0 if is_attack else 8.0)
	var next_frame := int(_animation_elapsed * fps)
	if combatant.enemy_visual_profile.begins_with("battle_mecha_") \
			and current_animation in [&"enemy_attack", &"enemy_walk_attack"]:
		# Automatic fire keeps shot_animation_remaining alive. Loop the complete
		# authored six-frame muzzle sequence instead of freezing on its last
		# flash while the Marauder continues emitting bullets.
		frame = posmod(next_frame, hframes)
	elif is_attack or current_animation == &"hurt" or current_animation == &"death" \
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
	if combatant.enemy_visual_profile == "robot_boss_1":
		crimson_laser_effect = Sprite2D.new()
		crimson_laser_effect.name = "CrimsonUltimateLaserEffect"
		crimson_laser_effect.texture = CRIMSON_LASER_SHOT_TEXTURE
		crimson_laser_effect.hframes = 7
		crimson_laser_effect.vframes = 1
		crimson_laser_effect.frame = 0
		crimson_laser_effect.centered = true
		crimson_laser_effect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		crimson_laser_effect.z_index = 4
		crimson_laser_effect.visible = false
		add_child(crimson_laser_effect)
		# One continuous cross-section replaces the enlarged final GIF column.
		# Its symmetric source-palette gradient has no detached top/bottom rows,
		# so scaling it across the room cannot create the two blue rail artefacts.
		var continuation_gradient := Gradient.new()
		continuation_gradient.offsets = PackedFloat32Array([
			0.0, 0.10, 0.24, 0.39, 0.47, 0.53, 0.61, 0.76, 0.90, 1.0,
		])
		continuation_gradient.colors = PackedColorArray([
			Color(0.0, 0.16, 0.34, 0.0),
			Color(0.0, 0.23, 0.50, 0.22),
			Color(0.01, 0.43, 0.76, 0.72),
			Color(0.20, 0.76, 0.98, 0.96),
			Color(0.82, 0.96, 1.0, 1.0),
			Color(0.82, 0.96, 1.0, 1.0),
			Color(0.20, 0.76, 0.98, 0.96),
			Color(0.01, 0.43, 0.76, 0.72),
			Color(0.0, 0.23, 0.50, 0.22),
			Color(0.0, 0.16, 0.34, 0.0),
		])
		crimson_laser_tail_texture = GradientTexture2D.new()
		crimson_laser_tail_texture.gradient = continuation_gradient
		crimson_laser_tail_texture.width = 4
		crimson_laser_tail_texture.height = 64
		crimson_laser_tail_texture.fill_from = Vector2(0.5, 0.0)
		crimson_laser_tail_texture.fill_to = Vector2(0.5, 1.0)
		crimson_laser_tail = Sprite2D.new()
		crimson_laser_tail.name = "CrimsonUltimateLaserTail"
		crimson_laser_tail.texture = crimson_laser_tail_texture
		crimson_laser_tail.centered = true
		crimson_laser_tail.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		crimson_laser_tail.z_index = 4
		crimson_laser_tail.visible = false
		add_child(crimson_laser_tail)

func _update_cannoneer_laser_extension() -> void:
	if laser_extension == null:
		return
	if crimson_laser_effect != null:
		crimson_laser_effect.visible = false
	if crimson_laser_tail != null:
		crimson_laser_tail.visible = false
	var shows_cannoneer_beam := combatant.enemy_visual_profile == "chinese_boss_2" \
		and current_animation == &"enemy_attack" and frame in [3, 4]
	var shows_warrior_beam := combatant.enemy_visual_profile == "robot_boss_1" \
		and current_animation == &"enemy_attack_4" and frame >= 3
	var shows_walker_beam := combatant.enemy_visual_profile == "robot_boss_3" \
		and current_animation == &"enemy_attack_7" and frame in [3, 4]
	var shows_beam := shows_cannoneer_beam or shows_warrior_beam or shows_walker_beam
	# The crimson beam owns a source-derived texture continuation; the procedural
	# Line2D remains exclusive to the gunner and walker.
	laser_extension.visible = shows_beam and not shows_warrior_beam
	if not shows_beam:
		_laser_extension_key = ""
		return
	var direction := -1.0 if flip_h else 1.0
	var beam_y := 11.0 if shows_warrior_beam else (24.5 if shows_walker_beam else 5.0)
	var beam_endpoint := _get_laser_endpoint(direction, beam_y)
	var empowered_laser := bool(combatant.get_meta("empowered_laser_active", false))
	if shows_warrior_beam:
		_update_crimson_laser_effect(direction, beam_endpoint, beam_y, empowered_laser)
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

func _update_crimson_laser_effect(
		direction: float,
		beam_endpoint: float,
		beam_y: float,
		empowered: bool
	) -> void:
	if crimson_laser_effect == null:
		return
	# The GIF uses hard pixel-frame changes, not two translucent cells overlaid.
	# Play its first three buildup cells for only 35 ms each, then retain the
	# original 100 ms timing for the 3/4/5/6 energized alternation.
	var effect_elapsed := maxf(
		0.0,
		_animation_elapsed - CRIMSON_LASER_EFFECT_START_TIME
	)
	var startup_duration := CRIMSON_LASER_STARTUP_FRAME_DURATION \
		* float(CRIMSON_LASER_STARTUP_SEQUENCE.size())
	var effect_frame: int
	if effect_elapsed < startup_duration:
		var startup_index := clampi(
			floori(effect_elapsed / CRIMSON_LASER_STARTUP_FRAME_DURATION),
			0,
			CRIMSON_LASER_STARTUP_SEQUENCE.size() - 1
		)
		effect_frame = CRIMSON_LASER_STARTUP_SEQUENCE[startup_index]
	else:
		var active_index := posmod(
			floori(
				(effect_elapsed - startup_duration)
				/ CRIMSON_LASER_ACTIVE_FRAME_DURATION
			),
			CRIMSON_LASER_ACTIVE_SEQUENCE.size()
		)
		effect_frame = CRIMSON_LASER_ACTIVE_SEQUENCE[active_index]
	var muzzle_x := direction * 8.0
	crimson_laser_effect.frame = effect_frame
	crimson_laser_effect.flip_h = direction < 0.0
	var beam_color := Color("d9f7ff") if empowered else Color.WHITE
	crimson_laser_effect.self_modulate = beam_color
	crimson_laser_effect.visible = true
	# Keep the GIF cell at native horizontal scale so its pixel pattern is never
	# enlarged into alternating opaque and transparent screen-wide rectangles.
	crimson_laser_effect.position = Vector2(muzzle_x + direction * 32.0, beam_y)
	crimson_laser_effect.scale = Vector2(
		1.0,
		1.35 if empowered else 1.0
	)
	# The continuous gradient begins under the native GIF cell rather than after
	# it. Sixteen pixels of overlap hide the transition beneath the authored
	# head while the uninterrupted body supplies a stronger blue→cyan→white
	# cross-section without detached edge lines.
	if crimson_laser_tail != null and crimson_laser_tail_texture != null:
		var tail_start := muzzle_x + direction * 48.0
		var tail_length := absf(beam_endpoint - tail_start)
		crimson_laser_tail.position = Vector2(
			(tail_start + beam_endpoint) * 0.5,
			beam_y
		)
		crimson_laser_tail.scale = Vector2(
			maxf(1.0, tail_length / float(crimson_laser_tail_texture.width)),
			CRIMSON_LASER_CONTINUATION_WIDTHS[effect_frame]
				* (1.35 if empowered else 1.0)
				/ float(crimson_laser_tail_texture.height)
		)
		crimson_laser_tail.self_modulate = Color("e8fbff") if empowered else Color.WHITE
		crimson_laser_tail.visible = true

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
				or not defender.is_blocking_ranged_attack_from(combatant):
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
	if combatant.enemy_visual_profile == "chinese_boss_3" and combatant.flight_enabled:
		# Preserve the source sheet's roles: Idle for stable hovering, Walk for
		# horizontal travel, Special for lift/descent, Attack3 for the actual
		# once-per-second downward energy pulse, and Attack1_1 for the supplied
		# small horizontal hand shot.
		if combatant.controller != null \
				and combatant.controller.has_method("is_energy_pulsing") \
				and bool(combatant.controller.call("is_energy_pulsing")):
			return &"enemy_attack_3"
		var singer_gun := combatant.get_current_gun()
		if singer_gun != null and singer_gun.shot_animation_remaining > 0.0:
			return &"enemy_attack_1_1"
		if _singer_vertical_transition_active:
			return &"enemy_special"
		if absf(combatant.velocity.x) > 20.0:
			return &"enemy_walk"
		return &"enemy_idle"
	if combatant.enemy_visual_profile.begins_with("battle_mecha_"):
		var battle_mecha_gun := combatant.get_current_gun()
		if battle_mecha_gun != null and battle_mecha_gun.shot_animation_remaining > 0.0:
			return &"enemy_walk_attack" \
				if combatant.is_on_floor() and absf(combatant.velocity.x) > 20.0 \
				else &"enemy_attack"
		if combatant.flight_enabled and not combatant.is_on_floor():
			# Fly_up's four authored frames all contain active foot thrusters and
			# therefore double as the stable/horizontal hover cycle. Fly_down is
			# reserved for real descent and its supplied landing transition.
			return &"enemy_fly_down" \
				if combatant.velocity.y > 10.0 else &"enemy_fly_up"
		if absf(combatant.velocity.x) > 20.0:
			return &"enemy_walk"
		return &"enemy_idle"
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
		&"enemy_walk_attack":
			file_name = "Walk_attack.png"
		&"enemy_fly_up":
			file_name = "Fly_up.png"
		&"enemy_fly_down":
			file_name = "Fly_down.png"
		&"enemy_attack":
			if combatant.enemy_visual_profile == "chinese_boss_2":
				file_name = "Attack2.png"
			else:
				file_name = "Attack1.png" if _uses_numbered_enemy_attacks() else "Attack.png"
		&"enemy_attack_1", &"enemy_attack_2", &"enemy_attack_3", &"enemy_attack_4", \
		&"enemy_attack_5", &"enemy_attack_6", &"enemy_attack_7", &"enemy_attack_8":
			file_name = "Attack%d.png" % int(String(animation_name).get_slice("_", 2))
		&"enemy_attack_1_1", &"enemy_attack_1_2", &"enemy_attack_1_3", \
		&"enemy_attack_2_1", &"enemy_attack_2_2", &"enemy_attack_2_3":
			var attack_parts := String(animation_name).split("_")
			file_name = "Attack%s_%s.png" % [attack_parts[2], attack_parts[3]]
		&"enemy_special":
			# Chinese-street boss 3 exports its special/taunt strip as Sneer.
			file_name = "Sneer.png" \
				if combatant.enemy_visual_profile == "chinese_boss_3" else "Special.png"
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
	elif combatant.enemy_visual_profile.begins_with("battle_mecha_"):
		resource_path = "res://assets/library/robots_mechs/battle_mecha/%d/%s" % [
			int(profile_parts[2]),
			file_name,
		]
	elif combatant.enemy_visual_profile.begins_with("seaport_"):
		if file_name == "Walk.png":
			file_name = "Run.png"
		resource_path = "res://assets/library/robots_mechs/seaport_enemies/%d/%s" % [
			int(profile_parts[1]),
			file_name,
		]
	elif combatant.enemy_visual_profile.begins_with("police_patrol_"):
		resource_path = "res://assets/library/robots_mechs/cyberpunk_police/%d Patrol/%s" % [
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
		"battle_mecha_1":
			animations.append_array([
				&"enemy_walk_attack", &"enemy_attack",
				&"enemy_fly_up", &"enemy_fly_down",
			])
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
		"chinese_boss_3":
			# This 72×72 sheet uses suffixed attack filenames. Preload every
			# authored strip for later skills. The support runtime currently uses
			# only Attack3; Attack4's board laser is intentionally disabled.
			animations.append_array([
				&"enemy_attack_1_1", &"enemy_attack_1_2", &"enemy_attack_1_3",
				&"enemy_attack_2_1", &"enemy_attack_2_2", &"enemy_attack_2_3",
				&"enemy_attack_3", &"enemy_attack_4", &"enemy_special",
			])
		_:
			animations.append(&"enemy_attack")
	for animation_name in animations:
		_get_enemy_texture(animation_name)

func _uses_large_enemy_frames() -> bool:
	return combatant.enemy_visual_profile.begins_with("antagonist_") \
		or combatant.enemy_visual_profile.begins_with("robot_boss_") \
		or combatant.enemy_visual_profile.begins_with("battle_mecha_")

func _get_enemy_frame_size() -> int:
	if combatant.enemy_visual_profile.begins_with("chinese_boss_"):
		return 72
	return 96 if _uses_large_enemy_frames() else 48

func _uses_numbered_enemy_attacks() -> bool:
	return combatant.enemy_visual_profile.begins_with("antagonist_") \
		or combatant.enemy_visual_profile.begins_with("robot_boss_")
