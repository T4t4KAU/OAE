class_name GameCursor
extends RefCounted

const AIM_TEXTURE := preload("res://assets/craftpix/cyberpunk_gui/cursors/aim.png")
const AIM_SCALE := 2

static var _large_aim_texture: ImageTexture

static func set_aim_cursor() -> void:
	if _large_aim_texture == null:
		var image := AIM_TEXTURE.get_image()
		image.resize(
			image.get_width() * AIM_SCALE,
			image.get_height() * AIM_SCALE,
			Image.INTERPOLATE_NEAREST
		)
		_large_aim_texture = ImageTexture.create_from_image(image)
	Input.set_custom_mouse_cursor(
		_large_aim_texture,
		Input.CURSOR_ARROW,
		Vector2(2, 2) * AIM_SCALE
	)

static func clear_cursor() -> void:
	Input.set_custom_mouse_cursor(null, Input.CURSOR_ARROW)
