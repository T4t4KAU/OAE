extends SceneTree

const CHALLENGE_SCENE := preload("res://game/challenge/challenge_match.tscn")

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var profile = root.get_node("PlayerProfile")
	profile.persistence_enabled = true
	profile.selected_challenge_map = "chinese_street"
	var challenge := CHALLENGE_SCENE.instantiate() as ChallengeMatch
	root.add_child(challenge)
	current_scene = challenge
	challenge.current_wave = 16
	challenge._spawn_next_wave()
	for actor in Combatant.get_active_roster():
		actor.controls_enabled = false
	for _frame in 12:
		await process_frame

	challenge.field_shop._refresh()
	var original_shop_button := challenge.field_shop.weapon_grid.get_child(0)
	var targets := challenge.living_enemies.duplicate()
	var death_costs: Array[float] = []
	for target in targets:
		var info := DamageInfo.create(challenge.player, target.health.current_health)
		var started := Time.get_ticks_usec()
		assert(target.receive_damage(info))
		death_costs.append((Time.get_ticks_usec() - started) / 1000.0)
		await process_frame
		assert(is_instance_valid(original_shop_button))
		assert(challenge.field_shop.weapon_grid.get_child(0) == original_shop_button)

	assert(profile._save_pending)
	assert(challenge._cleanup_actors.size() == targets.size())
	for _frame in 90:
		await process_frame
	assert(challenge._cleanup_actors.is_empty())
	profile.flush_pending_save()
	death_costs.sort()
	var total := 0.0
	for cost in death_costs:
		total += cost
	print("Death performance probe passed: kills=%d avg=%.3fms p95=%.3fms max=%.3fms; shop UI reused, save batched, cleanup spread." % [
		death_costs.size(),
		total / death_costs.size(),
		death_costs[int((death_costs.size() - 1) * 0.95)],
		death_costs[-1],
	])
	quit()
