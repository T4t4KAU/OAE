class_name ArenaRules
extends Resource

@export_range(1, 100, 1) var score_limit := 10
@export_range(10.0, 3600.0, 1.0) var match_duration := 300.0
@export_range(0.0, 10.0, 0.1) var countdown_duration := 3.0
@export_range(0.0, 10.0, 0.1) var respawn_delay := 2.0
@export_range(0.0, 10.0, 0.1) var spawn_protection_duration := 1.0
@export_range(-10, 0, 1) var suicide_penalty := -1
@export var sudden_death_enabled := true

