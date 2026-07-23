extends SceneTree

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
	for combatant in arena.combatants:
		combatant.controls_enabled = false
		combatant.weapon_switch_remaining = 0.0
		combatant._equip_weapon_immediate(2)
	attacker.melee_weapon.data = attacker.melee_weapon.data.duplicate()
	attacker.melee_weapon.data.knockback = Vector2.ZERO
	attacker.melee_weapon.data.stagger_duration = 0.0
	attacker.global_position = Vector2(500, 530)
	victim.global_position = Vector2(555, 530)
	attacker.facing = 1.0
	victim.facing = -1.0
	for _frame in 15:
		await physics_frame

	if not attacker.melee_weapon.request_primary_attack():
		_fail("First combo step was rejected")
		return
	var queued_after_steps: Dictionary = {}
	for _frame in 150:
		await physics_frame
		var weapon := attacker.melee_weapon
		if weapon.attack_state == weapon.AttackState.ACTIVE \
				and weapon.current_combo_step < 2 \
				and not queued_after_steps.has(weapon.current_combo_step):
			queued_after_steps[weapon.current_combo_step] = true
			if not weapon.request_primary_attack():
				_fail("Input buffer rejected follow-up after step %d" % (weapon.current_combo_step + 1))
				return
		if weapon.attack_state == weapon.AttackState.READY and queued_after_steps.size() == 2:
			break

	if queued_after_steps.size() != 2 or attacker.melee_weapon.is_attacking():
		_fail("Three-step combo did not complete: queued=%d, step=%d, state=%d, remaining=%.3f" % [
			queued_after_steps.size(),
			attacker.melee_weapon.current_combo_step,
			attacker.melee_weapon.attack_state,
			attacker.melee_weapon.state_remaining,
		])
		return
	var multipliers := attacker.melee_weapon.data.combo_damage_multipliers
	var expected_damage := attacker.melee_weapon.data.base_damage * (multipliers[0] + multipliers[1] + multipliers[2])
	var actual_damage := victim.health.max_health - victim.health.current_health
	if not is_equal_approx(actual_damage, expected_damage):
		_fail("Combo damage mismatch: expected %.2f, got %.2f" % [expected_damage, actual_damage])
		return

	print("A2 combo smoke test passed: buffered three-hit chain and per-step damage multipliers.")
	quit()

func _fail(message: String) -> void:
	push_error("A2 combo smoke test failed: %s" % message)
	quit(1)
