extends SceneTree

const CHALLENGE_SCENE := preload("res://game/challenge/challenge_match.tscn")
const WAVE_CAPTURE := "/tmp/oae_challenge_wave.png"
const SHOP_CAPTURE := "/tmp/oae_challenge_field_shop.png"
const BOSS_CAPTURE := "/tmp/oae_challenge_boss.png"

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var challenge := CHALLENGE_SCENE.instantiate() as ChallengeMatch
	root.add_child(challenge)
	current_scene = challenge
	for _frame in 70:
		await physics_frame
	await RenderingServer.frame_post_draw
	_save_capture(WAVE_CAPTURE)
	challenge.player.health.apply_damage(85.0)
	challenge.field_shop.open_shop()
	await process_frame
	await RenderingServer.frame_post_draw
	_save_capture(SHOP_CAPTURE)
	challenge.field_shop.close_shop()
	# The capture only needs the final presentation. Clear the current actors and
	# spawn the boss directly instead of simulating 17 increasingly populated
	# waves (which also made this tool race the deferred death cleanup).
	for enemy in challenge.living_enemies.duplicate():
		(enemy as Combatant).queue_free()
	challenge.living_enemies.clear()
	await process_frame
	challenge.current_wave = challenge.WAVE_COUNTS.size()
	challenge._spawn_boss()
	await physics_frame
	var boss_room_left := ChallengeMap.BOSS_ROOM_INDEX * ChallengeMap.ROOM_WIDTH
	paused = false
	challenge.player.global_position = Vector2(boss_room_left + 800.0, 700)
	challenge.player.velocity = Vector2.ZERO
	var camera := challenge.player.get_node("PlayerCamera") as Camera2D
	# The capture teleports across seventeen rooms in one frame. Disable
	# smoothing and force the viewport scroll so it cannot retain the previous
	# room's transform for the final-boss baseline.
	camera.position_smoothing_enabled = false
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_IDLE
	await process_frame
	camera.reset_smoothing()
	camera.force_update_scroll()
	# Freeze the automated boss for the visual-baseline capture. This makes the
	# screenshot validate its feet against the main floor instead of catching a
	# random AI jump.
	challenge.boss.controls_enabled = false
	challenge.boss.global_position = Vector2(boss_room_left + 1100.0, 690)
	challenge.boss.velocity = Vector2.ZERO
	for _frame in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	_save_capture(BOSS_CAPTURE)
	print("Challenge captures saved to %s, %s and %s" % [WAVE_CAPTURE, SHOP_CAPTURE, BOSS_CAPTURE])
	quit()

func _save_capture(path: String) -> void:
	var error := root.get_texture().get_image().save_png(path)
	if error != OK:
		push_error("Could not save challenge capture: %s" % error_string(error))
		quit(1)
