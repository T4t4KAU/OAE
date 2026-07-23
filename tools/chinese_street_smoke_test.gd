extends SceneTree

const CHALLENGE_SCENE := preload("res://game/challenge/challenge_match.tscn")
const CRIMSON_CONTROLLER := preload("res://game/challenge/crimson_warrior_controller.gd")
const WALKER_CONTROLLER := preload("res://game/challenge/crimson_walker_controller.gd")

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
	var challenge_map := challenge.get_node("ChallengeMap") as ChallengeMap
	assert(challenge_map.map_id == "chinese_street")
	assert(challenge_map.platform_rects.size() == 5)
	assert(challenge_map.platform_rects[0] == Rect2(0, 760, 2400, 48))
	assert(challenge_map.get_node_or_null("LeftWorldBoundary") != null)
	assert(challenge_map.get_node_or_null("RightWorldBoundary") != null)
	assert(challenge.get_node("HUD/Title").text == root.get_node("GameSettings").text("challenge_title_chinese"))
	assert(challenge.current_wave == 1)
	assert(challenge.living_enemies.size() == 3)
	assert(challenge.living_enemies[0].enemy_visual_profile == "chinese_4")
	assert((challenge.living_enemies[0].get_node("Visual") as Sprite2D).texture != null)
	# Aerial locomotion remains opt-in until each source sheet is checked.
	for enemy in challenge.living_enemies:
		assert(not enemy.flight_enabled)
	challenge._spawn_support_ally("samurai")
	challenge._spawn_support_ally("cannoneer")
	await physics_frame
	assert(challenge.support_allies[0].enemy_visual_profile == "chinese_2")
	assert(challenge.support_allies[1].enemy_visual_profile == "chinese_boss_2")
	assert(challenge.support_allies[1].primary_gun.projectile_spawn_offset_override == Vector2(10.0, -0.75))
	var cannon_visual := challenge.support_allies[1].get_node("Visual") as CombatantVisual
	assert(cannon_visual.get_node_or_null("LaserExtension") != null)
	cannon_visual.current_animation = &"enemy_attack"
	cannon_visual.frame = 3
	cannon_visual._update_cannoneer_laser_extension()
	assert(cannon_visual.laser_extension.points[0] == Vector2(8.0, 5.0))
	assert(cannon_visual.laser_extension.points[1] == Vector2(2400.0, 5.0))
	challenge.current_wave = 10
	challenge._spawn_crimson_walker(0)
	await physics_frame
	var walker := challenge.living_enemies[-1]
	assert(walker.controller.get_script() == WALKER_CONTROLLER)
	assert(is_equal_approx(walker.primary_gun.gun_data.fire_volume_db, -1.0))
	assert(walker.primary_gun.fire_audio.max_polyphony == 4)
	walker.primary_gun._play_fire_sound()
	assert(walker.primary_gun.fire_audio.playing)
	assert(walker.primary_gun.fire_audio.stream != null)
	walker.feedback.play_damage(challenge.player)
	assert(walker.feedback.impact_audio.stream.resource_path.ends_with("player_bullet_impact.wav"))
	challenge.player.feedback.play_damage(walker)
	assert(challenge.player.feedback.impact_audio.stream.resource_path.ends_with("strike (20).wav"))
	var walker_controller = walker.controller
	walker.controls_enabled = false
	for combatant in challenge.living_enemies:
		if combatant != walker:
			combatant.controls_enabled = false
	for ally in challenge.support_allies:
		ally.controls_enabled = false
	walker.global_position = Vector2(500, 700)
	walker.facing = 1.0
	challenge.player.global_position = Vector2(900, 700)
	challenge.support_allies[0].global_position = Vector2(1150, 700)
	challenge.player.health.reset_full()
	challenge.support_allies[0].health.reset_full()
	challenge.support_allies[0].melee_weapon.set_blocking(false)
	challenge.support_allies[0].damage_immunity_override = false
	challenge.support_allies[0].controller.process_mode = Node.PROCESS_MODE_DISABLED
	walker_controller.force_attack_for_test(WALKER_CONTROLLER.AttackMode.PIERCING_LASER)
	for _frame in 22:
		await physics_frame
	var walker_visual := walker.get_node("Visual") as CombatantVisual
	# The promo labels this move Attack3, while the exported source file is
	# Attack7.png; the controller intentionally follows the authored pixels.
	assert(walker_visual.texture.resource_path.ends_with("robot_sprite_pack/3/Attack7.png"))
	assert(walker_visual.laser_extension.visible, "walker animation=%s frame=%d" % [
		walker_visual.current_animation, walker_visual.frame,
	])
	assert(walker_visual.laser_extension.points[1].x == 2400.0)
	for _frame in 20:
		await physics_frame
	assert(walker.feedback.get_action_audio_player().stream.resource_path.ends_with(
		"Advanced_alien_energ_.wav"
	))
	assert(is_equal_approx(walker.feedback.get_action_audio_player().volume_db, -1.0))
	assert(walker.feedback.get_action_audio_player().pitch_scale <= 0.82)
	assert(challenge.player.health.current_health == 460.0)
	assert(challenge.support_allies[0].health.current_health == 960.0)
	for mode in [
		WALKER_CONTROLLER.AttackMode.SHOT,
		WALKER_CONTROLLER.AttackMode.BURST,
		WALKER_CONTROLLER.AttackMode.EVADE,
		WALKER_CONTROLLER.AttackMode.SPECIAL,
	]:
		walker_controller.force_attack_for_test(mode)
		await physics_frame
		assert((walker.get_node("Visual") as CombatantVisual).texture != null)
	walker_controller._end_attack()
	challenge._spawn_boss()
	await physics_frame
	assert(challenge.boss.display_name == root.get_node("GameSettings").text("challenge_boss_name_red"))
	assert(challenge.boss.enemy_visual_profile == "robot_boss_1")
	assert(challenge.boss.health.max_health == 5600.0)
	assert(challenge.boss.primary_gun.gun_data.base_damage == 48.0)
	assert((challenge.boss.get_node("Visual") as Sprite2D).scale == Vector2.ONE * 1.8)
	assert((challenge.boss.get_node("Visual") as Sprite2D).position.y == -48.0)
	assert(challenge.boss.controller.get_script() == CRIMSON_CONTROLLER)
	var warrior_controller = challenge.boss.controller
	assert(warrior_controller.ATTACK_RECOVERY == 0.45)
	assert(warrior_controller.SCREEN_LASER_COOLDOWN == 4.2)
	warrior_controller._special_used = true
	warrior_controller._attack_serial = 2
	warrior_controller._screen_laser_cooldown_remaining = 0.0
	assert(warrior_controller._choose_attack(500.0, 0.6) \
		== CRIMSON_CONTROLLER.AttackMode.SCREEN_LASER)
	warrior_controller._attack_serial = 1
	assert(warrior_controller._choose_attack(500.0, 0.3) \
		== CRIMSON_CONTROLLER.AttackMode.SCREEN_LASER)
	challenge.boss.controls_enabled = false
	for combatant in challenge.living_enemies:
		if combatant != challenge.boss:
			combatant.controls_enabled = false
	for ally in challenge.support_allies:
		ally.controls_enabled = false
	challenge.boss.global_position = Vector2(900, 700)
	challenge.boss.facing = 1.0
	challenge.player.global_position = Vector2(1000, 700)
	challenge.player.health.reset_full()
	warrior_controller.force_attack_for_test(CRIMSON_CONTROLLER.AttackMode.CHAINSAW)
	for _frame in 5:
		await physics_frame
	assert((challenge.boss.get_node("Visual") as CombatantVisual).texture.resource_path.ends_with("robot_sprite_pack/1/Attack1.png"))
	for _frame in 40:
		await physics_frame
	assert(challenge.player.health.current_health == 455.0, \
		"chainsaw health=%s last_damage=%s" % [
			challenge.player.health.current_health,
			warrior_controller.last_damage_dealt,
		])
	assert(challenge.boss.feedback.get_action_audio_player().stream.resource_path.ends_with(
		"sword_whoosh_03.wav"
	))
	challenge.player.health.reset_full()
	challenge.player.global_position = Vector2(995, 700)
	warrior_controller.force_attack_for_test(CRIMSON_CONTROLLER.AttackMode.RUSH)
	for _frame in 5:
		await physics_frame
	assert((challenge.boss.get_node("Visual") as CombatantVisual).texture.resource_path.ends_with("robot_sprite_pack/1/Attack2.png"))
	for _frame in 50:
		await physics_frame
	assert(challenge.boss.feedback.get_action_audio_player().stream.resource_path.ends_with(
		"sword_whoosh_03.wav"
	))
	assert(challenge.player.health.current_health == 428.0)
	challenge.player.health.reset_full()
	challenge.player.controls_enabled = false
	challenge.player.global_position = Vector2(1200, 700)
	challenge.player.velocity = Vector2.ZERO
	challenge.boss.global_position = Vector2(900, 700)
	challenge.boss.velocity = Vector2.ZERO
	challenge.boss.facing = 1.0
	for ally_index in challenge.support_allies.size():
		challenge.support_allies[ally_index].global_position = Vector2(
			620.0 - ally_index * 80.0,
			700.0
		)
	challenge.boss.controls_enabled = true
	# This assertion verifies the energy projectile's exact 65 damage. Pin the
	# intended target so a nearer surviving support ally cannot make the test
	# nondeterministically validate a different victim.
	warrior_controller._target = challenge.player
	warrior_controller._target_refresh_remaining = 10.0
	warrior_controller.force_attack_for_test(CRIMSON_CONTROLLER.AttackMode.ENERGY_SHOT)
	for _frame in 5:
		await physics_frame
	assert((challenge.boss.get_node("Visual") as CombatantVisual).texture.resource_path.ends_with("robot_sprite_pack/1/Attack3.png"))
	for _frame in 55:
		await physics_frame
	assert(challenge.player.health.current_health == 435.0, \
		"energy health=%s damage=%s cooldown=%s ammo=%s boss=%s player=%s" % [
			challenge.player.health.current_health,
			warrior_controller.last_damage_dealt,
			challenge.boss.primary_gun.fire_cooldown_remaining,
			challenge.boss.primary_gun.magazine_ammo,
			challenge.boss.global_position,
			challenge.player.global_position,
		])
	challenge.boss.controls_enabled = false
	challenge.player.health.reset_full()
	challenge.player.global_position = Vector2(1800, 700)
	warrior_controller.force_attack_for_test(CRIMSON_CONTROLLER.AttackMode.SCREEN_LASER)
	for _frame in 5:
		await physics_frame
	assert((challenge.boss.get_node("Visual") as CombatantVisual).texture.resource_path.ends_with("robot_sprite_pack/1/Attack4.png"))
	var crimson_laser_audio := challenge.boss.feedback.get_enemy_laser_audio_player()
	assert(crimson_laser_audio != null)
	assert(crimson_laser_audio.playing)
	assert(crimson_laser_audio.stream.resource_path.ends_with(
		"Advanced_alien_energ_.wav"
	))
	assert(is_equal_approx(crimson_laser_audio.volume_db, 1.0))
	challenge.boss.feedback.play_crimson_warrior_melee()
	await physics_frame
	assert(crimson_laser_audio.playing)
	assert(crimson_laser_audio.stream.resource_path.ends_with(
		"Advanced_alien_energ_.wav"
	))
	var laser_action_count := challenge.boss.feedback.action_sound_play_count
	for _frame in 59:
		await physics_frame
	assert(crimson_laser_audio.stream.resource_path.ends_with("Advanced_alien_energ_.wav"))
	assert(crimson_laser_audio.pitch_scale <= 0.82)
	assert(challenge.boss.feedback.action_sound_play_count == laser_action_count)
	assert(challenge.player.health.current_health == 400.0)
	challenge.player.health.reset_full()
	challenge.player.global_position = Vector2(800, 700)
	warrior_controller.force_attack_for_test(CRIMSON_CONTROLLER.AttackMode.SPECIAL)
	for _frame in 5:
		await physics_frame
	assert((challenge.boss.get_node("Visual") as CombatantVisual).texture.resource_path.ends_with("robot_sprite_pack/1/Special.png"))
	for _frame in 45:
		await physics_frame
	assert(challenge.boss.feedback.get_action_audio_player().stream.resource_path.ends_with(
		"sword_whoosh_03.wav"
	))
	assert(challenge.player.health.current_health == 420.0)
	print("Chinese street smoke test passed: map theme, matching enemies, samurai and heavy gunner assets.")
	quit()
