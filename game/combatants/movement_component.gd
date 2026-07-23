class_name MovementComponent
extends Node

@export var max_speed := 260.0
@export var ground_acceleration := 1800.0
@export var ground_deceleration := 2200.0
@export var air_acceleration := 900.0
@export var minimum_jump_velocity := -480.0
@export var maximum_jump_velocity := -820.0
@export var minimum_diagonal_jump_speed := 280.0
@export var maximum_diagonal_jump_speed := 390.0
@export var maximum_run_up_bonus_speed := 130.0
@export_range(0.1, 1.5, 0.05) var maximum_jump_charge_duration := 0.55
@export var max_fall_speed := 900.0
@export var dash_speed := 600.0
@export_range(0.1, 0.5, 0.01) var dash_duration := 0.24
@export_range(1.0, 10.0, 0.1) var dash_cooldown := 5.0

var gravity: float = ProjectSettings.get_setting("physics/2d/default_gravity", 1500.0)
var _jump_charging := false
var _jump_charge_time := 0.0
var _jump_run_up_ratio := 0.0
var _jump_run_up_direction := 0.0
var _dash_remaining := 0.0
var _dash_cooldown_remaining := 0.0
var _dash_direction := 1.0

func apply(combatant: CharacterBody2D, command: CombatCommand, delta: float) -> void:
	_dash_cooldown_remaining = maxf(0.0, _dash_cooldown_remaining - delta)
	_dash_remaining = maxf(0.0, _dash_remaining - delta)
	var fighter := combatant as Combatant
	if fighter != null and fighter.flight_enabled:
		if fighter.hover_flight_enabled:
			_apply_hover_flight(fighter, command, delta)
		else:
			_apply_flight(fighter, command, delta)
		return
	if command.dash_pressed and _dash_cooldown_remaining <= 0.0:
		_dash_direction = signf(command.move_axis) if not is_zero_approx(command.move_axis) \
			else signf((combatant as Combatant).facing)
		if is_zero_approx(_dash_direction):
			_dash_direction = 1.0
		_dash_remaining = dash_duration
		_dash_cooldown_remaining = dash_cooldown
		cancel_jump_charge()
	if _dash_remaining > 0.0:
		combatant.velocity = Vector2(_dash_direction * dash_speed, 0.0)
		combatant.move_and_slide()
		return
	if command.drop_through_pressed and _is_standing_on_one_way_platform(combatant):
		cancel_jump_charge()
		combatant.position.y += 12.0
		combatant.velocity.y = 90.0

	if not combatant.is_on_floor():
		combatant.velocity.y = minf(combatant.velocity.y + gravity * delta, max_fall_speed)

	var desired_velocity := command.move_axis * max_speed
	var acceleration := air_acceleration
	if combatant.is_on_floor():
		acceleration = ground_acceleration if not is_zero_approx(command.move_axis) else ground_deceleration
	combatant.velocity.x = move_toward(combatant.velocity.x, desired_velocity, acceleration * delta)

	if combatant.is_on_floor():
		if command.jump_pressed and not _jump_charging:
			_jump_charging = true
			_jump_charge_time = 0.0
			_capture_run_up(combatant, command.move_axis)
		if _jump_charging:
			if command.jump_held:
				_jump_charge_time = minf(_jump_charge_time + delta, maximum_jump_charge_duration)
			if command.jump_released or not command.jump_held or _jump_charge_time >= maximum_jump_charge_duration:
				_release_charged_jump(combatant, command.move_axis)
	elif _jump_charging:
		cancel_jump_charge()

	combatant.move_and_slide()

func _apply_flight(combatant: Combatant, command: CombatCommand, delta: float) -> void:
	# Reusable aerial locomotion: no gravity and independent two-axis steering.
	# Body collisions remain active so world boundaries still contain flyers.
	cancel_jump_charge()
	_dash_remaining = 0.0
	var desired := Vector2(command.move_axis, command.vertical_move_axis)
	if desired.length_squared() > 1.0:
		desired = desired.normalized()
	desired *= combatant.flight_speed
	combatant.velocity = combatant.velocity.move_toward(
		desired,
		combatant.flight_acceleration * delta
	)
	combatant.move_and_slide()

func _apply_hover_flight(combatant: Combatant, command: CombatCommand, delta: float) -> void:
	# Support-only hover locomotion. Jump/up raises the actor, releasing it holds
	# the current altitude, and down descends slowly instead of restoring gravity.
	cancel_jump_charge()
	_dash_remaining = 0.0
	if command.drop_through_pressed and _is_standing_on_one_way_platform(combatant):
		# Hover supports do not pass through the normal grounded branch above.
		# Nudge them beyond the map's 10 px one-way margin so a target below a
		# roof remains reachable instead of leaving the singer perched forever.
		combatant.position.y += 12.0
	var vertical_axis := command.vertical_move_axis
	if command.jump_held:
		vertical_axis = -1.0
	elif command.drop_through_pressed and is_zero_approx(vertical_axis):
		# Keyboard-controlled hover actors use the drop action itself as their
		# descent input. AI supports already provide a proportional vertical
		# axis, which must stay intact near the target or they overshoot the
		# narrow heal lock on every pass.
		vertical_axis = 1.0
	var desired_x := command.move_axis * combatant.flight_speed
	var desired_y := 0.0
	if vertical_axis < 0.0:
		desired_y = vertical_axis * combatant.flight_speed
	elif vertical_axis > 0.0:
		desired_y = vertical_axis * combatant.flight_descent_speed
	combatant.velocity.x = move_toward(
		combatant.velocity.x,
		desired_x,
		combatant.flight_acceleration * delta
	)
	combatant.velocity.y = move_toward(
		combatant.velocity.y,
		desired_y,
		combatant.flight_acceleration * delta
	)
	combatant.move_and_slide()

func is_jump_charging() -> bool:
	return _jump_charging

func get_jump_charge_ratio() -> float:
	return clampf(_jump_charge_time / maximum_jump_charge_duration, 0.0, 1.0)

func get_jump_run_up_ratio() -> float:
	return _jump_run_up_ratio

func cancel_jump_charge() -> void:
	_jump_charging = false
	_jump_charge_time = 0.0
	_jump_run_up_ratio = 0.0
	_jump_run_up_direction = 0.0

func reset_state() -> void:
	cancel_jump_charge()
	_dash_remaining = 0.0
	_dash_cooldown_remaining = 0.0

func is_dashing() -> bool:
	return _dash_remaining > 0.0

func get_dash_cooldown_remaining() -> float:
	return _dash_cooldown_remaining

func get_dash_cooldown_ratio() -> float:
	return clampf(_dash_cooldown_remaining / dash_cooldown, 0.0, 1.0)

func _release_charged_jump(combatant: CharacterBody2D, move_axis: float) -> void:
	var charge_ratio := get_jump_charge_ratio()
	combatant.velocity.y = lerpf(minimum_jump_velocity, maximum_jump_velocity, charge_ratio)
	if not is_zero_approx(move_axis):
		var diagonal_speed := lerpf(minimum_diagonal_jump_speed, maximum_diagonal_jump_speed, charge_ratio)
		if signf(move_axis) == _jump_run_up_direction:
			diagonal_speed += maximum_run_up_bonus_speed * _jump_run_up_ratio
		combatant.velocity.x = signf(move_axis) * diagonal_speed
	cancel_jump_charge()

func _capture_run_up(combatant: CharacterBody2D, move_axis: float) -> void:
	_jump_run_up_ratio = 0.0
	_jump_run_up_direction = 0.0
	if is_zero_approx(move_axis) or is_zero_approx(combatant.velocity.x):
		return
	var requested_direction := signf(move_axis)
	if signf(combatant.velocity.x) != requested_direction:
		return
	_jump_run_up_direction = requested_direction
	_jump_run_up_ratio = clampf(absf(combatant.velocity.x) / max_speed, 0.0, 1.0)

func _is_standing_on_one_way_platform(combatant: CharacterBody2D) -> bool:
	if not combatant.is_on_floor():
		return false
	for index in combatant.get_slide_collision_count():
		var collision := combatant.get_slide_collision(index)
		if collision.get_normal().y < -0.7:
			var collider := collision.get_collider()
			if collider is Node and collider.get_meta("one_way", false):
				return true
	return false
