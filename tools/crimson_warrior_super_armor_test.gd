extends SceneTree

const COMBATANT_SCENE := preload("res://game/combatants/combatant.tscn")
const WARRIOR_CONTROLLER := preload("res://game/challenge/crimson_warrior_controller.gd")

var _host: Node2D
var _attacker: Combatant
var _warrior: Combatant
var _controller: CrimsonWarriorController

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	_host = Node2D.new()
	root.add_child(_host)
	current_scene = _host
	_attacker = _spawn_combatant(0, Vector2(200.0, 400.0))
	_attacker.health.max_health = 1000.0
	_attacker.health.reset_full()
	_warrior = _spawn_combatant(1, Vector2(700.0, 400.0))
	_warrior.enemy_visual_profile = "robot_boss_1"
	_warrior.health.max_health = 5000.0
	_warrior.health.reset_full()
	_controller = WARRIOR_CONTROLLER.new() as CrimsonWarriorController
	_controller.super_armor_chance = 0.0
	_warrior.set_controller(_controller)
	assert(_warrior.movement.max_speed == 340.0)
	assert(_warrior.movement.maximum_jump_velocity == -980.0)

	# Nine hits in the same three-second window are not enough.
	for _hit in 9:
		assert(_deal_test_hit())
	assert(not _controller.is_super_armor_active())
	assert(not _controller.has_retaliation_laser_pending())

	# The tenth hit activates armor before knockback/stagger are applied.
	_warrior.velocity = Vector2.ZERO
	assert(_deal_test_hit())
	assert(_controller.is_super_armor_active())
	assert(_warrior.knockback_immunity_override)
	assert(_warrior.velocity.is_zero_approx())
	_warrior.apply_recoil_stagger(0.8, Vector2(600.0, -250.0))
	assert(_warrior.velocity.is_zero_approx())
	assert(_controller.has_retaliation_laser_pending())
	assert(_warrior.has_meta("super_armor_active"))

	# The queued retaliation takes priority over the normal cooldown/attack table.
	var attacker_health_before := _attacker.health.current_health
	_controller.get_command(_warrior)
	assert(_controller.current_attack == CrimsonWarriorController.AttackMode.SCREEN_LASER)
	_warrior.facing = -1.0
	var warrior_visual := _warrior.get_node("Visual") as CombatantVisual
	warrior_visual._setup_cannoneer_laser_extension()
	warrior_visual._set_animation(&"enemy_attack_4")
	warrior_visual._animation_elapsed = 0.34
	warrior_visual._update_frame()
	warrior_visual._update_cannoneer_laser_extension()
	assert(not warrior_visual.laser_extension.visible)
	assert(warrior_visual.crimson_laser_effect != null)
	assert(warrior_visual.crimson_laser_effect.visible)
	assert(warrior_visual.crimson_laser_effect.texture.resource_path.ends_with(
		"laser_shot_assets/LaserShot.png"
	))
	assert(warrior_visual.crimson_laser_effect.hframes == 7)
	assert(warrior_visual.crimson_laser_tail != null)
	assert(warrior_visual.crimson_laser_tail_texture != null)
	assert(warrior_visual.get_node_or_null("CrimsonUltimateLaserBlendEffect") == null)
	assert(warrior_visual.CRIMSON_LASER_STARTUP_SEQUENCE == [0, 1, 2])
	assert(warrior_visual.CRIMSON_LASER_ACTIVE_SEQUENCE == [3, 4, 5, 6])
	assert(is_equal_approx(warrior_visual.CRIMSON_LASER_STARTUP_FRAME_DURATION, 0.035))
	assert(is_equal_approx(warrior_visual.CRIMSON_LASER_ACTIVE_FRAME_DURATION, 0.10))
	# The first three GIF cells appear once for 35 ms each. Cells 3–6 retain
	# their authored 100 ms cadence and loop without returning to the thin beam.
	var expected_timeline := [
		[0.000, 0],
		[0.036, 1],
		[0.071, 2],
		[0.106, 3],
		[0.206, 4],
		[0.306, 5],
		[0.406, 6],
		[0.506, 3],
		[0.906, 3],
	]
	for timeline_entry in expected_timeline:
		warrior_visual._animation_elapsed = warrior_visual.CRIMSON_LASER_EFFECT_START_TIME \
			+ float(timeline_entry[0])
		warrior_visual._update_crimson_laser_effect(-1.0, -900.0, 11.0, true)
		assert(warrior_visual.crimson_laser_effect.frame == int(timeline_entry[1]))
		assert(is_equal_approx(warrior_visual.crimson_laser_effect.scale.x, 1.0))
		assert(is_equal_approx(warrior_visual.crimson_laser_effect.self_modulate.a, 1.0))
		assert(not warrior_visual.laser_extension.visible)
		assert(warrior_visual.crimson_laser_tail.visible)
		assert(warrior_visual.crimson_laser_tail.scale.x > 200.0)
		assert(warrior_visual.crimson_laser_tail_texture.gradient.colors[0].a == 0.0)
		assert(warrior_visual.crimson_laser_tail_texture.gradient.colors[4].r > 0.8)
	var laser_sound_count := _warrior.feedback.action_sound_play_count
	_controller._elapsed = 0.82
	_controller._resolve_timed_events()
	assert(_warrior.feedback.action_sound_play_count == laser_sound_count)
	assert(_warrior.feedback.action_audio.stream.resource_path.ends_with(
		"Futuristic_laser_rif_ (2).wav"
	))
	assert(is_equal_approx(_warrior.feedback.action_audio.volume_db, 1.0))
	assert(is_equal_approx(attacker_health_before - _attacker.health.current_health, 140.0))
	assert(_controller.last_damage_dealt >= 140.0)
	assert(_attacker.feedback.last_effect_kind == &"crimson_laser_explosion")
	var explosion := _host.get_node_or_null("CombatEffect_crimson_laser_explosion") as AnimatedSprite2D
	assert(explosion != null)
	assert(explosion.sprite_frames.get_frame_count(&"play") == 8)
	assert(explosion.scale.is_equal_approx(Vector2.ONE * 0.72))
	assert(_attacker.feedback.impact_audio.stream.resource_path.ends_with("v40_deep_boom.mp3"))
	assert(_attacker.feedback.impact_audio.playing)

	# A missed melee action still owns one authored sword whoosh. Attack audio
	# must not depend on whether the damage query happened to find a target.
	_attacker.global_position = Vector2(-500.0, 400.0)
	_warrior.facing = 1.0
	var melee_sound_count := _warrior.feedback.action_sound_play_count
	_controller.force_attack_for_test(CrimsonWarriorController.AttackMode.CHAINSAW)
	_controller._elapsed = 0.34
	_controller._resolve_timed_events()
	assert(_controller.last_damage_dealt == 0.0)
	assert(_warrior.feedback.action_sound_play_count == melee_sound_count + 1)
	assert(_warrior.feedback.action_audio.stream.resource_path.ends_with("sword_whoosh_03.wav"))
	assert(is_equal_approx(_warrior.feedback.action_audio.volume_db, 5.0))

	# A separate warrior with 100% configured chance proves a random armor entry
	# also suppresses the triggering hit's knockback without queuing retaliation.
	var random_warrior := _spawn_combatant(1, Vector2(950.0, 400.0))
	random_warrior.health.max_health = 5000.0
	random_warrior.health.reset_full()
	var random_controller := WARRIOR_CONTROLLER.new() as CrimsonWarriorController
	random_controller.super_armor_chance = 1.0
	random_warrior.set_controller(random_controller)
	var random_hit := DamageInfo.create(_attacker, 1.0, Vector2(900.0, -300.0), 0.8)
	assert(random_warrior.receive_damage(random_hit))
	assert(random_controller.is_super_armor_active())
	assert(random_warrior.velocity.is_zero_approx())
	assert(not random_controller.has_retaliation_laser_pending())

	# Hits outside one three-second window do not accumulate toward retaliation.
	var spaced_warrior := _spawn_combatant(1, Vector2(1150.0, 400.0))
	spaced_warrior.health.max_health = 5000.0
	spaced_warrior.health.reset_full()
	var spaced_controller := WARRIOR_CONTROLLER.new() as CrimsonWarriorController
	spaced_controller.super_armor_chance = 0.0
	spaced_warrior.set_controller(spaced_controller)
	for _hit in 9:
		var spaced_hit := DamageInfo.create(_attacker, 1.0)
		assert(spaced_warrior.receive_damage(spaced_hit))
	spaced_controller._physics_process(3.01)
	assert(spaced_warrior.receive_damage(DamageInfo.create(_attacker, 1.0)))
	assert(not spaced_controller.is_super_armor_active())
	assert(not spaced_controller.has_retaliation_laser_pending())

	print("Crimson warrior super armor test passed: 10 hits/3s, knockback immunity, random armor, and 140-damage full-screen retaliation laser.")
	_host.queue_free()
	await process_frame
	quit()

func _spawn_combatant(team: int, spawn_at: Vector2) -> Combatant:
	var actor := COMBATANT_SCENE.instantiate() as Combatant
	actor.team_id = team
	actor.global_position = spawn_at
	actor.controls_enabled = false
	_host.add_child(actor)
	return actor

func _deal_test_hit() -> bool:
	var info := DamageInfo.create(_attacker, 1.0, Vector2(90.0, -20.0), 0.1)
	return _warrior.receive_damage(info)
