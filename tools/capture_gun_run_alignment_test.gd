extends SceneTree

const COMBATANT_SCENE := preload("res://game/combatants/combatant.tscn")
const OUTPUT_PATH := "/tmp/oae_gun_run_alignment.png"

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var stage := Node2D.new()
	root.add_child(stage)
	current_scene = stage
	var background := ColorRect.new()
	background.position = Vector2.ZERO
	background.size = Vector2(1280, 720)
	background.color = Color("10182a")
	stage.add_child(background)
	for frame_index in 6:
		var actor := COMBATANT_SCENE.instantiate() as Combatant
		actor.show_world_health_bar = false
		actor.position = Vector2(120 + frame_index * 205, 360)
		actor.scale = Vector2.ONE * 3.0
		stage.add_child(actor)
		actor.set_physics_process(false)
		actor._equip_weapon_immediate(0)
		actor.primary_gun.set_aim_direction(Vector2.RIGHT)
		var visual := actor.get_node("Visual") as CombatantVisual
		visual.set_physics_process(false)
		visual._set_animation(&"gun_run")
		visual.frame = frame_index
		var appearance := actor.primary_gun.appearance
		appearance.set_process(false)
		appearance.visible = true
		appearance.update_body_anchor(&"gun_run", frame_index)
	for _frame in 3:
		await process_frame
	var image := root.get_texture().get_image()
	var error := image.save_png(OUTPUT_PATH)
	assert(error == OK)
	print("Gun-run alignment capture saved to %s" % OUTPUT_PATH)
	quit()
