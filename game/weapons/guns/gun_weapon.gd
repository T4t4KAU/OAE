class_name GunWeapon
extends WeaponBase

@onready var appearance: GunAppearance = $Appearance

var gun_data: GunData:
	get:
		return data as GunData

var magazine_ammo := 0
var infinite_ammo := false
var fire_cooldown_remaining := 0.0
var reload_remaining := 0.0
var aiming := false
var recoil_offset := 0.0
var aim_direction := Vector2.RIGHT
var shot_animation_remaining := 0.0
var shot_animation_duration := 0.36
var projectile_texture_override: Texture2D
var projectile_hframes_override := 1
var projectile_animation_fps_override := 0.0
var projectile_visible := true
var projectile_pierces_enemies := false
var projectile_reflectable := true
var projectile_damage_type: StringName = &"ballistic"
var projectile_instant_distance := 0.0
var projectile_spawn_offset_override := Vector2.INF
var use_laser_sound := false
var fire_sound_override: AudioStream
var finish_fire_sound_before_retrigger := false
var fire_audio: AudioStreamPlayer2D
static var _shared_laser_sound: AudioStreamWAV
static var _prewarmed_sounds: Dictionary = {}
var _rng := RandomNumberGenerator.new()
var _fire_generation := 0

func setup(owner_combatant: Combatant) -> void:
	super.setup(owner_combatant)
	appearance.setup(self, owner_combatant)
	fire_audio = AudioStreamPlayer2D.new()
	fire_audio.name = "FireAudio"
	fire_audio.max_distance = 2600.0
	fire_audio.attenuation = 0.45
	fire_audio.panning_strength = 0.35
	fire_audio.bus = &"Master"
	# Three voices are enough for the fastest weapon while preventing a long
	# burst from leaving many decoders/mix voices alive at once.
	fire_audio.max_polyphony = 3
	add_child(fire_audio)
	_rng.seed = 7000 + owner_combatant.get_instance_id()
	reset_state()
	prewarm_fire_sound()

func prewarm_fire_sound(sound_override: AudioStream = null) -> void:
	var sound := sound_override if sound_override != null else gun_data.fire_sound
	if sound == null:
		return
	var cache_key := sound.resource_path
	if cache_key.is_empty():
		cache_key = str(sound.get_instance_id())
	if _prewarmed_sounds.has(cache_key):
		return
	_prewarmed_sounds[cache_key] = true
	fire_audio.stream = sound
	fire_audio.volume_db = -80.0
	fire_audio.play()
	var prewarm_generation := _fire_generation
	var timer := get_tree().create_timer(0.08, true, false, true)
	timer.timeout.connect(_finish_sound_prewarm.bind(sound, prewarm_generation))

func _finish_sound_prewarm(sound: AudioStream, prewarm_generation: int) -> void:
	# A real shot may start before the silent prewarm timer expires. Never let
	# that stale timer stop the live gunshot.
	if fire_audio != null and fire_audio.stream == sound \
			and _fire_generation == prewarm_generation:
		fire_audio.stop()

func request_primary_attack(aim_direction := Vector2.ZERO) -> bool:
	if not equipped or wielder == null or not wielder.is_alive or is_reloading():
		return false
	if not infinite_ammo and magazine_ammo <= 0:
		request_reload()
		return false
	if fire_cooldown_remaining > 0.0:
		return false
	var shot_direction: Vector2 = aim_direction.normalized()
	if shot_direction.is_zero_approx():
		shot_direction = Vector2(wielder.facing, 0.0)
	var spread := gun_data.aimed_spread_degrees if aiming else gun_data.hip_spread_degrees
	var spread_radians := deg_to_rad(_rng.randf_range(-spread, spread))
	shot_direction = shot_direction.rotated(spread_radians)
	# Accumulated recoil raises the muzzle toward screen-up for either facing.
	if absf(shot_direction.x) > 0.05:
		shot_direction = shot_direction.rotated(deg_to_rad(-signf(shot_direction.x) * recoil_offset))
	_spawn_bullet(shot_direction)
	_play_fire_sound()
	_apply_physical_recoil(shot_direction)
	if not infinite_ammo:
		magazine_ammo -= 1
	fire_cooldown_remaining = gun_data.fire_interval
	recoil_offset = minf(recoil_offset + gun_data.recoil_degrees, 8.0)
	shot_animation_remaining = shot_animation_duration
	if not infinite_ammo and magazine_ammo <= 0:
		request_reload()
	return true

func _apply_physical_recoil(shot_direction: Vector2) -> void:
	var recoil_velocity := -shot_direction * gun_data.recoil_impulse
	# Keep grounded fire readable and stable: horizontal shots push the actor
	# backward, while directional air recoil remains available during jumps.
	if wielder.is_on_floor():
		recoil_velocity.y = 0.0
	wielder.velocity += recoil_velocity
	wielder.velocity.x = clampf(wielder.velocity.x, -420.0, 420.0)
	wielder.velocity.y = clampf(wielder.velocity.y, -760.0, 900.0)

func _play_fire_sound() -> void:
	if fire_audio == null:
		return
	var shot_sound: AudioStream = _get_laser_sound() if use_laser_sound \
		else (fire_sound_override if fire_sound_override != null else gun_data.fire_sound)
	if shot_sound == null:
		return
	if finish_fire_sound_before_retrigger \
			and fire_audio.playing \
			and fire_audio.stream == shot_sound \
			and fire_audio.volume_db > -70.0:
		return
	fire_audio.stream = shot_sound
	fire_audio.volume_db = gun_data.fire_volume_db
	var variation := gun_data.fire_pitch_variation
	fire_audio.pitch_scale = _rng.randf_range(1.0 - variation, 1.0 + variation)
	_fire_generation += 1
	fire_audio.play()

static func get_laser_fire_sound() -> AudioStreamWAV:
	if _shared_laser_sound != null:
		return _shared_laser_sound
	var mix_rate := 22050
	var sample_count := int(mix_rate * 0.42)
	var samples := PackedByteArray()
	samples.resize(sample_count * 2)
	var phase := 0.0
	for sample_index in sample_count:
		var progress := float(sample_index) / float(sample_count)
		var frequency := lerpf(1250.0, 170.0, pow(progress, 0.72))
		phase += TAU * frequency / mix_rate
		var envelope := pow(1.0 - progress, 1.35)
		var pulse := sin(phase) * 0.72 + sin(phase * 0.48) * 0.28
		var sample_value := int(clampf(pulse * envelope, -1.0, 1.0) * 24500.0)
		samples.encode_s16(sample_index * 2, sample_value)
	_shared_laser_sound = AudioStreamWAV.new()
	_shared_laser_sound.format = AudioStreamWAV.FORMAT_16_BITS
	_shared_laser_sound.mix_rate = mix_rate
	_shared_laser_sound.stereo = false
	_shared_laser_sound.data = samples
	return _shared_laser_sound

func _get_laser_sound() -> AudioStreamWAV:
	return get_laser_fire_sound()

func set_aim_direction(requested_direction: Vector2) -> void:
	if requested_direction.is_zero_approx():
		return
	aim_direction = requested_direction.normalized()
	rotation = 0.0
	appearance.update_aim_pose()

func set_secondary_action(requested: bool) -> void:
	var next_aiming := requested and equipped and not is_reloading()
	if aiming != next_aiming:
		aiming = next_aiming

func request_reload() -> bool:
	if infinite_ammo or not equipped or is_reloading() or magazine_ammo >= gun_data.magazine_size:
		return false
	reload_remaining = gun_data.reload_duration
	aiming = false
	return true

func is_reloading() -> bool:
	return reload_remaining > 0.0

func can_switch_away() -> bool:
	return true

func get_movement_multiplier() -> float:
	return 0.6 if is_reloading() else (0.72 if aiming else 1.0)

func interrupt() -> void:
	aiming = false

func on_equip() -> void:
	super.on_equip()
	if is_instance_valid(appearance):
		var uses_layered_gun := wielder != null and wielder.enemy_visual_profile.is_empty()
		appearance.set_process(uses_layered_gun)
		appearance.visible = false if not uses_layered_gun else appearance.visible
		if uses_layered_gun:
			appearance.update_aim_pose(true)

func on_unequip() -> void:
	reload_remaining = 0.0
	aiming = false
	if is_instance_valid(appearance):
		appearance.visible = false
		appearance.set_process(false)
	super.on_unequip()

func reset_state() -> void:
	magazine_ammo = gun_data.magazine_size
	fire_cooldown_remaining = 0.0
	reload_remaining = 0.0
	aiming = false
	recoil_offset = 0.0
	shot_animation_remaining = 0.0
	aim_direction = Vector2(wielder.facing, 0.0) if wielder != null else Vector2.RIGHT
	rotation = 0.0
	if is_instance_valid(fire_audio):
		fire_audio.stop()
	if is_instance_valid(appearance):
		appearance.update_aim_pose(true)

func _physics_process(delta: float) -> void:
	if wielder == null:
		return
	if equipped and not infinite_ammo and magazine_ammo <= 0 and not is_reloading():
		request_reload()
	fire_cooldown_remaining = maxf(0.0, fire_cooldown_remaining - delta)
	recoil_offset = move_toward(recoil_offset, 0.0, 16.0 * delta)
	shot_animation_remaining = maxf(0.0, shot_animation_remaining - delta)
	if reload_remaining > 0.0:
		reload_remaining = maxf(0.0, reload_remaining - delta)
		if reload_remaining <= 0.0:
			magazine_ammo = gun_data.magazine_size

func _spawn_bullet(shot_direction: Vector2) -> void:
	var scene_root := wielder.get_tree().current_scene
	if scene_root == null and wielder.get_tree().root.get_child_count() > 0:
		scene_root = wielder.get_tree().root.get_child(0)
	if scene_root == null:
		return
	var projectile_parent := scene_root.get_node_or_null("Projectiles")
	if projectile_parent == null:
		projectile_parent = scene_root
	var bullet: Bullet
	if projectile_parent.has_method("acquire_projectile"):
		bullet = projectile_parent.call("acquire_projectile", gun_data.projectile_scene) as Bullet
	else:
		bullet = gun_data.projectile_scene.instantiate() as Bullet
		projectile_parent.add_child(bullet)
	var projectile_texture := projectile_texture_override
	if projectile_texture == null:
		projectile_texture = appearance.get_projectile_texture()
	if projectile_texture == null:
		projectile_texture = gun_data.projectile_texture
	bullet.set_visual(
		projectile_texture,
		gun_data.projectile_visual_scale,
		projectile_hframes_override,
		projectile_animation_fps_override
	)
	bullet.visible = projectile_visible
	bullet.pierces_enemies = projectile_pierces_enemies
	bullet.reflectable = projectile_reflectable
	bullet.damage_type = projectile_damage_type
	bullet.instant_travel_distance = projectile_instant_distance
	if projectile_spawn_offset_override.is_finite():
		var facing_offset := projectile_spawn_offset_override
		facing_offset.x *= signf(shot_direction.x) if not is_zero_approx(shot_direction.x) else wielder.facing
		bullet.global_position = wielder.global_position + facing_offset
	else:
		bullet.global_position = appearance.get_muzzle_global_position()
	# Pooled bullets were previously parked at another world position. Reset the
	# interpolation history after placing the new shot so it renders at the
	# muzzle immediately instead of sliding from its previous trajectory.
	bullet.reset_physics_interpolation()
	bullet.configure(wielder, shot_direction, gun_data.projectile_speed, gun_data.base_damage, gun_data.projectile_lifetime)
