extends SceneTree

const FRAME_SIZE := 48

func _initialize() -> void:
	for character in ["biker", "punk", "cyborg"]:
		for state in ["idle", "run", "jump"]:
			_report_state(character, state)
	quit()

func _report_state(character: String, state: String) -> void:
	var full_texture := load(
		"res://assets/craftpix/cyberpunk_guns/secondary/characters/%s/%s.png" % [character, state]
	) as Texture2D
	var arm_free_texture := load(
		"res://assets/craftpix/cyberpunk_guns/primary/characters/%s/%s.png" % [character, state]
	) as Texture2D
	var full := full_texture.get_image()
	var arm_free := arm_free_texture.get_image()
	var frame_count := mini(full.get_width(), arm_free.get_width()) / FRAME_SIZE
	for frame_index in frame_count:
		var contacts: Array[Vector2i] = []
		var changed: Array[Vector2i] = []
		var upper_body: Array[Vector2i] = []
		for y in FRAME_SIZE:
			for x in FRAME_SIZE:
				var source_x := frame_index * FRAME_SIZE + x
				var full_pixel := full.get_pixel(source_x, y)
				var free_pixel := arm_free.get_pixel(source_x, y)
				if free_pixel.a > 0.01 and y <= 31:
					upper_body.append(Vector2i(x, y))
				if full_pixel.a <= 0.01 or full_pixel.is_equal_approx(free_pixel):
					continue
				changed.append(Vector2i(x, y))
				for neighbor in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
					var check: Vector2i = Vector2i(x, y) + neighbor
					if check.x < 0 or check.x >= FRAME_SIZE or check.y < 0 or check.y >= FRAME_SIZE:
						continue
					if arm_free.get_pixel(frame_index * FRAME_SIZE + check.x, check.y).a > 0.01:
						contacts.append(Vector2i(x, y))
						break
		print("%s/%s frame=%d upper=%s changed=%s contact=%s" % [
			character, state, frame_index, _bounds(upper_body), _bounds(changed), _bounds(contacts),
		])

func _bounds(points: Array[Vector2i]) -> String:
	if points.is_empty():
		return "none"
	var minimum := points[0]
	var maximum := points[0]
	var average := Vector2.ZERO
	for point in points:
		minimum.x = mini(minimum.x, point.x)
		minimum.y = mini(minimum.y, point.y)
		maximum.x = maxi(maximum.x, point.x)
		maximum.y = maxi(maximum.y, point.y)
		average += Vector2(point)
	average /= points.size()
	return "%s..%s avg=(%.1f,%.1f) n=%d" % [minimum, maximum, average.x, average.y, points.size()]
