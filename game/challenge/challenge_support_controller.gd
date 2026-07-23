class_name ChallengeSupportController
extends ControllerBase

enum Role { SAMURAI, CANNONEER }
enum DragonPhase { READY, WINDUP, DASH, SLAM, RECOVERY }

const DRAGON_DASH_SPEED := 700.0
# 游龙斩是一个连贯动作：短暂拔剑、快速穿行，再以落剑斩击作为主要画面。
const DRAGON_DASH_DURATION := 0.56
const DRAGON_WINDUP_DURATION := 0.16
const DRAGON_SLAM_DURATION := 0.62
const DRAGON_RECOVERY_DURATION := 0.18
const DRAGON_COOLDOWN := 5.0
const DRAGON_DAMAGE_MULTIPLIER := 3.9
const DRAGON_SKILL_RANGE_X := 760.0
const DRAGON_SKILL_RANGE_Y := 120.0
const DRAGON_REQUIRED_ENEMIES := 3
const PROJECTILE_PREDICTION_CHANCE := 0.65
const SAMURAI_ATTACK_STAGGER_DURATION := 0.5
const DRAGON_POST_STAGGER_DURATION := 1.0

var role := Role.SAMURAI
var _target: Combatant
var _decision_remaining := 0.0
var _combatant: Combatant
var _rng := RandomNumberGenerator.new()
var _guard_decisions: Dictionary = {}
var _dragon_phase := DragonPhase.READY
var _dragon_remaining := 0.0
var _dragon_cooldown_remaining := 0.0
var _dragon_direction := 1.0
var _dragon_hits: Dictionary = {}
var _dragon_slash_beat := -1
var _incoming_projectile: Bullet
var _projectile_scan_remaining := 0.0
var _dragon_evaluation_remaining := 0.0
var _line_clear := false
var _line_query := PhysicsRayQueryParameters2D.new()
var _line_exclusions: Array[RID] = []
var _samurai_normal_attack_active := false
var _samurai_attack_stagger_remaining := 0.0

func configure(support_role: Role) -> void:
	role = support_role
	_rng.seed = 33002 + int(support_role) * 97

func _process(delta: float) -> void:
	_decision_remaining -= delta

func _physics_process(delta: float) -> void:
	_dragon_cooldown_remaining = maxf(0.0, _dragon_cooldown_remaining - delta)
	_projectile_scan_remaining = maxf(0.0, _projectile_scan_remaining - delta)
	_dragon_evaluation_remaining = maxf(0.0, _dragon_evaluation_remaining - delta)
	if _samurai_attack_stagger_remaining > 0.0:
		_samurai_attack_stagger_remaining = maxf(0.0, _samurai_attack_stagger_remaining - delta)
		if _combatant != null and is_instance_valid(_combatant):
			_combatant.velocity.x = 0.0
		if _samurai_attack_stagger_remaining <= 0.0:
			_end_samurai_attack_stagger()
	if _dragon_phase == DragonPhase.READY or _combatant == null or not is_instance_valid(_combatant):
		return
	_dragon_remaining -= delta
	if _dragon_phase == DragonPhase.DASH:
		_combatant.velocity = Vector2(_dragon_direction * DRAGON_DASH_SPEED, 0.0)
		_resolve_dragon_hits()
		_update_dragon_slash_beat()
	if _dragon_remaining <= 0.0:
		_advance_dragon_phase()

func get_command(combatant: Combatant) -> CombatCommand:
	_combatant = combatant
	var command := _reusable_command.reset()
	if _decision_remaining <= 0.0 or _target == null or not is_instance_valid(_target) or not _target.is_alive:
		_target = _find_nearest_enemy(combatant)
		_decision_remaining = 0.10 + float(combatant.get_instance_id() % 7) * 0.011
		_line_clear = _target != null and _has_clear_line(combatant, _target)
	if role == Role.SAMURAI:
		_observe_samurai_normal_attack(combatant)
		if _samurai_attack_stagger_remaining > 0.0:
			return command
	if _target == null:
		_apply_follow_command(combatant, command)
		return command
	var offset := _target.global_position - combatant.global_position
	command.aim_direction = offset.normalized() if not offset.is_zero_approx() else Vector2(combatant.facing, 0.0)
	if role == Role.SAMURAI:
		if _dragon_phase != DragonPhase.READY:
			if _dragon_phase == DragonPhase.DASH:
				command.move_axis = _dragon_direction
			command.aim_direction = Vector2(_dragon_direction, 0.0)
			return command
		_command_samurai(combatant, command, offset)
	else:
		_command_cannoneer(combatant, command, offset)
	if offset.y < -68.0 and combatant.is_on_floor():
		command.jump_pressed = true
		command.jump_held = true
	elif offset.y > 90.0:
		command.drop_through_pressed = true
	return command

func _apply_follow_command(combatant: Combatant, command: CombatCommand) -> void:
	var anchor := _find_player_anchor(combatant)
	if anchor == null:
		return
	var serial := int(combatant.get_meta("support_serial", 1))
	var follow_distance := 82.0 + float(posmod(serial - 1, 3)) * 42.0
	var desired_x := anchor.global_position.x - anchor.facing * follow_distance
	var offset := Vector2(desired_x - combatant.global_position.x, anchor.global_position.y - combatant.global_position.y)
	command.aim_direction = Vector2(signf(offset.x), 0.0) if not is_zero_approx(offset.x) \
		else Vector2(combatant.facing, 0.0)
	command.move_axis = signf(offset.x) if absf(offset.x) > 42.0 else 0.0
	if offset.y < -65.0 and combatant.is_on_floor():
		command.jump_pressed = true
		command.jump_held = true
	elif offset.y > 85.0:
		command.drop_through_pressed = true

func _find_player_anchor(combatant: Combatant) -> Combatant:
	var nearest: Combatant
	var nearest_distance := INF
	for candidate in Combatant.get_active_roster():
		if candidate == combatant or not candidate.is_alive \
				or candidate.team_id != combatant.team_id \
				or not str(candidate.get_meta("support_type", "")).is_empty():
			continue
		var distance := combatant.global_position.distance_squared_to(candidate.global_position)
		if distance < nearest_distance:
			nearest = candidate
			nearest_distance = distance
	return nearest

func _command_samurai(combatant: Combatant, command: CombatCommand, offset: Vector2) -> void:
	if combatant.current_weapon_index != 2:
		combatant._equip_weapon_immediate(2)
	if _projectile_scan_remaining <= 0.0 or _incoming_projectile == null \
			or not is_instance_valid(_incoming_projectile):
		_incoming_projectile = _find_incoming_projectile(combatant)
		_projectile_scan_remaining = 0.06
		if _guard_decisions.size() > 64:
			_guard_decisions.clear()
	var incoming_projectile := _incoming_projectile
	if incoming_projectile != null and _should_predict_projectile(incoming_projectile):
		var projectile_offset := incoming_projectile.global_position - combatant.global_position
		command.aim_direction = projectile_offset.normalized()
		command.block_held = true
		return
	if _dragon_cooldown_remaining <= 0.0 and _dragon_evaluation_remaining <= 0.0:
		_dragon_evaluation_remaining = 0.15
		if _should_use_dragon_slash(combatant):
			_start_dragon_slash(signf(offset.x) if not is_zero_approx(offset.x) else combatant.facing)
			return
	if absf(offset.x) > 72.0 or absf(offset.y) > 58.0:
		command.move_axis = signf(offset.x)
	else:
		if _target.melee_weapon.is_in_dangerous_phase():
			command.block_held = true
		else:
			command.primary_attack_pressed = true

func _observe_samurai_normal_attack(combatant: Combatant) -> void:
	var melee := combatant.melee_weapon
	if melee.is_attacking():
		if not melee.is_counter_attack():
			_samurai_normal_attack_active = true
		return
	if _samurai_normal_attack_active:
		_samurai_normal_attack_active = false
		_start_samurai_attack_stagger(combatant, SAMURAI_ATTACK_STAGGER_DURATION)

func _start_samurai_attack_stagger(combatant: Combatant, duration: float) -> void:
	_samurai_attack_stagger_remaining = maxf(_samurai_attack_stagger_remaining, duration)
	# The post-combo pause is intentional recovery, not hitstun: damage still
	# applies, but incoming hits cannot move or interrupt the samurai.
	combatant.knockback_immunity_override = true
	combatant.velocity.x = 0.0
	combatant.set_meta("samurai_attack_super_armor", true)
	# Keep Attack.png active throughout the pause. CombatantVisual pins this to
	# authored frame 5 (the clean closing stance), never frame 4's cyan cut.
	combatant.set_meta("boss_attack_animation", &"enemy_attack")

func _end_samurai_attack_stagger() -> void:
	if _combatant == null or not is_instance_valid(_combatant):
		return
	_combatant.knockback_immunity_override = false
	_combatant.remove_meta("samurai_attack_super_armor")
	_combatant.remove_meta("boss_attack_animation")

func is_samurai_attack_staggered() -> bool:
	return _samurai_attack_stagger_remaining > 0.0

func _command_cannoneer(combatant: Combatant, command: CombatCommand, offset: Vector2) -> void:
	if combatant.current_weapon_index != 0:
		combatant._equip_weapon_immediate(0)
	var distance := offset.length()
	if distance < 220.0:
		command.move_axis = -signf(offset.x)
	elif distance > 430.0:
		command.move_axis = signf(offset.x)
	if distance <= 620.0 and absf(offset.y) <= 190.0 and _line_clear:
		# The authored cannon beam is horizontal; keep its invisible piercing
		# damage ray on that same line instead of aiming diagonally off the art.
		command.aim_direction = Vector2(signf(offset.x), 0.0)
		command.primary_attack_pressed = true
		command.primary_attack_held = true

func _has_clear_line(combatant: Combatant, target: Combatant) -> bool:
	_line_query.from = combatant.global_position
	_line_query.to = target.global_position
	_line_query.collision_mask = 1
	_line_exclusions.clear()
	_line_exclusions.append(combatant.get_rid())
	_line_exclusions.append(target.get_rid())
	_line_query.exclude = _line_exclusions
	return combatant.get_world_2d().direct_space_state.intersect_ray(_line_query).is_empty()

func _find_incoming_projectile(combatant: Combatant) -> Bullet:
	var nearest: Bullet
	var nearest_distance := INF
	for projectile in Bullet.get_active_projectiles():
		if projectile.source_actor == null or not is_instance_valid(projectile.source_actor):
			continue
		if projectile.source_actor.team_id == combatant.team_id:
			continue
		var to_guard := combatant.global_position - projectile.global_position
		var distance := to_guard.length()
		if distance > 330.0 or absf(to_guard.y) > 76.0 or distance <= 0.001:
			continue
		if projectile.direction.dot(to_guard / distance) < 0.72:
			continue
		if distance < nearest_distance:
			nearest = projectile
			nearest_distance = distance
	return nearest

func _should_predict_projectile(projectile: Bullet) -> bool:
	var projectile_id := projectile.get_instance_id()
	if not _guard_decisions.has(projectile_id):
		_guard_decisions[projectile_id] = _rng.randf() <= PROJECTILE_PREDICTION_CHANCE
	return bool(_guard_decisions[projectile_id])

func _should_use_dragon_slash(combatant: Combatant) -> bool:
	var forward_enemies := 0
	for candidate in Combatant.get_active_roster():
		if not candidate is Combatant:
			continue
		var enemy := candidate as Combatant
		if enemy == combatant or not enemy.is_alive or enemy.team_id == combatant.team_id:
			continue
		var offset := enemy.global_position - combatant.global_position
		if absf(offset.y) > DRAGON_SKILL_RANGE_Y or absf(offset.x) > DRAGON_SKILL_RANGE_X:
			continue
		if not is_zero_approx(offset.x) and signf(offset.x) != combatant.facing:
			continue
		forward_enemies += 1
		if enemy.enemy_visual_profile.begins_with("robot_boss_") \
			or enemy.enemy_visual_profile.begins_with("antagonist_"):
			return true
	return forward_enemies >= DRAGON_REQUIRED_ENEMIES

func _start_dragon_slash(direction: float) -> void:
	_dragon_direction = signf(direction)
	if is_zero_approx(_dragon_direction):
		_dragon_direction = 1.0
	_dragon_phase = DragonPhase.WINDUP
	_dragon_remaining = DRAGON_WINDUP_DURATION
	_dragon_cooldown_remaining = DRAGON_COOLDOWN
	_dragon_hits.clear()
	_dragon_slash_beat = -1
	_combatant.facing = _dragon_direction
	_combatant.velocity.x = 0.0
	_combatant.set_meta("boss_attack_animation", &"enemy_attack")

func _advance_dragon_phase() -> void:
	match _dragon_phase:
		DragonPhase.WINDUP:
			_dragon_phase = DragonPhase.DASH
			_dragon_remaining = DRAGON_DASH_DURATION
			_combatant.damage_immunity_override = true
		DragonPhase.DASH:
			_resolve_dragon_hits()
			_dragon_phase = DragonPhase.SLAM
			_dragon_remaining = DRAGON_SLAM_DURATION
			_combatant.damage_immunity_override = false
			_combatant.velocity = Vector2.ZERO
		DragonPhase.SLAM:
			_dragon_phase = DragonPhase.RECOVERY
			_dragon_remaining = DRAGON_RECOVERY_DURATION
		DragonPhase.RECOVERY:
			_dragon_phase = DragonPhase.READY
			_dragon_remaining = 0.0
			_combatant.damage_immunity_override = false
			_combatant.remove_meta("boss_attack_animation")
			_start_samurai_attack_stagger(_combatant, DRAGON_POST_STAGGER_DURATION)

func _resolve_dragon_hits() -> void:
	for candidate in Combatant.get_active_roster():
		if not candidate is Combatant:
			continue
		var enemy := candidate as Combatant
		if enemy == _combatant or not enemy.is_alive or enemy.team_id == _combatant.team_id \
			or _dragon_hits.has(enemy):
			continue
		var offset := enemy.global_position - _combatant.global_position
		if absf(offset.x) > 72.0 or absf(offset.y) > 78.0:
			continue
		_dragon_hits[enemy] = true
		var damage := _combatant.melee_weapon.data.base_damage * DRAGON_DAMAGE_MULTIPLIER
		var health_before := enemy.health.current_health
		var info := DamageInfo.create(
			_combatant,
			damage,
			Vector2(_dragon_direction * 520.0, -150.0),
			0.28
		)
		info.damage_type = &"melee"
		if enemy.receive_damage(info):
			_combatant.health.heal(
				(health_before - enemy.health.current_health) * _combatant.melee_weapon.life_steal_ratio
			)

func _update_dragon_slash_beat() -> void:
	var progress := clampf(1.0 - _dragon_remaining / DRAGON_DASH_DURATION, 0.0, 1.0)
	var beat := floori(progress * 6.0)
	if beat == _dragon_slash_beat:
		return
	_dragon_slash_beat = beat
	# Even beats are the upward light; odd beats are the falling light and each
	# gets a separate short whoosh. This gives the dash three audible sword cuts.
	if posmod(beat, 2) == 1:
		_combatant.feedback.play_dragon_slash_segment(beat / 2)

func is_dragon_slashing() -> bool:
	return _dragon_phase != DragonPhase.READY

func is_dragon_dashing() -> bool:
	return _dragon_phase == DragonPhase.DASH

func get_dragon_cooldown_remaining() -> float:
	return _dragon_cooldown_remaining

func get_dragon_animation_frame() -> int:
	# Attack.png is exactly six 48 px frames: 0 is the low-sword opening, 1 is
	# the cyan upward arc, 2-3 are raised-sword transitions, 4 is the cyan
	# downward arc, and 5 is the closing pose.  The dragon dash deliberately
	# alternates the two authored effect frames instead of the transition poses.
	match _dragon_phase:
		DragonPhase.WINDUP:
			return 0
		DragonPhase.DASH:
			var progress := clampf(1.0 - _dragon_remaining / DRAGON_DASH_DURATION, 0.0, 1.0)
			var slash_beat := floori(progress * 6.0)
			return 1 if posmod(slash_beat, 2) == 0 else 4
		DragonPhase.SLAM:
			return 4
		DragonPhase.RECOVERY:
			return 5
		_:
			return 0

func _find_nearest_enemy(combatant: Combatant) -> Combatant:
	var nearest: Combatant
	var nearest_distance := INF
	for candidate in Combatant.get_active_roster():
		if not candidate is Combatant or not candidate.is_alive or candidate.team_id == combatant.team_id:
			continue
		var distance := combatant.global_position.distance_squared_to(candidate.global_position)
		if distance < nearest_distance:
			nearest = candidate
			nearest_distance = distance
	return nearest
