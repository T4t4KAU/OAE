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
	for wave_index in challenge.WAVE_COUNTS.size():
		for enemy in challenge.living_enemies.duplicate():
			(enemy as Combatant).force_environment_death(challenge.player)
		challenge.next_wave_remaining = 0.0
		await process_frame
		await physics_frame
	challenge.player.global_position = Vector2(1740, 700)
	challenge.player.velocity = Vector2.ZERO
	# Freeze the automated boss for the visual-baseline capture. This makes the
	# screenshot validate its feet against the main floor instead of catching a
	# random AI jump.
	challenge.boss.controls_enabled = false
	challenge.boss.global_position = Vector2(2050, 690)
	challenge.boss.velocity = Vector2.ZERO
	for _frame in 60:
		await physics_frame
	await RenderingServer.frame_post_draw
	_save_capture(BOSS_CAPTURE)
	print("Challenge captures saved to %s, %s and %s" % [WAVE_CAPTURE, SHOP_CAPTURE, BOSS_CAPTURE])
	quit()

func _save_capture(path: String) -> void:
	var error := root.get_texture().get_image().save_png(path)
	if error != OK:
		push_error("Could not save challenge capture: %s" % error_string(error))
		quit(1)
