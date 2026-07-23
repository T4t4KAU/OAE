class_name PauseController
extends CanvasLayer

@onready var overlay: Control = $Overlay
@onready var heading: Label = $Overlay/Card/Heading
@onready var hint: Label = $Overlay/Card/Hint
@onready var resume_button: Button = $Overlay/Card/ResumeButton
@onready var menu_button: Button = $Overlay/Card/MenuButton
@onready var exit_button: Button = $Overlay/Card/ExitButton
@onready var game_settings = get_node("/root/GameSettings")

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	overlay.visible = false
	resume_button.pressed.connect(_on_resume_pressed)
	menu_button.pressed.connect(_on_menu_pressed)
	exit_button.pressed.connect(_on_exit_pressed)
	game_settings.language_changed.connect(_apply_language)
	_apply_language()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause_game") and not event.is_echo():
		toggle_pause()
		get_viewport().set_input_as_handled()

func toggle_pause() -> void:
	set_paused(not get_tree().paused)

func set_paused(should_pause: bool) -> void:
	get_tree().paused = should_pause
	overlay.visible = should_pause
	if should_pause:
		resume_button.grab_focus()

func _on_resume_pressed() -> void:
	set_paused(false)

func _on_menu_pressed() -> void:
	set_paused(false)
	get_tree().change_scene_to_file("res://game/ui/main_menu.tscn")

func _on_exit_pressed() -> void:
	get_tree().quit()

func _apply_language(_language_code := "") -> void:
	heading.text = game_settings.text("pause_title")
	hint.text = game_settings.text("pause_hint")
	resume_button.text = game_settings.text("pause_resume")
	menu_button.text = game_settings.text("pause_main_menu")
	exit_button.text = game_settings.text("pause_exit")

func _exit_tree() -> void:
	if get_tree() != null:
		get_tree().paused = false
