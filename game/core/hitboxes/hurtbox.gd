class_name Hurtbox
extends Area2D

@onready var combatant: Combatant = get_parent() as Combatant

func get_combatant() -> Combatant:
	return combatant

