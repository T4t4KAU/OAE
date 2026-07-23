class_name WeaponData
extends Resource

@export var id: StringName = &"weapon"
@export var display_name := "Weapon"
@export var category: StringName = &"melee"
@export_range(0.0, 1000.0, 1.0) var base_damage := 20.0
@export_range(0.0, 5.0, 0.01) var windup_duration := 0.12
@export_range(0.01, 5.0, 0.01) var active_duration := 0.10
@export_range(0.0, 5.0, 0.01) var recovery_duration := 0.28
@export_range(1.0, 300.0, 1.0) var attack_range := 64.0
@export var knockback := Vector2(260.0, -125.0)
@export_range(0.0, 2.0, 0.01) var stagger_duration := 0.20
@export_range(0.0, 1.0, 0.05) var movement_multiplier := 0.35
@export_range(0.0, 1.0, 0.05) var block_damage_multiplier := 0.30
@export_range(0.0, 1.0, 0.05) var block_knockback_multiplier := 0.35
@export var combo_damage_multipliers := PackedFloat32Array([1.0, 1.15, 1.45])
@export var combo_knockback_multipliers := PackedFloat32Array([1.0, 1.1, 1.65])
@export_range(0.05, 1.0, 0.01) var input_buffer_duration := 0.26
@export_range(0.05, 1.0, 0.01) var combo_input_window := 0.18
@export_range(0.05, 0.5, 0.01) var parry_window := 0.14
@export_range(0.1, 2.0, 0.05) var counter_opportunity_duration := 0.55
@export_range(0.0, 2.0, 0.05) var parried_attacker_stagger := 0.38
@export_range(0.0, 5.0, 0.05) var counter_damage_multiplier := 1.35
@export_range(0.0, 5.0, 0.05) var counter_knockback_multiplier := 1.45
@export_range(0.0, 1.0, 0.01) var counter_windup_duration := 0.07
@export_range(0.01, 1.0, 0.01) var counter_active_duration := 0.11
@export_range(0.0, 1.0, 0.01) var counter_recovery_duration := 0.24
