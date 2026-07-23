class_name GunData
extends WeaponData

@export var automatic := false
@export_range(1, 200, 1) var magazine_size := 12
@export_range(0.02, 5.0, 0.01) var fire_interval := 0.18
@export_range(0.1, 10.0, 0.05) var reload_duration := 1.2
@export_range(50.0, 3000.0, 10.0) var projectile_speed := 920.0
@export_range(0.1, 10.0, 0.1) var projectile_lifetime := 2.0
@export_range(0.0, 30.0, 0.1) var hip_spread_degrees := 3.0
@export_range(0.0, 30.0, 0.1) var aimed_spread_degrees := 0.8
@export_range(0.0, 100.0, 0.5) var recoil_degrees := 2.0
@export_range(0.0, 500.0, 1.0) var recoil_impulse := 80.0
@export var projectile_scene: PackedScene
@export var projectile_texture: Texture2D
@export_range(0.25, 4.0, 0.05) var projectile_visual_scale := 1.25
@export var fire_sound: AudioStream
@export_range(-40.0, 6.0, 0.5) var fire_volume_db := -9.0
@export_range(0.0, 0.25, 0.005) var fire_pitch_variation := 0.035
