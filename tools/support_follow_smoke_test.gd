extends SceneTree

const CHALLENGE_SCENE := preload("res://game/challenge/challenge_match.tscn")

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
	for enemy in challenge.living_enemies:
		enemy.queue_free()
	challenge.living_enemies.clear()
	await physics_frame

	challenge.player.controls_enabled = false
	challenge.player.global_position = Vector2(1050.0, 700.0)
	challenge.player.velocity = Vector2.ZERO
	for support_type in ["rifle", "samurai", "cannoneer", "singer"]:
		challenge._spawn_support_ally(support_type)
	await physics_frame
	var starting_x: Array[float] = []
	for index in challenge.support_allies.size():
		var ally := challenge.support_allies[index]
		ally.global_position = Vector2(430.0 - index * 24.0, 700.0)
		ally.velocity = Vector2.ZERO
		starting_x.append(ally.global_position.x)

	var singer_actor := challenge.support_allies[-1]
	var singer_visual := singer_actor.get_node("Visual") as CombatantVisual
	var previous_singer_animation := singer_visual.current_animation
	var singer_vertical_animation_switches := 0
	for _frame in 150:
		await physics_frame
		var current_singer_animation := singer_visual.current_animation
		if current_singer_animation != previous_singer_animation:
			if current_singer_animation in [&"enemy_idle", &"enemy_special"] \
					and previous_singer_animation in [&"enemy_idle", &"enemy_special"]:
				singer_vertical_animation_switches += 1
			previous_singer_animation = current_singer_animation
	for index in challenge.support_allies.size():
		var ally := challenge.support_allies[index]
		assert(ally.global_position.x > starting_x[index] + 120.0, \
			"%s did not follow player: %.1f -> %.1f" % [
				str(ally.get_meta("support_type", "")),
				starting_x[index],
				ally.global_position.x,
			])
	# With no enemies and full-health allies, the singer follows without firing.
	var singer := singer_actor
	assert(str(singer.get_meta("support_type", "")) == "singer")
	assert(singer.controller.get_beam_mode() == SingerSupportController.BeamMode.NONE)
	assert(not singer.controller.is_energy_pulsing())
	assert(singer_vertical_animation_switches <= 2, \
		"singer idle/vertical animation oscillated %d times" % singer_vertical_animation_switches)

	# A locked encounter gate blocks only the player, not support allies.
	assert((challenge.player.collision_mask & ChallengeMap.ENCOUNTER_GATE_LAYER) != 0)
	for ally in challenge.support_allies:
		assert((ally.collision_mask & ChallengeMap.ENCOUNTER_GATE_LAYER) == 0)
	var rifle := challenge.support_allies[0]
	challenge.challenge_map.set_encounter_bounds(0, true)
	await physics_frame
	challenge.player.global_position = Vector2(1710.0, 700.0)
	rifle.global_position = Vector2(1530.0, 700.0)
	rifle.velocity = Vector2.ZERO
	for _frame in 75:
		await physics_frame
	assert(rifle.global_position.x > ChallengeMap.ROOM_WIDTH + 20.0, \
		"support ally was blocked by encounter gate at x=%s" % rifle.global_position.x)

	# A singer left behind with no valid nearby enemy must cross the same room
	# boundary instead of remaining attached to an old/off-screen target.
	singer_actor.global_position = Vector2(1320.0, 430.0)
	singer_actor.velocity = Vector2.ZERO
	challenge.player.global_position = Vector2(1870.0, 700.0)
	for _frame in 120:
		await physics_frame
	assert(singer_actor.global_position.x > ChallengeMap.ROOM_WIDTH + 20.0, \
		"singer remained stuck behind the room boundary at x=%s" % singer_actor.global_position.x)

	print("Support follow smoke test passed: rifle, samurai, cannoneer and singer regroup outside combat.")
	challenge.queue_free()
	await process_frame
	quit()
