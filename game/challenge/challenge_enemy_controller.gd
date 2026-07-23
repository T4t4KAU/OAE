class_name ChallengeEnemyController
extends ControllerBase

@export var attack_range := 78.0
@export var preferred_horizontal_distance := -1.0
@export var aim_origin_offset := Vector2.ZERO
@export var horizontal_air_fire := false
@export var prioritize_player_actor := false
@export var flight_containment_rect := Rect2()

var _target: Combatant
var _target_refresh_remaining := 0.0

func _physics_process(delta: float) -> void:
	_target_refresh_remaining = maxf(0.0, _target_refresh_remaining - delta)

func get_command(combatant: Combatant) -> CombatCommand:
	var command := _reusable_command.reset()
	_enforce_flight_containment(combatant)
	if _target_refresh_remaining <= 0.0 or _target == null \
			or not is_instance_valid(_target) or not _target.is_alive:
		_target = _find_player(combatant)
		# Give identical enemies slightly different scan periods so their roster
		# queries do not all land on the same physics frame.
		_target_refresh_remaining = 0.10 + float(combatant.get_instance_id() % 7) * 0.011
	var target := _target
	if target == null:
		return command
	var offset := target.global_position - combatant.global_position
	var target_direction := signf(offset.x)
	if is_zero_approx(target_direction):
		target_direction = combatant.facing
	var aim_origin := combatant.global_position + Vector2(
		aim_origin_offset.x * target_direction,
		aim_origin_offset.y
	)
	var aim_offset := target.global_position - aim_origin
	command.aim_direction = aim_offset.normalized() \
		if not aim_offset.is_zero_approx() else Vector2(target_direction, 0.0)
	var vertical_attack_offset := offset.y
	if combatant.flight_enabled:
		var vertical_error := offset.y - combatant.flight_hover_offset
		if absf(vertical_error) > 18.0:
			command.vertical_move_axis = signf(vertical_error)
		vertical_attack_offset = vertical_error
		# Once the authored muzzle reaches an airborne target's height, keep the
		# projectile perfectly horizontal. Ground targets remain reachable with a
		# diagonal shot from the real muzzle instead of an invented centre point.
		if horizontal_air_fire and absf(vertical_error) < 48.0:
			command.aim_direction = Vector2(target_direction, 0.0)
	var approach_distance := preferred_horizontal_distance \
		if preferred_horizontal_distance >= 0.0 else attack_range
	if absf(offset.x) > approach_distance:
		command.move_axis = signf(offset.x)
	if absf(offset.x) <= attack_range and (absf(vertical_attack_offset) < 70.0 \
			or (horizontal_air_fire and combatant.is_on_floor())):
		command.primary_attack_pressed = true
		command.primary_attack_held = true
	if not combatant.flight_enabled and offset.y < -70.0 and combatant.is_on_floor():
		command.jump_pressed = true
		command.jump_held = true
	elif not combatant.flight_enabled and offset.y > 90.0:
		command.drop_through_pressed = true
	return command

func _enforce_flight_containment(combatant: Combatant) -> void:
	if not combatant.flight_enabled or flight_containment_rect.size.x <= 0.0 \
			or flight_containment_rect.size.y <= 0.0:
		return
	var clamped_position := Vector2(
		clampf(
			combatant.global_position.x,
			flight_containment_rect.position.x,
			flight_containment_rect.end.x
		),
		clampf(
			combatant.global_position.y,
			flight_containment_rect.position.y,
			flight_containment_rect.end.y
		)
	)
	if clamped_position.is_equal_approx(combatant.global_position):
		return
	combatant.global_position = clamped_position
	combatant.reset_physics_interpolation()
	# Discard any residual knockback/movement that still points out of the room;
	# the next steering command immediately accelerates back toward the player.
	combatant.velocity = Vector2.ZERO

func _find_player(combatant: Combatant) -> Combatant:
	var nearest: Combatant
	var nearest_distance := INF
	var player_actor: Combatant
	var player_distance := INF
	for candidate in Combatant.get_active_roster():
		if not candidate is Combatant or not candidate.is_alive or candidate.team_id == combatant.team_id:
			continue
		var distance := combatant.global_position.distance_squared_to(candidate.global_position)
		if prioritize_player_actor and candidate.enemy_visual_profile.is_empty() \
				and distance < player_distance:
			player_actor = candidate
			player_distance = distance
		if distance < nearest_distance:
			nearest = candidate
			nearest_distance = distance
	return player_actor if player_actor != null else nearest
