class_name ProjectilePool
extends Node2D

const DEFAULT_BULLET_SCENE := preload("res://game/projectiles/bullet.tscn")
const PREWARM_COUNT := 28
const MAX_IDLE_PER_SCENE := 48

var _idle_by_scene: Dictionary = {}

func _ready() -> void:
	_prewarm(DEFAULT_BULLET_SCENE, PREWARM_COUNT)

func acquire_projectile(projectile_scene: PackedScene) -> Bullet:
	var scene := projectile_scene if projectile_scene != null else DEFAULT_BULLET_SCENE
	var key := _scene_key(scene)
	var idle: Array = _idle_by_scene.get(key, [])
	var bullet: Bullet
	if not idle.is_empty():
		bullet = idle.pop_back() as Bullet
		_idle_by_scene[key] = idle
	else:
		bullet = scene.instantiate() as Bullet
		add_child(bullet)
	bullet.activate_from_pool(key)
	return bullet

func recycle_projectile(bullet: Bullet) -> void:
	if bullet == null or not is_instance_valid(bullet):
		return
	var key := bullet.pool_key
	var idle: Array = _idle_by_scene.get(key, [])
	if idle.size() >= MAX_IDLE_PER_SCENE:
		bullet.queue_free()
		return
	bullet.deactivate_for_pool()
	idle.append(bullet)
	_idle_by_scene[key] = idle

func get_idle_count() -> int:
	var count := 0
	for idle in _idle_by_scene.values():
		count += (idle as Array).size()
	return count

func _prewarm(scene: PackedScene, count: int) -> void:
	var key := _scene_key(scene)
	var idle: Array = _idle_by_scene.get(key, [])
	for _index in count:
		var bullet := scene.instantiate() as Bullet
		add_child(bullet)
		bullet.pool_key = key
		bullet.deactivate_for_pool()
		idle.append(bullet)
	_idle_by_scene[key] = idle

func _scene_key(scene: PackedScene) -> String:
	return scene.resource_path if not scene.resource_path.is_empty() else str(scene.get_instance_id())
