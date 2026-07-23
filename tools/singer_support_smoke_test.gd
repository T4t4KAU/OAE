extends SceneTree

const CHALLENGE_SCENE := preload("res://game/challenge/challenge_match.tscn")
const SINGER_CONTROLLER := preload("res://game/challenge/singer_support_controller.gd")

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
	challenge._spawn_support_ally("singer")
	await physics_frame
	var singer := challenge.support_allies[-1]
	assert(singer.enemy_visual_profile == "chinese_boss_3")
	assert(singer.controller.get_script() == SINGER_CONTROLLER)
	assert(singer.health.max_health == 700.0)
	assert(singer.flight_enabled)
	assert(singer.hover_flight_enabled)
	assert(is_equal_approx(singer.flight_speed, 220.0))
	assert(is_equal_approx(singer.flight_descent_speed, 110.0))
	assert(is_equal_approx(singer.world_health_bar_y, -88.0))
	assert(singer.primary_gun.gun_data.base_damage == 20.0)
	assert(singer.primary_gun.gun_data.automatic)
	assert(singer.primary_gun.gun_data.fire_interval >= 1.0 / 3.0)
	assert(singer.primary_gun.gun_data.fire_interval < 0.35)
	assert(singer.primary_gun.projectile_texture_override.resource_path.ends_with(
		"laser_bullets_pack_66/Laser Sprites/07.png"
	))
	assert(is_equal_approx(singer.primary_gun.gun_data.projectile_visual_scale, 0.10))
	assert(singer.primary_gun.projectile_hframes_override == 1)
	assert(is_zero_approx(singer.primary_gun.projectile_animation_fps_override))
	assert(singer.primary_gun.projectile_damage_type == &"energy")
	assert(singer.primary_gun.fire_sound_override == challenge.SINGER_FIRE_SOUND)
	var platform_exceptions := singer.get_collision_exceptions()
	for map_child in challenge.challenge_map.get_children():
		if map_child is StaticBody2D and map_child.get_meta("one_way", false):
			assert(map_child in platform_exceptions)
	# Enemy flight stays disabled; hover is support-only.
	for enemy in challenge.living_enemies:
		assert(not enemy.flight_enabled)
		assert(not enemy.hover_flight_enabled)
		enemy.controls_enabled = false

	var visual := singer.get_node("Visual") as CombatantVisual
	for animation_name in [
		&"enemy_idle", &"enemy_walk", &"enemy_hurt", &"enemy_death",
		&"enemy_attack_1_1", &"enemy_attack_1_2", &"enemy_attack_1_3",
		&"enemy_attack_2_1", &"enemy_attack_2_2", &"enemy_attack_2_3",
		&"enemy_attack_3", &"enemy_attack_4", &"enemy_special",
	]:
		var animation_texture := visual._get_enemy_texture(animation_name)
		assert(animation_texture != null, "missing singer animation %s" % animation_name)
		assert(animation_texture.get_height() == 72)

	singer.controls_enabled = false
	singer.primary_gun.reset_state()
	var hover_command := CombatCommand.new()
	var start_y := singer.global_position.y
	hover_command.vertical_move_axis = -1.0
	for _frame in 20:
		singer.movement.apply(singer, hover_command, 1.0 / 60.0)
	assert(singer.global_position.y < start_y - 20.0)
	await physics_frame
	assert(visual.current_animation == &"enemy_special")
	hover_command.vertical_move_axis = 0.0
	for _frame in 30:
		singer.movement.apply(singer, hover_command, 1.0 / 60.0)
	assert(absf(singer.velocity.y) < 1.0)
	var held_y := singer.global_position.y
	for _frame in 20:
		singer.movement.apply(singer, hover_command, 1.0 / 60.0)
	assert(absf(singer.global_position.y - held_y) < 1.0)
	for _frame in 42:
		await physics_frame
	assert(visual.current_animation == &"enemy_idle")
	hover_command.vertical_move_axis = 1.0
	for _frame in 20:
		singer.movement.apply(singer, hover_command, 1.0 / 60.0)
	assert(singer.global_position.y > held_y + 10.0)
	assert(singer.velocity.y <= singer.flight_descent_speed + 0.1)

	# Player healing has absolute priority, including outside combat. A more
	# heavily wounded teammate must wait until the player's next pulse is done.
	challenge._spawn_support_ally("rifle")
	await physics_frame
	var wounded_ally := challenge.support_allies[-1]
	wounded_ally.controls_enabled = false
	wounded_ally.health.apply_damage(100.0)
	var wounded_ally_health := wounded_ally.health.current_health
	challenge.player.health.apply_damage(100.0)
	singer.controls_enabled = true
	singer.global_position = challenge.player.global_position + Vector2(0.0, -300.0)
	singer.velocity = Vector2.ZERO
	# No remote healing: she must first descend into the tight support zone.
	for _frame in 20:
		await physics_frame
	assert(challenge.player.health.current_health == challenge.player.health.max_health - 100.0)
	assert(wounded_ally.health.current_health == wounded_ally_health)
	var player_healed_first := false
	for _frame in 240:
		await physics_frame
		if challenge.player.health.current_health == challenge.player.health.max_health:
			player_healed_first = wounded_ally.health.current_health == wounded_ally_health
			break
	assert(player_healed_first, \
		"singer did not prioritize player healing: singer=%s velocity=%s target=%s mode=%s locked=%s player_health=%.1f ally_health=%.1f" % [
			singer.global_position,
			singer.velocity,
			singer.controller._target.global_position if singer.controller._target != null else Vector2.ZERO,
			singer.controller.get_beam_mode(),
			singer.controller.is_energy_target_locked(),
			challenge.player.health.current_health,
			wounded_ally.health.current_health,
		])
	var singer_controller = singer.controller

	# Once the player is full, the singer must select and heal a wounded support
	# ally rather than staying idle or switching to an enemy.
	singer.global_position = wounded_ally.global_position + Vector2(0.0, -145.0)
	singer.velocity = Vector2.ZERO
	for _frame in 240:
		await physics_frame
		if wounded_ally.health.current_health > wounded_ally_health:
			break
	assert(wounded_ally.health.current_health == wounded_ally_health + 100.0, \
		"singer did not heal an injured teammate")

	# A team-0 ally below a one-way roof must remain reachable. This reproduces
	# the in-game failure where the singer visibly hovered on the upper platform
	# but never entered the small pulse lock above the wounded teammate.
	wounded_ally.health.apply_damage(100.0)
	var health_before_roof_heal := wounded_ally.health.current_health
	wounded_ally.global_position = Vector2(1000.0, 700.0)
	wounded_ally.velocity = Vector2.ZERO
	singer.global_position = Vector2(1000.0, 450.0)
	singer.velocity = Vector2.ZERO
	singer.controls_enabled = true
	singer_controller.force_target_for_test(
		wounded_ally,
		SINGER_CONTROLLER.BeamMode.HEAL
	)
	for _frame in 300:
		await physics_frame
		if wounded_ally.health.current_health > health_before_roof_heal:
			break
	assert(singer.global_position.y > 520.0, \
		"singer did not descend through the one-way roof toward a team-0 ally")
	assert(wounded_ally.health.current_health == health_before_roof_heal + 100.0, \
		"singer failed to heal a team-0 ally below a one-way roof")

	challenge.player.health.apply_damage(200.0)
	wounded_ally.health.reset_full()
	wounded_ally.health.apply_damage(100.0)
	wounded_ally.global_position = challenge.player.global_position + Vector2(30.0, 0.0)
	wounded_ally.velocity = Vector2.ZERO
	wounded_ally.controls_enabled = false
	var nearby_ally_health_before := wounded_ally.health.current_health
	singer.controls_enabled = false
	singer.global_position = challenge.player.global_position + Vector2(0.0, -145.0)
	var jet_audio := singer.get_node("SingerJetAudio") as AudioStreamPlayer2D
	assert(jet_audio != null)
	assert(jet_audio.stream == SINGER_CONTROLLER.JET_SOUND)
	var jet_count_before_heal: int = singer_controller.get_jet_sound_play_count_for_test()
	singer_controller.force_target_for_test(
		challenge.player,
		SINGER_CONTROLLER.BeamMode.HEAL
	)
	assert(singer_controller._is_combatant_in_energy_range(wounded_ally), \
		"nearby ally unexpectedly outside singer pulse: singer=%s ally=%s offset=%s" % [
			singer.global_position,
			wounded_ally.global_position,
			wounded_ally.global_position + Vector2(0.0, -145.0) - singer.global_position,
		])
	for _frame in 20:
		await physics_frame
	assert(challenge.player.health.current_health == 300.0)
	var saw_beam_extension := false
	for _frame in 20:
		await physics_frame
		if visual.singer_beam_extension.visible:
			saw_beam_extension = true
			break
	assert(saw_beam_extension)
	assert(visual.singer_beam_extension != null)
	assert(visual.singer_beam_extension.visible)
	assert(visual.singer_beam_extension.hframes == 4)
	var flame_image := visual.singer_beam_extension.texture.get_image()
	assert(flame_image != null and flame_image.get_width() == 124)
	assert(flame_image.get_height() == 30)
	# Every source-derived flame frame must have transparent lower corners and
	# an opaque attachment row, proving it is tapered rather than rectangular.
	for flame_frame in 4:
		var frame_left := flame_frame * 31
		assert(flame_image.get_pixel(frame_left, 0).a > 0.01)
		assert(flame_image.get_pixel(frame_left, 29).a <= 0.01)
		assert(flame_image.get_pixel(frame_left + 30, 29).a <= 0.01)
	for _frame in 20:
		await physics_frame
		if challenge.player.health.current_health >= 400.0:
			break
	assert(challenge.player.health.current_health == 400.0)
	assert(wounded_ally.health.current_health == nearby_ally_health_before + 100.0, \
		"area heal missed ally: before=%.1f after=%.1f singer=%s ally=%s mode=%s locked=%s" % [
			nearby_ally_health_before,
			wounded_ally.health.current_health,
			singer.global_position,
			wounded_ally.global_position,
			singer_controller.get_beam_mode(),
			singer_controller.is_energy_target_locked(),
		])
	assert(singer_controller.get_jet_sound_play_count_for_test() == jet_count_before_heal + 1)
	for _frame in 40:
		await physics_frame
		if visual.current_animation == &"enemy_idle":
			break
	assert(visual.current_animation == &"enemy_idle")

	var damage_target := challenge.living_enemies[0]
	damage_target.controls_enabled = false
	damage_target.health.max_health = 500.0
	damage_target.health.reset_full()
	challenge.player.health.reset_full()
	wounded_ally.health.reset_full()
	# Damage also requires overhead alignment; being too high must not hurt.
	singer.global_position = damage_target.global_position + Vector2(0.0, -300.0)
	singer_controller.force_target_for_test(
		damage_target,
		SINGER_CONTROLLER.BeamMode.DAMAGE
	)
	var jet_count_before_damage: int = singer_controller.get_jet_sound_play_count_for_test()
	for _frame in 20:
		await physics_frame
	assert(damage_target.health.current_health == 500.0)
	assert(singer_controller.get_jet_sound_play_count_for_test() == jet_count_before_damage)
	singer.global_position = damage_target.global_position + Vector2(0.0, -145.0)
	singer.velocity = Vector2.ZERO
	singer_controller.force_target_for_test(
		damage_target,
		SINGER_CONTROLLER.BeamMode.DAMAGE
	)
	for _frame in 40:
		await physics_frame
		if damage_target.health.current_health < 500.0:
			break
	assert(damage_target.health.current_health == 400.0)
	assert(singer_controller.get_jet_sound_play_count_for_test() == jet_count_before_damage + 1)
	assert(visual.current_animation != &"enemy_attack_4")

	# Airborne enemies are engaged on their exact horizontal line using the
	# supplied four-frame Attack1_1 strip and compact cyan laser projectile.
	damage_target.health.reset_full()
	damage_target.flight_enabled = true
	singer.controls_enabled = false
	singer.global_position = Vector2(760.0, 390.0)
	damage_target.global_position = Vector2(1060.0, 390.0)
	singer.velocity = Vector2.ZERO
	damage_target.velocity = Vector2.ZERO
	singer.primary_gun.reset_state()
	singer_controller.force_target_for_test(
		damage_target,
		SINGER_CONTROLLER.BeamMode.SHOOT
	)
	var shoot_command := singer_controller.get_command(singer)
	assert(shoot_command.primary_attack_pressed)
	assert(is_zero_approx(shoot_command.aim_direction.y))
	assert(singer.primary_gun.request_primary_attack(shoot_command.aim_direction))
	await physics_frame
	assert(visual.current_animation == &"enemy_attack_1_1")
	assert(visual.texture.resource_path.ends_with(
		"chinese_street_bosses/3/Attack1_1.png"
	))
	assert(visual.hframes == 4)
	var singer_projectile: Bullet
	for projectile in Bullet.get_active_projectiles():
		if projectile.source_actor == singer:
			singer_projectile = projectile
			break
	assert(singer_projectile != null)
	assert(singer_projectile.visual.texture.resource_path.ends_with(
		"laser_bullets_pack_66/Laser Sprites/07.png"
	))
	assert(singer_projectile.visual.hframes == 1)
	assert(singer_projectile.visual.scale.is_equal_approx(Vector2.ONE * 0.10))
	for _frame in 40:
		await physics_frame
		if damage_target.health.current_health < damage_target.health.max_health:
			break
	assert(damage_target.health.current_health == damage_target.health.max_health - 20.0)

	print("Singer support smoke test passed: roof-proof healing, smooth hover, and authored 20-damage horizontal shots.")
	challenge.queue_free()
	await process_frame
	quit()
