class_name ChallengeMatch
extends Node2D

enum ChallengeState { ACTIVE, BETWEEN_WAVES, BOSS, WON, LOST }

const COMBATANT_SCENE := preload("res://game/combatants/combatant.tscn")
const PLAYER_CONTROLLER := preload("res://game/combatants/controllers/player_controller.gd")
const BOT_CONTROLLER := preload("res://game/combatants/controllers/bot_controller.gd")
const MINION_CONTROLLER := preload("res://game/challenge/challenge_enemy_controller.gd")
const SUPPORT_CONTROLLER := preload("res://game/challenge/challenge_support_controller.gd")
const SINGER_SUPPORT_CONTROLLER := preload("res://game/challenge/singer_support_controller.gd")
const CRIMSON_WARRIOR_CONTROLLER := preload("res://game/challenge/crimson_warrior_controller.gd")
const CRIMSON_WALKER_CONTROLLER := preload("res://game/challenge/crimson_walker_controller.gd")
const CRIMSON_WARRIOR_VISUAL_Y := -48.0
const CRIMSON_WARRIOR_VISUAL_SCALE := 1.8
const MARAUDER_VISUAL_Y := -67.0
const MARAUDER_VISUAL_SCALE := 5.0 / 3.0
const MARAUDER_AIM_OFFSET := Vector2(140.0 / 3.0, -72.0)
const MARAUDER_HOVER_OFFSET := 140.0
const MARAUDER_APPROACH_DISTANCE := 320.0
const MARAUDER_ROOM_MARGIN_X := 420.0
const MARAUDER_MINIMUM_FLIGHT_Y := 240.0
const MARAUDER_MAXIMUM_FLIGHT_Y := 650.0
# Reduce the previously enlarged 140% presentation by 20%: 1.4 × 0.8 = 1.12.
const DRAGOON_VISUAL_SCALE_MULTIPLIER := 1.12
const DRAGOON_VISUAL_GROUND_CLEARANCE := 16.0
const DRAGOON_VISUAL_Y := -45.2
const DRAGOON_HEALTH_BAR_Y := -76.0
const DRAGOON_PROJECTILE_DAMAGE := 50.0
const DRAGOON_MOVEMENT_MULTIPLIER := 1.2
const DRAGOON_JUMP_MULTIPLIER := 1.4
const DRAGOON_PROJECTILE := preload("res://assets/craftpix/enemies/antagonist/2/Projectile.png")
const BATTLE_MECHA_PROJECTILE := preload(
	"res://assets/library/robots_mechs/battle_mecha/1/Special1.png"
)
const SINGER_PROJECTILE := preload(
	"res://assets/user_provided/vfx/laser_bullets_pack_66/Laser Sprites/07.png"
)
const BOSS_FIRE_SOUND := preload("res://assets/audio/guns/boss_big_gun.ogg")
const INDUSTRIAL_BOSS_FIRE_SOUND := preload(
	"res://assets/library/audio/prunus_gun_sounds/AK 47 15 rounds auto.ogg"
)
const SINGER_FIRE_SOUND := preload(
	"res://assets/user_provided/audio/futuristic_weapon_sfx_vol_1/Futuristic_plasma (2).wav"
)
const MINION_FIRE_SOUND := preload("res://assets/library/audio/prunus_gun_sounds/50 cal.ogg")
const MINION_LASER_FIRE_SOUND := preload(
	"res://assets/user_provided/audio/futuristic_weapon_sfx_vol_1/Futuristic_laser_rif_ (1).wav"
)
const MINION_LASER_PROJECTILE := preload(
	"res://assets/user_provided/vfx/laser_bullets_pack_66/Laser Sprites/10.png"
)
const REGULAR_BATTLE_MUSIC := preload("res://assets/audio/bgm/challenge_regular.mp3")
const BOSS_BATTLE_MUSIC := preload("res://assets/audio/bgm/challenge_boss.mp3")
const REGULAR_BATTLE_MUSIC_VOLUME_DB := -12.0
const BOSS_BATTLE_MUSIC_VOLUME_DB := -9.0

const PLAYER_SPAWN := Vector2(260, 700)
const TOTAL_ROUNDS := 18
const WAVE_COUNTS: Array[int] = [3, 3, 4, 4, 4, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5]
const MINION_BOUNTY_BASE := 25
const MINION_BOUNTY_PER_WAVE := 5
const BOSS_BOUNTY := 3000
const CRIMSON_WARRIOR_HEALTH := 5600.0
const MARAUDER_HEALTH := 8900.0
const CRIMSON_WALKER_HEALTH := 600.0
const CRIMSON_WALKER_BOUNTY := 450
const SUPPORT_RIFLE_COST := 450
const SUPPORT_SAMURAI_COST := 650
const SUPPORT_CANNONEER_COST := 1200
const SUPPORT_SINGER_COST := 900
const SUPPORT_COST := SUPPORT_RIFLE_COST
const MAX_SUPPORT_ALLIES := 2
const MEDKIT_COST := 150
const MEDKIT_HEAL_AMOUNT := 75.0
const SECONDARY_WEAPON_IDS: Array[String] = ["magnum", "rezok_g17", "rezok_model500"]
const ROOM_ENTRY_OFFSET := 240.0
const ROOM_CHECKPOINT_OFFSET := 270.0
const INDUSTRIAL_MINION_PROFILES: Array[String] = [
	"city_4",
	"seaport_6",
	"police_patrol_4",
]
const ENEMY_SPAWNS: Array[Vector2] = [
	Vector2(760, 700),
	Vector2(940, 700),
	Vector2(1120, 700),
	Vector2(1320, 700),
	Vector2(1500, 700),
]
const ELITE_SPAWNS: Array[Vector2] = [
	Vector2(680, 700),
	Vector2(1080, 700),
	Vector2(1460, 700),
]

@onready var challenge_map: ChallengeMap = $ChallengeMap
@onready var combatant_container: Node2D = $Combatants
@onready var health_fill: ColorRect = %HealthFill
@onready var health_text: Label = %HealthText
@onready var ammo_label: Label = %AmmoLabel
@onready var wave_label: Label = %WaveLabel
@onready var enemy_label: Label = %EnemyLabel
@onready var credits_label: Label = %CreditsLabel
@onready var event_label: Label = %EventLabel
@onready var boss_panel: Control = %BossPanel
@onready var boss_health_fill: ColorRect = %BossHealthFill
@onready var boss_health_text: Label = %BossHealthText
@onready var result_panel: Control = %ResultPanel
@onready var result_title: Label = %ResultTitle
@onready var result_hint: Label = %ResultHint
@onready var field_shop: ChallengeFieldShop = $FieldShop
@onready var game_settings = get_node("/root/GameSettings")
@onready var player_profile = get_node("/root/PlayerProfile")

var player: Combatant
var boss: Combatant
var living_enemies: Array[Combatant] = []
var support_allies: Array[Combatant] = []
var current_wave := 0
var challenge_state := ChallengeState.BETWEEN_WAVES
var next_wave_remaining := 0.8
var run_bounty_earned := 0
var equipped_weapon_id := "basic_rifle"
var equipped_shop_weapons := {
	"primary": "basic_rifle",
	"secondary": "basic_pistol",
	"melee": "basic_bayonet",
}
var _support_serial := 0
var _basic_primary_data: GunData
var _basic_secondary_data: GunData
var _basic_melee_data: WeaponData
var _hud_refresh_remaining := 0.0
var _event_remaining := 0.0
var _cleanup_actors: Array[Combatant] = []
var _cleanup_remaining: Array[float] = []
var _asset_prewarm_pending: Array[String] = []
var _prewarmed_battle_assets: Array[Resource] = []
var _asset_prewarm_cursor := 0
var current_room_index := 0
var _current_checkpoint := PLAYER_SPAWN
var battle_music: AudioStreamPlayer
var _active_music_source: AudioStream
var _pending_music_source: AudioStream

func _ready() -> void:
	GameCursor.set_aim_cursor()
	game_settings.language_changed.connect(_on_language_changed)
	_setup_battle_music()
	_spawn_player()
	_queue_battle_asset_prewarm()
	_apply_localized_ui()
	_update_hud()

func _exit_tree() -> void:
	GameCursor.clear_cursor()

func _process(delta: float) -> void:
	_update_battle_music(delta)
	_poll_battle_asset_prewarm()
	_update_death_cleanup(delta)
	_reconcile_living_enemies()
	_hud_refresh_remaining = maxf(0.0, _hud_refresh_remaining - delta)
	_event_remaining = maxf(0.0, _event_remaining - delta)
	if _event_remaining > 0.0:
		event_label.modulate.a = minf(1.0, _event_remaining / 0.5)
	elif event_label.modulate.a > 0.0:
		event_label.modulate.a = 0.0
	if challenge_state == ChallengeState.BETWEEN_WAVES:
		if current_wave == 0:
			next_wave_remaining = maxf(0.0, next_wave_remaining - delta)
			if next_wave_remaining <= 0.0:
				_start_next_room_encounter()
		elif is_zero_approx(next_wave_remaining):
			# Test and capture tools can still force the next encounter without
			# simulating a long walk through every room.
			next_wave_remaining = -1.0
			_start_next_room_encounter()
		else:
			_update_room_entry()
	elif (challenge_state == ChallengeState.WON or challenge_state == ChallengeState.LOST) \
			and Input.is_action_just_pressed("restart_match"):
		get_tree().reload_current_scene()
	if _hud_refresh_remaining <= 0.0:
		_update_hud()
		_hud_refresh_remaining = 0.05

func _setup_battle_music() -> void:
	battle_music = AudioStreamPlayer.new()
	battle_music.name = "BattleMusic"
	battle_music.volume_db = -30.0
	battle_music.bus = &"Master"
	battle_music.max_polyphony = 1
	add_child(battle_music)
	_active_music_source = REGULAR_BATTLE_MUSIC
	battle_music.stream = _make_looping_music(REGULAR_BATTLE_MUSIC)
	battle_music.play()

func _queue_battle_music(source: AudioStream) -> void:
	if source == null or source == _active_music_source or source == _pending_music_source:
		return
	_pending_music_source = source

func _update_battle_music(delta: float) -> void:
	if battle_music == null:
		return
	if _pending_music_source != null:
		battle_music.volume_db = move_toward(battle_music.volume_db, -32.0, 70.0 * delta)
		if battle_music.volume_db <= -31.9:
			_active_music_source = _pending_music_source
			_pending_music_source = null
			battle_music.stream = _make_looping_music(_active_music_source)
			battle_music.play()
	else:
		var target_volume := BOSS_BATTLE_MUSIC_VOLUME_DB \
			if _active_music_source == BOSS_BATTLE_MUSIC \
			else REGULAR_BATTLE_MUSIC_VOLUME_DB
		battle_music.volume_db = move_toward(
			battle_music.volume_db,
			target_volume,
			52.0 * delta
		)

func _make_looping_music(source: AudioStream) -> AudioStream:
	var looping_stream := source.duplicate() as AudioStream
	# MP3 and OGG imports expose the loop property. Using Object.set keeps this
	# helper reusable if later rooms select a different compressed stream type.
	looping_stream.set("loop", true)
	return looping_stream

func _queue_battle_asset_prewarm() -> void:
	var paths: Array[String] = []
	if player_profile.selected_challenge_map == "chinese_street":
		for unit_id in [4, 5, 6]:
			var unit_root := "res://assets/library/robots_mechs/chinese_street/%d" % unit_id
			for file_name in ["Idle.png", "Walk.png", "Attack.png", "Hurt.png", "Death.png"]:
				paths.append("%s/%s" % [unit_root, file_name])
		for entry in [
			["res://assets/library/robots_mechs/robot_sprite_pack/3", [
				"Idle.png", "Walk.png", "Attack1.png", "Attack4.png", "Attack7.png",
				"Attack8.png", "Special.png", "Hurt.png", "Death.png",
			]],
			["res://assets/library/robots_mechs/robot_sprite_pack/1", [
				"Idle.png", "Walk.png", "Attack1.png", "Attack2.png", "Attack3.png",
				"Attack4.png", "Special.png", "Hurt.png", "Death.png",
			]],
			["res://assets/library/humans/chinese_street/2", [
				"Idle.png", "Walk.png", "Attack.png", "Hurt.png", "Death.png",
			]],
			["res://assets/library/humans/chinese_street_bosses/2", [
				"Idle.png", "Walk.png", "Attack2.png", "Hurt.png", "Death.png",
			]],
			["res://assets/library/humans/chinese_street_bosses/3", [
				"Idle.png", "Walk.png", "Attack1_1.png", "Attack1_2.png", "Attack1_3.png",
				"Attack2_1.png", "Attack2_2.png", "Attack2_3.png", "Attack3.png",
				"Attack4.png", "Sneer.png", "Hurt.png", "Death.png",
			]],
		]:
			for file_name in entry[1]:
				paths.append("%s/%s" % [entry[0], file_name])
	else:
		for entry in [
			["res://assets/craftpix/enemies/city/4", [
				"Idle.png", "Walk.png", "Attack.png", "Hurt.png", "Death.png",
			]],
			["res://assets/library/robots_mechs/seaport_enemies/6", [
				"Idle.png", "Run.png", "Attack.png", "Hurt.png", "Death.png",
			]],
			["res://assets/library/robots_mechs/cyberpunk_police/4 Patrol", [
				"Idle.png", "Walk.png", "Attack.png", "Hurt.png", "Death.png",
			]],
		]:
			for file_name in entry[1]:
				paths.append("%s/%s" % [entry[0], file_name])
		for file_name in ["Idle.png", "Walk.png", "Attack1.png", "Hurt.png", "Death.png"]:
			paths.append("res://assets/craftpix/enemies/antagonist/2/%s" % file_name)
		for file_name in [
			"Idle.png", "Walk.png", "Walk_attack.png", "Attack.png",
			"Fly_up.png", "Fly_down.png", "Hurt.png", "Death.png",
			"Special1.png", "Special2.png",
		]:
			paths.append("res://assets/library/robots_mechs/battle_mecha/1/%s" % file_name)
	for path in paths:
		if not ResourceLoader.exists(path) or path in _asset_prewarm_pending:
			continue
		var request_error := ResourceLoader.load_threaded_request(path, "Texture2D", true)
		if request_error == OK:
			_asset_prewarm_pending.append(path)

func _poll_battle_asset_prewarm() -> void:
	if _asset_prewarm_pending.is_empty():
		return
	# Harvest at most four requests per render frame. Loading happens on worker
	# threads; this small budget prevents completed resources from being attached
	# to the cache in one large combat-frame burst.
	var checks := mini(4, _asset_prewarm_pending.size())
	for _check in checks:
		if _asset_prewarm_pending.is_empty():
			break
		_asset_prewarm_cursor = posmod(_asset_prewarm_cursor, _asset_prewarm_pending.size())
		var path := _asset_prewarm_pending[_asset_prewarm_cursor]
		var status := ResourceLoader.load_threaded_get_status(path)
		if status == ResourceLoader.THREAD_LOAD_LOADED:
			var resource := ResourceLoader.load_threaded_get(path)
			if resource != null:
				_prewarmed_battle_assets.append(resource)
			_asset_prewarm_pending.remove_at(_asset_prewarm_cursor)
		elif status == ResourceLoader.THREAD_LOAD_FAILED \
				or status == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			_asset_prewarm_pending.remove_at(_asset_prewarm_cursor)
		else:
			_asset_prewarm_cursor += 1

func _spawn_player() -> void:
	player = COMBATANT_SCENE.instantiate() as Combatant
	player.display_name = "PLAYER"
	player.team_id = 0
	player.visual_variant = 0
	player.show_world_health_bar = false
	player.death_height = 980.0
	player.spawn_position = PLAYER_SPAWN
	player.position = PLAYER_SPAWN
	combatant_container.add_child(player)
	player.collision_layer |= ChallengeMap.PLAYER_GATE_BODY_LAYER
	player.collision_mask |= ChallengeMap.ENCOUNTER_GATE_LAYER
	player.apply_visual_scale_multiplier(1.2)
	_basic_primary_data = player.primary_gun.data.duplicate(true) as GunData
	_basic_secondary_data = player.gun_weapon.data.duplicate(true) as GunData
	_basic_melee_data = player.melee_weapon.data.duplicate(true) as WeaponData
	player.primary_gun.data = _basic_primary_data.duplicate(true)
	player.gun_weapon.data = _basic_secondary_data.duplicate(true)
	player.melee_weapon.data = _basic_melee_data.duplicate(true)
	_refresh_loadout_names()
	player.health.max_health = 500.0
	player.health.reset_full()
	player.primary_gun.infinite_ammo = true
	player.gun_weapon.infinite_ammo = true
	player.set_controller(PLAYER_CONTROLLER.new())
	player.controls_enabled = true
	player.fell.connect(_on_combatant_fell)
	player.died.connect(_on_player_died)
	player.damage_taken.connect(_on_damage_taken)
	player.reset_requested.connect(_on_player_reset_requested)
	player.debug_self_damage_requested.connect(_on_player_debug_damage)
	var camera := Camera2D.new()
	camera.name = "PlayerCamera"
	camera.position = Vector2(0, -40)
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 7.0
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = int(ChallengeMap.WORLD_SIZE.x)
	camera.limit_bottom = 900
	camera.enabled = true
	player.add_child(camera)

func _spawn_next_wave() -> void:
	current_wave += 1
	_lock_encounter_room(current_wave - 1)
	challenge_state = ChallengeState.ACTIVE
	_show_event(game_settings.text("challenge_wave_start") % current_wave)
	var enemy_count := WAVE_COUNTS[current_wave - 1]
	for index in enemy_count:
		_spawn_minion(index)
	for index in _get_crimson_walker_count(current_wave):
		_spawn_wave_elite(index)

func _start_next_room_encounter() -> void:
	if current_wave >= WAVE_COUNTS.size():
		_spawn_boss()
	else:
		_spawn_next_wave()

func _update_room_entry() -> void:
	if player == null or not player.is_alive:
		return
	var next_room_index := current_wave
	var trigger_x := next_room_index * ChallengeMap.ROOM_WIDTH + ROOM_ENTRY_OFFSET
	if player.global_position.x >= trigger_x:
		_start_next_room_encounter()

func _lock_encounter_room(room_index: int) -> void:
	current_room_index = clampi(room_index, 0, ChallengeMap.ROOM_COUNT - 1)
	challenge_map.set_encounter_bounds(current_room_index, true)
	var room_left := current_room_index * ChallengeMap.ROOM_WIDTH
	_current_checkpoint = Vector2(room_left + ROOM_CHECKPOINT_OFFSET, PLAYER_SPAWN.y)
	if player != null:
		player.spawn_position = _current_checkpoint
	_gather_support_allies_in_room(room_left)

func _gather_support_allies_in_room(room_left: float) -> void:
	var room_right := room_left + ChallengeMap.ROOM_WIDTH
	for index in support_allies.size():
		var ally := support_allies[index]
		if not is_instance_valid(ally) or not ally.is_alive:
			continue
		# Allies behind the player remain in cleared rooms and walk/fly through
		# the permanently open rear boundary. Only an ally that somehow reached
		# the unopened room ahead is recovered to the current encounter.
		if ally.global_position.x >= room_right - 24.0:
			ally.global_position = Vector2(
				clampf(player.global_position.x - 72.0 - index * 44.0, room_left + 48.0, room_right - 48.0),
				player.global_position.y
			)
			ally.velocity = Vector2.ZERO

func _get_crimson_walker_count(wave: int) -> int:
	if wave < 10:
		return 0
	return 1 + floori(float(wave - 10) / 3.0)

func _spawn_wave_elite(index: int) -> void:
	if player_profile.selected_challenge_map == "chinese_street":
		_spawn_crimson_walker(index)
	else:
		_spawn_dragoon_elite(index)

func _spawn_minion(index: int) -> void:
	var enemy := COMBATANT_SCENE.instantiate() as Combatant
	enemy.display_name = "ENEMY %d-%d" % [current_wave, index + 1]
	enemy.team_id = 1
	# Both maps cycle three 48×48 units. Industrial slots 2 and 3 replace the
	# former green hover/tread robots with the supplied blue melee quadruped and
	# blue Patrol laser robot.
	enemy.enemy_visual_profile = "chinese_%d" % (4 + posmod(current_wave - 1, 3)) \
		if player_profile.selected_challenge_map == "chinese_street" \
		else INDUSTRIAL_MINION_PROFILES[posmod(current_wave - 1, INDUSTRIAL_MINION_PROFILES.size())]
	enemy.show_world_health_bar = true
	enemy.death_height = 980.0
	enemy.position = ENEMY_SPAWNS[index] + Vector2(current_room_index * ChallengeMap.ROOM_WIDTH, 0.0)
	enemy.spawn_position = enemy.position
	combatant_container.add_child(enemy)
	# The encounter gate is player-only. Enemies must be able to enter through
	# the front door and return naturally after being knocked outside it.
	enemy.collision_mask &= ~ChallengeMap.ENCOUNTER_GATE_LAYER
	# The 48 px mechanical minions were undersized beside the player at the
	# larger game resolution. Enlarge authored pixels by 20% while preserving
	# the existing collision footprint and floor baseline.
	var enemy_visual := enemy.get_node("Visual") as Sprite2D
	enemy_visual.scale *= 1.2
	enemy_visual.position.y -= 6.0
	enemy.health.max_health = 60.0 + current_wave * 12.0
	enemy.health.reset_full()
	# Enemy weapons need their own resources: raising their report must not
	# mutate the player's shared rifle/pistol data.
	enemy.primary_gun.data = enemy.primary_gun.data.duplicate(true)
	enemy.gun_weapon.data = enemy.gun_weapon.data.duplicate(true)
	enemy.melee_weapon.data = enemy.melee_weapon.data.duplicate(true)
	var controller := MINION_CONTROLLER.new() as ChallengeEnemyController
	if enemy.enemy_visual_profile == "police_patrol_4":
		enemy.primary_gun.gun_data.base_damage = 18.0
		enemy.primary_gun.gun_data.automatic = false
		enemy.primary_gun.gun_data.fire_interval = 0.82
		enemy.primary_gun.gun_data.projectile_speed = 1450.0
		enemy.primary_gun.gun_data.hip_spread_degrees = 0.0
		enemy.primary_gun.gun_data.aimed_spread_degrees = 0.0
		enemy.primary_gun.gun_data.recoil_degrees = 0.0
		enemy.primary_gun.gun_data.recoil_impulse = 35.0
		enemy.primary_gun.gun_data.projectile_visual_scale = 0.10
		enemy.primary_gun.gun_data.fire_volume_db = -6.0
		enemy.primary_gun.projectile_texture_override = MINION_LASER_PROJECTILE
		enemy.primary_gun.projectile_hframes_override = 1
		enemy.primary_gun.projectile_animation_fps_override = 0.0
		enemy.primary_gun.projectile_damage_type = &"laser"
		enemy.primary_gun.projectile_spawn_offset_override = Vector2(16.0, -3.0)
		enemy.primary_gun.fire_sound_override = MINION_LASER_FIRE_SOUND
		enemy.primary_gun.fire_audio.max_polyphony = 2
		enemy.primary_gun.shot_animation_duration = 0.38
		enemy.primary_gun.prewarm_fire_sound(MINION_LASER_FIRE_SOUND)
		controller.attack_range = 520.0
		enemy._equip_weapon_immediate(0)
	else:
		enemy.primary_gun.gun_data.fire_volume_db = -3.0
		enemy.gun_weapon.gun_data.fire_volume_db = -2.0
		enemy.primary_gun.fire_sound_override = MINION_FIRE_SOUND
		enemy.gun_weapon.fire_sound_override = MINION_FIRE_SOUND
		enemy.primary_gun.fire_audio.max_polyphony = 6
		enemy.gun_weapon.fire_audio.max_polyphony = 4
		enemy.primary_gun.prewarm_fire_sound(MINION_FIRE_SOUND)
		enemy.gun_weapon.prewarm_fire_sound(MINION_FIRE_SOUND)
		if enemy.enemy_visual_profile == "seaport_6":
			enemy.melee_weapon.data.base_damage = 24.0
			enemy.melee_weapon.data.attack_range = 70.0
			enemy.melee_weapon.data.windup_duration = 0.16
			enemy.melee_weapon.data.active_duration = 0.14
			enemy.melee_weapon.data.recovery_duration = 0.24
			enemy.melee_weapon.data.combo_damage_multipliers = PackedFloat32Array([1.0])
			enemy.melee_weapon.data.combo_knockback_multipliers = PackedFloat32Array([1.0])
			controller.attack_range = 70.0
		enemy._equip_weapon_immediate(2)
	enemy.primary_gun.reset_state()
	enemy.gun_weapon.reset_state()
	enemy.melee_weapon.reset_state()
	enemy.set_controller(controller)
	enemy.controls_enabled = true
	enemy.fell.connect(_on_combatant_fell)
	enemy.died.connect(_on_enemy_died)
	living_enemies.append(enemy)

func _spawn_crimson_walker(index: int) -> void:
	var elite := COMBATANT_SCENE.instantiate() as Combatant
	elite.display_name = game_settings.text("challenge_elite_crimson_walker")
	elite.team_id = 1
	elite.enemy_visual_profile = "robot_boss_3"
	elite.set_meta("kill_bounty", CRIMSON_WALKER_BOUNTY)
	elite.show_world_health_bar = true
	elite.death_height = 980.0
	elite.position = ELITE_SPAWNS[posmod(index, ELITE_SPAWNS.size())] \
		+ Vector2(current_room_index * ChallengeMap.ROOM_WIDTH, 0.0)
	elite.spawn_position = elite.position
	combatant_container.add_child(elite)
	elite.collision_mask &= ~ChallengeMap.ENCOUNTER_GATE_LAYER
	(elite.get_node("Visual") as Sprite2D).position.y = -22.0
	elite.primary_gun.appearance.position.y = -22.0
	elite.health.max_health = CRIMSON_WALKER_HEALTH
	elite.health.reset_full()
	elite.primary_gun.data = elite.primary_gun.data.duplicate(true)
	elite.primary_gun.gun_data.base_damage = 26.0
	elite.primary_gun.gun_data.fire_interval = 0.72
	elite.primary_gun.gun_data.projectile_speed = 1450.0
	elite.primary_gun.gun_data.fire_volume_db = -1.0
	elite.primary_gun.fire_audio.max_polyphony = 4
	elite.primary_gun.projectile_visible = false
	elite.primary_gun.shot_animation_duration = 0.48
	elite.primary_gun.reset_state()
	elite._equip_weapon_immediate(0)
	var controller := CRIMSON_WALKER_CONTROLLER.new()
	controller.configure(77103 + current_wave * 17 + index)
	elite.set_controller(controller)
	elite.controls_enabled = true
	elite.fell.connect(_on_combatant_fell)
	elite.died.connect(_on_enemy_died)
	living_enemies.append(elite)

func _spawn_dragoon_elite(index: int) -> void:
	var elite := COMBATANT_SCENE.instantiate() as Combatant
	elite.display_name = game_settings.text("challenge_elite_dragoon")
	elite.team_id = 1
	elite.enemy_visual_profile = "antagonist_2"
	elite.set_meta("kill_bounty", CRIMSON_WALKER_BOUNTY)
	elite.show_world_health_bar = true
	elite.world_health_bar_y = DRAGOON_HEALTH_BAR_Y
	elite.death_height = 980.0
	elite.position = ELITE_SPAWNS[posmod(index, ELITE_SPAWNS.size())] \
		+ Vector2(current_room_index * ChallengeMap.ROOM_WIDTH, 0.0)
	elite.spawn_position = elite.position
	combatant_container.add_child(elite)
	elite.collision_mask &= ~ChallengeMap.ENCOUNTER_GATE_LAYER
	(elite.get_node("Visual") as Sprite2D).position.y = -22.0
	elite.primary_gun.appearance.position.y = -22.0
	elite.apply_visual_scale_multiplier(DRAGOON_VISUAL_SCALE_MULTIPLIER)
	# The pack's visible boot/contact pose extends below the physical stance
	# baseline even though its alpha reaches row 95. Keep an explicit 16 px
	# visual clearance above the capsule's floor-facing edge; this is based on
	# the in-game platform contact, not merely the PNG cell boundary.
	(elite.get_node("Visual") as Sprite2D).position.y = DRAGOON_VISUAL_Y
	elite.health.max_health = CRIMSON_WALKER_HEALTH
	elite.health.reset_full()
	elite.primary_gun.data = elite.primary_gun.data.duplicate(true)
	elite.primary_gun.gun_data.base_damage = DRAGOON_PROJECTILE_DAMAGE
	elite.primary_gun.gun_data.fire_interval = 0.72
	elite.primary_gun.gun_data.projectile_speed = 1450.0
	elite.primary_gun.gun_data.fire_volume_db = -5.0
	elite.primary_gun.projectile_texture_override = DRAGOON_PROJECTILE
	elite.primary_gun.fire_sound_override = BOSS_FIRE_SOUND
	elite.primary_gun.fire_audio.max_polyphony = 3
	elite.primary_gun.shot_animation_duration = 0.48
	elite.primary_gun.prewarm_fire_sound(BOSS_FIRE_SOUND)
	elite.primary_gun.reset_state()
	elite._equip_weapon_immediate(0)
	elite.movement.max_speed *= DRAGOON_MOVEMENT_MULTIPLIER
	elite.movement.minimum_jump_velocity *= DRAGOON_JUMP_MULTIPLIER
	elite.movement.maximum_jump_velocity *= DRAGOON_JUMP_MULTIPLIER
	elite.movement.minimum_diagonal_jump_speed *= DRAGOON_JUMP_MULTIPLIER
	elite.movement.maximum_diagonal_jump_speed *= DRAGOON_JUMP_MULTIPLIER
	elite.movement.maximum_run_up_bonus_speed *= DRAGOON_JUMP_MULTIPLIER
	var controller := MINION_CONTROLLER.new() as ChallengeEnemyController
	controller.attack_range = 520.0
	elite.set_controller(controller)
	elite.controls_enabled = true
	elite.fell.connect(_on_combatant_fell)
	elite.died.connect(_on_enemy_died)
	living_enemies.append(elite)

func _spawn_boss() -> void:
	_lock_encounter_room(ChallengeMap.BOSS_ROOM_INDEX)
	_queue_battle_music(BOSS_BATTLE_MUSIC)
	challenge_state = ChallengeState.BOSS
	boss = COMBATANT_SCENE.instantiate() as Combatant
	boss.display_name = _get_boss_name()
	boss.team_id = 1
	boss.enemy_visual_profile = "robot_boss_1" \
		if player_profile.selected_challenge_map == "chinese_street" else "battle_mecha_1"
	boss.show_world_health_bar = false
	boss.death_height = 980.0
	var boss_room_left := ChallengeMap.BOSS_ROOM_INDEX * ChallengeMap.ROOM_WIDTH
	boss.position = Vector2(
		boss_room_left + (1220.0 if boss.enemy_visual_profile == "robot_boss_1" else 850.0),
		690.0 if boss.enemy_visual_profile == "robot_boss_1" else 620.0
	)
	boss.spawn_position = boss.position
	combatant_container.add_child(boss)
	boss.collision_mask &= ~ChallengeMap.ENCOUNTER_GATE_LAYER
	# Both map bosses use authored 96×96 frames. The crimson warrior's pixels
	# reach the bottom row and are enlarged to 180%, so its baseline is lifted
	# to -48 px to keep the authored feet on the collision body's floor line.
	(boss.get_node("Visual") as Sprite2D).position.y = CRIMSON_WARRIOR_VISUAL_Y \
		if boss.enemy_visual_profile == "robot_boss_1" else MARAUDER_VISUAL_Y
	if boss.enemy_visual_profile == "robot_boss_1":
		(boss.get_node("Visual") as Sprite2D).scale = \
			Vector2.ONE * CRIMSON_WARRIOR_VISUAL_SCALE
	else:
		(boss.get_node("Visual") as Sprite2D).scale = Vector2.ONE * MARAUDER_VISUAL_SCALE
		_configure_marauder_collision(boss)
	boss.primary_gun.appearance.position.y = CRIMSON_WARRIOR_VISUAL_Y \
		if boss.enemy_visual_profile == "robot_boss_1" else MARAUDER_VISUAL_Y
	boss.health.max_health = CRIMSON_WARRIOR_HEALTH \
		if boss.enemy_visual_profile == "robot_boss_1" else MARAUDER_HEALTH
	boss.health.reset_full()
	boss.primary_gun.data = boss.primary_gun.data.duplicate(true)
	boss.primary_gun.gun_data.base_damage = 48.0 \
		if boss.enemy_visual_profile == "robot_boss_1" else 20.0
	boss.primary_gun.gun_data.automatic = boss.enemy_visual_profile != "robot_boss_1"
	boss.primary_gun.gun_data.fire_interval = 0.24 \
		if boss.enemy_visual_profile == "robot_boss_1" else 0.12
	boss.primary_gun.gun_data.hip_spread_degrees = 2.0
	# Marauder fires ten times per second. Generic gun recoil writes directly to
	# body velocity (outside receive_damage), so permanent super armor cannot
	# suppress it; firing left repeatedly drove the boss right into the wall and
	# down toward the floor. Keep visual recoil/spread but remove body impulse.
	if boss.enemy_visual_profile == "battle_mecha_1":
		boss.primary_gun.gun_data.recoil_impulse = 0.0
	boss.primary_gun.projectile_texture_override = DRAGOON_PROJECTILE \
		if boss.enemy_visual_profile == "robot_boss_1" else BATTLE_MECHA_PROJECTILE
	boss.primary_gun.projectile_hframes_override = 1 \
		if boss.enemy_visual_profile == "robot_boss_1" else 6
	boss.primary_gun.projectile_animation_fps_override = 0.0 \
		if boss.enemy_visual_profile == "robot_boss_1" else 12.0
	boss.primary_gun.projectile_spawn_offset_override = Vector2.INF \
		if boss.enemy_visual_profile == "robot_boss_1" else MARAUDER_AIM_OFFSET
	boss.primary_gun.fire_sound_override = BOSS_FIRE_SOUND \
		if boss.enemy_visual_profile == "robot_boss_1" else INDUSTRIAL_BOSS_FIRE_SOUND
	# The crimson warrior's energy shot is played on its dedicated non-spatial
	# action voice by the controller. Silence the gun node to avoid a duplicate
	# generic report; Marauder uses the requested imported AK report.
	boss.primary_gun.gun_data.fire_volume_db = -80.0 \
		if boss.enemy_visual_profile == "robot_boss_1" else -4.0
	boss.primary_gun.shot_animation_duration = 0.5
	boss.primary_gun.fire_audio.max_polyphony = 4
	if boss.enemy_visual_profile != "robot_boss_1":
		# This source already contains a complete 15-round automatic burst.
		# Let each clip finish so successive projectiles do not stack multiple
		# full AK bursts on top of one another.
		boss.primary_gun.finish_fire_sound_before_retrigger = true
		boss.primary_gun.prewarm_fire_sound(INDUSTRIAL_BOSS_FIRE_SOUND)
	boss.primary_gun.reset_state()
	boss._equip_weapon_immediate(0)
	if boss.enemy_visual_profile == "robot_boss_1":
		boss.set_controller(CRIMSON_WARRIOR_CONTROLLER.new())
	else:
		# Marauder is deliberately slower and less agile than Crimson Warrior,
		# but its heavy chassis has permanent super armor: damage still applies
		# while knockback and hitstun cannot push it into the room wall/floor.
		boss.movement.max_speed = 180.0
		boss.movement.ground_acceleration = 1300.0
		boss.movement.air_acceleration = 650.0
		boss.movement.minimum_jump_velocity = -380.0
		boss.movement.maximum_jump_velocity = -620.0
		boss.movement.minimum_diagonal_jump_speed = 220.0
		boss.movement.maximum_diagonal_jump_speed = 300.0
		boss.movement.maximum_run_up_bonus_speed = 70.0
		# Reuse the authored Fly_up/Fly_down sheets for genuine hover movement.
		# Its complete flight envelope remains below the singer's 220/110/780.
		boss.flight_enabled = true
		boss.hover_flight_enabled = true
		boss.flight_speed = 150.0
		boss.flight_descent_speed = 75.0
		boss.flight_acceleration = 520.0
		# A hovering boss does not need terrain collision in the platform-free
		# final room. Removing the world mask prevents its large capsule from
		# wedging against the right wall/floor; the controller's explicit room
		# rectangle is now the sole, deterministic containment mechanism.
		boss.collision_mask = 0
		# Keep the body above grounded targets. This must not reuse the negative
		# muzzle Y offset: doing so makes the flight controller descend beneath
		# the floor and leaves the authored feet embedded in it.
		boss.flight_hover_offset = MARAUDER_HOVER_OFFSET
		boss.knockback_immunity_override = true
		boss.set_meta("super_armor_active", true)
		var controller := MINION_CONTROLLER.new() as ChallengeEnemyController
		controller.attack_range = 650.0
		controller.preferred_horizontal_distance = MARAUDER_APPROACH_DISTANCE
		controller.aim_origin_offset = MARAUDER_AIM_OFFSET
		controller.horizontal_air_fire = true
		controller.prioritize_player_actor = true
		controller.flight_containment_rect = Rect2(
			Vector2(
				boss_room_left + MARAUDER_ROOM_MARGIN_X,
				MARAUDER_MINIMUM_FLIGHT_Y
			),
			Vector2(
				ChallengeMap.ROOM_WIDTH - MARAUDER_ROOM_MARGIN_X * 2.0,
				MARAUDER_MAXIMUM_FLIGHT_Y - MARAUDER_MINIMUM_FLIGHT_Y
			)
		)
		boss.set_controller(controller)
	boss.controls_enabled = true
	boss.fell.connect(_on_combatant_fell)
	boss.died.connect(_on_enemy_died)
	living_enemies.append(boss)
	boss_panel.visible = true
	_show_event(game_settings.text("challenge_boss_arrives"))

func _configure_marauder_collision(marauder: Combatant) -> void:
	# The Marauder presentation was reduced to one third of its former 5× size;
	# scale the collision body and its offset by the same factor.
	var body_shape := CapsuleShape2D.new()
	body_shape.radius = 55.0 / 3.0
	body_shape.height = 400.0 / 3.0
	marauder.collision_shape.shape = body_shape
	marauder.collision_shape.position = Vector2(0.0, -54.0)
	var hurt_shape := body_shape.duplicate() as CapsuleShape2D
	var hurt_collision := marauder.hurtbox.get_node("CollisionShape2D") as CollisionShape2D
	hurt_collision.shape = hurt_shape
	hurt_collision.position = Vector2(0.0, -54.0)

func _on_enemy_died(victim: Combatant, final_damage: DamageInfo) -> void:
	var defeated_boss := victim == boss or challenge_state == ChallengeState.BOSS
	var bounty := _grant_kill_bounty(victim, defeated_boss, final_damage)
	living_enemies.erase(victim)
	_cleanup_enemy_later(victim)
	if not living_enemies.is_empty():
		if bounty > 0:
			_show_event(game_settings.text("challenge_bounty") % bounty)
		return
	_complete_encounter(defeated_boss, bounty)

func _reconcile_living_enemies() -> void:
	if challenge_state != ChallengeState.ACTIVE and challenge_state != ChallengeState.BOSS:
		return
	var removed_dead_entry := false
	for index in range(living_enemies.size() - 1, -1, -1):
		var enemy := living_enemies[index]
		if enemy == null or not is_instance_valid(enemy):
			living_enemies.remove_at(index)
			removed_dead_entry = true
		elif not enemy.is_alive:
			living_enemies.remove_at(index)
			_cleanup_enemy_later(enemy)
			removed_dead_entry = true
	if removed_dead_entry and living_enemies.is_empty():
		# The regular died signal handles rewards and reaches this state in the
		# same frame. This fallback prevents an invalid/dead stale roster entry
		# from keeping the encounter gates locked forever.
		_complete_encounter(challenge_state == ChallengeState.BOSS, 0)

func _complete_encounter(defeated_boss: bool, bounty: int) -> void:
	if defeated_boss:
		# The boss is the eighteenth encounter. Preserve that final wave state for
		# the victory overlay instead of leaving the HUD on the last regular wave.
		current_wave = TOTAL_ROUNDS
		_finish_challenge(true)
	else:
		challenge_state = ChallengeState.BETWEEN_WAVES
		next_wave_remaining = -1.0
		challenge_map.set_encounter_bounds(current_room_index, false)
		var advance_key: String = "challenge_advance_boss" \
			if current_wave >= WAVE_COUNTS.size() else "challenge_advance"
		var clear_message: String = game_settings.text("challenge_wave_clear_bounty") % [current_wave, bounty] \
			if bounty > 0 else game_settings.text("challenge_wave_clear") % current_wave
		_show_event(
			"%s · %s" % [clear_message, game_settings.text(advance_key)]
		)

func _grant_kill_bounty(victim: Combatant, defeated_boss: bool, final_damage: DamageInfo) -> int:
	var source := final_damage.source_actor
	if source == null or not is_instance_valid(source) or source.team_id != 0:
		return 0
	var bounty := int(victim.get_meta("kill_bounty", 0))
	if bounty <= 0:
		bounty = BOSS_BOUNTY if defeated_boss \
			else MINION_BOUNTY_BASE + current_wave * MINION_BOUNTY_PER_WAVE
	# Killing a minion is a hot combat path. Batch its profile persistence so a
	# synchronous ConfigFile write never runs inside the death frame.
	run_bounty_earned += player_profile.grant_credits(bounty, true)
	return bounty

func _cleanup_enemy_later(enemy: Combatant) -> void:
	if enemy == null or enemy in _cleanup_actors:
		return
	_cleanup_actors.append(enemy)
	_cleanup_remaining.append(1.1)

func _update_death_cleanup(delta: float) -> void:
	# Reclaim at most one full combatant tree per render frame. Area attacks can
	# kill several minions together; freeing all of their weapons, audio players
	# and visuals in one frame otherwise creates a second hitch after the death.
	var reclaimed_one := false
	for index in range(_cleanup_actors.size() - 1, -1, -1):
		var actor := _cleanup_actors[index]
		if not is_instance_valid(actor):
			_cleanup_actors.remove_at(index)
			_cleanup_remaining.remove_at(index)
			continue
		_cleanup_remaining[index] = maxf(0.0, _cleanup_remaining[index] - delta)
		if _cleanup_remaining[index] <= 0.0 and not reclaimed_one:
			actor.queue_free()
			_cleanup_actors.remove_at(index)
			_cleanup_remaining.remove_at(index)
			reclaimed_one = true

func _on_player_died(_victim: Combatant, _final_damage: DamageInfo) -> void:
	_finish_challenge(false)

func _on_support_died(ally: Combatant, _final_damage: DamageInfo) -> void:
	support_allies.erase(ally)
	_cleanup_enemy_later(ally)

func _on_combatant_fell(combatant: Combatant) -> void:
	if combatant.is_alive:
		combatant.force_environment_death(null)

func _on_damage_taken(_combatant: Combatant, _info: DamageInfo, _amount: float) -> void:
	_update_hud()

func _on_player_reset_requested(_combatant: Combatant) -> void:
	if player.is_alive:
		player.reset_to_spawn(_current_checkpoint, 0.6)
		player.controls_enabled = true

func _on_player_debug_damage(combatant: Combatant) -> void:
	var info := DamageInfo.create(null, 25.0, Vector2(0, -60), 0.1)
	info.can_credit_kill = false
	combatant.receive_damage(info)

func _finish_challenge(won: bool) -> void:
	if challenge_state == ChallengeState.WON or challenge_state == ChallengeState.LOST:
		return
	challenge_state = ChallengeState.WON if won else ChallengeState.LOST
	player.controls_enabled = false
	for enemy in living_enemies:
		if is_instance_valid(enemy):
			enemy.controls_enabled = false
	for ally in support_allies:
		if is_instance_valid(ally):
			ally.controls_enabled = false
	result_panel.visible = true
	result_title.text = game_settings.text("challenge_victory" if won else "challenge_defeat")
	if won:
		result_hint.text = "%s\n%s" % [
			game_settings.text("challenge_reward") % run_bounty_earned,
			game_settings.text("challenge_restart"),
		]
	else:
		result_hint.text = game_settings.text("challenge_restart")

func _update_hud() -> void:
	if player == null:
		return
	var player_ratio := player.health.get_ratio()
	var health_width := 248.0 * player_ratio
	if not is_equal_approx(health_fill.size.x, health_width):
		health_fill.size.x = health_width
	_set_label_text(health_text, "%d / %d" % [player.health.current_health, player.health.max_health])
	var current_gun := player.get_current_gun()
	var ammo_text := ""
	if player.movement.is_dashing():
		ammo_text = game_settings.text("arena_dash_active")
	elif player.movement.get_dash_cooldown_remaining() > 0.0:
		ammo_text = game_settings.text("arena_dash_cooldown") % player.movement.get_dash_cooldown_remaining()
	elif player.movement.is_jump_charging():
		var charge_key := "arena_jump_charge_run" if player.movement.get_jump_run_up_ratio() >= 0.45 else "arena_jump_charge"
		ammo_text = game_settings.text(charge_key) % int(round(player.movement.get_jump_charge_ratio() * 100.0))
	elif current_gun != null:
		ammo_text = "%s  ·  ∞" % current_gun.gun_data.display_name
	else:
		ammo_text = game_settings.text("arena_melee_ready")
	_set_label_text(ammo_label, ammo_text)
	_set_label_text(wave_label, game_settings.text("challenge_boss_wave") \
		if challenge_state == ChallengeState.BOSS \
			or (challenge_state == ChallengeState.WON and boss != null and is_instance_valid(boss)) \
		else game_settings.text("challenge_wave") % [current_wave, TOTAL_ROUNDS])
	_set_label_text(enemy_label, game_settings.text("challenge_enemies") % living_enemies.size())
	_set_label_text(credits_label, game_settings.text("challenge_credits") % [
		player_profile.credits, run_bounty_earned,
	])
	if boss != null and is_instance_valid(boss):
		var boss_ratio := boss.health.get_ratio()
		var boss_width := 460.0 * boss_ratio
		if not is_equal_approx(boss_health_fill.size.x, boss_width):
			boss_health_fill.size.x = boss_width
		_set_label_text(boss_health_text, "%d / %d" % [
			boss.health.current_health, boss.health.max_health,
		])

func _set_label_text(label: Label, value: String) -> void:
	if label.text != value:
		label.text = value

func _show_event(message: String) -> void:
	event_label.text = message
	event_label.modulate.a = 1.0
	_event_remaining = 2.1

func _apply_localized_ui() -> void:
	$HUD/Title.text = game_settings.text(
		"challenge_title_chinese" if player_profile.selected_challenge_map == "chinese_street" else "challenge_title"
	)
	$HUD/Help.text = game_settings.text("challenge_help")
	$HUD/PlayerPanel/PlayerName.text = game_settings.text("challenge_player")
	$HUD/BossPanel/BossName.text = _get_boss_name()
	if boss != null and is_instance_valid(boss):
		boss.display_name = _get_boss_name()
	_refresh_loadout_names()

func _get_boss_name() -> String:
	return game_settings.text(
		"challenge_boss_name_red" \
		if player_profile.selected_challenge_map == "chinese_street" else "challenge_boss_name"
	)

func _on_language_changed(_language_code: String) -> void:
	_apply_localized_ui()
	_update_hud()
	if field_shop != null and field_shop.is_open:
		field_shop._apply_language()

func can_open_field_shop() -> bool:
	return player != null and player.is_alive \
		and challenge_state != ChallengeState.WON and challenge_state != ChallengeState.LOST

func purchase_or_equip_weapon(weapon_id: String) -> StringName:
	var weapon: Dictionary = player_profile.get_weapon(weapon_id)
	if weapon.is_empty():
		return &"missing"
	var purchased := false
	if not player_profile.is_owned(weapon_id):
		var purchase_result: StringName = player_profile.purchase_weapon(weapon_id)
		if purchase_result != &"purchased":
			return purchase_result
		purchased = true
	_apply_shop_weapon(weapon_id, weapon)
	return &"purchased_equipped" if purchased else &"equipped"

func _apply_shop_weapon(weapon_id: String, weapon: Dictionary) -> void:
	var power: int = player_profile.get_weapon_power(weapon_id)
	var localized_name: String = player_profile.get_weapon_name(weapon, game_settings.language)
	if str(weapon.category) == "melee":
		var melee_data := _basic_melee_data.duplicate(true) as WeaponData
		melee_data.id = StringName(weapon_id)
		melee_data.display_name = localized_name
		melee_data.base_damage = maxf(22.0, 14.0 + power * 0.65)
		melee_data.attack_range = 66.0 + minf(10.0, power * 0.16)
		melee_data.knockback.x = 250.0 + power * 2.2
		player.melee_weapon.data = melee_data
		player.melee_weapon.reset_state()
		player._equip_weapon_immediate(2)
		equipped_shop_weapons.melee = weapon_id
	else:
		var uses_secondary: bool = weapon_id in SECONDARY_WEAPON_IDS
		var gun: GunWeapon = player.gun_weapon if uses_secondary else player.primary_gun
		var base_data: GunData = _basic_secondary_data if uses_secondary else _basic_primary_data
		var gun_data := base_data.duplicate(true) as GunData
		gun_data.id = StringName(weapon_id)
		gun_data.display_name = localized_name
		_configure_purchased_gun(gun_data, weapon_id, weapon, power, uses_secondary)
		gun.data = gun_data
		gun.infinite_ammo = true
		gun.reset_state()
		player._equip_weapon_immediate(1 if uses_secondary else 0)
		equipped_shop_weapons["secondary" if uses_secondary else "primary"] = weapon_id
	equipped_weapon_id = weapon_id

func _configure_purchased_gun(
		gun_data: GunData,
		weapon_id: String,
		weapon: Dictionary,
		power: int,
		uses_secondary: bool
	) -> void:
	var technology: String = str(weapon.get("technology", "traditional"))
	gun_data.base_damage = maxf(gun_data.base_damage, power * (0.70 if uses_secondary else 0.60))
	gun_data.automatic = not uses_secondary
	gun_data.fire_interval = 0.18 if uses_secondary else 0.11
	gun_data.magazine_size = 12 if uses_secondary else 24
	if technology == "cyberpunk":
		gun_data.projectile_speed = 1280.0
		gun_data.aimed_spread_degrees = 0.35
		gun_data.recoil_degrees = 0.75
		gun_data.recoil_impulse *= 0.8
	match weapon_id:
		"mini_uzi", "rezok_mp5":
			gun_data.automatic = true
			gun_data.fire_interval = 0.075
			gun_data.magazine_size = 36
			gun_data.base_damage = maxf(10.0, power * 0.40)
		"sniper_rifle", "rezok_scarh":
			gun_data.automatic = false
			gun_data.fire_interval = 0.42
			gun_data.magazine_size = 8
			gun_data.base_damage = power * 0.82
			gun_data.recoil_impulse = 150.0
		"plasma_rifle":
			gun_data.automatic = false
			gun_data.fire_interval = 0.28 / 1.2
			gun_data.magazine_size = 10
			gun_data.base_damage = 150.0
		"blue_laser":
			gun_data.automatic = true
			gun_data.fire_interval = 0.085
			gun_data.magazine_size = 32
			gun_data.base_damage = power * 0.48
		"magnum", "rezok_model500":
			gun_data.automatic = false
			gun_data.fire_interval = 0.34
			gun_data.magazine_size = 6
			gun_data.base_damage = power * 0.80
			gun_data.recoil_impulse = 125.0

func is_shop_weapon_equipped(weapon_id: String) -> bool:
	return weapon_id in equipped_shop_weapons.values()

func get_equipped_shop_weapon_name() -> String:
	if player == null:
		return "BASIC RIFLE"
	var current_id := str(equipped_shop_weapons.get(
		["primary", "secondary", "melee"][player.current_weapon_index],
		"basic_rifle"
	))
	var weapon: Dictionary = player_profile.get_weapon(current_id)
	if not weapon.is_empty():
		return player_profile.get_weapon_name(weapon, game_settings.language)
	match current_id:
		"basic_pistol":
			return game_settings.text("challenge_basic_secondary")
		"basic_bayonet":
			return game_settings.text("challenge_basic_melee")
		_:
			return game_settings.text("challenge_basic_primary")

func purchase_support(support_type := "rifle") -> StringName:
	_prune_support_allies()
	if support_allies.size() >= MAX_SUPPORT_ALLIES:
		return &"full"
	var cost := get_support_cost(support_type)
	if cost <= 0:
		return &"missing"
	if not player_profile.spend_credits(cost):
		return &"insufficient"
	_spawn_support_ally(support_type)
	return &"hired"

func get_support_cost(support_type: String) -> int:
	match support_type:
		"rifle":
			return SUPPORT_RIFLE_COST
		"samurai":
			return SUPPORT_SAMURAI_COST
		"cannoneer":
			return SUPPORT_CANNONEER_COST
		"singer":
			return SUPPORT_SINGER_COST
	return 0

func get_support_name(support_type: String) -> String:
	return game_settings.text("challenge_support_%s" % support_type)

func purchase_medkit() -> StringName:
	if player == null or not player.is_alive:
		return &"unavailable"
	if player.health.current_health >= player.health.max_health:
		return &"full"
	if not player_profile.spend_credits(MEDKIT_COST):
		return &"insufficient"
	var healed_amount := player.health.heal(MEDKIT_HEAL_AMOUNT)
	if healed_amount <= 0.0:
		player_profile.grant_credits(MEDKIT_COST)
		return &"unavailable"
	_update_hud()
	return &"healed"

func get_active_support_count() -> int:
	_prune_support_allies()
	return support_allies.size()

func _spawn_support_ally(support_type := "rifle") -> void:
	_support_serial += 1
	var ally := COMBATANT_SCENE.instantiate() as Combatant
	ally.display_name = "%s %d" % [get_support_name(support_type), _support_serial]
	ally.set_meta("support_serial", _support_serial)
	ally.set_meta("support_type", support_type)
	ally.team_id = 0
	ally.visual_variant = 1 + posmod(_support_serial - 1, 2)
	if support_type == "samurai":
		ally.enemy_visual_profile = "chinese_2"
	elif support_type == "cannoneer":
		ally.enemy_visual_profile = "chinese_boss_2"
	elif support_type == "singer":
		ally.enemy_visual_profile = "chinese_boss_3"
	ally.show_world_health_bar = true
	ally.death_height = 980.0
	ally.position = Vector2(
		clampf(player.global_position.x - 70.0, 100.0, ChallengeMap.WORLD_SIZE.x - 150.0),
		player.global_position.y - 8.0
	)
	ally.spawn_position = ally.position
	combatant_container.add_child(ally)
	# Allies deliberately retain the terrain-only mask from combatant.tscn.
	# They can cross encounter gates to regroup, while floors and world bounds
	# remain solid.
	ally.collision_mask &= ~ChallengeMap.ENCOUNTER_GATE_LAYER
	ally.health.max_health = 170.0
	if support_type == "samurai":
		ally.health.max_health = 1000.0
	elif support_type == "cannoneer":
		ally.health.max_health = 1000.0
	elif support_type == "singer":
		ally.health.max_health = 700.0
	ally.health.reset_full()
	ally.primary_gun.data = ally.primary_gun.data.duplicate(true)
	ally.gun_weapon.data = ally.gun_weapon.data.duplicate(true)
	ally.melee_weapon.data = ally.melee_weapon.data.duplicate(true)
	ally.primary_gun.infinite_ammo = true
	ally.gun_weapon.infinite_ammo = true
	if support_type == "samurai":
		ally.melee_weapon.data = ally.melee_weapon.data.duplicate(true)
		ally.melee_weapon.data.base_damage = 38.0
		ally.melee_weapon.data.attack_range = 78.0
		ally.melee_weapon.data.knockback = Vector2(360.0, -120.0)
		# The authored samurai attack is a quick raise -> falling-cut two-beat,
		# rather than the player's three-hit bayonet combo.
		# Twice the former slash speed: preserve the authored opening/up-cut/
		# down-cut order while halving the duration of every attack phase.
		ally.melee_weapon.data.windup_duration = 0.05
		ally.melee_weapon.data.active_duration = 0.065
		ally.melee_weapon.data.recovery_duration = 0.06
		ally.melee_weapon.data.combo_damage_multipliers = PackedFloat32Array([1.0])
		ally.melee_weapon.data.combo_knockback_multipliers = PackedFloat32Array([1.0])
		ally.melee_weapon.data.block_damage_multiplier = 0.1
		ally.melee_weapon.life_steal_ratio = 0.30
		ally.reflect_projectiles_while_blocking = true
		ally.perfect_parry_enabled = false
		# The old random guard counter is disabled. Its ranged defense now comes
		# from the blade arc of the normal attack itself.
		ally.guard_counter_chance = 0.0
		ally._equip_weapon_immediate(2)
		var samurai_controller := SUPPORT_CONTROLLER.new() as ChallengeSupportController
		samurai_controller.configure(ChallengeSupportController.Role.SAMURAI)
		ally.set_controller(samurai_controller)
	elif support_type == "cannoneer":
		(ally.get_node("Visual") as Sprite2D).position.y = -7.0
		ally.primary_gun.appearance.position.y = -7.0
		ally.primary_gun.data = ally.primary_gun.data.duplicate(true)
		ally.primary_gun.gun_data.base_damage = 300.0
		ally.primary_gun.gun_data.fire_interval = 1.24
		ally.primary_gun.gun_data.automatic = false
		# Attack2 is an authored horizontal beam. Random firearm spread or
		# accumulated muzzle climb would separate the invisible damage ray from
		# the pixels and could make it skip enemies farther down the same line.
		ally.primary_gun.gun_data.hip_spread_degrees = 0.0
		ally.primary_gun.gun_data.aimed_spread_degrees = 0.0
		ally.primary_gun.gun_data.recoil_degrees = 0.0
		ally.primary_gun.gun_data.recoil_impulse = 70.0
		ally.primary_gun.gun_data.projectile_speed = 6000.0
		ally.primary_gun.gun_data.projectile_visual_scale = 13.0
		# Attack2.png already contains the complete charge orb and laser beam.
		# Keep the fast gameplay ray but hide its duplicate bullet sprite.
		ally.primary_gun.projectile_visible = false
		ally.primary_gun.projectile_pierces_enemies = true
		ally.primary_gun.projectile_reflectable = false
		ally.primary_gun.projectile_damage_type = &"artillery_laser"
		ally.primary_gun.projectile_instant_distance = 2400.0
		# Match the invisible damage ray to Attack2.png's rendered chest beam.
		# The visual is shifted up 7 px and scaled 1.25, so (8, 5) becomes
		# approximately (10, -0.75) in combatant-local coordinates.
		ally.primary_gun.projectile_spawn_offset_override = Vector2(10.0, -0.75)
		# The generated PCM beam caused an audio-server conversion spike on every
		# shot. Reuse the imported, predecoded heavy-gun stream instead.
		ally.primary_gun.use_laser_sound = false
		ally.primary_gun.fire_sound_override = BOSS_FIRE_SOUND
		ally.primary_gun.gun_data.fire_volume_db = -6.0
		ally.primary_gun.fire_audio.max_polyphony = 1
		ally.primary_gun.prewarm_fire_sound(BOSS_FIRE_SOUND)
		# Chinese-street gunner Attack.png has six 48 px frames. Keep the
		# authored pose active long enough to show the complete cannon burst.
		ally.primary_gun.shot_animation_duration = 0.55
		ally.primary_gun.reset_state()
		ally._equip_weapon_immediate(0)
		var cannon_controller := SUPPORT_CONTROLLER.new() as ChallengeSupportController
		cannon_controller.configure(ChallengeSupportController.Role.CANNONEER)
		ally.set_controller(cannon_controller)
	elif support_type == "singer":
		var singer_visual := ally.get_node("Visual") as Sprite2D
		singer_visual.position.y = -17.0
		# The 72×72 singer sheet is taller than regular combatants. Keep the
		# health bar above the hair instead of crossing the face.
		ally.world_health_bar_y = -88.0
		ally.primary_gun.appearance.position.y = -17.0
		ally.flight_enabled = true
		ally.hover_flight_enabled = true
		ally.flight_speed = 220.0
		# Still visibly slower than ascent, but fast enough to cross a roof and
		# enter the tight heal lock before the target is defeated.
		ally.flight_descent_speed = 110.0
		ally.flight_acceleration = 780.0
		# Attack1_1 is the supplied four-frame hand-shot strip. Laser-bullet pack
		# number 07 supplies a compact cyan projectile matching the singer.
		ally.primary_gun.gun_data.base_damage = 20.0
		ally.primary_gun.gun_data.fire_interval = 0.34
		ally.primary_gun.gun_data.automatic = true
		ally.primary_gun.gun_data.hip_spread_degrees = 0.0
		ally.primary_gun.gun_data.aimed_spread_degrees = 0.0
		ally.primary_gun.gun_data.recoil_degrees = 0.0
		ally.primary_gun.gun_data.recoil_impulse = 0.0
		ally.primary_gun.gun_data.projectile_speed = 1250.0
		# The source has a large transparent/glow canvas; 10% produces a compact
		# roughly 12×12 shot instead of the former oversized 96 px presentation.
		ally.primary_gun.gun_data.projectile_visual_scale = 0.10
		ally.primary_gun.gun_data.fire_volume_db = -11.0
		ally.primary_gun.projectile_texture_override = SINGER_PROJECTILE
		ally.primary_gun.projectile_hframes_override = 1
		ally.primary_gun.projectile_animation_fps_override = 0.0
		ally.primary_gun.projectile_damage_type = &"energy"
		ally.primary_gun.projectile_spawn_offset_override = Vector2(22.0, -19.0)
		ally.primary_gun.fire_sound_override = SINGER_FIRE_SOUND
		ally.primary_gun.fire_audio.max_polyphony = 2
		ally.primary_gun.shot_animation_duration = 0.34
		ally.primary_gun.prewarm_fire_sound(SINGER_FIRE_SOUND)
		ally.primary_gun.reset_state()
		# Hover support must cross every one-way roof to reach a player/teammate
		# below it. A small downward nudge was frame- and platform-dependent;
		# explicit per-body exceptions make jump platforms transparent to the
		# singer while the full ground and world walls remain solid.
		for map_child in challenge_map.get_children():
			if map_child is StaticBody2D and map_child.get_meta("one_way", false):
				ally.add_collision_exception_with(map_child as PhysicsBody2D)
		ally._equip_weapon_immediate(0)
		ally.set_controller(SINGER_SUPPORT_CONTROLLER.new())
	else:
		ally._equip_weapon_immediate(0)
		var rifle_controller := BOT_CONTROLLER.new() as BotController
		rifle_controller.configure(45000 + _support_serial * 101, 1.0)
		ally.set_controller(rifle_controller)
	ally.apply_visual_scale_multiplier(1.2)
	ally.controls_enabled = true
	ally.fell.connect(_on_combatant_fell)
	ally.died.connect(_on_support_died)
	support_allies.append(ally)

func _prune_support_allies() -> void:
	for ally in support_allies.duplicate():
		if not is_instance_valid(ally) or not ally.is_alive:
			support_allies.erase(ally)

func _refresh_loadout_names() -> void:
	if player == null:
		return
	for slot_info in [
		[player.primary_gun, "challenge_basic_primary"],
		[player.gun_weapon, "challenge_basic_secondary"],
		[player.melee_weapon, "challenge_basic_melee"],
	]:
		var weapon_node: WeaponBase = slot_info[0]
		var weapon: Dictionary = player_profile.get_weapon(str(weapon_node.data.id))
		weapon_node.data.display_name = player_profile.get_weapon_name(weapon, game_settings.language) \
			if not weapon.is_empty() else game_settings.text(str(slot_info[1]))
	for ally in support_allies:
		if is_instance_valid(ally):
			var support_type := str(ally.get_meta("support_type", "rifle"))
			ally.display_name = "%s %d" % [
				get_support_name(support_type),
				int(ally.get_meta("support_serial", 1)),
			]
