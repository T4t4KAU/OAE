class_name HealthComponent
extends Node

signal health_changed(current: float, maximum: float)
signal depleted

@export var max_health := 100.0

var current_health := 100.0

func _ready() -> void:
	current_health = max_health
	health_changed.emit(current_health, max_health)

func apply_damage(amount: float) -> float:
	if amount <= 0.0 or current_health <= 0.0:
		return 0.0
	var previous := current_health
	current_health = maxf(0.0, current_health - amount)
	health_changed.emit(current_health, max_health)
	if current_health <= 0.0:
		depleted.emit()
	return previous - current_health

func heal(amount: float) -> float:
	if amount <= 0.0 or current_health <= 0.0 or current_health >= max_health:
		return 0.0
	var previous := current_health
	current_health = minf(max_health, current_health + amount)
	health_changed.emit(current_health, max_health)
	return current_health - previous

func reset_full() -> void:
	current_health = max_health
	health_changed.emit(current_health, max_health)

func get_ratio() -> float:
	return current_health / max_health if max_health > 0.0 else 0.0
