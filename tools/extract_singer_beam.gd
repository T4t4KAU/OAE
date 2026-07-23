extends SceneTree

const SOURCE := "res://assets/library/humans/chinese_street_bosses/3/Attack3.png"
const OUTPUT := "res://assets/user_provided/vfx/singer_hover_beam_extension.png"
const FRAME_X := 144
const FRAME_SIZE := 72
const SEARCH_TOP := 48
const FLAME_FRAME_COUNT := 4
const FLAME_FRAME_HEIGHT := 30

# Each tuple describes one downward flame tongue: horizontal centre, radius and
# extra length. Unequal, animated tongues keep the source's cyan/white pixels
# while removing the old straight-sided "matrix" silhouette.
const FLAME_TONGUES := [
	[
		Vector3(5.5, 7.5, 15.0),
		Vector3(15.0, 8.5, 22.0),
		Vector3(24.0, 7.0, 18.0),
	],
	[
		Vector3(6.5, 7.0, 18.0),
		Vector3(14.0, 8.0, 17.0),
		Vector3(23.5, 7.5, 23.0),
	],
	[
		Vector3(5.0, 7.5, 13.0),
		Vector3(16.0, 8.0, 23.0),
		Vector3(25.0, 6.5, 16.0),
	],
	[
		Vector3(6.0, 7.0, 20.0),
		Vector3(15.5, 8.5, 19.0),
		Vector3(24.0, 7.0, 15.0),
	],
]

func _initialize() -> void:
	var source := Image.load_from_file(ProjectSettings.globalize_path(SOURCE))
	if source == null or source.is_empty():
		push_error("Could not load singer Attack3 source")
		quit(1)
		return
	var min_x := FRAME_SIZE
	var max_x := -1
	for local_y in range(SEARCH_TOP, FRAME_SIZE):
		for local_x in FRAME_SIZE:
			if source.get_pixel(FRAME_X + local_x, local_y).a > 0.01:
				min_x = mini(min_x, local_x)
				max_x = maxi(max_x, local_x)
	if max_x < min_x:
		push_error("Could not find singer beam pixels")
		quit(1)
		return
	var width := max_x - min_x + 1
	var extension := Image.create(
		width * FLAME_FRAME_COUNT,
		FLAME_FRAME_HEIGHT,
		false,
		Image.FORMAT_RGBA8
	)
	extension.fill(Color.TRANSPARENT)
	# Reuse only the authored beam's terminal colours. Alpha is cut into four
	# stepped flame silhouettes instead of stretching that row into a rectangle.
	for flame_frame in FLAME_FRAME_COUNT:
		for x in width:
			var terminal_y := _get_flame_terminal_y(x, width, flame_frame)
			for y in mini(FLAME_FRAME_HEIGHT, terminal_y + 1):
				var source_colour := source.get_pixel(
					FRAME_X + min_x + x,
					FRAME_SIZE - 1
				)
				if source_colour.a <= 0.01:
					continue
				# Small alternating edge cuts give the pixel flame a moving,
				# irregular contour without introducing non-source colours.
				if y > 7 and _is_edge_spark_cut(x, y, width, flame_frame, terminal_y):
					continue
				extension.set_pixel(flame_frame * width + x, y, source_colour)
	var error := extension.save_png(ProjectSettings.globalize_path(OUTPUT))
	if error != OK:
		push_error("Could not save singer beam extension: %s" % error_string(error))
		quit(1)
		return
	print("Singer flame sheet saved: frames=%d frame_size=%dx%d local_x=%d" % [
		FLAME_FRAME_COUNT, width, FLAME_FRAME_HEIGHT, min_x,
	])
	quit()

func _get_flame_terminal_y(x: int, width: int, flame_frame: int) -> int:
	var scaled_x := float(x) * 31.0 / float(maxi(1, width - 1))
	var terminal := 5.0
	for tongue_variant in FLAME_TONGUES[flame_frame]:
		var tongue := tongue_variant as Vector3
		var distance := absf(scaled_x - tongue.x)
		if distance > tongue.y:
			continue
		var strength := 1.0 - distance / tongue.y
		terminal = maxf(terminal, 6.0 + tongue.z * pow(strength, 0.78))
	# Quantising to pairs of rows preserves the authored pack's hard pixel steps.
	return clampi(int(floor(terminal / 2.0)) * 2, 5, FLAME_FRAME_HEIGHT - 1)

func _is_edge_spark_cut(
	x: int,
	y: int,
	width: int,
	flame_frame: int,
	terminal_y: int
) -> bool:
	if y < terminal_y - 3:
		return false
	var phase := posmod(x * 3 + y + flame_frame * 5, 7)
	if phase != 0:
		return false
	# Never punch holes through the broad attachment at the hover-board.
	return x > 1 and x < width - 2
