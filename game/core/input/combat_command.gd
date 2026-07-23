class_name CombatCommand
extends RefCounted

## A single physics-frame command shared by player, bot, and future scripted controllers.

var move_axis: float = 0.0
var vertical_move_axis: float = 0.0
var aim_direction: Vector2 = Vector2.RIGHT
var jump_pressed: bool = false
var jump_held: bool = false
var jump_released: bool = false
var drop_through_pressed: bool = false
var dash_pressed: bool = false
var primary_attack_pressed: bool = false
var primary_attack_held: bool = false
var block_held: bool = false
var reload_pressed: bool = false
var switch_weapon_pressed: bool = false
var debug_self_damage_pressed: bool = false
var reset_requested: bool = false

func reset() -> CombatCommand:
	move_axis = 0.0
	vertical_move_axis = 0.0
	aim_direction = Vector2.RIGHT
	jump_pressed = false
	jump_held = false
	jump_released = false
	drop_through_pressed = false
	dash_pressed = false
	primary_attack_pressed = false
	primary_attack_held = false
	block_held = false
	reload_pressed = false
	switch_weapon_pressed = false
	debug_self_damage_pressed = false
	reset_requested = false
	return self
