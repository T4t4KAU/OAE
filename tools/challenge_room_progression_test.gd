extends SceneTree

const CHALLENGE_SCENE := preload("res://game/challenge/challenge_match.tscn")

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var profile = root.get_node("PlayerProfile")
	profile.persistence_enabled = false
	profile.selected_challenge_map = "chinese_street"
	var challenge := CHALLENGE_SCENE.instantiate() as ChallengeMatch
	root.add_child(challenge)
	current_scene = challenge
	for _frame in 55:
		await physics_frame

	var challenge_map := challenge.challenge_map
	assert(ChallengeMap.ROOM_WIDTH == 1600.0)
	assert(challenge.TOTAL_ROUNDS == 18)
	assert(ChallengeMap.ROOM_COUNT == challenge.TOTAL_ROUNDS)
	assert(ChallengeMap.ROOM_COUNT == challenge.WAVE_COUNTS.size() + 1)
	assert(ChallengeMap.WORLD_SIZE.x == 28800.0)
	assert(challenge.current_wave == 1)
	assert(challenge.current_room_index == 0)
	assert(challenge_map.combat_locked)
	assert(not challenge_map.encounter_left_collision.disabled)
	assert(not challenge_map.encounter_right_collision.disabled)
	assert(challenge.player.health.max_health == 500.0)
	var first_room := challenge_map.get_room_rect(0)
	for enemy in challenge.living_enemies:
		assert(first_room.has_point(enemy.global_position))

	challenge._spawn_support_ally("samurai")
	challenge._spawn_support_ally("cannoneer")
	var samurai := challenge.support_allies[0]
	var cannoneer := challenge.support_allies[1]
	assert(samurai.health.max_health == 1200.0)
	assert(cannoneer.health.max_health == 1000.0)
	assert(cannoneer.primary_gun.gun_data.base_damage == 200.0)
	var samurai_controller := samurai.controller as ChallengeSupportController
	samurai_controller._combatant = samurai
	samurai_controller._start_dragon_slash(1.0)
	assert(samurai_controller._dragon_remaining == 0.5)
	assert(samurai_controller.get_dragon_animation_frame() == 0)
	samurai_controller._dragon_remaining = 0.01
	assert(samurai_controller.get_dragon_animation_frame() == 0)
	samurai_controller._advance_dragon_phase()
	assert(samurai.feedback.action_audio.stream.resource_path.ends_with("sword_whoosh_03.wav"))
	samurai_controller._dragon_remaining = samurai_controller.DRAGON_DASH_DURATION
	assert(samurai_controller.get_dragon_animation_frame() == 1)
	samurai_controller._dragon_remaining = samurai_controller.DRAGON_DASH_DURATION * 0.70
	assert(samurai_controller.get_dragon_animation_frame() == 2)
	samurai_controller._dragon_remaining = samurai_controller.DRAGON_DASH_DURATION * 0.20
	assert(samurai_controller.get_dragon_animation_frame() == 4)
	samurai_controller._advance_dragon_phase()
	assert(samurai.feedback.action_audio.stream.resource_path.ends_with("sword_hit_24.wav"))
	samurai_controller._advance_dragon_phase()
	assert(samurai_controller._dragon_remaining == 0.5)
	assert(samurai_controller.get_dragon_animation_frame() == 5)
	assert(samurai.feedback.action_audio.stream.resource_path.ends_with("sword_slide_03.wav"))
	samurai_controller._dragon_phase = samurai_controller.DragonPhase.READY
	samurai.damage_immunity_override = false
	samurai.remove_meta("boss_attack_animation")

	for enemy in challenge.living_enemies.duplicate():
		(enemy as Combatant).force_environment_death(challenge.player)
	await physics_frame
	assert(challenge.challenge_state == challenge.ChallengeState.BETWEEN_WAVES)
	assert(not challenge_map.combat_locked)
	assert(challenge_map.encounter_left_collision.disabled)
	assert(challenge_map.encounter_right_collision.disabled)

	# The next wave must not appear until the player actually walks into room 2.
	for _frame in 10:
		await physics_frame
	assert(challenge.current_wave == 1)
	assert(challenge.living_enemies.is_empty())
	challenge.player.global_position = Vector2(
		ChallengeMap.ROOM_WIDTH + challenge.ROOM_ENTRY_OFFSET + 2.0,
		700.0
	)
	await process_frame
	await physics_frame
	assert(challenge.current_wave == 2)
	assert(challenge.current_room_index == 1)
	assert(challenge_map.active_room_index == 1)
	assert(challenge_map.combat_locked)
	assert(not challenge_map.encounter_left_collision.disabled)
	assert(not challenge_map.encounter_right_collision.disabled)
	var second_room := challenge_map.get_room_rect(1)
	for enemy in challenge.living_enemies:
		assert(second_room.has_point(enemy.global_position))
	for ally in challenge.support_allies:
		assert(second_room.has_point(ally.global_position))
	assert(challenge.player.spawn_position.x == ChallengeMap.ROOM_WIDTH + challenge.ROOM_CHECKPOINT_OFFSET)
	var camera := challenge.player.get_node("PlayerCamera") as Camera2D
	assert(camera.limit_right == int(ChallengeMap.WORLD_SIZE.x))
	challenge.player.controls_enabled = false
	challenge.player.global_position = Vector2(second_room.end.x - 42.0, 700.0)
	challenge.player.velocity = Vector2(1500.0, 0.0)
	for _frame in 5:
		await physics_frame
	assert(challenge.player.global_position.x < second_room.end.x - 15.0)

	print("Challenge room progression passed: 18 rooms, gated entry, room-local spawns, enlarged stats, staged dragon slash.")
	quit()
