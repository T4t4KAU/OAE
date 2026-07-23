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

	var minion := challenge.living_enemies[0]
	var minion_visual := minion.get_node("Visual") as CombatantVisual
	assert(minion_visual.scale.is_equal_approx(Vector2.ONE * 1.5))
	assert(minion_visual.texture.resource_path.contains("chinese_street/"))
	assert((challenge.get_node("Projectiles") as ProjectilePool).get_idle_count() > 0)

	challenge._spawn_crimson_walker(0)
	challenge._spawn_support_ally("samurai")
	var walker := challenge.living_enemies[-1]
	var samurai := challenge.support_allies[-1]
	var walker_controller := walker.controller as CrimsonWalkerController
	var samurai_controller := samurai.controller as ChallengeSupportController
	var walker_visual := walker.get_node("Visual") as CombatantVisual
	var samurai_visual := samurai.get_node("Visual") as CombatantVisual
	for _frame in 2:
		await physics_frame
	walker.controls_enabled = false
	walker.damage_immunity_override = true
	# Keep the support actor deterministic while validating the walker's beam.
	# Its melee weapon is a child process, so freezing only the Combatant after
	# the first shot can leave an already-started slash alive long enough to
	# restart the walker's visual in enemy_hurt during the second assertion.
	samurai.controls_enabled = false
	samurai.melee_weapon.interrupt()
	samurai.melee_weapon.set_physics_process(false)
	samurai.set_physics_process(false)
	samurai.controller.set_process(false)
	samurai.controller.set_physics_process(false)

	# The pack's promotional Attack3 row is exported as Attack7.png.
	walker.global_position = Vector2(430, 700)
	walker.facing = 1.0
	walker_controller.force_attack_for_test(CrimsonWalkerController.AttackMode.PIERCING_LASER)
	# The authored beam event fires at 0.34 s, so sample just after that point.
	for _frame in 22:
		await physics_frame
	assert(walker_visual.current_animation == &"enemy_attack_7")
	assert(walker_visual.texture.resource_path.ends_with("robot_sprite_pack/3/Attack7.png"))
	assert(walker_visual.laser_extension.visible)
	assert(is_equal_approx(walker_visual.laser_extension.points[0].y, 24.5))
	assert(absf(walker_visual.laser_extension.points[1].x) >= 2000.0)
	var walker_action_audio = walker.feedback.get_action_audio_player()
	assert(walker_action_audio.stream is AudioStreamWAV)
	assert(walker_action_audio.stream.get_length() >= 0.4)
	assert(walker_action_audio.playing)
	assert(is_equal_approx(walker_action_audio.volume_db, 0.0))
	if DisplayServer.get_name() != "headless":
		root.get_texture().get_image().save_png("/tmp/oae_walker_laser_alignment.png")
	for _frame in 24:
		await physics_frame

	# A fixed blocking samurai is the only actor allowed to truncate the beam.
	samurai.global_position = Vector2(700, 700)
	samurai.facing = -1.0
	samurai._equip_weapon_immediate(2)
	samurai.melee_weapon.set_blocking(true)
	samurai.melee_weapon.set_physics_process(false)
	walker_controller.force_attack_for_test(CrimsonWalkerController.AttackMode.PIERCING_LASER)
	for _frame in 20:
		samurai.melee_weapon.set_blocking(true)
		await physics_frame
	assert(walker_visual.laser_extension.visible)
	assert(absf(walker_visual.laser_extension.points[1].x) < 600.0)
	walker.damage_immunity_override = false

	# Re-enable the samurai and force the fixed authored dragon-slash timeline.
	samurai.melee_weapon.set_blocking(false)
	samurai.melee_weapon.set_physics_process(true)
	samurai.set_physics_process(true)
	samurai.controller.set_process(true)
	samurai.controller.set_physics_process(true)
	samurai.controls_enabled = true
	samurai.global_position = Vector2(360, 700)
	samurai.facing = 1.0
	samurai_controller._start_dragon_slash(1.0)
	# 0.5 s wind-up plus enough dash time to reach authored frame 3.
	for _frame in 48:
		await physics_frame
	assert(samurai_controller.is_dragon_dashing())
	assert(samurai_controller.get_dragon_animation_frame() == 3)
	assert(samurai_visual.current_animation == &"enemy_attack")
	assert(samurai_visual.frame == 3)
	var visible_golden_afterimages := 0
	for afterimage in get_nodes_in_group("dragon_slash_afterimages"):
		if (afterimage as Sprite2D).visible:
			visible_golden_afterimages += 1
	assert(visible_golden_afterimages > 0)
	var samurai_action_audio = samurai.feedback.get_action_audio_player()
	assert(samurai_action_audio.stream.resource_path.ends_with("sword_whoosh_03.wav"))
	assert(samurai_action_audio.playing)
	assert((challenge.get_node("ChallengeMap") as Node2D).z_index == -10)
	if DisplayServer.get_name() != "headless":
		root.get_texture().get_image().save_png("/tmp/oae_samurai_dragon_slash.png")

	challenge.player.controls_enabled = false
	challenge.player.global_position = Vector2(260, 700)
	challenge.player.facing = 1.0
	challenge.player._equip_weapon_immediate(0)
	challenge.player.primary_gun.reset_state()
	challenge.player.primary_gun.set_aim_direction(Vector2.RIGHT)
	assert(challenge.player.primary_gun.request_primary_attack(Vector2.RIGHT))
	for _frame in 3:
		await physics_frame
	var player_bullet: Bullet
	for projectile in get_nodes_in_group("projectiles"):
		if projectile is Bullet and (projectile as Bullet).source_actor == challenge.player:
			player_bullet = projectile as Bullet
			break
	assert(player_bullet != null)
	assert(player_bullet.visible and player_bullet.visual.visible)
	assert(player_bullet.get_node("AuthoredTrail1").visible)
	if DisplayServer.get_name() != "headless":
		root.get_texture().get_image().save_png("/tmp/oae_player_projectile_trail.png")
	print("Challenge animation smoke test passed: pooled bullets, 120% minions, Attack7 beam, samurai block, fixed dragon frames, gold trails, and PCM SFX.")
	quit()
