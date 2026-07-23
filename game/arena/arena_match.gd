extends Node2D

enum MatchState { COUNTDOWN, ACTIVE, SUDDEN_DEATH, FINISHED }

const COMBATANT_SCENE := preload("res://game/combatants/combatant.tscn")
const PLAYER_CONTROLLER := preload("res://game/combatants/controllers/player_controller.gd")
const BOT_CONTROLLER := preload("res://game/combatants/controllers/bot_controller.gd")
const DEBUG_SELF_DAMAGE := 25.0
const DAMAGE_CREDIT_WINDOW := 5.0
const HEALTH_BAR_TEXTURES: Array[Texture2D] = [
	preload("res://assets/craftpix/cyberpunk_gui/health/health_1.png"),
	preload("res://assets/craftpix/cyberpunk_gui/health/health_2.png"),
	preload("res://assets/craftpix/cyberpunk_gui/health/health_3.png"),
	preload("res://assets/craftpix/cyberpunk_gui/health/health_4.png"),
	preload("res://assets/craftpix/cyberpunk_gui/health/health_5.png"),
	preload("res://assets/craftpix/cyberpunk_gui/health/health_6.png"),
	preload("res://assets/craftpix/cyberpunk_gui/health/health_7.png"),
	preload("res://assets/craftpix/cyberpunk_gui/health/health_8.png"),
]

const SPAWN_POINTS: Array[Vector2] = [
	Vector2(280, 530),
	Vector2(1000, 410),
	Vector2(470, 325),
	Vector2(810, 325),
]
const COLORS: Array[Color] = [
	Color("55d6be"),
	Color("ff6b6b"),
	Color("ffd166"),
	Color("8c78ff"),
]

@export var rules: ArenaRules

@onready var roster_label: Label = %RosterLabel
@onready var state_label: Label = %StateLabel
@onready var timer_label: Label = %TimerLabel
@onready var event_label: Label = %EventLabel
@onready var player_health: TextureRect = %PlayerHealth
@onready var player_health_text: Label = %PlayerHealthText
@onready var respawn_label: Label = %RespawnLabel
@onready var result_panel: Control = %ResultPanel
@onready var result_label: Label = %ResultLabel
@onready var game_settings = get_node("/root/GameSettings")
@onready var player_profile = get_node("/root/PlayerProfile")

var combatants: Array[Combatant] = []
var scores: Dictionary = {}
var deaths: Dictionary = {}
var respawn_timers: Dictionary = {}
var match_state := MatchState.COUNTDOWN
var state_remaining := 0.0
var match_remaining := 0.0
var _event_remaining := 0.0
var _hud_refresh_remaining := 0.0

func _ready() -> void:
	GameCursor.set_aim_cursor()
	if rules == null:
		rules = ArenaRules.new()
	game_settings.language_changed.connect(_on_language_changed)
	_apply_localized_ui()
	for index in 4:
		_spawn_combatant(index)
	_start_new_match()

func _exit_tree() -> void:
	GameCursor.clear_cursor()

func _process(delta: float) -> void:
	_hud_refresh_remaining = maxf(0.0, _hud_refresh_remaining - delta)
	_event_remaining = maxf(0.0, _event_remaining - delta)
	if _event_remaining <= 0.0:
		event_label.text = ""

	match match_state:
		MatchState.COUNTDOWN:
			state_remaining -= delta
			state_label.text = str(maxi(1, ceili(state_remaining))) if state_remaining > 0.0 else game_settings.text("arena_state_fight")
			if state_remaining <= 0.0:
				_begin_active_match()
		MatchState.ACTIVE:
			match_remaining = maxf(0.0, match_remaining - delta)
			if match_remaining <= 0.0:
				_resolve_time_limit()
		MatchState.SUDDEN_DEATH:
			state_label.text = game_settings.text("arena_state_sudden_death")
		MatchState.FINISHED:
			if Input.is_action_just_pressed("restart_match"):
				_start_new_match()

	_update_respawns(delta)
	if _hud_refresh_remaining <= 0.0:
		_update_time_display()
		_update_player_status()
		_hud_refresh_remaining = 0.05

func _spawn_combatant(index: int) -> void:
	var combatant := COMBATANT_SCENE.instantiate() as Combatant
	combatant.display_name = "PLAYER" if index == 0 else "BOT %d" % index
	combatant.team_id = index
	combatant.body_color = COLORS[index]
	combatant.visual_variant = index
	combatant.show_world_health_bar = index != 0
	combatant.spawn_position = SPAWN_POINTS[index]
	combatant.position = SPAWN_POINTS[index]
	combatant.fell.connect(_on_combatant_fell)
	combatant.reset_requested.connect(_on_combatant_reset_requested)
	combatant.debug_self_damage_requested.connect(_on_debug_self_damage_requested)
	combatant.damage_taken.connect(_on_combatant_damage_taken)
	combatant.died.connect(_on_combatant_died)
	if index == 0:
		combatant.set_controller(PLAYER_CONTROLLER.new())
	else:
		var bot := BOT_CONTROLLER.new() as BotController
		bot.configure(1000 + index * 97, -1.0 if index % 2 == 0 else 1.0)
		combatant.set_controller(bot)
	$Combatants.add_child(combatant)
	if index == 0:
		combatant.apply_visual_scale_multiplier(1.2)
	combatants.append(combatant)
	scores[combatant] = 0
	deaths[combatant] = 0

func _start_new_match() -> void:
	match_state = MatchState.COUNTDOWN
	state_remaining = rules.countdown_duration
	match_remaining = rules.match_duration
	respawn_timers.clear()
	result_panel.visible = false
	event_label.text = ""
	state_label.text = game_settings.text("arena_state_ready")
	for index in combatants.size():
		var combatant := combatants[index]
		scores[combatant] = 0
		deaths[combatant] = 0
		combatant.prepare_for_match(SPAWN_POINTS[index])
	_update_roster()
	_update_player_status()

func _begin_active_match() -> void:
	match_state = MatchState.ACTIVE
	state_label.text = game_settings.text("arena_state_active")
	for combatant in combatants:
		if combatant.is_alive:
			combatant.controls_enabled = true
	_show_event(game_settings.text("arena_state_fight"))

func _on_debug_self_damage_requested(combatant: Combatant) -> void:
	if match_state != MatchState.ACTIVE and match_state != MatchState.SUDDEN_DEATH:
		return
	var info := DamageInfo.create(null, DEBUG_SELF_DAMAGE, Vector2(0, -80), 0.1)
	info.can_credit_kill = false
	combatant.receive_damage(info)

func _on_combatant_damage_taken(_combatant: Combatant, _info: DamageInfo, _amount: float) -> void:
	_update_player_status()

func _on_combatant_died(victim: Combatant, final_damage: DamageInfo) -> void:
	if match_state == MatchState.FINISHED:
		return
	deaths[victim] = int(deaths.get(victim, 0)) + 1
	var killer := final_damage.source_actor
	if killer != null and is_instance_valid(killer) and killer != victim and final_damage.can_credit_kill:
		scores[killer] = int(scores.get(killer, 0)) + 1
		_show_event(game_settings.text("arena_event_defeat") % [killer.display_name, victim.display_name])
	else:
		scores[victim] = int(scores.get(victim, 0)) + rules.suicide_penalty
		_show_event(game_settings.text("arena_event_suicide") % victim.display_name)

	respawn_timers[victim] = rules.respawn_delay
	victim.respawn_remaining = rules.respawn_delay
	_update_roster()
	if killer != null and int(scores.get(killer, 0)) >= rules.score_limit:
		_finish_match(killer)
	elif match_state == MatchState.SUDDEN_DEATH:
		var leader := _get_unique_leader()
		if leader != null:
			_finish_match(leader)

func _on_combatant_fell(combatant: Combatant) -> void:
	if not combatant.is_alive:
		return
	combatant.force_environment_death(combatant.get_recent_attacker(DAMAGE_CREDIT_WINDOW))

func _on_combatant_reset_requested(combatant: Combatant) -> void:
	if not combatant.is_alive or match_state == MatchState.FINISHED:
		return
	combatant.reset_to_spawn(_find_safest_spawn(combatant), rules.spawn_protection_duration)
	combatant.controls_enabled = match_state == MatchState.ACTIVE or match_state == MatchState.SUDDEN_DEATH
	_show_event(game_settings.text("arena_event_reset") % combatant.display_name)

func _update_respawns(delta: float) -> void:
	if match_state == MatchState.FINISHED:
		return
	var had_pending_respawn := not respawn_timers.is_empty()
	for combatant in respawn_timers.keys():
		var remaining := float(respawn_timers[combatant]) - delta
		respawn_timers[combatant] = remaining
		combatant.respawn_remaining = maxf(0.0, remaining)
		if remaining <= 0.0:
			respawn_timers.erase(combatant)
			combatant.reset_to_spawn(_find_safest_spawn(combatant), rules.spawn_protection_duration)
			combatant.controls_enabled = match_state == MatchState.ACTIVE or match_state == MatchState.SUDDEN_DEATH
			_update_roster()
	if had_pending_respawn:
		_update_roster()

func _resolve_time_limit() -> void:
	var leader := _get_unique_leader()
	if leader != null or not rules.sudden_death_enabled:
		_finish_match(leader if leader != null else combatants[0])
		return
	match_state = MatchState.SUDDEN_DEATH
	state_label.text = game_settings.text("arena_state_sudden_death")
	_show_event(game_settings.text("arena_event_sudden_death"))

func _get_unique_leader() -> Combatant:
	var leader: Combatant
	var highest := -INF
	var tied := false
	for combatant in combatants:
		var score := int(scores.get(combatant, 0))
		if score > highest:
			highest = score
			leader = combatant
			tied = false
		elif score == highest:
			tied = true
	return null if tied else leader

func _finish_match(winner: Combatant) -> void:
	if match_state == MatchState.FINISHED:
		return
	match_state = MatchState.FINISHED
	for combatant in combatants:
		combatant.controls_enabled = false
	result_panel.visible = true
	var reward: int = player_profile.grant_credits(250 if winner == combatants[0] else 80)
	result_label.text = game_settings.text("arena_result_reward") % [
		winner.display_name,
		int(scores.get(winner, 0)),
		reward,
	]
	state_label.text = game_settings.text("arena_state_finished")
	_update_roster()

func _find_safest_spawn(subject: Combatant) -> Vector2:
	var best_point := SPAWN_POINTS[0]
	var best_distance := -1.0
	for point in SPAWN_POINTS:
		var nearest_enemy := INF
		for other in combatants:
			if other != subject and other.is_alive:
				nearest_enemy = minf(nearest_enemy, point.distance_squared_to(other.global_position))
		if nearest_enemy > best_distance:
			best_distance = nearest_enemy
			best_point = point
	return best_point

func _update_roster() -> void:
	var lines: PackedStringArray = []
	for combatant in combatants:
		var status: String = "" if combatant.is_alive else game_settings.text("arena_respawn") % combatant.respawn_remaining
		lines.append(game_settings.text("arena_roster_line") % [
			combatant.display_name,
			int(scores.get(combatant, 0)),
			int(deaths.get(combatant, 0)),
			status,
		])
	roster_label.text = "\n".join(lines)

func _update_time_display() -> void:
	if match_state == MatchState.SUDDEN_DEATH:
		timer_label.text = "∞"
		return
	var seconds := ceili(match_remaining)
	timer_label.text = "%02d:%02d" % [seconds / 60, seconds % 60]

func _update_player_status() -> void:
	if combatants.is_empty():
		return
	var player := combatants[0]
	var health_frame := clampi(int(round((1.0 - player.health.get_ratio()) * (HEALTH_BAR_TEXTURES.size() - 1))), 0, HEALTH_BAR_TEXTURES.size() - 1)
	player_health.texture = HEALTH_BAR_TEXTURES[health_frame]
	player_health_text.text = "%d / %d" % [player.health.current_health, player.health.max_health]
	if not player.is_alive:
		respawn_label.text = game_settings.text("arena_respawn_countdown") % player.respawn_remaining
	elif player.spawn_protection_remaining > 0.0:
		respawn_label.text = game_settings.text("arena_spawn_protection") % player.spawn_protection_remaining
	elif player.movement.is_dashing():
		respawn_label.text = game_settings.text("arena_dash_active")
	elif player.movement.get_dash_cooldown_remaining() > 0.0:
		respawn_label.text = game_settings.text("arena_dash_cooldown") % player.movement.get_dash_cooldown_remaining()
	elif player.movement.is_jump_charging():
		var charge_key := "arena_jump_charge_run" if player.movement.get_jump_run_up_ratio() >= 0.45 else "arena_jump_charge"
		respawn_label.text = game_settings.text(charge_key) % int(round(player.movement.get_jump_charge_ratio() * 100.0))
	elif player.weapon_switch_remaining > 0.0:
		respawn_label.text = game_settings.text("arena_weapon_switch") % player.weapon_switch_remaining
	elif player.get_current_weapon_category() == &"gun":
		var gun := player.get_current_gun()
		var weapon_name := gun.gun_data.display_name
		if gun.is_reloading():
			respawn_label.text = game_settings.text("arena_weapon_reload") % [weapon_name, gun.reload_remaining, gun.magazine_ammo, gun.gun_data.magazine_size]
		elif gun.aiming:
			respawn_label.text = game_settings.text("arena_weapon_aim") % [weapon_name, gun.magazine_ammo, gun.gun_data.magazine_size]
		else:
			respawn_label.text = game_settings.text("arena_weapon_ammo") % [weapon_name, gun.magazine_ammo, gun.gun_data.magazine_size]
	elif player.melee_weapon.has_counter_opportunity():
		respawn_label.text = game_settings.text("arena_melee_counter")
	elif player.melee_weapon.is_blocking():
		respawn_label.text = game_settings.text("arena_melee_blocking")
	elif player.melee_weapon.is_attacking():
		respawn_label.text = game_settings.text("arena_melee_attacking") % player.melee_weapon.get_combo_display_step()
	else:
		respawn_label.text = game_settings.text("arena_melee_ready")

func _apply_localized_ui() -> void:
	$HUD/Subtitle.text = game_settings.text("arena_subtitle")
	$HUD/HelpPanel/Help.text = game_settings.text("arena_help")
	$HUD/RosterPanel/RosterTitle.text = game_settings.text("arena_score_title")
	$HUD/ResultPanel/Card/Heading.text = game_settings.text("arena_state_finished")

func _on_language_changed(_language_code: String) -> void:
	_apply_localized_ui()
	_update_roster()
	_update_player_status()
	match match_state:
		MatchState.ACTIVE:
			state_label.text = game_settings.text("arena_state_active")
		MatchState.SUDDEN_DEATH:
			state_label.text = game_settings.text("arena_state_sudden_death")
		MatchState.FINISHED:
			state_label.text = game_settings.text("arena_state_finished")

func _show_event(message: String) -> void:
	event_label.text = message
	_event_remaining = 2.5
