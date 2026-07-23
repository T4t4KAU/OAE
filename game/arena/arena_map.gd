class_name ArenaMap
extends Node2D

const ARENA_SIZE := Vector2(1280, 720)
const INDUSTRIAL_BACKGROUND := preload("res://assets/craftpix/industrial_zone/background/industrial_background.png")
const PLATFORM_FACE := preload("res://assets/craftpix/industrial_zone/tiles/IndustrialTile_07.png")
const PLATFORM_TOP := preload("res://assets/craftpix/industrial_zone/tiles/IndustrialTile_18.png")
const PLATFORM_PANEL := preload("res://assets/craftpix/industrial_zone/tiles/IndustrialTile_04.png")
const DANGER_STRIPE := preload("res://assets/craftpix/industrial_zone/tiles/IndustrialTile_09.png")

var platform_rects: Array[Rect2] = [
	Rect2(175, 590, 930, 42),
	Rect2(70, 470, 255, 28),
	Rect2(955, 470, 255, 28),
	Rect2(380, 385, 210, 24),
	Rect2(690, 385, 210, 24),
	Rect2(520, 275, 240, 22),
]

func _ready() -> void:
	for index in platform_rects.size():
		_create_platform(platform_rects[index], index >= 3)
	queue_redraw()

func _create_platform(rect: Rect2, one_way: bool) -> void:
	var body := StaticBody2D.new()
	body.position = rect.get_center()
	body.collision_layer = 1
	body.collision_mask = 2
	body.set_meta("one_way", one_way)
	var collision := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	collision.shape = shape
	collision.one_way_collision = one_way
	collision.one_way_collision_margin = 10.0
	body.add_child(collision)
	add_child(body)

func _draw() -> void:
	draw_texture_rect(
		INDUSTRIAL_BACKGROUND,
		Rect2(Vector2.ZERO, ARENA_SIZE),
		false,
		Color(0.66, 0.72, 0.85, 1.0)
	)
	draw_rect(Rect2(Vector2.ZERO, ARENA_SIZE), Color(0.025, 0.045, 0.09, 0.34), true)
	for index in platform_rects.size():
		var rect := platform_rects[index]
		draw_rect(rect.grow(5.0), Color(0.01, 0.015, 0.035, 0.62), true)
		var face_texture := PLATFORM_FACE if index < 3 else PLATFORM_PANEL
		draw_texture_rect(face_texture, rect, true, Color(0.82, 0.88, 1.0, 1.0))
		var top_rect := Rect2(rect.position, Vector2(rect.size.x, minf(12.0, rect.size.y)))
		draw_texture_rect(PLATFORM_TOP, top_rect, true, Color(0.78, 0.94, 1.0, 1.0))
		draw_line(rect.position, rect.position + Vector2(rect.size.x, 0), Color("7ee8ff"), 2.0)
	var danger_rect := Rect2(0, 675, 1280, 45)
	draw_rect(danger_rect, Color(0.16, 0.025, 0.06, 0.94), true)
	draw_texture_rect(DANGER_STRIPE, Rect2(0, 675, 1280, 32), true, Color(1.0, 0.52, 0.58, 0.92))
	draw_string(ThemeDB.fallback_font, Vector2(18, 714), "坠落区域 / FALL ZONE", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("ff9aaa"))
