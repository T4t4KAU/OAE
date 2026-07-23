class_name WeaponBase
extends Node2D

signal attack_started
signal attack_finished
signal block_changed(is_blocking: bool)

@export var data: WeaponData

var wielder: Combatant
var equipped := false

func setup(owner_combatant: Combatant) -> void:
	wielder = owner_combatant

func request_primary_attack(_aim_direction := Vector2.ZERO) -> bool:
	return false

func set_secondary_action(_requested: bool) -> void:
	pass

func request_reload() -> bool:
	return false

func on_equip() -> void:
	equipped = true
	visible = true
	set_physics_process(true)

func on_unequip() -> void:
	equipped = false
	visible = false
	set_physics_process(false)

func can_switch_away() -> bool:
	return true

func get_category() -> StringName:
	return data.category if data != null else &"unknown"

func is_blocking() -> bool:
	return false

func is_attacking() -> bool:
	return false

func get_movement_multiplier() -> float:
	return 1.0

func interrupt() -> void:
	pass

func reset_state() -> void:
	pass
