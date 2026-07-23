class_name Bullet
extends Node2D

static var _active_projectiles: Array[Bullet] = []
const MAX_RAY_HITS_PER_TICK := 12

var source_actor: Combatant
var direction := Vector2.RIGHT
var speed := 900.0
var damage := 16.0
var damage_type: StringName = &"ballistic"
var lifetime := 2.0
var knockback := 150.0
var stagger := 0.08
var pierces_enemies := false
var reflectable := true
var instant_travel_distance := 0.0
var pool_key := ""
var _hit_targets: Dictionary = {}
var _team_exclusions: Array[RID] = []
var _frame_exclusions: Array[RID] = []
var _ray_query := PhysicsRayQueryParameters2D.new()
var _trail_sprites: Array[Sprite2D] = []
var _visual_animation_elapsed := 0.0
var _visual_hframes := 1
var _visual_animation_fps := 0.0

@onready var visual: Sprite2D = $Visual

func _ready() -> void:
	add_to_group("projectiles")
	_register_active()
	_ray_query.collision_mask = 1 | 4 | ChallengeMap.ENCOUNTER_GATE_LAYER
	_ray_query.collide_with_areas = true
	_ray_query.collide_with_bodies = true
	# Close-range shots can spawn inside an overlapping enemy hurtbox. Treat that
	# as an immediate hit instead of letting the ray silently start beyond it.
	_ray_query.hit_from_inside = true
	_setup_authored_trail()

func activate_from_pool(key: String) -> void:
	pool_key = key
	if not is_in_group("projectiles"):
		add_to_group("projectiles")
	_register_active()
	visible = true
	set_physics_process(true)

func deactivate_for_pool() -> void:
	if is_in_group("projectiles"):
		remove_from_group("projectiles")
	_active_projectiles.erase(self)
	visible = false
	set_physics_process(false)
	source_actor = null
	lifetime = 0.0
	instant_travel_distance = 0.0
	pierces_enemies = false
	reflectable = true
	damage_type = &"ballistic"
	_hit_targets.clear()
	_team_exclusions.clear()
	_frame_exclusions.clear()
	global_position = Vector2.ZERO

func _exit_tree() -> void:
	_active_projectiles.erase(self)

static func get_active_projectiles() -> Array[Bullet]:
	return _active_projectiles

func _register_active() -> void:
	if self not in _active_projectiles:
		_active_projectiles.append(self)

func _finish() -> void:
	var projectile_pool := get_parent()
	if projectile_pool != null and projectile_pool.has_method("recycle_projectile"):
		projectile_pool.call("recycle_projectile", self)
	else:
		queue_free()

func set_visual(
		projectile_texture: Texture2D,
		visual_scale: float,
		horizontal_frames := 1,
		animation_fps := 0.0
	) -> void:
	if visual == null:
		visual = get_node_or_null("Visual") as Sprite2D
	if visual == null:
		return
	if projectile_texture != null:
		visual.texture = projectile_texture
	_visual_hframes = maxi(1, horizontal_frames)
	_visual_animation_fps = maxf(0.0, animation_fps)
	_visual_animation_elapsed = 0.0
	visual.hframes = _visual_hframes
	visual.vframes = 1
	visual.frame = 0
	visual.scale = Vector2.ONE * visual_scale
	visual.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for trail_index in _trail_sprites.size():
		var trail := _trail_sprites[trail_index]
		trail.texture = visual.texture
		trail.hframes = _visual_hframes
		trail.vframes = 1
		trail.frame = 0
		trail.scale = visual.scale * (0.88 - trail_index * 0.14)

func configure(
		owner_actor: Combatant,
		travel_direction: Vector2,
		projectile_speed: float,
		damage_amount: float,
		max_lifetime: float
	) -> void:
	source_actor = owner_actor
	direction = travel_direction.normalized()
	speed = projectile_speed
	damage = damage_amount
	lifetime = max_lifetime
	rotation = direction.angle()
	_rebuild_team_exclusions()

func _physics_process(delta: float) -> void:
	lifetime -= delta
	if lifetime <= 0.0:
		_finish()
		return
	_update_visual_animation(delta)
	var start := global_position
	var instant := instant_travel_distance > 0.0
	var destination := start + direction * (
		instant_travel_distance if instant else speed * delta
	)
	_frame_exclusions.clear()
	_frame_exclusions.append_array(_team_exclusions)
	for _pass in MAX_RAY_HITS_PER_TICK:
		var hit := _find_first_hit(start, destination, _frame_exclusions)
		if hit.is_empty():
			if instant:
				_finish()
			else:
				global_position = destination
			return
		var collider: Object = hit.get("collider")
		if collider is Hurtbox:
			var target := (collider as Hurtbox).get_combatant()
			if target != null and _is_friendly_target(target):
				_frame_exclusions.append((collider as Hurtbox).get_rid())
				_frame_exclusions.append(target.get_rid())
				start = hit.get("position", start) + direction * 0.5
				continue
			if target != null and target != source_actor:
				var blocked_piercing_shot := pierces_enemies \
					and target.is_blocking_ranged_attack_from(source_actor)
				if reflectable and target.try_reflect_projectile(source_actor):
					_reflect_from(target, hit.get("position", global_position))
					return
				if not _hit_targets.has(target):
					_hit_targets[target] = true
					var info := DamageInfo.create(source_actor, damage, direction * knockback, stagger)
					info.damage_type = damage_type
					target.receive_damage(info)
				if pierces_enemies and not blocked_piercing_shot:
					_frame_exclusions.append((collider as Hurtbox).get_rid())
					# The combatant body overlaps its Hurtbox. Exclude both after a
					# piercing hit or the next ray pass immediately stops on the body.
					_frame_exclusions.append(target.get_rid())
					start = hit.get("position", start) + direction * 0.5
					continue
		elif collider is Combatant:
			# A CharacterBody2D and its Hurtbox overlap. Physics ray ordering is
			# not guaranteed, so a piercing shot can encounter the body before
			# the Area2D. Treat both as the same target instead of terminating at
			# the body and leaving every enemy behind it unharmed.
			var body_target := collider as Combatant
			if _is_friendly_target(body_target):
				_frame_exclusions.append(body_target.get_rid())
				if body_target.hurtbox != null:
					_frame_exclusions.append(body_target.hurtbox.get_rid())
				start = hit.get("position", start) + direction * 0.5
				continue
			if body_target != source_actor:
				var blocked_body_shot := pierces_enemies \
					and body_target.is_blocking_ranged_attack_from(source_actor)
				if reflectable and body_target.try_reflect_projectile(source_actor):
					_reflect_from(body_target, hit.get("position", global_position))
					return
				if not _hit_targets.has(body_target):
					_hit_targets[body_target] = true
					var body_info := DamageInfo.create(
						source_actor,
						damage,
						direction * knockback,
						stagger
					)
					body_info.damage_type = damage_type
					body_target.receive_damage(body_info)
				if pierces_enemies and not blocked_body_shot:
					_frame_exclusions.append(body_target.get_rid())
					if body_target.hurtbox != null:
						_frame_exclusions.append(body_target.hurtbox.get_rid())
					start = hit.get("position", start) + direction * 0.5
					continue
		_finish()
		return
	if instant:
		_finish()
	else:
		global_position = destination

func _update_visual_animation(delta: float) -> void:
	if visual == null or _visual_hframes <= 1 or _visual_animation_fps <= 0.0:
		return
	_visual_animation_elapsed += delta
	var next_frame := posmod(
		floori(_visual_animation_elapsed * _visual_animation_fps),
		_visual_hframes
	)
	visual.frame = next_frame
	for trail in _trail_sprites:
		trail.frame = next_frame

func _setup_authored_trail() -> void:
	# Reuse the supplied projectile sprite itself for a short trail. This keeps
	# fast 6x6 projectiles visible between physics positions without drawing a
	# procedural white beam or allocating effects while firing.
	for trail_index in 2:
		var trail := Sprite2D.new()
		trail.name = "AuthoredTrail%d" % (trail_index + 1)
		trail.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		trail.position = Vector2(-7.0 * (trail_index + 1), 0.0)
		trail.self_modulate = Color(1.0, 1.0, 1.0, 0.42 - trail_index * 0.18)
		trail.show_behind_parent = true
		add_child(trail)
		_trail_sprites.append(trail)

func _reflect_from(defender: Combatant, impact_position: Vector2) -> void:
	var previous_source := source_actor
	source_actor = defender
	var reflected_direction := -direction
	if previous_source != null and is_instance_valid(previous_source):
		var toward_attacker := previous_source.global_position - defender.global_position
		if not toward_attacker.is_zero_approx():
			# Return fire horizontally so a small difference in foot baselines does
			# not send the reflected shot into the floor or over the attacker.
			reflected_direction = Vector2(signf(toward_attacker.x), 0.0)
	direction = reflected_direction
	rotation = direction.angle()
	global_position = impact_position + direction * 8.0
	reset_physics_interpolation()
	_rebuild_team_exclusions()
	if visual != null:
		visual.self_modulate = Color("9ffcff")

func _rebuild_team_exclusions() -> void:
	_team_exclusions.clear()
	if source_actor == null or not is_instance_valid(source_actor):
		return
	_team_exclusions.assign(source_actor.get_projectile_exclusions())

func _find_first_hit(start: Vector2, destination: Vector2, exclusions: Array[RID]) -> Dictionary:
	_ray_query.from = start
	_ray_query.to = destination
	_ray_query.exclude = exclusions
	return get_world_2d().direct_space_state.intersect_ray(_ray_query)

func _is_friendly_target(target: Combatant) -> bool:
	if source_actor == null or not is_instance_valid(source_actor) or source_actor.team_id < 0:
		return false
	return target != null and target != source_actor and target.team_id == source_actor.team_id
