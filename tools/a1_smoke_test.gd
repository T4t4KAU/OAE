extends SceneTree

const MATCH_SCENE := preload("res://game/arena/arena_match.tscn")

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var profile = root.get_node("PlayerProfile")
	var credits_before: int = profile.credits
	var arena := MATCH_SCENE.instantiate()
	arena.rules = arena.rules.duplicate()
	arena.rules.countdown_duration = 0.0
	arena.rules.respawn_delay = 0.08
	arena.rules.spawn_protection_duration = 0.0
	arena.rules.score_limit = 2
	root.add_child(arena)
	for _frame in 3:
		await physics_frame

	if arena.combatants.size() != 4:
		_fail("Expected 4 combatants")
		return
	var attacker: Combatant = arena.combatants[0]
	var victim: Combatant = arena.combatants[1]

	victim.spawn_protection_remaining = 1.0
	if victim.receive_damage(DamageInfo.create(attacker, 25.0)):
		_fail("Spawn protection accepted incoming damage")
		return
	victim.spawn_protection_remaining = 0.0
	if not victim.receive_damage(DamageInfo.create(attacker, 10.0)):
		_fail("Normal incoming damage was rejected")
		return
	victim.force_environment_death(victim.get_recent_attacker(5.0))
	if victim.is_alive:
		_fail("Environment death did not kill the victim")
		return
	if int(arena.scores[attacker]) != 1 or int(arena.deaths[victim]) != 1:
		_fail("Recent attacker did not receive fall-death credit")
		return

	for _frame in 12:
		await physics_frame
	if not victim.is_alive or victim.health.current_health != victim.health.max_health:
		_fail("Victim did not respawn at full health")
		return

	victim.force_environment_death(null)
	if int(arena.scores[victim]) != arena.rules.suicide_penalty:
		_fail("Environmental suicide penalty was not recorded")
		return
	for _frame in 12:
		await physics_frame

	victim.receive_damage(DamageInfo.create(attacker, 100.0))
	await physics_frame
	if arena.match_state != arena.MatchState.FINISHED:
		_fail("Score limit did not finish the match")
		return
	if not arena.result_panel.visible:
		_fail("Result panel was not shown")
		return
	if profile.credits != credits_before + 250:
		_fail("Player victory did not grant the arena credit reward")
		return

	arena._start_new_match()
	await physics_frame
	for combatant in arena.combatants:
		if int(arena.scores[combatant]) != 0 or int(arena.deaths[combatant]) != 0:
			_fail("Restart left score or death state behind")
			return
		if not combatant.is_alive or combatant.health.current_health != combatant.health.max_health:
			_fail("Restart left combatant runtime state behind")
			return

	print("A1 smoke test passed: damage, kill credit, suicide, respawn, finish, and restart.")
	quit()

func _fail(message: String) -> void:
	push_error("A1 smoke test failed: %s" % message)
	quit(1)
