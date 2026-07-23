class_name MeleeWeapon
extends WeaponBase

enum AttackState { READY, WINDUP, ACTIVE, RECOVERY }

@export var draw_procedural_blade := true

@onready var hitbox: Area2D = $Hitbox

var attack_state := AttackState.READY
var state_remaining := 0.0
var current_combo_step := 0
var life_steal_ratio := 0.0

var _blocking := false
var _block_elapsed := 0.0
var _counter_ready_remaining := 0.0
var _is_counter_attack := false
var _input_buffer_remaining := 0.0
var _combo_queued := false
var _hit_targets: Dictionary = {}

func setup(owner_combatant: Combatant) -> void:
	super.setup(owner_combatant)
	hitbox.monitoring = false
	queue_redraw()

func request_primary_attack(_aim_direction := Vector2.ZERO) -> bool:
	if not equipped or wielder == null or not wielder.is_alive:
		return false
	if attack_state == AttackState.READY and _counter_ready_remaining > 0.0:
		if not wielder.is_on_floor():
			return false
		_start_counter_attack()
		return true
	if _blocking:
		return false
	if attack_state == AttackState.READY:
		if not wielder.is_on_floor():
			return false
		current_combo_step = 0
		_start_combo_step()
		return true
	if _is_counter_attack or current_combo_step >= get_combo_length() - 1 or _combo_queued:
		return false
	_input_buffer_remaining = data.input_buffer_duration
	return true

func set_blocking(requested: bool) -> void:
	var next_blocking := requested and attack_state == AttackState.READY and wielder != null and wielder.is_alive
	if next_blocking == _blocking:
		return
	_blocking = next_blocking
	if _blocking:
		_block_elapsed = 0.0
	else:
		_block_elapsed = 0.0
	block_changed.emit(_blocking)
	queue_redraw()

func set_secondary_action(requested: bool) -> void:
	set_blocking(requested)

func can_switch_away() -> bool:
	return not is_attacking()

func on_unequip() -> void:
	interrupt()
	super.on_unequip()

func is_blocking() -> bool:
	return _blocking

func is_parry_active() -> bool:
	return _blocking and _block_elapsed <= data.parry_window

func register_parry_success() -> void:
	_counter_ready_remaining = data.counter_opportunity_duration
	# Holding the same guard stays a normal block; another parry requires release and press.
	_block_elapsed = data.parry_window + 0.001
	queue_redraw()

func has_counter_opportunity() -> bool:
	return _counter_ready_remaining > 0.0

func is_counter_attack() -> bool:
	return _is_counter_attack and is_attacking()

func is_attacking() -> bool:
	return attack_state != AttackState.READY

func is_in_dangerous_phase() -> bool:
	return attack_state == AttackState.WINDUP or attack_state == AttackState.ACTIVE

func get_combo_length() -> int:
	return mini(data.combo_damage_multipliers.size(), data.combo_knockback_multipliers.size())

func get_combo_display_step() -> int:
	return current_combo_step + 1 if is_attacking() and not _is_counter_attack else 0

func get_movement_multiplier() -> float:
	return data.movement_multiplier if is_attacking() else (0.45 if _blocking else 1.0)

func get_hit_damage_type() -> StringName:
	return &"melee" if wielder != null and wielder.feedback.uses_blade_melee_audio() \
		else &"physical"

func interrupt() -> void:
	if attack_state != AttackState.READY:
		_set_attack_state(AttackState.READY, 0.0)
		attack_finished.emit()
	_clear_attack_runtime()
	set_blocking(false)

func reset_state() -> void:
	_set_attack_state(AttackState.READY, 0.0)
	_clear_attack_runtime()
	set_blocking(false)

func _physics_process(delta: float) -> void:
	if wielder == null:
		return
	position.x = wielder.facing * data.attack_range * 0.55
	_input_buffer_remaining = maxf(0.0, _input_buffer_remaining - delta)
	_counter_ready_remaining = maxf(0.0, _counter_ready_remaining - delta)
	if _blocking:
		_block_elapsed += delta
	if attack_state == AttackState.READY:
		if draw_procedural_blade:
			queue_redraw()
		return

	state_remaining -= delta
	if attack_state == AttackState.ACTIVE:
		_resolve_overlaps()
	elif not _is_counter_attack \
			and attack_state == AttackState.RECOVERY \
			and state_remaining <= data.combo_input_window \
			and _input_buffer_remaining > 0.0 \
			and current_combo_step < get_combo_length() - 1:
		_combo_queued = true
		_input_buffer_remaining = 0.0

	if state_remaining <= 0.0:
		_advance_attack_state()
	if draw_procedural_blade:
		queue_redraw()

func _start_combo_step() -> void:
	_blocking = false
	_is_counter_attack = false
	_combo_queued = false
	_input_buffer_remaining = 0.0
	_hit_targets.clear()
	_set_attack_state(AttackState.WINDUP, data.windup_duration)
	if wielder.feedback != null:
		if wielder.enemy_visual_profile == "seaport_6":
			# This quadruped attacks with its metal body rather than a blade.
			wielder.feedback.play_robot_body_strike()
		else:
			wielder.feedback.play_melee_swing()
	attack_started.emit()

func _start_counter_attack() -> void:
	_blocking = false
	_block_elapsed = 0.0
	_counter_ready_remaining = 0.0
	_is_counter_attack = true
	_combo_queued = false
	_input_buffer_remaining = 0.0
	_hit_targets.clear()
	_set_attack_state(AttackState.WINDUP, data.counter_windup_duration)
	if wielder.feedback != null:
		wielder.feedback.play_melee_swing()
	attack_started.emit()

func _advance_attack_state() -> void:
	match attack_state:
		AttackState.WINDUP:
			var duration := data.counter_active_duration if _is_counter_attack else data.active_duration
			_set_attack_state(AttackState.ACTIVE, duration)
		AttackState.ACTIVE:
			var duration := data.counter_recovery_duration if _is_counter_attack else data.recovery_duration
			_set_attack_state(AttackState.RECOVERY, duration)
		AttackState.RECOVERY:
			if not _is_counter_attack and _combo_queued and current_combo_step < get_combo_length() - 1:
				current_combo_step += 1
				_start_combo_step()
			else:
				_set_attack_state(AttackState.READY, 0.0)
				attack_finished.emit()
				_clear_attack_runtime(false)

func _set_attack_state(next_state: AttackState, duration: float) -> void:
	attack_state = next_state
	state_remaining = duration
	hitbox.monitoring = attack_state == AttackState.ACTIVE
	queue_redraw()

func _clear_attack_runtime(clear_counter_opportunity := true) -> void:
	current_combo_step = 0
	_input_buffer_remaining = 0.0
	_combo_queued = false
	_is_counter_attack = false
	_hit_targets.clear()
	if clear_counter_opportunity:
		_counter_ready_remaining = 0.0

func _resolve_overlaps() -> void:
	for area in hitbox.get_overlapping_areas():
		if not area is Hurtbox:
			continue
		var target := (area as Hurtbox).get_combatant()
		if target == null or target == wielder or _hit_targets.has(target):
			continue
		if wielder.team_id >= 0 and target.team_id == wielder.team_id:
			continue
		_hit_targets[target] = true
		var damage_multiplier := data.counter_damage_multiplier if _is_counter_attack else data.combo_damage_multipliers[current_combo_step]
		var knockback_multiplier := data.counter_knockback_multiplier if _is_counter_attack else data.combo_knockback_multipliers[current_combo_step]
		var force := Vector2(
			data.knockback.x * wielder.facing * knockback_multiplier,
			data.knockback.y * knockback_multiplier
		)
		var info := DamageInfo.create(
			wielder,
			data.base_damage * damage_multiplier,
			force,
			data.stagger_duration
		)
		info.damage_type = get_hit_damage_type()
		var health_before := target.health.current_health
		if target.receive_damage(info) and life_steal_ratio > 0.0:
			wielder.health.heal((health_before - target.health.current_health) * life_steal_ratio)

func _draw() -> void:
	if wielder == null or data == null:
		return
	var direction := wielder.facing
	var blade_color := Color("d9ecff")
	var hilt := Vector2(-direction * 16.0, 5.0)
	var tip := Vector2(direction * 24.0, -5.0)
	if attack_state == AttackState.WINDUP:
		tip = Vector2(-direction * 20.0, 6.0) if _is_counter_attack else _get_windup_tip(direction)
	elif attack_state == AttackState.ACTIVE:
		tip = Vector2(direction * 46.0, -8.0) if _is_counter_attack else _get_active_tip(direction)
	elif attack_state == AttackState.RECOVERY:
		tip = Vector2(direction * 34.0, -12.0) if _is_counter_attack else Vector2(direction * 27.0, 22.0 if current_combo_step != 1 else -20.0)
	if draw_procedural_blade:
		draw_line(hilt, tip, blade_color, 4.0)
		draw_line(hilt + Vector2(0, -5), hilt + Vector2(0, 5), Color("c79a56"), 5.0)
	# Blocking and countering use the authored feedback sprites; no procedural
	# circles are drawn here.

func _get_windup_tip(direction: float) -> Vector2:
	match current_combo_step:
		0:
			return Vector2(-direction * 4.0, -35.0)
		1:
			return Vector2(-direction * 10.0, 28.0)
		_:
			return Vector2(-direction * 18.0, -30.0)

func _get_active_tip(direction: float) -> Vector2:
	match current_combo_step:
		0:
			return Vector2(direction * 36.0, 18.0)
		1:
			return Vector2(direction * 38.0, -16.0)
		_:
			return Vector2(direction * 42.0, 24.0)
