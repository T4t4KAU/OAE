class_name DashAfterimage
extends Sprite2D

var _remaining := 0.0
var _lifetime := 0.0
var _start_color := Color.WHITE
var _start_scale := Vector2.ONE
var _end_scale := Vector2.ONE

func _ready() -> void:
	visible = false
	set_process(false)

func activate(
		source: Sprite2D,
		world_position: Vector2,
		start_scale: Vector2,
		end_scale: Vector2,
		color: Color,
		lifetime: float
	) -> void:
	texture = source.texture
	hframes = source.hframes
	vframes = source.vframes
	frame = source.frame
	flip_h = source.flip_h
	global_position = world_position
	reset_physics_interpolation()
	global_rotation = source.global_rotation
	scale = start_scale
	_start_scale = start_scale
	_end_scale = end_scale
	_start_color = color
	modulate = color
	_lifetime = lifetime
	_remaining = lifetime
	visible = true
	set_process(true)

func _process(delta: float) -> void:
	_remaining = maxf(0.0, _remaining - delta)
	var progress := 1.0 - _remaining / maxf(_lifetime, 0.001)
	scale = _start_scale.lerp(_end_scale, progress)
	modulate = Color(_start_color, _start_color.a * (1.0 - progress))
	if _remaining <= 0.0:
		visible = false
		set_process(false)
