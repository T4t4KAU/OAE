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
	if not (attacker.get_node("Visual") as Sprite2D).scale.is_equal_approx(Vector2.ONE * 1.5):
		_fail("Player visual was not enlarged to 120% of the authored 1.25 scale")
		return
	if not (victim.get_node("Visual") as Sprite2D).scale.is_equal_approx(Vector2.ONE * 1.25):
		_fail("Arena bot visual should keep the authored 1.25 scale")
		return
	if not is_equal_approx(attacker.primary_gun.appearance.pixel_scale, 1.5) \
			or not is_equal_approx(attacker.gun_weapon.appearance.pixel_scale, 1.5):
		_fail("Player hand and gun layers did not follow the 120% visual scale")
		return
	arena.set_process(false)
	for combatant in arena.combatants:
		combatant.controls_enabled = false
		combatant.weapon_switch_remaining = 0.0
		combatant._equip_weapon_immediate(0)
		combatant.melee_weapon.reset_state()
	for projectile in get_nodes_in_group("projectiles"):
		projectile.queue_free()
	attacker.global_position = Vector2(500, 530)
	victim.global_position = Vector2(590, 530)
	attacker.velocity = Vector2.ZERO
	victim.velocity = Vector2.ZERO
	for _frame in 15:
		await physics_frame
	if attacker.weapons.size() != 3 or attacker.get_current_weapon() != attacker.primary_gun:
		_fail("Weapon slots are not ordered as primary, secondary, bayonet")
		return
	if attacker.primary_gun.gun_data.fire_sound == null or attacker.gun_weapon.gun_data.fire_sound == null:
		_fail("Primary or secondary gun is missing its configured firing sound")
		return
	if attacker.primary_gun.fire_audio == null or attacker.gun_weapon.fire_audio == null:
		_fail("Gun firing audio players were not created")
		return

	if not attacker.request_weapon_switch():
		_fail("Q-style weapon switch request was rejected")
		return
	if attacker.gun_weapon.equipped:
		_fail("Gun became active before switch duration elapsed")
		return
	for _frame in 20:
		await physics_frame
	if attacker.get_current_weapon_category() != &"gun" or not attacker.gun_weapon.equipped:
		_fail("Weapon switch did not equip the pistol")
		return

	attacker.gun_weapon.data = attacker.gun_weapon.data.duplicate()
	attacker.gun_weapon.gun_data.hip_spread_degrees = 0.0
	attacker.gun_weapon.gun_data.aimed_spread_degrees = 0.0
	var starting_health := victim.health.current_health
	attacker.velocity = Vector2.ZERO
	if not attacker.gun_weapon.request_primary_attack(Vector2.RIGHT):
		_fail("Loaded pistol rejected a shot")
		return
	if attacker.gun_weapon.fire_audio.stream != attacker.gun_weapon.gun_data.fire_sound:
		_fail("Pistol did not play its configured firing sound")
		return
	if attacker.velocity.x > -attacker.gun_weapon.gun_data.recoil_impulse * 0.9:
		_fail("Shot did not apply configured physical recoil")
		return
	await physics_frame
	var attacker_visual := attacker.get_node("Visual") as CombatantVisual
	if attacker_visual.current_animation != &"gun_idle":
		_fail("Gun recoil incorrectly switched the player into the running pose")
		return
	if attacker.gun_weapon.request_primary_attack(Vector2.RIGHT):
		_fail("Pistol ignored its fire interval")
		return
	for _frame in 12:
		await physics_frame
	if not is_equal_approx(victim.health.current_health, starting_health - attacker.gun_weapon.gun_data.base_damage):
		_fail("Projectile did not apply configured ballistic damage (health %.1f, expected %.1f, live projectiles %d)" % [
			victim.health.current_health,
			starting_health - attacker.gun_weapon.gun_data.base_damage,
			get_nodes_in_group("projectiles").size(),
		])
		return
	var player_hit_audio := victim.feedback.get_last_impact_audio_player() as AudioStreamPlayer
	if player_hit_audio.stream == null \
			or not player_hit_audio.stream.resource_path.ends_with("player_bullet_impact.wav") \
			or not player_hit_audio.playing \
			or not is_equal_approx(player_hit_audio.volume_db, 7.0):
		_fail("Player bullet hit did not play the requested strike (6).mp3 feedback")
		return
	if attacker.gun_weapon.magazine_ammo != attacker.gun_weapon.gun_data.magazine_size - 1:
		_fail("Successful shot did not consume exactly one round")
		return

	# A solid platform between shooter and target must consume the projectile first.
	for _frame in 15:
		await physics_frame
	victim.health.reset_full()
	attacker.global_position = Vector2(640, 210)
	victim.global_position = Vector2(640, 340)
	attacker.velocity = Vector2.ZERO
	victim.velocity = Vector2.ZERO
	if not attacker.gun_weapon.request_primary_attack(Vector2.DOWN):
		_fail("Pistol could not fire the wall-block test shot")
		return
	for _frame in 12:
		await physics_frame
	if victim.health.current_health != victim.health.max_health:
		_fail("Projectile passed through a solid platform")
		return

	attacker.gun_weapon.magazine_ammo = 0
	if not attacker.gun_weapon.request_reload():
		_fail("Empty pistol rejected reload")
		return
	if attacker.gun_weapon.request_primary_attack(Vector2.RIGHT):
		_fail("Pistol fired during reload")
		return
	for _frame in 80:
		await physics_frame
	if attacker.gun_weapon.magazine_ammo != attacker.gun_weapon.gun_data.magazine_size or attacker.gun_weapon.is_reloading():
		_fail("Reload did not restore the full magazine")
		return

	attacker.gun_weapon.magazine_ammo = 1
	if not attacker.gun_weapon.request_primary_attack(Vector2.RIGHT):
		_fail("Pistol rejected its final round during auto-reload test")
		return
	if not attacker.gun_weapon.is_reloading():
		_fail("Empty magazine did not start automatic reload")
		return
	for _frame in 80:
		await physics_frame
	if attacker.gun_weapon.magazine_ammo != attacker.gun_weapon.gun_data.magazine_size or attacker.gun_weapon.is_reloading():
		_fail("Automatic reload did not restore the full magazine")
		return

	attacker.request_weapon_switch()
	for _frame in 20:
		await physics_frame
	attacker.global_position = Vector2(500, 530)
	for _frame in 15:
		await physics_frame
	attacker.melee_weapon.request_primary_attack()
	if attacker.request_weapon_switch():
		_fail("Weapon switched during melee attack lock")
		return
	attacker.gun_weapon.magazine_ammo = 3
	attacker.force_environment_death(null)
	if attacker.gun_weapon.magazine_ammo != attacker.gun_weapon.gun_data.magazine_size or attacker.gun_weapon.is_reloading():
		_fail("Death did not reset gun magazine and reload state")
		return

	print("A3 smoke test passed: Q switch, projectile, physical recoil, wall block, manual/auto reload, and death reset.")
	quit()

func _fail(message: String) -> void:
	push_error("A3 gun smoke test failed: %s" % message)
	quit(1)
