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
	# A living enemy can never be placed on Death.png, even by a stale animation
	# request. Its shared red Hurt silhouette also returns to the intact frame.
	assert(minion.is_alive and minion.health.current_health > 0.0)
	minion_visual._set_animation(&"enemy_death")
	assert(minion_visual.current_animation != &"enemy_death")
	assert(not minion_visual.texture.resource_path.ends_with("/Death.png"))
	minion_visual._set_animation(&"enemy_hurt")
	minion_visual._animation_elapsed = 0.12
	minion_visual._update_frame()
	assert(minion_visual.frame == 0)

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
	assert(walker_action_audio.stream.resource_path.ends_with("Advanced_alien_energ_.wav"))
	assert(walker_action_audio.stream.get_length() >= 0.4)
	assert(walker_action_audio.playing)
	assert(is_equal_approx(walker_action_audio.volume_db, -1.0))
	assert(walker_action_audio.pitch_scale >= 0.76 and walker_action_audio.pitch_scale <= 0.82)
	if DisplayServer.get_name() != "headless":
		root.get_texture().get_image().save_png("/tmp/oae_walker_laser_alignment.png")
	for _frame in 24:
		await physics_frame
	# Burst action audio is emitted by the authored attack event itself, rather
	# than being conditional on its line-damage query hitting somebody.
	var walker_action_count := walker.feedback.action_sound_play_count
	walker_controller.force_attack_for_test(CrimsonWalkerController.AttackMode.BURST)
	walker_controller._elapsed = 0.22
	walker_controller._resolve_events()
	assert(walker.feedback.action_sound_play_count == walker_action_count + 1)
	assert(walker.feedback.get_action_audio_player().stream.resource_path.ends_with("strike (20).wav"))
	walker_controller._end_attack()

	# The walker special must remain inside a late-game room. This caught the
	# old absolute x clamp that teleported wave-15+ elites into room 1.
	var late_room_index := 14
	var late_room := (challenge.challenge_map as ChallengeMap).get_room_rect(late_room_index)
	challenge.player.global_position = Vector2(late_room.position.x + 720.0, 700.0)
	walker.global_position = Vector2(late_room.position.x + 1120.0, 700.0)
	walker_controller._combatant = walker
	walker_controller._target = challenge.player
	var walker_x_before_special := walker.global_position.x
	walker_controller.force_attack_for_test(CrimsonWalkerController.AttackMode.SPECIAL)
	walker_controller._elapsed = 0.36
	walker_controller._resolve_events()
	assert(walker.global_position.x >= late_room.position.x + 48.0)
	assert(walker.global_position.x <= late_room.end.x - 48.0)
	assert(absf(walker.global_position.x - walker_x_before_special) \
		<= walker_controller.SPECIAL_TELEPORT_MAX_DISTANCE + 0.1)

	# A fixed blocking samurai is the only actor allowed to truncate the beam.
	walker.global_position = Vector2(430, 700)
	walker.facing = 1.0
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
	samurai.feedback.get_action_audio_player().stop()
	samurai_controller._start_dragon_slash(1.0)
	var samurai_action_audio = samurai.feedback.get_action_audio_player()
	# During the dash, authored raise/drop frames alternate rapidly.
	for _frame in 30:
		await physics_frame
	assert(samurai_controller.is_dragon_dashing())
	var dragon_dash_frame := samurai_controller.get_dragon_animation_frame()
	assert(dragon_dash_frame == 1 or dragon_dash_frame == 4)
	assert(samurai_visual.current_animation == &"enemy_attack")
	assert(samurai_visual.frame == dragon_dash_frame)
	var visible_golden_afterimages := 0
	for afterimage in get_nodes_in_group("dragon_slash_afterimages"):
		if (afterimage as Sprite2D).visible:
			visible_golden_afterimages += 1
	assert(visible_golden_afterimages > 0)
	# Each descending slash uses a separate sword-whoosh segment.
	for _frame in 24:
		await physics_frame
	assert(samurai.feedback.dragon_slash_segment_play_count == 3)
	assert(samurai_action_audio.stream.resource_path.contains("Sword Whoosh"))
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
