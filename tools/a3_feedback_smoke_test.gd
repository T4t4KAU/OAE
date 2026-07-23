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

	var defender: Combatant = arena.combatants[0]
	var attacker: Combatant = arena.combatants[1]
	for combatant in arena.combatants:
		combatant.controls_enabled = false
		combatant._equip_weapon_immediate(2)
	defender.global_position = Vector2(500, 530)
	attacker.global_position = Vector2(550, 530)
	defender.facing = 1.0

	defender.melee_weapon.set_blocking(true)
	var parry_info := DamageInfo.create(attacker, 20.0)
	if not defender.receive_damage(parry_info):
		_fail("Perfect guard was not accepted")
		return
	if defender.feedback.last_effect_kind != &"parry" or defender.health.current_health != defender.health.max_health:
		_fail("Perfect guard did not select the parry effect without damage")
		return

	defender.melee_weapon.set_blocking(false)
	defender.melee_weapon.set_blocking(true)
	defender.melee_weapon._block_elapsed = defender.melee_weapon.data.parry_window + 0.01
	var block_info := DamageInfo.create(attacker, 20.0)
	defender.receive_damage(block_info)
	if defender.feedback.last_effect_kind != &"block":
		_fail("Normal guard did not select the block effect")
		return

	defender.melee_weapon.set_blocking(false)
	var damage_info := DamageInfo.create(attacker, 20.0)
	defender.receive_damage(damage_info)
	if defender.feedback.last_effect_kind != &"damage":
		_fail("Unblocked hit did not select the damage effect")
		return

	arena._update_player_status()
	if not arena.player_health.texture.resource_path.ends_with("health_3.png"):
		_fail("Player HUD did not map 74 health to the expected third texture")
		return

	defender.reset_to_spawn(Vector2(500, 530), 1.0)
	if defender.feedback.last_effect_kind != &"respawn":
		_fail("Protected respawn did not select the respawn smoke")
		return
	defender.feedback.play_landing()
	if defender.feedback.last_effect_kind != &"landing":
		_fail("Landing smoke could not be spawned")
		return

	print("A3.5 feedback smoke test passed: HUD states, damage, block, parry, landing, and respawn effects.")
	quit()

func _fail(message: String) -> void:
	push_error("A3.5 feedback smoke test failed: %s" % message)
	quit(1)
