class_name GunAppearance
extends Node2D

const CHARACTER_FOLDERS: Array[String] = ["biker", "punk", "cyborg"]
const BODY_FRAME_SIZE := Vector2(48, 48)
const HAND_FRAME_SIZE := Vector2(32, 32)
const HAND_CANVAS_TOP_LEFT := Vector2(4, 13)
# CraftPix supplies the body, hand and gun as separate PNG layers, but their
# placement is already authored. These are top-left coordinates on the same
# 48x48 character canvas, ordered down, down-right, right, up-right, up.
const PRIMARY_GUN_CANVAS_TOP_LEFT: Array[Vector2] = [
	Vector2(8, 27),
	Vector2(10, 22),
	Vector2(11, 20),
	Vector2(7, 5),
	Vector2(5, 2),
]
const SECONDARY_GUN_CANVAS_TOP_LEFT: Array[Vector2] = [
	Vector2(11, 32),
	Vector2(20, 29),
	Vector2(24, 19),
	Vector2(20, 7),
	Vector2(11, 2),
]
const PRIMARY_MUZZLE_CANVAS_POINTS: Array[Vector2] = [
	Vector2(15, 52),
	Vector2(34, 45),
	Vector2(36, 27),
	Vector2(31, 5),
	Vector2(12, 2),
]
const SECONDARY_MUZZLE_CANVAS_POINTS: Array[Vector2] = [
	Vector2(16, 46),
	Vector2(34, 41),
	Vector2(38, 24),
	Vector2(34, 7),
	Vector2(16, 2),
]
# The arm-free gun bodies are not registered at the same pixel origin in every
# animation. These offsets were measured from the pack's matching Run1/Run2 and
# Jump1/Jump2 sheets, using the upper-body centroid rather than guessing from a
# scaled screenshot. Moving the whole authored hand+gun rig keeps the shoulder,
# grip and muzzle together.
const RUN_BODY_OFFSETS: Array[Vector2] = [
	Vector2(6, 1),
	Vector2(3, 1),
	Vector2(5, 2),
]
const JUMP_BODY_OFFSETS := [
	[Vector2(6, 0), Vector2(5, -2), Vector2(3, 0), Vector2(3, 1)],
	[Vector2(3, -1), Vector2(3, -2), Vector2(3, -3), Vector2(3, -1)],
	[Vector2(5, -1), Vector2(5, -2), Vector2(5, -1), Vector2(5, 1)],
]

@export_enum("primary", "secondary") var profile := "secondary"
@export var pixel_scale := 1.25

@onready var hand_sprite: Sprite2D = $Hand
@onready var gun_sprite: Sprite2D = $Gun

var gun_weapon: GunWeapon
var combatant: Combatant
var combatant_visual: CombatantVisual
var current_pose := 3
var _variant := 0
var _straight_texture: Texture2D
var _diagonal_texture: Texture2D
var _projectile_texture: Texture2D
var _hand_textures: Array[Texture2D] = []
var _last_pose := -1
var _last_facing_sign := 0.0
var _base_position := Vector2.ZERO
var _last_body_animation := &""
var _last_body_frame := -1
var _last_body_facing_sign := 0.0

func setup(owner_weapon: GunWeapon, owner_combatant: Combatant) -> void:
	gun_weapon = owner_weapon
	combatant = owner_combatant
	combatant_visual = combatant.get_node_or_null("Visual") as CombatantVisual
	_base_position = position
	_variant = posmod(combatant.visual_variant, CHARACTER_FOLDERS.size())
	# Enemy sprite sheets already contain the complete arm and weapon. They only
	# need this node as a muzzle transform; skip thirteen hidden texture loads
	# for every enemy gun instance.
	if not combatant.enemy_visual_profile.is_empty():
		visible = false
		set_process(false)
		current_pose = 3
		_last_pose = 3
		_last_facing_sign = combatant.facing
		return
	_straight_texture = load(_get_profile_asset_path("gun_straight.png")) as Texture2D
	_diagonal_texture = load(_get_profile_asset_path("gun_diagonal.png")) as Texture2D
	_projectile_texture = load(_get_profile_asset_path("bullet.png")) as Texture2D
	var folder := CHARACTER_FOLDERS[_variant]
	for pose in range(1, 6):
		var source_hand_index := pose + 5 if profile == "primary" else pose
		_hand_textures.append(load(
			"res://assets/craftpix/cyberpunk_guns/%s/hands/%s_%d.png" % [
				profile, folder, source_hand_index,
			]
		) as Texture2D)
	for sprite in [hand_sprite, gun_sprite]:
		(sprite as Sprite2D).texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# The weapon sits between the body and the authored hand layer. Rendering the
	# gun over the hands hides the grip pixels and makes the pose look detached.
	gun_sprite.z_index = 0
	hand_sprite.z_index = 1
	# Both packs use the same 32x32 hand-layer origin on the 48x48 body canvas.
	# Keep the authored pixels intact instead of rotating or offsetting the arm.
	hand_sprite.position = _get_hand_canvas_offset()
	hand_sprite.rotation = 0.0
	update_aim_pose(true)
func apply_scale_multiplier(multiplier: float) -> void:
	if multiplier <= 0.0:
		return
	var foot_adjustment := BODY_FRAME_SIZE.y * 0.5 * pixel_scale * (multiplier - 1.0)
	pixel_scale *= multiplier
	_base_position.y -= foot_adjustment
	position.y -= foot_adjustment
	update_aim_pose(true)

func _process(_delta: float) -> void:
	if gun_weapon == null or combatant == null:
		return
	var should_be_visible := gun_weapon.equipped and combatant.is_alive \
		and combatant_visual != null and combatant_visual.current_animation.begins_with("gun_")
	if visible != should_be_visible:
		visible = should_be_visible
	if should_be_visible:
		update_body_anchor(combatant_visual.current_animation, combatant_visual.frame)
		update_aim_pose()

func update_body_anchor(animation_name: StringName, body_frame: int) -> void:
	var facing_sign := -1.0 if gun_weapon.aim_direction.x < 0.0 else 1.0
	if animation_name == _last_body_animation and body_frame == _last_body_frame \
			and facing_sign == _last_body_facing_sign:
		return
	_last_body_animation = animation_name
	_last_body_frame = body_frame
	_last_body_facing_sign = facing_sign
	var motion_offset := Vector2.ZERO
	if animation_name == &"gun_run":
		motion_offset = RUN_BODY_OFFSETS[_variant]
	elif animation_name == &"gun_jump":
		var jump_offsets: Array = JUMP_BODY_OFFSETS[_variant]
		motion_offset = jump_offsets[clampi(body_frame, 0, jump_offsets.size() - 1)]
	motion_offset.x *= facing_sign
	position = _base_position + motion_offset

func update_aim_pose(force := false) -> void:
	if gun_weapon == null:
		return
	var canonical_direction := Vector2(absf(gun_weapon.aim_direction.x), gun_weapon.aim_direction.y)
	if canonical_direction.is_zero_approx():
		canonical_direction = Vector2.RIGHT
	canonical_direction = canonical_direction.normalized()
	var next_pose := _select_pose(canonical_direction)
	var facing_sign := -1.0 if gun_weapon.aim_direction.x < 0.0 else 1.0
	if combatant != null and not combatant.enemy_visual_profile.is_empty():
		current_pose = next_pose
		_last_pose = next_pose
		_last_facing_sign = facing_sign
		scale = Vector2(facing_sign * pixel_scale, pixel_scale)
		return
	if not force and next_pose == _last_pose and facing_sign == _last_facing_sign:
		return
	current_pose = next_pose
	_last_pose = next_pose
	_last_facing_sign = facing_sign
	var pose_index := current_pose - 1
	hand_sprite.texture = _hand_textures[pose_index]
	gun_sprite.flip_h = false
	gun_sprite.flip_v = false
	match current_pose:
		1:
			gun_sprite.texture = _straight_texture
			gun_sprite.rotation = PI / 2.0
		2:
			gun_sprite.texture = _diagonal_texture
			gun_sprite.rotation = 0.0
		3:
			gun_sprite.texture = _straight_texture
			gun_sprite.rotation = 0.0
		4:
			gun_sprite.texture = _diagonal_texture
			gun_sprite.rotation = 0.0
			gun_sprite.flip_v = true
		5:
			gun_sprite.texture = _straight_texture
			gun_sprite.rotation = -PI / 2.0
	_place_gun_on_authored_canvas(pose_index)
	scale = Vector2(facing_sign * pixel_scale, pixel_scale)

func get_muzzle_global_position() -> Vector2:
	if combatant_visual != null:
		update_body_anchor(combatant_visual.current_animation, combatant_visual.frame)
	var muzzle_points := PRIMARY_MUZZLE_CANVAS_POINTS \
		if profile == "primary" else SECONDARY_MUZZLE_CANVAS_POINTS
	return to_global(muzzle_points[current_pose - 1] - BODY_FRAME_SIZE * 0.5)

func get_projectile_texture() -> Texture2D:
	return _projectile_texture

func _get_hand_canvas_offset() -> Vector2:
	return HAND_CANVAS_TOP_LEFT + HAND_FRAME_SIZE * 0.5 - BODY_FRAME_SIZE * 0.5

func _place_gun_on_authored_canvas(pose_index: int) -> void:
	if gun_sprite.texture == null:
		return
	var top_left_offsets := PRIMARY_GUN_CANVAS_TOP_LEFT \
		if profile == "primary" else SECONDARY_GUN_CANVAS_TOP_LEFT
	var oriented_size := Vector2(gun_sprite.texture.get_size())
	if current_pose == 1 or current_pose == 5:
		oriented_size = Vector2(oriented_size.y, oriented_size.x)
	gun_sprite.position = top_left_offsets[pose_index] + oriented_size * 0.5 \
		- BODY_FRAME_SIZE * 0.5

func _get_profile_asset_path(file_name: String) -> String:
	if profile == "primary":
		return "res://assets/craftpix/cyberpunk_guns/primary/%s/%s" % [
			CHARACTER_FOLDERS[_variant],
			file_name,
		]
	return "res://assets/craftpix/cyberpunk_guns/secondary/%s" % file_name

func _select_pose(direction: Vector2) -> int:
	var angle := rad_to_deg(atan2(direction.y, maxf(direction.x, 0.0001)))
	if angle >= 67.5:
		return 1
	if angle >= 22.5:
		return 2
	if angle > -22.5:
		return 3
	if angle > -67.5:
		return 4
	return 5
