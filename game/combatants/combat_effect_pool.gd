class_name CombatEffectPool
extends Node2D

const PREWARM_COUNT := 14

var _effects: Array[AnimatedSprite2D] = []
var _cursor := 0
var enabled := true

func _ready() -> void:
	for index in PREWARM_COUNT:
		var effect := AnimatedSprite2D.new()
		effect.name = "PooledCombatEffect%02d" % index
		effect.visible = false
		effect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		effect.animation_finished.connect(_on_effect_finished.bind(effect))
		add_child(effect)
		_effects.append(effect)

func play_effect(
		kind: StringName,
		frames: SpriteFrames,
		world_position: Vector2,
		effect_scale: float,
		flip_h: bool,
		tint: Color
	) -> void:
	if not enabled:
		return
	var effect := _acquire_effect()
	effect.stop()
	effect.name = "CombatEffect_%s" % kind
	effect.sprite_frames = frames
	effect.animation = &"play"
	effect.centered = true
	effect.flip_h = flip_h
	effect.scale = Vector2.ONE * effect_scale
	effect.self_modulate = tint
	effect.z_index = 8
	effect.global_position = world_position
	effect.reset_physics_interpolation()
	effect.visible = true
	effect.play(&"play")

func get_visible_effect_count() -> int:
	var count := 0
	for effect in _effects:
		if effect.visible:
			count += 1
	return count

func _acquire_effect() -> AnimatedSprite2D:
	for effect in _effects:
		if not effect.visible:
			return effect
	var effect := _effects[_cursor]
	_cursor = (_cursor + 1) % _effects.size()
	return effect

func _on_effect_finished(effect: AnimatedSprite2D) -> void:
	if is_instance_valid(effect):
		effect.visible = false
		effect.stop()
