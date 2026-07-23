class_name DamageInfo
extends RefCounted

## Runtime damage payload. Configuration belongs in weapon data; mutable hit data lives here.

var source_actor: Combatant
var source_id: StringName = &""
var damage_amount := 0.0
var damage_type: StringName = &"physical"
var hit_direction := Vector2.ZERO
var knockback_force := Vector2.ZERO
var stagger_duration := 0.0
var is_environmental := false
var can_credit_kill := true

static func create(
		source: Combatant,
		amount: float,
		knockback: Vector2 = Vector2.ZERO,
		stagger: float = 0.0
	) -> DamageInfo:
	var info := DamageInfo.new()
	info.source_actor = source
	info.source_id = StringName(source.display_name) if source != null else &""
	info.damage_amount = amount
	info.knockback_force = knockback
	info.hit_direction = knockback.normalized()
	info.stagger_duration = stagger
	return info

