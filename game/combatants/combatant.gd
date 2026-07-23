class_name Combatant
extends CharacterBody2D

static var _active_roster: Array[Combatant] = []
static var _roster_revision := 0

signal fell(combatant: Combatant)
signal reset_requested(combatant: Combatant)
signal debug_self_damage_requested(combatant: Combatant)
signal damage_taken(combatant: Combatant, info: DamageInfo, applied_damage: float)
signal died(combatant: Combatant, final_damage: DamageInfo)

@export var display_name := "Combatant"
@export var body_color := Color("55d6be")
@export var team_id := -1
@export var death_height := 790.0
@export var show_world_health_bar := true
@export var world_health_bar_y := -39.0
@export var weapon_switch_duration := 0.28
@export_range(0, 3) var visual_variant := 0
@export var enemy_visual_profile := ""
@export var reflect_projectiles_while_blocking := false
@export var perfect_parry_enabled := true
@export_range(0.0, 1.0, 0.05) var guard_counter_chance := 0.0
@export var guard_counter_stagger := 0.5
@export var flight_enabled := false
@export var flight_speed := 190.0
@export var flight_acceleration := 720.0
@export var flight_hover_offset := 85.0
@export var hover_flight_enabled := false
@export var flight_descent_speed := 90.0

@onready var movement: MovementComponent = $MovementComponent
@onready var health: HealthComponent = $HealthComponent
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var hurtbox: Hurtbox = $Hurtbox
@onready var melee_weapon: MeleeWeapon = $MeleeWeapon
@onready var gun_weapon: GunWeapon = $GunWeapon
@onready var primary_gun: GunWeapon = $PrimaryGun
@onready var feedback: CombatFeedback = $CombatFeedback

var controller: ControllerBase
var spawn_position := Vector2.ZERO
var facing := 1.0
var controls_enabled := false
var is_alive := true
var spawn_protection_remaining := 0.0
var respawn_remaining := 0.0
var last_attacker: Combatant
var last_damage_time := -INF
var weapons: Array[WeaponBase] = []
var current_weapon_index := 0
var weapon_switch_remaining := 0.0
var damage_immunity_override := false
var knockback_immunity_override := false

var _was_grounded := false
var _hitstun_remaining := 0.0
var _damage_flash_remaining := 0.0
var _block_flash_remaining := 0.0
var _idle_command := CombatCommand.new()
var _projectile_exclusion_revision := -1
var _projectile_exclusions: Array[RID] = []

func _ready() -> void:
	add_to_group("combatants")
	_active_roster.append(self)
	_roster_revision += 1
	melee_weapon.setup(self)
	gun_weapon.setup(self)
	primary_gun.setup(self)
	weapons = [primary_gun, gun_weapon, melee_weapon]
	_equip_weapon_immediate(0)
	queue_redraw()

func _exit_tree() -> void:
	_active_roster.erase(self)
	_roster_revision += 1

static func get_active_roster() -> Array[Combatant]:
	return _active_roster

func get_projectile_exclusions() -> Array[RID]:
	if _projectile_exclusion_revision == _roster_revision:
		return _projectile_exclusions
	_projectile_exclusions.clear()
	# Always exclude the shooter itself. Without this, a projectile spawned near
	# the hand can immediately hit the owner's body and disappear before its
	# first rendered position.
	_projectile_exclusions.append(get_rid())
	if hurtbox != null:
		_projectile_exclusions.append(hurtbox.get_rid())
	if team_id >= 0:
		for candidate in _active_roster:
			if candidate == self or candidate.team_id != team_id:
				continue
			_projectile_exclusions.append(candidate.get_rid())
			if candidate.hurtbox != null:
				_projectile_exclusions.append(candidate.hurtbox.get_rid())
	_projectile_exclusion_revision = _roster_revision
	return _projectile_exclusions

func set_controller(new_controller: ControllerBase) -> void:
	if controller != null and is_instance_valid(controller):
		controller.queue_free()
	controller = new_controller
	add_child(controller)

func reset_to_spawn(target: Vector2 = spawn_position, protection_duration := 0.0) -> void:
	global_position = target
	reset_physics_interpolation()
	velocity = Vector2.ZERO
	spawn_position = target
	is_alive = true
	visible = true
	collision_shape.disabled = false
	hurtbox.monitorable = true
	spawn_protection_remaining = protection_duration
	respawn_remaining = 0.0
	_hitstun_remaining = 0.0
	_damage_flash_remaining = 0.0
	_block_flash_remaining = 0.0
	_was_grounded = false
	movement.reset_state()
	last_attacker = null
	last_damage_time = -INF
	health.reset_full()
	knockback_immunity_override = false
	remove_meta("super_armor_active")
	remove_meta("empowered_laser_active")
	if is_node_ready():
		weapon_switch_remaining = 0.0
		for weapon in weapons:
			weapon.reset_state()
		_equip_weapon_immediate(current_weapon_index)
		if protection_duration > 0.0:
			feedback.play_respawn()
	queue_redraw()

func prepare_for_match(target: Vector2) -> void:
	current_weapon_index = 0
	reset_to_spawn(target)
	controls_enabled = false

func get_current_weapon() -> WeaponBase:
	return weapons[current_weapon_index] if not weapons.is_empty() else null

func get_current_weapon_category() -> StringName:
	var weapon := get_current_weapon()
	return weapon.get_category() if weapon != null else &"none"

func get_current_gun() -> GunWeapon:
	return get_current_weapon() as GunWeapon

func apply_visual_scale_multiplier(multiplier: float) -> void:
	if multiplier <= 0.0 or not is_node_ready():
		return
	var visual := get_node_or_null("Visual") as Sprite2D
	if visual != null:
		visual.position.y -= 24.0 * visual.scale.y * (multiplier - 1.0)
		visual.scale *= multiplier
	for gun in [primary_gun, gun_weapon]:
		if gun == null or gun.appearance == null:
			continue
		gun.appearance.apply_scale_multiplier(multiplier)

func request_weapon_switch() -> bool:
	var current := get_current_weapon()
	if weapons.size() < 2 or weapon_switch_remaining > 0.0 or current == null or not current.can_switch_away():
		return false
	current.set_secondary_action(false)
	current.on_unequip()
	current_weapon_index = (current_weapon_index + 1) % weapons.size()
	weapon_switch_remaining = weapon_switch_duration
	queue_redraw()
	return true

func _equip_weapon_immediate(index: int) -> void:
	if weapons.is_empty():
		return
	current_weapon_index = clampi(index, 0, weapons.size() - 1)
	for weapon_index in weapons.size():
		if weapon_index == current_weapon_index:
			weapons[weapon_index].on_equip()
		else:
			weapons[weapon_index].on_unequip()

func receive_damage(info: DamageInfo) -> bool:
	if not is_alive or spawn_protection_remaining > 0.0 or movement.is_dashing() or damage_immunity_override:
		return false
	if info.source_actor != null and info.source_actor != self \
			and team_id >= 0 and info.source_actor.team_id == team_id:
		return false
	if controller != null and controller.has_method("prepare_for_incoming_hit"):
		controller.call("prepare_for_incoming_hit", info)
	var damage_amount := info.damage_amount
	var knockback := Vector2.ZERO if knockback_immunity_override else info.knockback_force
	var stagger := 0.0 if knockback_immunity_override else info.stagger_duration
	var was_blocked := false
	if _can_block(info):
		if perfect_parry_enabled and melee_weapon.is_parry_active():
			melee_weapon.register_parry_success()
			_block_flash_remaining = 0.24
			feedback.play_parry()
			var attacker := info.source_actor
			var recoil_direction := signf(attacker.global_position.x - global_position.x)
			if is_zero_approx(recoil_direction):
				recoil_direction = -facing
			attacker.apply_recoil_stagger(
				melee_weapon.data.parried_attacker_stagger,
				Vector2(recoil_direction * 120.0, -45.0)
			)
			queue_redraw()
			return true
		damage_amount *= melee_weapon.data.block_damage_multiplier
		knockback *= melee_weapon.data.block_knockback_multiplier
		stagger = 0.0
		was_blocked = true
		_block_flash_remaining = 0.16
		if guard_counter_chance > 0.0 and _is_melee_attack(info) \
				and randf() <= guard_counter_chance:
			var attacker := info.source_actor
			var recoil_direction := signf(attacker.global_position.x - global_position.x)
			if is_zero_approx(recoil_direction):
				recoil_direction = -facing
			attacker.apply_recoil_stagger(
				guard_counter_stagger,
				Vector2(recoil_direction * 150.0, -55.0)
			)
			feedback.play_parry()

	var applied := health.apply_damage(damage_amount)
	if applied <= 0.0:
		return false
	if info.source_actor != null and info.source_actor != self:
		last_attacker = info.source_actor
		last_damage_time = Time.get_ticks_msec() / 1000.0
	velocity += knockback
	_hitstun_remaining = maxf(_hitstun_remaining, stagger)
	if stagger > 0.0:
		var current := get_current_weapon()
		if current != null:
			current.interrupt()
	_damage_flash_remaining = 0.14
	if was_blocked:
		feedback.play_block()
	else:
		feedback.play_damage(info.source_actor, info.damage_type)
	damage_taken.emit(self, info, applied)
	if health.current_health <= 0.0:
		_die(info)
	queue_redraw()
	return true

func apply_recoil_stagger(duration: float, recoil: Vector2) -> void:
	if not is_alive:
		return
	if knockback_immunity_override:
		return
	velocity += recoil
	_hitstun_remaining = maxf(_hitstun_remaining, duration)
	var current := get_current_weapon()
	if current != null:
		current.interrupt()
	_damage_flash_remaining = 0.08
	queue_redraw()

func is_in_hitstun() -> bool:
	return _hitstun_remaining > 0.0

func _can_block(info: DamageInfo) -> bool:
	if info.damage_type in [&"ballistic", &"laser", &"energy", &"artillery_laser"] \
			and is_blocking_ranged_attack_from(info.source_actor):
		return true
	return is_blocking_attack_from(info.source_actor)

func _is_melee_attack(info: DamageInfo) -> bool:
	if info.damage_type != &"physical" or info.source_actor == null:
		return false
	var attacker_weapon := info.source_actor.get_current_weapon()
	return attacker_weapon == info.source_actor.melee_weapon \
		and info.source_actor.melee_weapon.is_in_dangerous_phase()

func is_blocking_attack_from(source: Combatant) -> bool:
	if get_current_weapon() != melee_weapon or not melee_weapon.is_blocking() or source == null:
		return false
	var source_offset := source.global_position.x - global_position.x
	return not is_zero_approx(source_offset) and signf(source_offset) == facing

func is_blocking_ranged_attack_from(source: Combatant) -> bool:
	if source == null or not is_instance_valid(source) or get_current_weapon() != melee_weapon:
		return false
	var source_offset := source.global_position.x - global_position.x
	if is_zero_approx(source_offset) or signf(source_offset) != facing:
		return false
	if melee_weapon.is_blocking():
		return true
	# The hired lightsaber samurai's normal two-cut animation carries an active
	# blade across its front. It can catch bullets and terminate beams during
	# that complete attack, but it does not turn the attack into a melee guard.
	return enemy_visual_profile == "chinese_2" \
		and melee_weapon.is_attacking() \
		and not melee_weapon.is_counter_attack()

func try_reflect_projectile(projectile_source: Combatant) -> bool:
	if not reflect_projectiles_while_blocking or projectile_source == null:
		return false
	if not is_instance_valid(projectile_source) or projectile_source.team_id == team_id:
		return false
	var source_offset := projectile_source.global_position.x - global_position.x
	if get_current_weapon() != melee_weapon or not melee_weapon.is_blocking():
		return false
	if is_zero_approx(source_offset) or signf(source_offset) != facing:
		return false
	_block_flash_remaining = 0.2
	feedback.play_parry()
	queue_redraw()
	return true

func force_environment_death(credited_attacker: Combatant = null) -> void:
	if not is_alive:
		return
	var info := DamageInfo.create(credited_attacker, health.current_health)
	info.is_environmental = true
	info.can_credit_kill = credited_attacker != null
	health.apply_damage(health.current_health)
	_die(info)

func get_recent_attacker(credit_window: float) -> Combatant:
	if last_attacker == null or not is_instance_valid(last_attacker):
		return null
	var now := Time.get_ticks_msec() / 1000.0
	return last_attacker if now - last_damage_time <= credit_window else null

func _die(info: DamageInfo) -> void:
	if not is_alive:
		return
	is_alive = false
	controls_enabled = false
	velocity = Vector2.ZERO
	movement.reset_state()
	knockback_immunity_override = false
	remove_meta("super_armor_active")
	remove_meta("empowered_laser_active")
	for weapon in weapons:
		weapon.reset_state()
	collision_shape.set_deferred("disabled", true)
	hurtbox.set_deferred("monitorable", false)
	# Keep the actor node visible while collisions and control are disabled so
	# CombatantVisual can play the source death sequence during the respawn delay.
	visible = true
	queue_redraw()
	died.emit(self, info)

func _physics_process(delta: float) -> void:
	_tick_runtime_state(delta)
	if not is_alive:
		return

	var command: CombatCommand
	var current := get_current_weapon()
	if controller != null and controls_enabled and _hitstun_remaining <= 0.0:
		command = controller.get_command(self)
		if get_current_weapon_category() == &"gun" and not is_zero_approx(command.aim_direction.x):
			facing = signf(command.aim_direction.x)
		elif not is_zero_approx(command.move_axis):
			facing = signf(command.move_axis)
		if command.reset_requested:
			reset_requested.emit(self)
		if command.debug_self_damage_pressed:
			debug_self_damage_requested.emit(self)
		if command.switch_weapon_pressed:
			request_weapon_switch()
		current = get_current_weapon()
		if weapon_switch_remaining <= 0.0 and current != null:
			if current is GunWeapon:
				(current as GunWeapon).set_aim_direction(command.aim_direction)
			current.set_secondary_action(command.block_held)
			if command.reload_pressed:
				current.request_reload()
			var wants_primary_attack := command.primary_attack_pressed
			if current is GunWeapon and (current as GunWeapon).gun_data.automatic:
				wants_primary_attack = command.primary_attack_pressed or command.primary_attack_held
			if wants_primary_attack:
				current.request_primary_attack(command.aim_direction)
		elif current != null:
			current.set_secondary_action(false)
		if melee_weapon.equipped and melee_weapon.is_attacking():
			movement.cancel_jump_charge()
			command.jump_pressed = false
			command.jump_held = false
			command.jump_released = false
		if current != null:
			command.move_axis *= current.get_movement_multiplier()
	else:
		command = _idle_command.reset()
		if current != null:
			current.set_secondary_action(false)
			movement.cancel_jump_charge()

	movement.apply(self, command, delta)
	if not _was_grounded and is_on_floor():
		feedback.play_landing()
	if global_position.y > death_height:
		fell.emit(self)
	_was_grounded = is_on_floor()

func _tick_runtime_state(delta: float) -> void:
	spawn_protection_remaining = maxf(0.0, spawn_protection_remaining - delta)
	_hitstun_remaining = maxf(0.0, _hitstun_remaining - delta)
	_damage_flash_remaining = maxf(0.0, _damage_flash_remaining - delta)
	_block_flash_remaining = maxf(0.0, _block_flash_remaining - delta)
	if weapon_switch_remaining > 0.0:
		weapon_switch_remaining = maxf(0.0, weapon_switch_remaining - delta)
		if weapon_switch_remaining <= 0.0:
			get_current_weapon().on_equip()

func _draw() -> void:
	if not is_alive:
		return
	if show_world_health_bar:
		draw_rect(Rect2(-21, world_health_bar_y, 42, 5), Color(0.06, 0.07, 0.09, 0.9), true)
		draw_rect(Rect2(-20, world_health_bar_y + 1.0, 40 * health.get_ratio(), 3), Color("64e572"), true)
