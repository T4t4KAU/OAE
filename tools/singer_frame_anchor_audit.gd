extends SceneTree

const FRAME_SIZE := 72
const SHEETS := [
	"res://assets/library/humans/chinese_street_bosses/3/Idle.png",
	"res://assets/library/humans/chinese_street_bosses/3/Sneer.png",
]
const AUDIO_CANDIDATES := [
	"res://assets/user_provided/audio/futuristic_weapon_sfx_vol_1/Futuristic_ion_blast.wav",
	"res://assets/user_provided/audio/futuristic_weapon_sfx_vol_1/Futuristic_plasma (1).wav",
	"res://assets/user_provided/audio/futuristic_weapon_sfx_vol_1/Futuristic_plasma (2).wav",
	"res://assets/user_provided/audio/futuristic_weapon_sfx_vol_1/Advanced_alien_energ_.wav",
]

func _initialize() -> void:
	for sheet_path in SHEETS:
		var texture := load(sheet_path) as Texture2D
		var image := texture.get_image()
		print(sheet_path)
		for frame_index in image.get_width() / FRAME_SIZE:
			var bounds := _get_alpha_bounds(image, frame_index)
			print("  frame %d: %s" % [frame_index, bounds])
	for audio_path in AUDIO_CANDIDATES:
		var stream := load(audio_path) as AudioStream
		print("%s: %.3f s" % [audio_path, stream.get_length() if stream != null else -1.0])
	quit()

func _get_alpha_bounds(image: Image, frame_index: int) -> Rect2i:
	var minimum := Vector2i(FRAME_SIZE, FRAME_SIZE)
	var maximum := Vector2i(-1, -1)
	var frame_x := frame_index * FRAME_SIZE
	for y in FRAME_SIZE:
		for x in FRAME_SIZE:
			if image.get_pixel(frame_x + x, y).a <= 0.01:
				continue
			minimum.x = mini(minimum.x, x)
			minimum.y = mini(minimum.y, y)
			maximum.x = maxi(maximum.x, x)
			maximum.y = maxi(maximum.y, y)
	if maximum.x < 0:
		return Rect2i()
	return Rect2i(minimum, maximum - minimum + Vector2i.ONE)
