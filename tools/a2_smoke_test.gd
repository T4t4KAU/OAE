extends SceneTree

class HoldBlockController extends ControllerBase:
	func get_command(_combatant: Combatant) -> CombatCommand:
		var command := _reusable_command.reset()
		command.block_held = true
		return command

const MATCH_SCENE := preload("res://game/arena/arena_match.tscn")

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var arena := MATCH_SCENE.instantiate()
	arena.rules = arena.rules.duplicate()
	arena.rules.countdown_duration = 0.0
	root.add_child(arena)
	for _frame in 3:
		await physics_frame

	var attacker: Combatant = arena.combatants[0]
	var victim: Combatant = arena.combatants[1]
	arena.set_process(false)
	for combatant in arena.combatants:
		combatant.controls_enabled = false
		combatant.weapon_switch_remaining = 0.0
		combatant._equip_weapon_immediate(2)
		combatant.melee_weapon.reset_state()
	for projectile in get_nodes_in_group("projectiles"):
		projectile.queue_free()
	attacker.global_position = Vector2(500, 530)
	victim.global_position = Vector2(555, 530)
	attacker.facing = 1.0
	victim.facing = -1.0
	attacker.velocity = Vector2.ZERO
	victim.velocity = Vector2.ZERO
	for _frame in 15:
		await physics_frame
	victim.health.reset_full()

	if not attacker.melee_weapon.request_primary_attack():
		_fail("Ready weapon rejected a light attack")
		return
	for _frame in 40:
		await physics_frame
	var expected_health := victim.health.max_health - attacker.melee_weapon.data.base_damage
	if not is_equal_approx(victim.health.current_health, expected_health):
		_fail("One swing did not apply exactly one data-driven hit (health %.1f, expected %.1f, attacker %s, victim %s)" % [
			victim.health.current_health,
			expected_health,
			attacker.global_position,
			victim.global_position,
		])
		return

	victim.reset_to_spawn(Vector2(555, 530))
	victim.facing = -1.0
	victim.set_controller(HoldBlockController.new())
	victim.controls_enabled = true
	attacker.global_position = Vector2(500, 530)
	attacker.facing = 1.0
	for _frame in 15:
		await physics_frame
	attacker.melee_weapon.request_primary_attack()
	for _frame in 40:
		await physics_frame
	var blocked_damage := attacker.melee_weapon.data.base_damage * attacker.melee_weapon.data.block_damage_multiplier
	if not is_equal_approx(victim.health.current_health, victim.health.max_health - blocked_damage):
		_fail("Front-facing block did not reduce sword damage")
		return

	victim.reset_to_spawn(Vector2(555, 530))
	victim.facing = 1.0
	victim.controls_enabled = true
	attacker.global_position = Vector2(500, 530)
	attacker.facing = 1.0
	for _frame in 15:
		await physics_frame
	attacker.melee_weapon.request_primary_attack()
	for _frame in 40:
		await physics_frame
	if not is_equal_approx(victim.health.current_health, victim.health.max_health - attacker.melee_weapon.data.base_damage):
		_fail("Back attack was incorrectly reduced by block")
		return

	print("A2 smoke test passed: light attack, single-hit guard, front block, and back attack.")
	quit()

func _fail(message: String) -> void:
	push_error("A2 smoke test failed: %s" % message)
	quit(1)
