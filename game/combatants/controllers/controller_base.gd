class_name ControllerBase
extends Node

var _reusable_command := CombatCommand.new()

func get_command(_combatant: Combatant) -> CombatCommand:
	return _reusable_command.reset()
