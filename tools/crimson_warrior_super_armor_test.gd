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
	assert(warrior_visual.laser_extension.visible)
	assert(warrior_visual.laser_extension.width == 9.0)
	_controller._elapsed = 0.82
	_controller._resolve_timed_events()
	assert(is_equal_approx(attacker_health_before - _attacker.health.current_health, 140.0))
	assert(_controller.last_damage_dealt >= 140.0)
	assert(_attacker.feedback.last_effect_kind == &"crimson_laser_explosion")
	var explosion := _host.get_node_or_null("CombatEffect_crimson_laser_explosion") as AnimatedSprite2D
	assert(explosion != null)
	assert(explosion.sprite_frames.get_frame_count(&"play") == 8)
	assert(explosion.scale.is_equal_approx(Vector2.ONE * 0.72))
	assert(_attacker.feedback.impact_audio.stream.resource_path.ends_with("v40_deep_boom.mp3"))
	assert(_attacker.feedback.impact_audio.playing)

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
