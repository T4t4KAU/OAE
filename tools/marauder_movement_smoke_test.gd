extends SceneTree

const CHALLENGE_SCENE := preload("res://game/challenge/challenge_match.tscn")

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var profile = root.get_node("PlayerProfile")
	profile.persistence_enabled = false
	profile.selected_challenge_map = "industrial"
	var challenge := CHALLENGE_SCENE.instantiate() as ChallengeMatch
	root.add_child(challenge)
	current_scene = challenge
	for enemy in challenge.living_enemies:
		enemy.controls_enabled = false
	challenge.player.controls_enabled = false
	challenge.player.health.max_health = 100000.0
	challenge.player.health.reset_full()
	challenge._spawn_boss()
	await physics_frame
	var marauder := challenge.boss
	var controller := marauder.controller as ChallengeEnemyController
	var room_left := ChallengeMap.BOSS_ROOM_INDEX * ChallengeMap.ROOM_WIDTH
	challenge.player.global_position = Vector2(room_left + 280.0, 722.0)
	challenge.player.velocity = Vector2.ZERO
	marauder.global_position = Vector2(
		controller.flight_containment_rect.end.x,
		challenge.MARAUDER_MAXIMUM_FLIGHT_Y
	)
	marauder.velocity = Vector2.ZERO
	controller._target = null
	var start_x := marauder.global_position.x
	for _frame in 180:
		await physics_frame
	assert(marauder.knockback_immunity_override)
	assert(marauder.has_meta("super_armor_active"))
	assert(marauder.collision_mask == 0)
	assert(is_zero_approx(marauder.primary_gun.gun_data.recoil_impulse))
	assert(marauder.global_position.x < start_x - 250.0, \
		"marauder failed to leave right wall: start=%.1f end=%.1f velocity=%s target=%s" % [
			start_x,
			marauder.global_position.x,
			marauder.velocity,
			controller._target.global_position if controller._target != null else Vector2.INF,
		])
	assert(marauder.global_position.x <= controller.flight_containment_rect.end.x)
	assert(marauder.global_position.y <= challenge.MARAUDER_MAXIMUM_FLIGHT_Y)
	var before_knockback := marauder.velocity
	var hit := DamageInfo.create(
		challenge.player,
		1.0,
		Vector2(1800.0, 900.0),
		1.0
	)
	assert(marauder.receive_damage(hit))
	assert(marauder.velocity.is_equal_approx(before_knockback))
	print("Marauder movement smoke test passed: permanent armor and player-directed wall escape.")
	challenge.queue_free()
	await process_frame
	quit()
