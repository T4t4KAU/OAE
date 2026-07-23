extends SceneTree

const CHALLENGE_SCENE := preload("res://game/challenge/challenge_match.tscn")
const SAMPLE_FRAMES := 720
const WARMUP_FRAMES := 180

class MotionProbeController extends ControllerBase:
	var direction := 1.0
	var ticks := 0

	func get_command(combatant: Combatant) -> CombatCommand:
		var command := _reusable_command.reset()
		ticks += 1
		if combatant.global_position.x >= 2050.0:
			direction = -1.0
		elif combatant.global_position.x <= 300.0:
			direction = 1.0
		command.move_axis = direction
		command.aim_direction = Vector2(direction, 0.0)
		command.dash_pressed = ticks % 240 == 1
		command.primary_attack_held = true
		command.primary_attack_pressed = true
		return command

var _challenge: ChallengeMatch
var _mode := "full"

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		_mode = args[0]
	if _mode == "cap_60":
		Engine.max_fps = 60
	elif _mode == "vsync_60":
		Engine.max_fps = 60
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED)
	elif _mode == "adaptive_60":
		Engine.max_fps = 60
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ADAPTIVE)
	var profile = root.get_node("PlayerProfile")
	profile.persistence_enabled = false
	profile.selected_challenge_map = "chinese_street"
	_challenge = CHALLENGE_SCENE.instantiate() as ChallengeMatch
	root.add_child(_challenge)
	current_scene = _challenge
	# Build the busiest normal wave immediately: player, five minions, three
	# walkers and both support roles. Large health pools keep the population and
	# hit feedback stable for the whole sample.
	_challenge.current_wave = 16
	var spawn_start := Time.get_ticks_usec()
	_challenge._spawn_next_wave()
	var spawn_msec := (Time.get_ticks_usec() - spawn_start) / 1000.0
	_challenge._spawn_support_ally("samurai")
	_challenge._spawn_support_ally("cannoneer")
	for actor in get_nodes_in_group("combatants"):
		if actor is Combatant:
			actor.health.max_health = 1000000.0
			actor.health.reset_full()
	_challenge.player.controls_enabled = false
	_challenge.player._equip_weapon_immediate(0)
	_challenge.player.primary_gun.infinite_ammo = true
	if _mode == "motion":
		_challenge.player.set_controller(MotionProbeController.new())
		_challenge.player.controls_enabled = true

	_apply_mode()
	for _frame in WARMUP_FRAMES:
		_fire_player()
		await process_frame

	var intervals: Array[float] = []
	var process_times: Array[float] = []
	var physics_times: Array[float] = []
	var last_tick := Time.get_ticks_usec()
	for _frame in SAMPLE_FRAMES:
		_fire_player()
		await process_frame
		var now := Time.get_ticks_usec()
		intervals.append((now - last_tick) / 1000.0)
		last_tick = now
		process_times.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
		physics_times.append(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0)

	_print_stats("frame_ms", intervals)
	_print_stats("process_ms", process_times)
	_print_stats("physics_ms", physics_times)
	print("mode=%s spawn_ms=%.3f objects=%d nodes=%d projectiles=%d effects=%d render_thread=%s vsync=%d max_fps=%d" % [
		_mode,
		spawn_msec,
		int(Performance.get_monitor(Performance.OBJECT_COUNT)),
		int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		get_nodes_in_group("projectiles").size(),
		(_challenge.get_node("CombatEffects") as CombatEffectPool).get_visible_effect_count(),
		ProjectSettings.get_setting("rendering/driver/threads/thread_model", "default"),
		DisplayServer.window_get_vsync_mode(),
		Engine.max_fps,
	])
	quit()

func _fire_player() -> void:
	if _mode != "no_projectiles":
		_challenge.player.primary_gun.request_primary_attack(Vector2.RIGHT)

func _apply_mode() -> void:
	match _mode:
		"no_audio":
			AudioServer.set_bus_mute(AudioServer.get_bus_index("Master"), true)
		"no_visual":
			for actor in get_nodes_in_group("combatants"):
				if actor is Combatant:
					(actor.get_node("Visual") as CombatantVisual).set_physics_process(false)
		"no_ai":
			for actor in get_nodes_in_group("combatants"):
				if actor is Combatant and actor != _challenge.player:
					actor.controls_enabled = false
					if actor.controller != null:
						actor.controller.set_process(false)
						actor.controller.set_physics_process(false)

func _print_stats(label: String, samples: Array[float]) -> void:
	var sorted := samples.duplicate()
	sorted.sort()
	var total := 0.0
	var over_12 := 0
	var over_17 := 0
	var over_25 := 0
	for value in samples:
		total += value
		over_12 += int(value > 12.0)
		over_17 += int(value > 17.0)
		over_25 += int(value > 25.0)
	print("%s avg=%.3f p95=%.3f p99=%.3f max=%.3f >12=%d >17=%d >25=%d" % [
		label,
		total / samples.size(),
		sorted[int((sorted.size() - 1) * 0.95)],
		sorted[int((sorted.size() - 1) * 0.99)],
		sorted[-1],
		over_12,
		over_17,
		over_25,
	])
