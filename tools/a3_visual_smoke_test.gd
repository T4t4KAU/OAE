extends SceneTree

const COMBATANT_SCENE := preload("res://game/combatants/combatant.tscn")

func _init() -> void:
	var combatant := COMBATANT_SCENE.instantiate() as Combatant
	root.add_child(combatant)
	await process_frame

	var visual := combatant.get_node("Visual") as CombatantVisual
	assert(visual != null)
	assert(visual.texture != null)
	visual._set_animation(&"idle")
	assert(visual.hframes == 4)

	visual._set_animation(&"melee_attack_1")
	assert(visual.current_animation == &"melee_attack_1")
	assert(visual.hframes == 6)
	assert(visual.weapon_overlay.visible)
	assert(visual.weapon_overlay.texture != null)
	assert(visual.weapon_overlay.hframes == 6)
	assert(visual.weapon_overlay.texture.resource_path.ends_with("green_bayonet/attack.png"))

	visual._set_animation(&"hurt")
	assert(visual.hframes == 2)
	visual._set_animation(&"death")
	assert(visual.hframes == 6)
	visual._animation_elapsed = 2.0
	visual._update_frame()
	assert(visual.frame == 5)
	visual._set_animation(&"dash")
	assert(visual.hframes == 6)
	assert(visual.texture.resource_path.ends_with("main_character_extra_animations/1/Dash.png"))

	visual._set_animation(&"gun_idle")
	assert(visual.current_animation == &"gun_idle")
	assert(visual.hframes == 4)
	assert(visual.texture.resource_path.ends_with("primary/characters/biker/idle.png"))
	# Primary two-handed layers 6-10 must be paired with the pack's arm-free
	# Idle2/Run2/Jump2 bodies. Idle1 belongs to the one-handed secondary set.
	assert(visual.texture.get_width() == 48 * 4)
	assert(not visual.weapon_overlay.visible)
	var primary_appearance := combatant.primary_gun.appearance
	assert(primary_appearance.hand_sprite.z_index > primary_appearance.gun_sprite.z_index)
	assert(primary_appearance.hand_sprite.position == Vector2(-4, 5))
	assert(is_zero_approx(primary_appearance.hand_sprite.rotation))
	combatant.primary_gun.set_aim_direction(Vector2.RIGHT)
	assert(primary_appearance.current_pose == 3)
	assert(primary_appearance.hand_sprite.texture.resource_path.ends_with("primary/hands/biker_8.png"))
	assert(primary_appearance.gun_sprite.texture.resource_path.ends_with("primary/biker/gun_straight.png"))
	assert(primary_appearance.get_projectile_texture().resource_path.ends_with("primary/biker/bullet.png"))
	assert(primary_appearance.gun_sprite.position == Vector2(-0.5, 3))
	assert(is_zero_approx(combatant.primary_gun.rotation))
	visual._set_animation(&"gun_run")
	visual.frame = 2
	primary_appearance.update_body_anchor(&"gun_run", visual.frame)
	assert(primary_appearance.position == Vector2(6, 9))
	combatant.primary_gun.set_aim_direction(Vector2.LEFT)
	primary_appearance.update_body_anchor(&"gun_run", visual.frame)
	assert(primary_appearance.position == Vector2(-6, 9))
	combatant.primary_gun.set_aim_direction(Vector2.RIGHT)
	combatant.primary_gun.set_aim_direction(Vector2(1, -1))
	assert(primary_appearance.current_pose == 4)
	assert(primary_appearance.hand_sprite.texture.resource_path.ends_with("primary/hands/biker_9.png"))
	assert(primary_appearance.gun_sprite.texture.resource_path.ends_with("primary/biker/gun_diagonal.png"))
	assert(primary_appearance.gun_sprite.flip_v)
	assert(primary_appearance.gun_sprite.position == Vector2(-5, -7.5))
	combatant.primary_gun.set_aim_direction(Vector2.DOWN)
	assert(primary_appearance.current_pose == 1)
	assert(primary_appearance.hand_sprite.texture.resource_path.ends_with("primary/hands/biker_6.png"))
	assert(is_equal_approx(primary_appearance.gun_sprite.rotation, PI / 2.0))
	assert(primary_appearance.gun_sprite.position == Vector2(-9, 15.5))

	var secondary_appearance := combatant.gun_weapon.appearance
	combatant.gun_weapon.set_aim_direction(Vector2.RIGHT)
	assert(secondary_appearance.current_pose == 3)
	assert(secondary_appearance.hand_sprite.position == Vector2(-4, 5))
	assert(secondary_appearance.hand_sprite.texture.resource_path.ends_with("secondary/hands/biker_3.png"))
	assert(secondary_appearance.gun_sprite.texture.resource_path.ends_with("secondary/gun_straight.png"))
	assert(secondary_appearance.gun_sprite.position == Vector2(7, 0))
	combatant._equip_weapon_immediate(1)
	visual._physics_process(0.016)
	assert(visual.texture.resource_path.ends_with("secondary/characters/biker/jump.png"))

	var bullet := combatant.gun_weapon.gun_data.projectile_scene.instantiate() as Bullet
	root.add_child(bullet)
	var bullet_visual := bullet.get_node("Visual") as Sprite2D
	assert(combatant.primary_gun.gun_data.projectile_texture.resource_path.ends_with("primary/bullet.png"))
	assert(combatant.gun_weapon.gun_data.projectile_texture.resource_path.ends_with("secondary/bullet.png"))
	bullet.set_visual(combatant.gun_weapon.gun_data.projectile_texture, combatant.gun_weapon.gun_data.projectile_visual_scale)
	assert(bullet_visual.texture.resource_path.ends_with("secondary/bullet.png"))
	assert(bullet_visual.scale.is_equal_approx(Vector2(1.5, 1.5)))
	assert(bullet.get_node_or_null("AuthoredTrail1") != null)
	assert(bullet.get_node_or_null("AuthoredTrail2") != null)
	bullet.configure(combatant, Vector2(0.4, -0.9), 900.0, 16.0, 2.0)
	assert(is_equal_approx(bullet.rotation, Vector2(0.4, -0.9).angle()))
	bullet.queue_free()

	combatant.queue_free()
	for variant in [1, 2]:
		var variant_combatant := COMBATANT_SCENE.instantiate() as Combatant
		variant_combatant.visual_variant = variant
		root.add_child(variant_combatant)
		await process_frame
		var folder := "punk" if variant == 1 else "cyborg"
		var variant_appearance := variant_combatant.primary_gun.appearance
		variant_combatant.primary_gun.set_aim_direction(Vector2.RIGHT)
		assert(variant_appearance.hand_sprite.texture.resource_path.ends_with("primary/hands/%s_8.png" % folder))
		assert(variant_appearance.gun_sprite.texture.resource_path.ends_with("primary/%s/gun_straight.png" % folder))
		assert(variant_appearance.get_projectile_texture().resource_path.ends_with("primary/%s/bullet.png" % folder))
		variant_combatant.queue_free()
	print("A3.5 visual smoke test passed")
	quit()
