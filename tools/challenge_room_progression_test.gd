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
	assert(challenge_map.encounter_left_collision.disabled)
	assert(not challenge_map.encounter_right_collision.disabled)
	var chinese_boss_room := challenge_map.get_room_rect(ChallengeMap.BOSS_ROOM_INDEX)
	var chinese_boss_jump_platforms := 0
	for map_child in challenge_map.get_children():
		if map_child is StaticBody2D and map_child.get_meta("one_way", false) \
				and chinese_boss_room.has_point((map_child as StaticBody2D).position):
			chinese_boss_jump_platforms += 1
	assert(chinese_boss_jump_platforms > 0)
	assert(challenge.player.health.max_health == 500.0)
	assert((challenge.player.collision_layer & ChallengeMap.PLAYER_GATE_BODY_LAYER) != 0)
	assert((challenge_map.encounter_right_collision.get_parent() as StaticBody2D).collision_mask \
		== ChallengeMap.PLAYER_GATE_BODY_LAYER)
	var first_room := challenge_map.get_room_rect(0)
	for enemy in challenge.living_enemies:
		assert(first_room.has_point(enemy.global_position))

	challenge._spawn_support_ally("samurai")
	challenge._spawn_support_ally("cannoneer")
	var samurai := challenge.support_allies[0]
	var cannoneer := challenge.support_allies[1]
	assert(samurai.health.max_health == 1000.0)
	assert(cannoneer.health.max_health == 1000.0)
	assert(cannoneer.primary_gun.gun_data.base_damage == 300.0)
	var samurai_controller := samurai.controller as ChallengeSupportController
	assert(samurai_controller.DRAGON_REQUIRED_ENEMIES == 3)
	assert(samurai_controller.DRAGON_DAMAGE_MULTIPLIER == 3.9)
	assert(is_equal_approx(
		samurai.melee_weapon.data.base_damage * samurai_controller.DRAGON_DAMAGE_MULTIPLIER,
		148.2
	))
	samurai.global_position = Vector2(200.0, 700.0)
	samurai.facing = 1.0
	challenge.living_enemies[0].global_position = Vector2(420.0, 700.0)
	challenge.living_enemies[1].global_position = Vector2(560.0, 700.0)
	challenge.living_enemies[2].global_position = Vector2(1100.0, 700.0)
	assert(not samurai_controller._should_use_dragon_slash(samurai))
	challenge.living_enemies[2].global_position = Vector2(700.0, 700.0)
	assert(samurai_controller._should_use_dragon_slash(samurai))
	var first_enemy_profile: String = challenge.living_enemies[0].enemy_visual_profile
	challenge.living_enemies[0].enemy_visual_profile = "robot_boss_1"
	challenge.living_enemies[1].global_position = Vector2(1100.0, 700.0)
	challenge.living_enemies[2].global_position = Vector2(1200.0, 700.0)
	assert(samurai_controller._should_use_dragon_slash(samurai))
	challenge.living_enemies[0].enemy_visual_profile = first_enemy_profile
	assert(samurai.melee_weapon.data.windup_duration == 0.05)
	assert(samurai.melee_weapon.data.active_duration == 0.065)
	assert(samurai.melee_weapon.data.recovery_duration == 0.06)
	assert(samurai.guard_counter_chance == 0.0)
	# A normal slash guards only ranged attacks coming from the blade-facing
	# side. It keeps the standard 90% guard reduction but is not a melee block
	# and does not open the retired random guard-counter path.
	var ranged_attacker := challenge.living_enemies[0] as Combatant
	samurai.controls_enabled = false
	samurai.global_position = Vector2(500.0, 700.0)
	samurai.facing = 1.0
	ranged_attacker.global_position = Vector2(700.0, 700.0)
	samurai.melee_weapon._set_attack_state(
		MeleeWeapon.AttackState.WINDUP,
		samurai.melee_weapon.data.windup_duration
	)
	assert(samurai.is_blocking_ranged_attack_from(ranged_attacker))
	assert(not samurai.is_blocking_attack_from(ranged_attacker))
	var slash_guard_health := samurai.health.current_health
	var bullet_damage := DamageInfo.create(ranged_attacker, 100.0)
	bullet_damage.damage_type = &"ballistic"
	assert(samurai.receive_damage(bullet_damage))
	assert(samurai.health.current_health == slash_guard_health - 10.0)
	var melee_damage := DamageInfo.create(ranged_attacker, 100.0)
	melee_damage.damage_type = &"physical"
	assert(samurai.receive_damage(melee_damage))
	assert(samurai.health.current_health == slash_guard_health - 110.0)
	samurai.health.reset_full()
	samurai.melee_weapon.reset_state()
	samurai_controller._combatant = samurai
	samurai.feedback.get_action_audio_player().stop()
	samurai_controller._start_dragon_slash(1.0)
	assert(samurai_controller._dragon_remaining == samurai_controller.DRAGON_WINDUP_DURATION)
	assert(samurai_controller.get_dragon_animation_frame() == 0)
	samurai_controller._dragon_remaining = 0.01
	assert(samurai_controller.get_dragon_animation_frame() == 0)
	samurai_controller._advance_dragon_phase()
	samurai_controller._dragon_remaining = samurai_controller.DRAGON_DASH_DURATION
	assert(samurai_controller.get_dragon_animation_frame() == 1)
	samurai_controller._dragon_remaining = samurai_controller.DRAGON_DASH_DURATION * 0.70
	assert(samurai_controller.get_dragon_animation_frame() == 4)
	samurai_controller._dragon_remaining = samurai_controller.DRAGON_DASH_DURATION * 0.50
	assert(samurai_controller.get_dragon_animation_frame() == 4)
	samurai_controller._dragon_remaining = samurai_controller.DRAGON_DASH_DURATION * 0.20
	assert(samurai_controller.get_dragon_animation_frame() == 1)
	samurai_controller._advance_dragon_phase()
	samurai_controller._advance_dragon_phase()
	assert(samurai_controller._dragon_remaining == samurai_controller.DRAGON_RECOVERY_DURATION)
	assert(samurai_controller.get_dragon_animation_frame() == 5)
	samurai_controller._advance_dragon_phase()
	assert(samurai_controller._dragon_phase == samurai_controller.DragonPhase.READY)
	assert(samurai_controller._samurai_attack_stagger_remaining == 1.0)
	assert(samurai_controller.is_samurai_attack_staggered())
	assert(samurai.knockback_immunity_override)
	assert(samurai.has_meta("boss_attack_animation"))
	var samurai_visual := samurai.get_node("Visual") as CombatantVisual
	samurai_visual._set_animation(&"enemy_attack")
	samurai_visual._update_frame()
	assert(samurai_visual.frame == 5)
	samurai_controller._physics_process(1.0)
	assert(not samurai_controller.is_samurai_attack_staggered())
	assert(not samurai.knockback_immunity_override)
	# A finished normal two-beat cut enters a brief, immovable recovery instead
	# of being interrupted or knocked away by the next hit.
	samurai_controller._samurai_normal_attack_active = true
	samurai.melee_weapon.reset_state()
	samurai_controller.get_command(samurai)
	assert(samurai_controller._samurai_attack_stagger_remaining == 0.5)
	assert(samurai.knockback_immunity_override)
	assert(samurai.has_meta("samurai_attack_super_armor"))
	samurai_visual._set_animation(&"enemy_attack")
	samurai_visual._update_frame()
	assert(samurai_visual.frame == 5)
	samurai_controller._physics_process(0.5)
	assert(not samurai.knockback_immunity_override)
	assert(not samurai.has_meta("samurai_attack_super_armor"))

	for enemy in challenge.living_enemies.duplicate():
		(enemy as Combatant).force_environment_death(challenge.player)
	await physics_frame
	assert(challenge.challenge_state == challenge.ChallengeState.BETWEEN_WAVES)
	assert(not challenge_map.combat_locked)
	assert(challenge_map.encounter_left_collision.disabled)
	assert(challenge_map.encounter_right_collision.disabled)

	# A missed died callback or externally removed actor must not leave an
	# invisible stale roster entry that keeps both encounter gates locked.
	challenge.challenge_state = challenge.ChallengeState.ACTIVE
	challenge_map.set_encounter_bounds(challenge.current_room_index, true)
	var stale_enemy := challenge.COMBATANT_SCENE.instantiate() as Combatant
	stale_enemy.team_id = 1
	challenge.combatant_container.add_child(stale_enemy)
	challenge.living_enemies.append(stale_enemy)
	stale_enemy.died.connect(challenge._on_enemy_died)
	stale_enemy.died.disconnect(challenge._on_enemy_died)
	stale_enemy.force_environment_death(challenge.player)
	await process_frame
	await physics_frame
	assert(challenge.living_enemies.is_empty())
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
	assert(challenge_map.encounter_left_collision.disabled)
	assert(not challenge_map.encounter_right_collision.disabled)
	var second_room := challenge_map.get_room_rect(1)
	for enemy in challenge.living_enemies:
		assert(second_room.has_point(enemy.global_position))
		assert((enemy.collision_mask & ChallengeMap.ENCOUNTER_GATE_LAYER) == 0)
		assert((enemy.collision_layer & ChallengeMap.PLAYER_GATE_BODY_LAYER) == 0)
	for ally in challenge.support_allies:
		# Lagging allies are no longer teleported across the rear boundary; they
		# may still be in the cleared room, but can never be ahead of the gate.
		assert(ally.global_position.x < second_room.end.x)
	assert(challenge.player.spawn_position.x == ChallengeMap.ROOM_WIDTH + challenge.ROOM_CHECKPOINT_OFFSET)
	var camera := challenge.player.get_node("PlayerCamera") as Camera2D
	assert(camera.limit_right == int(ChallengeMap.WORLD_SIZE.x))
	challenge.player.controls_enabled = false
	challenge.player.global_position = Vector2(second_room.end.x - 42.0, 700.0)
	challenge.player.velocity = Vector2(1500.0, 0.0)
	for _frame in 5:
		await physics_frame
	assert(challenge.player.global_position.x < second_room.end.x - 15.0)

	# The front door is player-only. An enemy well beyond the old 80 px room
	# recovery threshold must keep its continuous position, then walk naturally
	# back through the boundary while pursuing the player.
	var returning_enemy := challenge.living_enemies[0]
	returning_enemy.controls_enabled = false
	returning_enemy.global_position = Vector2(second_room.end.x - 60.0, 700.0)
	assert(returning_enemy.move_and_collide(Vector2(140.0, 0.0), true) == null, \
		"enemy body still collides with the player-only front gate")
	returning_enemy.global_position = Vector2(second_room.end.x + 140.0, 700.0)
	returning_enemy.velocity = Vector2.ZERO
	returning_enemy.controls_enabled = true
	challenge.player.global_position = Vector2(second_room.end.x - 500.0, 700.0)
	await process_frame
	assert(returning_enemy.global_position.x > second_room.end.x + 100.0, \
		"enemy was teleported back when crossing the room boundary")
	for _frame in 120:
		await physics_frame
	assert(returning_enemy.global_position.x < second_room.end.x - 12.0, \
		"enemy was blocked by the room front door")

	print("Challenge room progression passed: 18 rooms, gated entry, room-local spawns, enlarged stats, staged dragon slash.")
	quit()
