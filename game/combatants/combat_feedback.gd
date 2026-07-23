class_name CombatFeedback
extends Node

signal effect_spawned(kind: StringName)

const DAMAGE_TEXTURE := preload("res://assets/craftpix/platformer_effects/hit/damage.png")
const BLOCK_TEXTURE := preload("res://assets/craftpix/platformer_effects/guard/block.png")
const PARRY_TEXTURE := preload("res://assets/craftpix/platformer_effects/guard/parry.png")
const LANDING_TEXTURE := preload("res://assets/craftpix/platformer_effects/smoke/landing.png")
const RESPAWN_TEXTURE := preload("res://assets/craftpix/platformer_effects/smoke/respawn.png")
const FIRE_EXPLOSION_TEXTURE := preload(
	"res://assets/user_provided/vfx/fire_explosions_free/fire_explosion_vfx1.png"
)
const CRIMSON_LASER_EXPLOSION_SOUND := preload(
	"res://assets/user_provided/audio/deep_boom/mp3/v40_deep_boom.mp3"
)
const HUMAN_IMPACT_SOUND := preload("res://assets/audio/strikes/library/WAV/strike (20).wav")
const ROBOT_IMPACT_SOUND := preload(
	"res://assets/audio/swords_blades/library/Sword Impact/Sword Impact 07.wav"
)
const PLAYER_STRIKE_SOUND := preload(
	"res://assets/audio/strikes/library/MP3/strike (6).mp3"
)
const BALLISTIC_IMPACT_SOUND := preload(
	"res://assets/audio/swords_blades/library/Sword Impact/Sword Impact 07.wav"
)
const SWORD_HIT_SOUND := preload("res://assets/audio/swords_blades/sword_hit_24.wav")
const SWORD_SWING_SOUND := preload("res://assets/audio/swords_blades/sword_whoosh_03.wav")
const DRAGON_DRAW_SOUND := preload("res://assets/audio/swords_blades/sword_whoosh_03.wav")
const DRAGON_SLASH_SOUND := preload("res://assets/audio/swords_blades/sword_hit_24.wav")
const DRAGON_SHEATHE_SOUND := preload("res://assets/audio/swords_blades/sword_slide_03.wav")
const ENEMY_ATTACK_LIGHT_SOUND := preload("res://assets/audio/strikes/library/WAV/strike (20).wav")
const ENEMY_ATTACK_HEAVY_SOUND := preload("res://assets/audio/strikes/library/WAV/strike (2).wav")
const ENEMY_ENERGY_ATTACK_SOUND := preload("res://assets/audio/guns/boss_big_gun.ogg")

static var _frames_cache: Dictionary = {}
static var _impact_window_msec := -1000
static var _impact_voices_in_window := 0
static var _action_window_msec := -1000
static var _action_voices_in_window := 0
static var _laser_burn_sound: AudioStreamWAV

var combatant: Combatant
var last_effect_kind: StringName = &"none"
var impact_audio: AudioStreamPlayer2D
var action_audio: AudioStreamPlayer2D
var samurai_action_audio: AudioStreamPlayer
var _last_impact_msec := -1000

func _ready() -> void:
	combatant = get_parent() as Combatant
	impact_audio = _create_audio_player("ImpactAudio", 1, -5.0)
	impact_audio.stream = HUMAN_IMPACT_SOUND
	action_audio = _create_audio_player("ActionAudio", 2, -5.0)
	action_audio.max_distance = 1800.0
	action_audio.attenuation = 0.65
	action_audio.panning_strength = 0.3
	if combatant.enemy_visual_profile == "chinese_2":
		samurai_action_audio = AudioStreamPlayer.new()
		samurai_action_audio.name = "SamuraiActionAudio"
		samurai_action_audio.max_polyphony = 3
		add_child(samurai_action_audio)
	elif combatant.enemy_visual_profile in ["robot_boss_1", "robot_boss_3"]:
		# Build the shared PCM once at spawn so the first laser does not pay the
		# generation/conversion cost on its firing frame.
		GunWeapon.get_laser_fire_sound()

func play_damage(source: Combatant = null, damage_type: StringName = &"physical") -> void:
	var crimson_laser_hit := damage_type == &"laser" \
		and source != null and is_instance_valid(source) \
		and source.enemy_visual_profile == "robot_boss_1"
	var impact_type := &"explosive_laser" if crimson_laser_hit else damage_type
	if impact_type == &"physical" and source != null and is_instance_valid(source) \
			and source.team_id == 0 and source.enemy_visual_profile.is_empty():
		impact_type = &"player_strike"
	_play_impact_sound(impact_type)
	var direction := -combatant.facing
	if source != null and is_instance_valid(source):
		direction = signf(source.global_position.x - combatant.global_position.x)
	if is_zero_approx(direction):
		direction = -combatant.facing
	if crimson_laser_hit:
		_spawn(
			&"crimson_laser_explosion",
			FIRE_EXPLOSION_TEXTURE,
			8,
			Vector2(0.0, -8.0),
			18.0,
			0.72,
			false
		)
		return
	if combatant.enemy_visual_profile.begins_with("city_") \
			or combatant.enemy_visual_profile.begins_with("robot_boss_") \
			or combatant.enemy_visual_profile in ["chinese_4", "chinese_5", "chinese_6"]:
		_spawn(
			&"mechanical_damage",
			BLOCK_TEXTURE,
			4,
			Vector2(direction * 8.0, 1.0),
			24.0,
			1.15,
			direction < 0.0,
			Color("76e9ff")
		)
		return
	_spawn(&"damage", DAMAGE_TEXTURE, 4, Vector2(direction * 9.0, 2.0), 19.0, 1.25, direction < 0.0)

func play_block() -> void:
	_spawn(&"block", BLOCK_TEXTURE, 4, Vector2(combatant.facing * 23.0, 2.0), 22.0, 1.35, combatant.facing < 0.0)

func play_parry() -> void:
	_spawn(&"parry", PARRY_TEXTURE, 4, Vector2(combatant.facing * 24.0, 1.0), 24.0, 1.55, combatant.facing < 0.0)

func play_landing() -> void:
	_spawn(&"landing", LANDING_TEXTURE, 4, Vector2(0.0, 31.0), 18.0, 1.15)

func play_respawn() -> void:
	_spawn(&"respawn", RESPAWN_TEXTURE, 6, Vector2(0.0, 8.0), 18.0, 1.55)

func play_melee_swing() -> void:
	if uses_blade_melee_audio():
		_play_action_sound(SWORD_SWING_SOUND, 0.0, 0.97, 1.04, true)
	else:
		_play_action_sound(ENEMY_ATTACK_LIGHT_SOUND, 0.0, 0.92, 1.02, true)

func play_dragon_slash() -> void:
	_play_action_sound(DRAGON_SLASH_SOUND, 0.0, 0.98, 1.02, true)

func play_dragon_draw() -> void:
	_play_action_sound(DRAGON_DRAW_SOUND, -1.0, 0.98, 1.02, true)

func play_dragon_sheathe() -> void:
	_play_action_sound(DRAGON_SHEATHE_SOUND, -1.0, 0.98, 1.02, true)

func play_enemy_attack_light() -> void:
	_play_action_sound(ENEMY_ATTACK_LIGHT_SOUND, -1.0, 0.94, 1.04)

func play_enemy_attack_heavy() -> void:
	_play_action_sound(ENEMY_ATTACK_HEAVY_SOUND, 1.0, 0.94, 1.02, true)

func play_enemy_energy_attack() -> void:
	var sound: AudioStream = GunWeapon.get_laser_fire_sound() \
		if combatant != null and combatant.enemy_visual_profile in ["robot_boss_1", "robot_boss_3"] \
		else ENEMY_ENERGY_ATTACK_SOUND
	var volume := 0.0 if sound is AudioStreamWAV else -4.0
	_play_action_sound(sound, volume, 0.96, 1.02, true)

func get_action_audio_player() -> Node:
	return samurai_action_audio if samurai_action_audio != null else action_audio

func uses_blade_melee_audio() -> bool:
	if combatant == null:
		return false
	# Reserve the cutting/sword impact family for the authored lightsaber
	# samurai. Player melee and all robot profiles use physical impact feedback,
	# even if the player's visual layer resembles a short blade.
	return combatant.enemy_visual_profile == "chinese_2"

func _spawn(
		kind: StringName,
		texture: Texture2D,
		frame_count: int,
		offset: Vector2,
		frames_per_second: float,
		effect_scale: float,
		flip_h := false,
		tint := Color.WHITE
	) -> void:
	if combatant == null or not is_instance_valid(combatant):
		return
	var frames := _build_frames(texture, frame_count, frames_per_second)
	var world_position := combatant.global_position + offset
	var effect_pool := get_tree().current_scene.get_node_or_null("CombatEffects") \
		if get_tree().current_scene != null else null
	if effect_pool != null and effect_pool.has_method("play_effect"):
		effect_pool.call("play_effect", kind, frames, world_position, effect_scale, flip_h, tint)
	else:
		var effect := AnimatedSprite2D.new()
		effect.name = "CombatEffect_%s" % kind
		effect.sprite_frames = frames
		effect.animation = &"play"
		effect.centered = true
		effect.flip_h = flip_h
		effect.scale = Vector2.ONE * effect_scale
		effect.self_modulate = tint
		effect.z_index = 8
		effect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		var host: Node = get_tree().current_scene if get_tree().current_scene != null else get_tree().root
		host.add_child(effect)
		effect.global_position = world_position
		effect.animation_finished.connect(effect.queue_free)
		effect.play(&"play")
	last_effect_kind = kind
	effect_spawned.emit(kind)

func _build_frames(texture: Texture2D, frame_count: int, frames_per_second: float) -> SpriteFrames:
	var cache_key := "%s:%d:%.2f" % [texture.resource_path, frame_count, frames_per_second]
	if _frames_cache.has(cache_key):
		return _frames_cache[cache_key] as SpriteFrames
	var frames := SpriteFrames.new()
	frames.remove_animation(&"default")
	frames.add_animation(&"play")
	frames.set_animation_loop(&"play", false)
	frames.set_animation_speed(&"play", frames_per_second)
	var frame_size := Vector2(texture.get_width() / frame_count, texture.get_height())
	for frame_index in frame_count:
		var atlas := AtlasTexture.new()
		atlas.atlas = texture
		atlas.region = Rect2(Vector2(frame_index * frame_size.x, 0.0), frame_size)
		frames.add_frame(&"play", atlas)
	_frames_cache[cache_key] = frames
	return frames

func _create_audio_player(player_name: String, polyphony: int, volume_db: float) -> AudioStreamPlayer2D:
	var player := AudioStreamPlayer2D.new()
	player.name = player_name
	player.max_distance = 2600.0
	player.attenuation = 0.45
	player.panning_strength = 0.3
	player.max_polyphony = polyphony
	player.volume_db = volume_db
	add_child(player)
	return player

func _play_impact_sound(damage_type: StringName = &"physical") -> void:
	var now := Time.get_ticks_msec()
	if now - _last_impact_msec < 45:
		return
	if now - _impact_window_msec >= 45:
		_impact_window_msec = now
		_impact_voices_in_window = 0
	if _impact_voices_in_window >= 4:
		return
	_impact_voices_in_window += 1
	_last_impact_msec = now
	match damage_type:
		&"player_strike":
			impact_audio.stream = PLAYER_STRIKE_SOUND
			impact_audio.volume_db = 1.0
			impact_audio.pitch_scale = randf_range(0.97, 1.04)
		&"explosive_laser":
			impact_audio.stream = CRIMSON_LASER_EXPLOSION_SOUND
			impact_audio.volume_db = -6.0
			impact_audio.pitch_scale = randf_range(0.97, 1.02)
		&"laser", &"energy":
			impact_audio.stream = _get_laser_burn_sound()
			impact_audio.volume_db = -1.0
			impact_audio.pitch_scale = randf_range(0.96, 1.03)
		&"melee":
			impact_audio.stream = SWORD_HIT_SOUND
			impact_audio.volume_db = -2.0
			impact_audio.pitch_scale = randf_range(0.96, 1.04)
		&"ballistic":
			impact_audio.stream = BALLISTIC_IMPACT_SOUND
			impact_audio.volume_db = 0.0
			impact_audio.pitch_scale = randf_range(0.94, 1.06)
		_:
			var mechanical := _is_mechanical_combatant()
			impact_audio.stream = ROBOT_IMPACT_SOUND if mechanical else HUMAN_IMPACT_SOUND
			impact_audio.volume_db = 1.0 if mechanical else 0.0
			impact_audio.pitch_scale = randf_range(0.96, 1.04)
	impact_audio.play()

func _get_laser_burn_sound() -> AudioStreamWAV:
	if _laser_burn_sound != null:
		return _laser_burn_sound
	var mix_rate := 22050
	var duration := 0.2
	var sample_count := int(mix_rate * duration)
	var samples := PackedByteArray()
	samples.resize(sample_count * 2)
	for index in sample_count:
		var time := float(index) / mix_rate
		var envelope := pow(1.0 - float(index) / sample_count, 1.5)
		var crackle := randf_range(-1.0, 1.0)
		var hum := sin(TAU * 92.0 * time) * 0.38 + sin(TAU * 184.0 * time) * 0.16
		var sample := clampf((hum + crackle * 0.34) * envelope, -1.0, 1.0)
		var value := int(sample * 19000.0)
		samples[index * 2] = value & 0xff
		samples[index * 2 + 1] = (value >> 8) & 0xff
	_laser_burn_sound = AudioStreamWAV.new()
	_laser_burn_sound.format = AudioStreamWAV.FORMAT_16_BITS
	_laser_burn_sound.mix_rate = mix_rate
	_laser_burn_sound.stereo = false
	_laser_burn_sound.data = samples
	return _laser_burn_sound

func _is_mechanical_combatant() -> bool:
	if combatant == null:
		return false
	return combatant.enemy_visual_profile.begins_with("city_") \
		or combatant.enemy_visual_profile.begins_with("robot_boss_") \
		or combatant.enemy_visual_profile in ["chinese_4", "chinese_5", "chinese_6"]

func _play_action_sound(
		sound: AudioStream,
		volume_db: float,
		min_pitch: float,
		max_pitch: float,
		priority := false
	) -> void:
	if action_audio == null or sound == null or not _is_action_audible():
		return
	var now := Time.get_ticks_msec()
	if now - _action_window_msec >= 40:
		_action_window_msec = now
		_action_voices_in_window = 0
	if not priority and _action_voices_in_window >= 4:
		return
	if not priority:
		_action_voices_in_window += 1
	var playback: Node = get_action_audio_player()
	if playback == null:
		return
	playback.set("stream", sound)
	playback.set("volume_db", volume_db)
	playback.set("pitch_scale", randf_range(min_pitch, max_pitch))
	playback.call("play")

func _is_action_audible() -> bool:
	# The hired samurai uses a dedicated non-positional player so its authored
	# attacks remain audible throughout a room. All other actors retain spatial
	# audio and must be close to the active camera; this prevents off-screen
	# melee AI from sounding like a samurai that has not been hired.
	if samurai_action_audio != null:
		return true
	if combatant == null or not is_instance_valid(combatant):
		return false
	var camera := combatant.get_viewport().get_camera_2d()
	if camera == null:
		return true
	return combatant.global_position.distance_squared_to(camera.global_position) <= 1800.0 * 1800.0
