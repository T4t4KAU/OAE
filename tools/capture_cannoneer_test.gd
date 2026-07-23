extends SceneTree

const CHALLENGE_SCENE := preload("res://game/challenge/challenge_match.tscn")
const OUTPUT_PATH := "/tmp/oae_cannoneer_firing.png"
const CLOSEUP_PATH := "/tmp/oae_cannoneer_firing_closeup.png"

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var profile = root.get_node("PlayerProfile")
	profile.selected_challenge_map = "chinese_street"
	var challenge := CHALLENGE_SCENE.instantiate() as ChallengeMatch
	root.add_child(challenge)
	current_scene = challenge
	for _frame in 55:
		await physics_frame
	challenge.player.controls_enabled = false
	challenge.player.global_position = Vector2(1180, 700)
	for enemy in challenge.living_enemies:
		enemy.controls_enabled = false
		enemy.global_position = Vector2(2200, 700)
	challenge._spawn_support_ally("cannoneer")
	var cannon := challenge.support_allies[-1] as Combatant
	cannon.controls_enabled = false
	cannon.global_position = Vector2(900, 700)
	cannon.facing = 1.0
	cannon.primary_gun.set_aim_direction(Vector2.RIGHT)
	cannon.primary_gun.request_primary_attack(Vector2.RIGHT)
	for _frame in 18:
		await physics_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var error := image.save_png(OUTPUT_PATH)
	if error != OK:
		push_error("Could not save cannoneer capture: %s" % error_string(error))
		quit(1)
		return
	var closeup := image.get_region(Rect2i(250, 540, 1250, 240))
	closeup.resize(2500, 480, Image.INTERPOLATE_NEAREST)
	error = closeup.save_png(CLOSEUP_PATH)
	if error != OK:
		push_error("Could not save cannoneer close-up: %s" % error_string(error))
		quit(1)
		return
	print("Cannoneer firing captures saved to %s and %s" % [OUTPUT_PATH, CLOSEUP_PATH])
	quit()
