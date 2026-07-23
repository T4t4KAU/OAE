class_name ChallengeMap
extends Node2D

const ROOM_WIDTH := 1600.0
const ENCOUNTER_GATE_LAYER := 8
const PLAYER_GATE_BODY_LAYER := 16
const NORMAL_ROOM_COUNT := 17
const BOSS_ROOM_INDEX := NORMAL_ROOM_COUNT
const ROOM_COUNT := 18
const SECTION_WIDTH := 2400.0
const WORLD_SIZE := Vector2(ROOM_WIDTH * ROOM_COUNT, 900.0)
const INDUSTRIAL_BACKGROUND := preload("res://assets/craftpix/industrial_zone/background/industrial_background.png")
const PLATFORM_FACE := preload("res://assets/craftpix/industrial_zone/tiles/IndustrialTile_07.png")
const PLATFORM_TOP := preload("res://assets/craftpix/industrial_zone/tiles/IndustrialTile_18.png")
const PLATFORM_PANEL := preload("res://assets/craftpix/industrial_zone/tiles/IndustrialTile_04.png")
const DANGER_STRIPE := preload("res://assets/craftpix/industrial_zone/tiles/IndustrialTile_09.png")
const INDUSTRIAL_BARREL := preload("res://assets/library/environments/industrial_zone/3 Objects/Barrel1.png")
const INDUSTRIAL_BOX := preload("res://assets/library/environments/industrial_zone/3 Objects/Box3.png")
const INDUSTRIAL_FENCE := preload("res://assets/library/environments/industrial_zone/3 Objects/Fence2.png")
const INDUSTRIAL_LOCKER := preload("res://assets/library/environments/industrial_zone/3 Objects/Locker2.png")
const INDUSTRIAL_POINTER := preload("res://assets/library/environments/industrial_zone/3 Objects/Pointer1.png")
const INDUSTRIAL_BOARD := preload("res://assets/library/environments/industrial_zone/3 Objects/Board2.png")
const CHINESE_BACKGROUND := preload("res://assets/library/environments/chinese_street/2 Background/Night/Background.png")
const CHINESE_LAYER_2 := preload("res://assets/library/environments/chinese_street/2 Background/Night/2.png")
const CHINESE_LAYER_3 := preload("res://assets/library/environments/chinese_street/2 Background/Night/3.png")
const CHINESE_LAYER_5 := preload("res://assets/library/environments/chinese_street/2 Background/Night/5.png")
const CHINESE_PLATFORM_FACE := preload("res://assets/library/environments/chinese_street/1 Tiles/Tile_02.png")
const CHINESE_PLATFORM_TOP := preload("res://assets/library/environments/chinese_street/1 Tiles/Tile_08.png")
const CHINESE_PLATFORM_PANEL := preload("res://assets/library/environments/chinese_street/1 Tiles/Tile_33.png")
const CHINESE_DANGER := preload("res://assets/library/environments/chinese_street/1 Tiles/Tile_17.png")
const CHINESE_ARCH := preload("res://assets/library/environments/chinese_street/3 Objects/Arch.png")
const CHINESE_BARREL := preload("res://assets/library/environments/chinese_street/3 Objects/Barrel.png")
const CHINESE_HYDRANT := preload("res://assets/library/environments/chinese_street/3 Objects/Hydrant.png")
const CHINESE_TABLE := preload("res://assets/library/environments/chinese_street/3 Objects/Table.png")
const CHINESE_UMBRELLA := preload("res://assets/library/environments/chinese_street/3 Objects/Umbrella1.png")

@onready var player_profile = get_node("/root/PlayerProfile")

var map_id := "industrial"
var active_room_index := 0
var combat_locked := false
var encounter_left_collision: CollisionShape2D
var encounter_right_collision: CollisionShape2D
var _draw_section_index := 0

var platform_rects: Array[Rect2] = [
	Rect2(0, 760, 2400, 48),
	Rect2(260, 610, 380, 28),
	Rect2(820, 520, 420, 28),
	Rect2(1400, 610, 400, 28),
	Rect2(1940, 500, 300, 28),
]

func _ready() -> void:
	map_id = player_profile.selected_challenge_map
	var section_count := ceili(WORLD_SIZE.x / SECTION_WIDTH)
	for section_index in section_count:
		var section_offset := Vector2(section_index * SECTION_WIDTH, 0.0)
		for index in platform_rects.size():
			var platform_rect := Rect2(
				platform_rects[index].position + section_offset,
				platform_rects[index].size
			)
			if _should_include_platform(platform_rect, index):
				_create_platform(platform_rect, index > 0)
	_create_world_boundary("LeftWorldBoundary", -16.0)
	_create_world_boundary("RightWorldBoundary", WORLD_SIZE.x + 16.0)
	encounter_left_collision = _create_encounter_boundary("EncounterLeftBoundary")
	encounter_right_collision = _create_encounter_boundary("EncounterRightBoundary")
	set_encounter_bounds(0, false)
	queue_redraw()

func _process(_delta: float) -> void:
	# The full street is 28,800 px wide. Keep only the camera section and its
	# neighbours in this CanvasItem's draw list; redraw when the camera crosses a
	# 2,400 px section so off-screen architecture is not submitted every frame.
	var camera := get_viewport().get_camera_2d()
	var next_section := clampi(
		floori(camera.global_position.x / SECTION_WIDTH) if camera != null else 0,
		0,
		ceili(WORLD_SIZE.x / SECTION_WIDTH) - 1
	)
	if next_section != _draw_section_index:
		_draw_section_index = next_section
		queue_redraw()

func _create_world_boundary(boundary_name: String, x: float) -> void:
	var wall := StaticBody2D.new()
	wall.name = boundary_name
	wall.position = Vector2(x, WORLD_SIZE.y * 0.5)
	wall.collision_layer = 1
	wall.collision_mask = 2
	var collision := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(32.0, WORLD_SIZE.y)
	collision.shape = shape
	wall.add_child(collision)
	add_child(wall)

func _create_encounter_boundary(boundary_name: String) -> CollisionShape2D:
	var wall := StaticBody2D.new()
	wall.name = boundary_name
	wall.position = Vector2(0.0, WORLD_SIZE.y * 0.5)
	# Filter both sides of the contact: the gate sees only the player's extra
	# body layer, never the common combatant layer used by enemies and allies.
	wall.collision_layer = ENCOUNTER_GATE_LAYER
	wall.collision_mask = PLAYER_GATE_BODY_LAYER
	var collision := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(32.0, WORLD_SIZE.y)
	collision.shape = shape
	collision.disabled = true
	wall.add_child(collision)
	add_child(wall)
	return collision

func set_encounter_bounds(room_index: int, locked: bool) -> void:
	active_room_index = clampi(room_index, 0, ROOM_COUNT - 1)
	combat_locked = locked
	var room_rect := get_room_rect(active_room_index)
	var left_wall := encounter_left_collision.get_parent() as StaticBody2D
	var right_wall := encounter_right_collision.get_parent() as StaticBody2D
	left_wall.position.x = room_rect.position.x
	right_wall.position.x = room_rect.end.x
	# Cleared rooms stay open. Only the forward exit closes during combat so
	# lagging allies can enter naturally and the player may retreat through
	# already completed areas.
	encounter_left_collision.set_deferred("disabled", true)
	encounter_right_collision.set_deferred("disabled", not locked)
	queue_redraw()

func get_room_rect(room_index: int) -> Rect2:
	var safe_index := clampi(room_index, 0, ROOM_COUNT - 1)
	return Rect2(safe_index * ROOM_WIDTH, 0.0, ROOM_WIDTH, WORLD_SIZE.y)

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
	var section_count := ceili(WORLD_SIZE.x / SECTION_WIDTH)
	var first_section := maxi(0, _draw_section_index - 1)
	var last_section := mini(section_count - 1, _draw_section_index + 1)
	for section_index in range(first_section, last_section + 1):
		draw_set_transform(Vector2(section_index * SECTION_WIDTH, 0.0))
		if map_id == "chinese_street":
			_draw_chinese_street()
		else:
			_draw_industrial_zone(section_index)
	draw_set_transform(Vector2.ZERO)
	_draw_room_boundaries()

func _draw_room_boundaries() -> void:
	for room_index in range(1, ROOM_COUNT):
		var boundary_x := room_index * ROOM_WIDTH
		draw_dashed_line(
			Vector2(boundary_x, 190.0),
			Vector2(boundary_x, 760.0),
			Color(0.35, 0.82, 0.92, 0.16),
			2.0,
			18.0
		)
	if not combat_locked:
		return
	var room_rect := get_room_rect(active_room_index)
	_draw_combat_gate(room_rect.end.x)

func _draw_combat_gate(x: float) -> void:
	var gate_color := Color(0.35, 0.94, 1.0, 0.92) \
		if map_id != "chinese_street" else Color(1.0, 0.34, 0.72, 0.92)
	for offset in [-8.0, 0.0, 8.0]:
		draw_line(
			Vector2(x + offset, 180.0),
			Vector2(x + offset, 760.0),
			Color(gate_color, 0.18 if offset != 0.0 else 0.78),
			3.0 if offset == 0.0 else 6.0
		)
	for y in range(205, 760, 54):
		draw_circle(Vector2(x, y), 5.0, gate_color)

func _draw_industrial_zone(section_index: int) -> void:
	for background_x in [0.0, 1200.0]:
		draw_texture_rect(
			INDUSTRIAL_BACKGROUND,
			Rect2(background_x, 0, 1200, 900),
			false,
			Color(0.58, 0.66, 0.82, 1.0)
		)
	draw_rect(Rect2(Vector2.ZERO, Vector2(SECTION_WIDTH, WORLD_SIZE.y)), Color(0.018, 0.035, 0.075, 0.42), true)
	_draw_industrial_architecture()
	_draw_industrial_props()
	for index in platform_rects.size():
		var rect := platform_rects[index]
		var world_rect := Rect2(
			rect.position + Vector2(section_index * SECTION_WIDTH, 0.0),
			rect.size
		)
		if not _should_include_platform(world_rect, index):
			continue
		draw_rect(rect.grow(5.0), Color(0.01, 0.015, 0.035, 0.68), true)
		var face_texture := PLATFORM_FACE if index < 6 else PLATFORM_PANEL
		draw_texture_rect(face_texture, rect, true, Color(0.78, 0.86, 1.0, 1.0))
		var top_rect := Rect2(rect.position, Vector2(rect.size.x, minf(12.0, rect.size.y)))
		draw_texture_rect(PLATFORM_TOP, top_rect, true, Color(0.72, 0.92, 1.0, 1.0))
		draw_line(rect.position, rect.position + Vector2(rect.size.x, 0), Color("7ee8ff"), 2.0)
	var danger_rect := Rect2(0, 850, SECTION_WIDTH, 50)
	draw_rect(danger_rect, Color(0.17, 0.018, 0.055, 0.96), true)
	draw_texture_rect(DANGER_STRIPE, Rect2(0, 850, SECTION_WIDTH, 32), true, Color(1.0, 0.45, 0.55, 0.94))

func _should_include_platform(world_rect: Rect2, platform_index: int) -> bool:
	# Keep the continuous floor, but remove every one-way jump platform whose
	# footprint enters the industrial final-boss room. The Chinese-street boss
	# keeps its authored arena layout.
	if platform_index == 0 or map_id == "chinese_street":
		return true
	return not world_rect.intersects(get_room_rect(BOSS_ROOM_INDEX), true)

func _draw_chinese_street() -> void:
	draw_rect(Rect2(Vector2.ZERO, Vector2(SECTION_WIDTH, WORLD_SIZE.y)), Color("171325"), true)
	for background_x in [0.0, 1200.0]:
		var background_rect := Rect2(background_x, 75.0, 1200.0, 675.0)
		draw_texture_rect(CHINESE_BACKGROUND, background_rect, false, Color(0.72, 0.68, 0.88, 1.0))
		draw_texture_rect(CHINESE_LAYER_2, background_rect, false, Color(0.32, 0.38, 0.58, 0.68))
		draw_texture_rect(CHINESE_LAYER_3, background_rect, false, Color(0.48, 0.34, 0.58, 0.78))
		draw_texture_rect(CHINESE_LAYER_5, background_rect, false, Color(0.56, 0.28, 0.48, 0.9))
	draw_rect(Rect2(Vector2.ZERO, Vector2(SECTION_WIDTH, WORLD_SIZE.y)), Color(0.06, 0.015, 0.12, 0.24), true)
	_draw_chinese_architecture()
	_draw_chinese_props()
	for index in platform_rects.size():
		var rect := platform_rects[index]
		draw_rect(rect.grow(5.0), Color(0.035, 0.01, 0.05, 0.82), true)
		var face_texture := CHINESE_PLATFORM_FACE if index < 6 else CHINESE_PLATFORM_PANEL
		draw_texture_rect(face_texture, rect, true, Color(0.92, 0.74, 1.0, 1.0))
		var top_rect := Rect2(rect.position, Vector2(rect.size.x, minf(10.0, rect.size.y)))
		draw_texture_rect(CHINESE_PLATFORM_TOP, top_rect, true, Color(0.72, 0.9, 1.0, 1.0))
		draw_line(rect.position, rect.position + Vector2(rect.size.x, 0), Color("ff75cf"), 2.0)
	var danger_rect := Rect2(0, 850, SECTION_WIDTH, 50)
	draw_rect(danger_rect, Color(0.14, 0.01, 0.08, 0.98), true)
	draw_texture_rect(CHINESE_DANGER, Rect2(0, 850, SECTION_WIDTH, 32), true, Color(1.0, 0.38, 0.7, 0.94))

func _draw_industrial_props() -> void:
	# Street-level props replace most of the old floating-platform clutter.
	for x in [120.0, 152.0, 184.0, 1840.0, 1872.0, 1904.0]:
		_draw_ground_prop(INDUSTRIAL_FENCE, x, 760.0, 2.0, Color(0.65, 0.82, 1.0))
	_draw_ground_prop(INDUSTRIAL_LOCKER, 700.0, 760.0, 2.4)
	_draw_ground_prop(INDUSTRIAL_LOCKER, 775.0, 760.0, 2.4, Color(0.75, 0.9, 1.0))
	_draw_ground_prop(INDUSTRIAL_BOARD, 1040.0, 760.0, 2.7)
	_draw_ground_prop(INDUSTRIAL_POINTER, 1320.0, 760.0, 2.5)
	_draw_ground_prop(INDUSTRIAL_BARREL, 1640.0, 760.0, 2.2)
	_draw_ground_prop(INDUSTRIAL_BARREL, 1680.0, 760.0, 2.2, Color(0.8, 0.9, 1.0))
	_draw_ground_prop(INDUSTRIAL_BOX, 2180.0, 760.0, 2.2)
	_draw_ground_prop(INDUSTRIAL_BOX, 2232.0, 760.0, 1.7, Color(0.75, 0.9, 1.0))

func _draw_industrial_architecture() -> void:
	# Broad factory blocks make the platforms read as roofs and service decks,
	# rather than isolated floating ledges.
	var blocks: Array[Rect2] = [
		Rect2(70, 425, 610, 335),
		Rect2(755, 315, 545, 445),
		Rect2(1340, 420, 520, 340),
		Rect2(1900, 300, 420, 460),
	]
	for block in blocks:
		draw_rect(block.grow(7.0), Color(0.008, 0.018, 0.045, 0.8), true)
		draw_texture_rect(PLATFORM_PANEL, block, true, Color(0.31, 0.4, 0.59, 0.92))
		draw_texture_rect(PLATFORM_TOP, Rect2(block.position, Vector2(block.size.x, 15)), true, Color(0.7, 0.9, 1.0))
		for floor_y in range(int(block.position.y + 82.0), int(block.end.y), 94):
			draw_line(Vector2(block.position.x, floor_y), Vector2(block.end.x, floor_y), Color(0.08, 0.16, 0.28, 0.9), 4.0)
		for window_x in range(int(block.position.x + 55.0), int(block.end.x - 30.0), 115):
			var window := Rect2(window_x, block.position.y + 40.0, 48, 62)
			draw_rect(window, Color(0.018, 0.055, 0.12, 0.95), true)
			draw_rect(window, Color("55cde8"), false, 3.0)
	# Large pipe runs and a service bridge add readable factory infrastructure.
	for pipe_x in [705.0, 1295.0, 1865.0]:
		draw_rect(Rect2(pipe_x, 220, 24, 540), Color(0.08, 0.14, 0.24), true)
		draw_line(Vector2(pipe_x + 4, 220), Vector2(pipe_x + 4, 760), Color(0.34, 0.62, 0.75), 4.0)
		draw_rect(Rect2(pipe_x - 9, 360, 42, 20), Color(0.4, 0.2, 0.28), true)
	draw_texture_rect(PLATFORM_FACE, Rect2(680, 265, 1230, 34), true, Color(0.62, 0.78, 0.95))
	draw_line(Vector2(680, 265), Vector2(1910, 265), Color("6feaff"), 3.0)

func _draw_chinese_props() -> void:
	_draw_ground_prop(CHINESE_ARCH, 150.0, 760.0, 2.0)
	_draw_ground_prop(CHINESE_UMBRELLA, 930.0, 760.0, 2.0)
	_draw_ground_prop(CHINESE_TABLE, 1030.0, 760.0, 2.0)
	_draw_ground_prop(CHINESE_BARREL, 1290.0, 760.0, 2.2)
	_draw_ground_prop(CHINESE_HYDRANT, 1360.0, 760.0, 2.5)
	_draw_ground_prop(CHINESE_UMBRELLA, 1810.0, 760.0, 2.0, Color(0.9, 0.75, 1.0))
	_draw_ground_prop(CHINESE_TABLE, 1910.0, 760.0, 2.0)
	_draw_ground_prop(CHINESE_ARCH, 2180.0, 760.0, 2.0, Color(0.86, 0.75, 1.0))

func _draw_chinese_architecture() -> void:
	# Continuous shopfronts and apartment facades anchor the authored street
	# props, turning the background into an occupied neon district.
	var facades: Array[Rect2] = [
		Rect2(65, 470, 625, 290),
		Rect2(745, 350, 570, 410),
		Rect2(1360, 455, 520, 305),
		Rect2(1930, 335, 390, 425),
	]
	for facade in facades:
		draw_rect(facade.grow(6.0), Color(0.055, 0.012, 0.085, 0.88), true)
		draw_texture_rect(CHINESE_PLATFORM_PANEL, facade, true, Color(0.52, 0.29, 0.58, 0.9))
		draw_texture_rect(CHINESE_PLATFORM_TOP, Rect2(facade.position, Vector2(facade.size.x, 14)), true, Color(0.92, 0.58, 0.96))
		for window_x in range(int(facade.position.x + 58.0), int(facade.end.x - 20.0), 120):
			var window := Rect2(window_x, facade.position.y + 48.0, 54, 70)
			draw_rect(window, Color(0.07, 0.03, 0.16, 0.96), true)
			draw_rect(window, Color("ff6bb5"), false, 3.0)
			draw_line(window.position + Vector2(27, 0), window.position + Vector2(27, 70), Color(0.35, 0.75, 0.9), 2.0)
	# Ground-level awnings and lit shop bays create a continuous walkable street.
	for shop_x in [170.0, 410.0, 850.0, 1090.0, 1470.0, 1710.0, 2050.0]:
		draw_rect(Rect2(shop_x, 650, 150, 110), Color(0.07, 0.025, 0.12, 0.98), true)
		draw_rect(Rect2(shop_x - 8, 638, 166, 18), Color("d9508f"), true)
		draw_line(Vector2(shop_x, 682), Vector2(shop_x + 150, 682), Color("59dce7"), 3.0)
		draw_rect(Rect2(shop_x + 18, 700, 42, 60), Color(0.12, 0.06, 0.19), true)
		draw_rect(Rect2(shop_x + 88, 704, 42, 32), Color(0.12, 0.24, 0.34), true)

func _draw_ground_prop(
		prop_texture: Texture2D,
		x: float,
		baseline_y: float,
		scale_factor: float,
		tint := Color.WHITE
	) -> void:
	var size := Vector2(prop_texture.get_width(), prop_texture.get_height()) * scale_factor
	var rect := Rect2(Vector2(x - size.x * 0.5, baseline_y - size.y), size)
	draw_texture_rect(prop_texture, rect, false, tint)
