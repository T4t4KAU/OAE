extends SceneTree

class IdleController extends ControllerBase:
	func get_command(_combatant: Combatant) -> CombatCommand:
		return CombatCommand.new()

class HoldBlockController extends ControllerBase:
	func get_command(_combatant: Combatant) -> CombatCommand:
		var command := CombatCommand.new()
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
	var defender: Combatant = arena.combatants[1]
	for combatant in arena.combatants:
		combatant.controls_enabled = false
		combatant.weapon_switch_remaining = 0.0
		combatant._equip_weapon_immediate(2)
	attacker.global_position = Vector2(500, 530)
	defender.global_position = Vector2(555, 530)
	attacker.facing = 1.0
	defender.facing = -1.0
	defender.set_controller(IdleController.new())
	defender.controls_enabled = true
	for _frame in 15:
		await physics_frame

	if not attacker.melee_weapon.request_primary_attack():
		_fail("Attacker could not begin the parry test swing")
		return
	# Enter guard late in the attack windup so the active hit lands in the 0.14 s window.
	for _frame in 5:
		await physics_frame
	defender.set_controller(HoldBlockController.new())
	for _frame in 12:
		await physics_frame

	if defender.health.current_health != defender.health.max_health:
		_fail("Perfect guard did not negate all damage")
		return
	if not defender.melee_weapon.has_counter_opportunity():
		_fail("Perfect guard did not open a counter opportunity")
		return
	if not attacker.is_in_hitstun() or attacker.melee_weapon.is_attacking():
		_fail("Parried attacker was not interrupted and staggered")
		return

	attacker.global_position = Vector2(500, defender.global_position.y)
	defender.global_position.x = 555
	attacker.velocity = Vector2.ZERO
	defender.velocity = Vector2.ZERO
	attacker.facing = 1.0
	defender.facing = -1.0
	await physics_frame
	var counter_accepted := defender.melee_weapon.request_primary_attack()
	if not counter_accepted or not defender.melee_weapon.is_counter_attack():
		_fail("Left-click did not consume counter: accepted=%s, floor=%s, ready=%s, blocking=%s" % [
			counter_accepted,
			defender.is_on_floor(),
			defender.melee_weapon.has_counter_opportunity(),
			defender.melee_weapon.is_blocking(),
		])
		return
	for _frame in 30:
		await physics_frame
	var expected_damage := defender.melee_weapon.data.base_damage * defender.melee_weapon.data.counter_damage_multiplier
	var actual_damage := attacker.health.max_health - attacker.health.current_health
	if not is_equal_approx(actual_damage, expected_damage):
		_fail("Counter damage mismatch: expected %.2f, got %.2f" % [expected_damage, actual_damage])
		return

	print("A2 parry smoke test passed: perfect guard, attacker stagger, and manual counter slash.")
	quit()

func _fail(message: String) -> void:
	push_error("A2 parry smoke test failed: %s" % message)
	quit(1)
