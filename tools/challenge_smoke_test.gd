extends SceneTree

const MENU_SCENE := preload("res://game/ui/main_menu.tscn")
const BULLET_SCENE := preload("res://game/projectiles/bullet.tscn")
const COMBATANT_SCENE := preload("res://game/combatants/combatant.tscn")

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var profile = root.get_node("PlayerProfile")
	# Keep the smoke test deterministic and avoid mutating the player's saved shop state.
	profile.persistence_enabled = false
	profile.credits = profile.STARTING_CREDITS
	profile.weapon_levels = {profile.STARTER_WEAPON_ID: 1}
	var credits_before: int = profile.credits
	var plasma_stats: Dictionary = profile.get_weapon_combat_stats("plasma_rifle")
	assert(plasma_stats.damage == 150.0)
	assert(is_equal_approx(plasma_stats.fire_interval, 0.28 / 1.2))
	assert(is_equal_approx(plasma_stats.shots_per_second, 1.2 / 0.28))
	assert(profile.get_weapon_tooltip(profile.get_weapon("plasma_rifle"), "zh").contains("150.0"))
	var menu := MENU_SCENE.instantiate() as MainMenu
	root.add_child(menu)
	current_scene = menu
	await process_frame
	await menu.enter_challenge(true)
	await process_frame
	var challenge := current_scene as ChallengeMatch
	assert(challenge != null)
	for _frame in 55:
		await physics_frame
	assert((challenge.get_node("ChallengeMap") as ChallengeMap).platform_rects.size() == 5)
	assert(challenge.player.health.max_health == 500.0)
	assert(challenge.player.primary_gun.infinite_ammo)
	assert(challenge.player.gun_weapon.infinite_ammo)
	assert((challenge.player.get_node("Visual") as Sprite2D).scale.is_equal_approx(
		Vector2.ONE * 1.5
	))
	assert(is_equal_approx(challenge.player.primary_gun.appearance.pixel_scale, 1.5))
	assert(is_equal_approx(challenge.player.gun_weapon.appearance.pixel_scale, 1.5))
	assert(challenge.TOTAL_ROUNDS == 18)
	assert(challenge.WAVE_COUNTS.size() == 17)
	assert(challenge.equipped_weapon_id == "basic_rifle")
	var infinite_ammo_before := challenge.player.primary_gun.magazine_ammo
	challenge.player.primary_gun.request_primary_attack(Vector2.RIGHT)
	assert(challenge.player.primary_gun.magazine_ammo == infinite_ammo_before)
	assert(challenge.current_wave == 1)
	assert(challenge.battle_music.stream != null)
	assert(challenge._active_music_source.resource_path.ends_with("challenge_regular.mp3"))
	assert(challenge.living_enemies.size() == 3)
	assert(challenge.living_enemies[0].enemy_visual_profile == "city_4")
	assert((challenge.living_enemies[0].get_node("Visual") as Sprite2D).texture.get_height() == 48)
	var ally_damage := DamageInfo.create(challenge.living_enemies[0], 20.0)
	var ally_health := challenge.living_enemies[1].health.current_health
	assert(not challenge.living_enemies[1].receive_damage(ally_damage))
	assert(challenge.living_enemies[1].health.current_health == ally_health)
	var robot := challenge.living_enemies[0]
	var robot_damage := DamageInfo.create(challenge.player, 1.0)
	assert(robot.receive_damage(robot_damage))
	assert(robot.feedback.last_effect_kind == &"mechanical_damage")

	var p_event := InputEventKey.new()
	p_event.physical_keycode = KEY_P
	p_event.pressed = true
	assert(p_event.is_action("challenge_shop"))
	challenge.field_shop._input(p_event)
	assert(paused and challenge.field_shop.is_open and challenge.field_shop.overlay.visible)
	assert(challenge.field_shop.weapon_grid.get_child_count() == profile.get_catalog().size())
	assert(challenge.field_shop.medkit_button.icon != null)
	assert(challenge.field_shop.support_button.icon != null)
	assert(challenge.field_shop.samurai_button.icon != null)
	assert(challenge.field_shop.cannoneer_button.icon != null)
	assert(challenge.field_shop.weapon_grid.get_child(0).tooltip_text.contains("攻击伤害"))
	assert((challenge.field_shop.cannoneer_button.icon as AtlasTexture).region.size == Vector2(72, 72))
	profile.grant_credits(challenge.MEDKIT_COST)
	challenge.player.health.apply_damage(100.0)
	challenge.field_shop._refresh()
	assert(not challenge.field_shop.medkit_button.disabled)
	var medical_balance: int = profile.credits
	assert(challenge.purchase_medkit() == &"healed")
	assert(challenge.player.health.current_health == 475.0)
	assert(profile.credits == medical_balance - challenge.MEDKIT_COST)
	challenge.player.health.reset_full()
	var full_health_balance: int = profile.credits
	assert(challenge.purchase_medkit() == &"full")
	assert(profile.credits == full_health_balance)
	var support_credit_grant := challenge.SUPPORT_SAMURAI_COST \
		+ challenge.SUPPORT_CANNONEER_COST + int(profile.get_weapon("ak47").price)
	profile.grant_credits(support_credit_grant)
	assert(challenge.purchase_support("samurai") == &"hired")
	assert(challenge.get_active_support_count() == 1)
	assert(challenge.support_allies[0].team_id == 0)
	assert(challenge.support_allies[0].enemy_visual_profile == "chinese_2")
	assert(challenge.support_allies[0].health.max_health == 1200.0)
	assert(challenge.support_allies[0].current_weapon_index == 2)
	assert(challenge.support_allies[0].melee_weapon.data.base_damage == 38.0)
	assert(challenge.support_allies[0].melee_weapon.data.block_damage_multiplier == 0.1)
	assert(challenge.support_allies[0].guard_counter_chance == 0.35)
	assert(challenge.support_allies[0].guard_counter_stagger == 0.5)
	assert(challenge.support_allies[0].melee_weapon.life_steal_ratio == 0.30)
	assert((challenge.support_allies[0].get_node("Visual") as Sprite2D).scale.is_equal_approx(
		Vector2.ONE * 1.5
	))
	var samurai_controller := challenge.support_allies[0].controller as ChallengeSupportController
	assert(samurai_controller.PROJECTILE_PREDICTION_CHANCE == 0.65)
	assert(samurai_controller.DRAGON_COOLDOWN == 5.0)
	assert(samurai_controller.DRAGON_DASH_SPEED > challenge.player.movement.dash_speed)
	var samurai_visual := challenge.support_allies[0].get_node("Visual") as CombatantVisual
	var samurai_death := samurai_visual._get_enemy_texture(&"enemy_death")
	assert(samurai_death.resource_path.ends_with("chinese_street/2/Death.png"))
	assert(samurai_death.get_width() == 288 and samurai_death.get_height() == 48)
	assert(challenge.support_allies[0].reflect_projectiles_while_blocking)
	assert(not challenge.support_allies[0].perfect_parry_enabled)
	challenge.support_allies[0].controls_enabled = false
	assert(challenge.purchase_or_equip_weapon("neon_dagger") == &"equipped")
	assert(challenge.player.melee_weapon.data.id == &"neon_dagger")
	assert(challenge.player.current_weapon_index == 2)
	assert(challenge.purchase_or_equip_weapon("ak47") == &"purchased_equipped")
	assert(challenge.equipped_weapon_id == "ak47")
	assert(challenge.player.primary_gun.gun_data.id == &"ak47")
	assert(challenge.player.primary_gun.gun_data.base_damage > 12.0)
	challenge.field_shop._refresh()
	assert(challenge.field_shop.character_stats_label.text.contains("AK-47"))
	assert(challenge.field_shop.character_stats_label.text.contains(
		challenge.player.gun_weapon.gun_data.display_name
	))
	assert(challenge.field_shop.character_stats_label.text.contains(
		challenge.player.melee_weapon.data.display_name
	))
	var cannoneer_result: StringName = challenge.purchase_support("cannoneer")
	assert(cannoneer_result == &"hired", "cannoneer=%s credits=%d allies=%d" % [
		cannoneer_result,
		profile.credits,
		challenge.get_active_support_count(),
	])
	assert(challenge.get_active_support_count() == challenge.MAX_SUPPORT_ALLIES)
	assert(challenge.support_allies[1].enemy_visual_profile == "chinese_boss_2")
	assert(challenge.support_allies[1].health.max_health == 1000.0)
	assert(challenge.support_allies[1].primary_gun.gun_data.base_damage == 200.0)
	assert(challenge.support_allies[1].primary_gun.gun_data.fire_interval == 1.24)
	assert(challenge.support_allies[1].primary_gun.gun_data.projectile_speed == 6000.0)
	assert(challenge.support_allies[1].primary_gun.projectile_pierces_enemies)
	assert(challenge.support_allies[1].primary_gun.projectile_instant_distance == 2400.0)
	assert(challenge.support_allies[1].primary_gun.gun_data.projectile_visual_scale == 13.0)
	assert(challenge.support_allies[1].primary_gun.shot_animation_duration == 0.55)
	assert(not challenge.support_allies[1].primary_gun.projectile_visible)
	assert(not challenge.support_allies[1].primary_gun.use_laser_sound)
	assert(challenge.support_allies[1].primary_gun.fire_sound_override != null)
	assert((challenge.support_allies[1].get_node("Visual") as Sprite2D).scale.is_equal_approx(
		Vector2.ONE * 1.5
	))
	challenge.support_allies[1].controls_enabled = false
	challenge.field_shop._input(p_event)
	assert(not paused and not challenge.field_shop.is_open)
	var guard_ally := challenge.support_allies[0]
	var guard_attacker := challenge.living_enemies[0]
	guard_ally.global_position = Vector2(500, 700)
	guard_ally.facing = 1.0
	guard_ally.melee_weapon.set_blocking(true)
	guard_attacker.global_position = Vector2(700, 700)
	guard_attacker.controls_enabled = false
	var guard_health_before := guard_ally.health.current_health
	var melee_test_damage := DamageInfo.create(guard_attacker, 20.0)
	assert(guard_ally.receive_damage(melee_test_damage))
	assert(guard_ally.health.current_health == guard_health_before - 2.0)
	guard_ally.health.reset_full()
	guard_ally.controls_enabled = true
	var guard_controller := guard_ally.controller as ChallengeSupportController
	guard_controller._dragon_cooldown_remaining = 999.0
	guard_ally.velocity = Vector2.ZERO
	guard_attacker.velocity = Vector2.ZERO
	for other_enemy in challenge.living_enemies:
		if other_enemy != guard_attacker:
			other_enemy.controls_enabled = false
	for _frame in 2:
		await physics_frame
	var reflected_target_health := guard_attacker.health.current_health
	var reflected_bullet := BULLET_SCENE.instantiate() as Bullet
	challenge.get_node("Projectiles").add_child(reflected_bullet)
	reflected_bullet.global_position = Vector2(
		590,
		(guard_ally.global_position.y + guard_attacker.global_position.y) * 0.5 + 9.0
	)
	reflected_bullet.configure(guard_attacker, Vector2.LEFT, 900.0, 13.0, 1.0)
	guard_controller._incoming_projectile = reflected_bullet
	guard_controller._guard_decisions[reflected_bullet.get_instance_id()] = true
	for _frame in 30:
		await physics_frame
	assert(guard_ally.health.current_health == guard_ally.health.max_health, \
		"guard health=%s/%s blocking=%s bullet_valid=%s" % [
			guard_ally.health.current_health,
			guard_ally.health.max_health,
			guard_ally.melee_weapon.is_blocking(),
			is_instance_valid(reflected_bullet),
		])
	assert(guard_attacker.health.current_health < reflected_target_health, \
		"reflected target health=%s target_pos=%s target_hurtbox=%s bullet_valid=%s bullet_pos=%s direction=%s excludes=%s source=%s" % [
			guard_attacker.health.current_health,
			guard_attacker.global_position,
			guard_attacker.hurtbox.get_rid(),
			is_instance_valid(reflected_bullet),
			reflected_bullet.global_position if is_instance_valid(reflected_bullet) else Vector2.ZERO,
			reflected_bullet.direction if is_instance_valid(reflected_bullet) else Vector2.ZERO,
			reflected_bullet._team_exclusions if is_instance_valid(reflected_bullet) else [],
			reflected_bullet.source_actor.display_name if is_instance_valid(reflected_bullet) \
				and reflected_bullet.source_actor != null else "none",
		]
	)
	guard_ally.controls_enabled = false
	guard_ally.melee_weapon.set_blocking(false)
	assert(challenge.purchase_support() == &"full")
	for ally in challenge.support_allies:
		ally.controls_enabled = false
	var cannoneer_ally := challenge.support_allies[1]
	assert(cannoneer_ally.primary_gun.request_primary_attack(Vector2.UP))
	for _frame in 21:
		await physics_frame
	var cannoneer_visual := cannoneer_ally.get_node("Visual") as CombatantVisual
	assert(cannoneer_visual.current_animation == &"enemy_attack")
	assert(cannoneer_visual.frame >= 4)
	assert(cannoneer_visual.hframes == 6)
	assert(cannoneer_visual.texture.resource_path.ends_with("chinese_street_bosses/2/Attack2.png"))
	assert(cannoneer_visual.get_node_or_null("LaserExtension") != null)
	assert(cannoneer_visual.laser_extension.visible)
	assert(cannoneer_visual.laser_extension.points[0].distance_to(
		cannoneer_visual.laser_extension.points[1]
	) >= 1500.0)
	assert(cannoneer_ally.primary_gun.projectile_spawn_offset_override == Vector2(10.0, -0.75))
	var cannon_target_a := _spawn_test_enemy(challenge, Vector2(470, 400))
	var cannon_target_b := _spawn_test_enemy(challenge, Vector2(640, 400))
	cannoneer_ally.global_position = Vector2(300, 400)
	await physics_frame
	var cannon_target_a_before := cannon_target_a.health.current_health
	var cannon_target_b_before := cannon_target_b.health.current_health
	cannoneer_ally.primary_gun.reset_state()
	assert(cannoneer_ally.primary_gun.request_primary_attack(Vector2.RIGHT))
	for _frame in 18:
		await physics_frame
	assert(cannon_target_a.health.current_health == cannon_target_a_before - 200.0)
	assert(cannon_target_b.health.current_health == cannon_target_b_before - 200.0)
	cannon_target_a.queue_free()
	cannon_target_b.queue_free()
	await process_frame
	var friendly_ally := challenge.support_allies[0]
	var bullet_target := _spawn_test_enemy(challenge, Vector2(500, 700))
	friendly_ally.global_position = Vector2(380, 700)
	var ally_health_before := friendly_ally.health.current_health
	var target_health_before := bullet_target.health.current_health
	var friendly_pass_bullet := BULLET_SCENE.instantiate() as Bullet
	challenge.get_node("Projectiles").add_child(friendly_pass_bullet)
	friendly_pass_bullet.global_position = Vector2(300, 709)
	friendly_pass_bullet.configure(challenge.player, Vector2.RIGHT, 900.0, 10.0, 1.0)
	for _frame in 20:
		await physics_frame
	assert(friendly_ally.health.current_health == ally_health_before)
	assert(bullet_target.health.current_health < target_health_before)
	bullet_target.queue_free()
	await process_frame
	var expected_credits := credits_before + support_credit_grant \
		- challenge.SUPPORT_SAMURAI_COST - challenge.SUPPORT_CANNONEER_COST \
		- int(profile.get_weapon("ak47").price)
	# Support/projectile checks above may legitimately kill an early-wave enemy.
	var expected_bounty := challenge.run_bounty_earned

	for expected_wave in range(2, 18):
		expected_bounty += _get_current_bounty(challenge)
		_kill_current_enemies(challenge)
		challenge.next_wave_remaining = 0.0
		await process_frame
		await physics_frame
		assert(challenge.current_wave == expected_wave)
		assert(challenge.living_enemies.size() == challenge.WAVE_COUNTS[expected_wave - 1] \
			+ challenge._get_crimson_walker_count(expected_wave))
		assert(challenge.living_enemies[0].enemy_visual_profile == "city_%d" % (4 + posmod(expected_wave - 1, 3)))
		if expected_wave >= 10:
			var elite := challenge.living_enemies[-1]
			assert(elite.enemy_visual_profile == "robot_boss_3")
			assert(elite.display_name == root.get_node("GameSettings").text("challenge_elite_crimson_walker"))
			assert(elite.health.max_health == challenge.CRIMSON_WALKER_HEALTH)
			assert(int(elite.get_meta("kill_bounty")) == challenge.CRIMSON_WALKER_BOUNTY)
			assert(elite.current_weapon_index == 0)
			assert(not elite.primary_gun.projectile_visible)
		assert(profile.credits == expected_credits + expected_bounty, \
			"wave=%d credits=%d expected=%d run_bounty=%d expected_bounty=%d" % [
				expected_wave, profile.credits, expected_credits + expected_bounty,
				challenge.run_bounty_earned, expected_bounty,
		])
	guard_ally.melee_weapon.set_blocking(false)

	expected_bounty += _get_current_bounty(challenge)
	_kill_current_enemies(challenge)
	challenge.next_wave_remaining = 0.0
	await process_frame
	await physics_frame
	assert(challenge.challenge_state == ChallengeMatch.ChallengeState.BOSS)
	assert(challenge._pending_music_source.resource_path.ends_with("challenge_boss.mp3"))
	challenge._update_battle_music(1.0)
	assert(challenge._active_music_source.resource_path.ends_with("challenge_boss.mp3"))
	assert(challenge.boss != null)
	assert(challenge.boss.enemy_visual_profile == "antagonist_2")
	assert(challenge.boss.display_name == root.get_node("GameSettings").text("challenge_boss_name"))
	assert((challenge.boss.get_node("Visual") as Sprite2D).position.y == -22.0)
	assert(challenge.boss.health.max_health == 3600.0)
	assert(challenge.boss.primary_gun.gun_data.base_damage == 48.0)
	assert(challenge.boss.primary_gun.projectile_texture_override != null)
	assert(challenge.boss.primary_gun.fire_sound_override != null)
	assert((challenge.boss.get_node("Visual") as Sprite2D).texture.get_height() == 96)
	assert((challenge.boss.get_node("Visual") as Sprite2D).texture.resource_path.ends_with(
		"craftpix/enemies/antagonist/2/Idle.png"
	))
	var boss_damage := DamageInfo.create(challenge.player, 1.0)
	assert(challenge.boss.receive_damage(boss_damage))
	assert(challenge.boss.feedback.last_effect_kind == &"damage")
	challenge.boss.force_environment_death(challenge.player)
	expected_bounty += challenge.BOSS_BOUNTY
	await process_frame
	assert(challenge.challenge_state == ChallengeMatch.ChallengeState.WON)
	assert(challenge.result_panel.visible)
	assert(challenge.run_bounty_earned == expected_bounty)
	assert(profile.credits == expected_credits + expected_bounty)
	print("Challenge smoke test passed: medkit, typed support, elite scaling, 17 rooms, and round-18 boss victory.")
	quit()

func _spawn_test_enemy(challenge: ChallengeMatch, spawn_position: Vector2) -> Combatant:
	var enemy := COMBATANT_SCENE.instantiate() as Combatant
	enemy.team_id = 1
	enemy.controls_enabled = false
	enemy.enemy_visual_profile = "city_4"
	enemy.position = spawn_position
	challenge.get_node("Combatants").add_child(enemy)
	enemy.health.max_health = 300.0
	enemy.health.reset_full()
	enemy.set_physics_process(false)
	return enemy

func _kill_current_enemies(challenge: ChallengeMatch) -> void:
	for enemy in challenge.living_enemies.duplicate():
		(enemy as Combatant).force_environment_death(challenge.player)

func _get_current_bounty(challenge: ChallengeMatch) -> int:
	var total := 0
	for enemy in challenge.living_enemies:
		total += int(enemy.get_meta(
			"kill_bounty",
			challenge.MINION_BOUNTY_BASE + challenge.current_wave * challenge.MINION_BOUNTY_PER_WAVE
		))
	return total
