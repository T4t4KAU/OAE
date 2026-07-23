extends SceneTree

const MATCH_SCENE := preload("res://game/arena/arena_match.tscn")

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var arena := MATCH_SCENE.instantiate()
	arena.rules = arena.rules.duplicate()
	arena.rules.countdown_duration = 0.0
	root.add_child(arena)
	for _frame in 5:
		await physics_frame

	var player: Combatant = arena.combatants[0]
	for combatant: Combatant in arena.combatants:
		combatant.controls_enabled = combatant == player
	player._equip_weapon_immediate(0)
	for _frame in 90:
		await physics_frame
		if player.is_on_floor():
			break
	if not player.is_on_floor():
		_fail("Player did not reach a floor before the combined-input test")
		return

	var start_position := player.global_position
	var minimum_y := start_position.y
	var starting_ammo := player.primary_gun.magazine_ammo
	assert(player.primary_gun.gun_data.automatic)
	assert(not player.gun_weapon.gun_data.automatic)
	Input.action_press("move_right")
	Input.action_press("jump")
	Input.action_press("primary_attack")
	for _frame in 20:
		await physics_frame
		minimum_y = minf(minimum_y, player.global_position.y)
	if not player.movement.is_jump_charging():
		_fail("Holding jump did not enter the charged-jump state")
		return
	var charge_ratio := player.movement.get_jump_charge_ratio()
	if charge_ratio < 0.45 or charge_ratio >= 1.0:
		_fail("Charged-jump ratio did not grow while jump was held")
		return
	Input.action_release("jump")
	await physics_frame
	if player.velocity.y >= player.movement.minimum_jump_velocity - 40.0:
		_fail("Releasing a charged jump did not increase launch strength")
		return
	if player.velocity.x < player.movement.minimum_diagonal_jump_speed:
		_fail("Right plus jump did not launch the player diagonally up-right")
		return
	for _frame in 20:
		await physics_frame
		minimum_y = minf(minimum_y, player.global_position.y)
	Input.action_release("move_right")
	Input.action_release("primary_attack")

	if player.global_position.x <= start_position.x + 20.0:
		_fail("Right movement stopped while jump and fire were held")
		return
	if minimum_y >= start_position.y - 30.0:
		_fail("Jump did not start while movement and fire were held")
		return
	if player.primary_gun.magazine_ammo > starting_ammo - 2:
		_fail("Automatic primary weapon did not continue firing during movement and jump")
		return
	for _frame in 180:
		await physics_frame
		if player.is_on_floor():
			break
	if not player.is_on_floor():
		_fail("Player did not land before the left diagonal-jump check")
		return
	Input.action_press("move_left")
	Input.action_press("jump")
	for _frame in 12:
		await physics_frame
	Input.action_release("jump")
	await physics_frame
	if player.velocity.x > -player.movement.minimum_diagonal_jump_speed:
		_fail("Left plus jump did not launch the player diagonally up-left")
		return
	Input.action_release("move_left")
	assert(player.movement.maximum_jump_velocity <= -800.0)
	for _frame in 180:
		await physics_frame
		if player.is_on_floor():
			break
	if not player.is_on_floor():
		_fail("Player did not land before the run-up check")
		return
	Input.action_press("move_right")
	for _frame in 24:
		await physics_frame
	Input.action_press("jump")
	for _frame in 10:
		await physics_frame
	if player.movement.get_jump_run_up_ratio() < 0.85:
		_fail("Running before charging did not register run-up momentum")
		return
	Input.action_release("jump")
	await physics_frame
	if player.velocity.x <= player.movement.maximum_diagonal_jump_speed:
		_fail("Run-up did not add horizontal speed to the diagonal jump")
		return
	Input.action_release("move_right")
	Input.action_press("dash")
	await physics_frame
	Input.action_release("dash")
	assert(player.movement.is_dashing(), "dash did not start: alive=%s controls=%s hitstun=%s cooldown=%s" % [
		player.is_alive,
		player.controls_enabled,
		player.is_in_hitstun(),
		player.movement.get_dash_cooldown_remaining(),
	])
	assert(absf(player.velocity.x) == player.movement.dash_speed)
	var health_before_dash := player.health.current_health
	var dash_damage := DamageInfo.create(arena.combatants[1], 50.0)
	assert(not player.receive_damage(dash_damage))
	assert(player.health.current_health == health_before_dash)
	for _frame in 4:
		await physics_frame
	assert(not get_nodes_in_group("dash_afterimages").is_empty())
	assert((player.get_node("Visual") as CombatantVisual).current_animation == &"dash")
	for _frame in 20:
		await physics_frame
	assert(not player.movement.is_dashing())
	assert(player.movement.get_dash_cooldown_remaining() > 4.0)
	print("A3 input smoke test passed: charged jumps, run-up, simultaneous fire, dash immunity, cooldown, and afterimages.")
	quit()

func _fail(message: String) -> void:
	Input.action_release("move_right")
	Input.action_release("move_left")
	Input.action_release("jump")
	Input.action_release("primary_attack")
	Input.action_release("dash")
	push_error("A3 input smoke test failed: %s" % message)
	quit(1)
