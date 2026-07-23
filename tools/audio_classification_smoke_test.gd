extends SceneTree

const CHALLENGE_SCENE := preload("res://game/challenge/challenge_match.tscn")

var _failures: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var profile = root.get_node("PlayerProfile")
	profile.persistence_enabled = false
	profile.selected_challenge_map = "chinese_street"

	var challenge := CHALLENGE_SCENE.instantiate() as ChallengeMatch
	root.add_child(challenge)
	current_scene = challenge

	# Let the music fade in through the real ChallengeMatch update path. This
	# verifies the configured target volume rather than assigning it in the test.
	challenge.player.controls_enabled = false
	for _frame in 90:
		await process_frame
		for spawned_enemy in challenge.living_enemies:
			spawned_enemy.controls_enabled = false
	_check_bgm(challenge)
	for actor in Combatant.get_active_roster():
		if actor is Combatant:
			assert((actor as Combatant).feedback.samurai_action_audio == null)

	challenge._spawn_support_ally("samurai")
	var samurai := challenge.support_allies[-1] as Combatant
	samurai.controls_enabled = false
	assert(samurai.feedback.uses_blade_melee_audio())
	assert(samurai.melee_weapon.get_hit_damage_type() == &"melee")
	assert(not challenge.player.feedback.uses_blade_melee_audio())
	assert(challenge.player.melee_weapon.get_hit_damage_type() == &"physical")

	# Samurai authored action set: draw, slash and sheathe.
	await _check_action(
		samurai.feedback,
		&"play_dragon_draw",
		"samurai draw",
		"res://assets/audio/swords_blades/sword_whoosh_03.wav",
		-1.0
	)
	await _check_action(
		samurai.feedback,
		&"play_dragon_slash",
		"samurai slash",
		"res://assets/audio/swords_blades/sword_hit_24.wav",
		0.0
	)
	await _check_action(
		samurai.feedback,
		&"play_dragon_sheathe",
		"samurai sheathe",
		"res://assets/audio/swords_blades/sword_slide_03.wav",
		-1.0
	)
	samurai.melee_weapon.reset_state()
	assert(samurai.melee_weapon.request_primary_attack(Vector2.RIGHT))
	await process_frame
	await process_frame
	_check_player(
		samurai.feedback.get_action_audio_player(),
		"samurai normal swing",
		"res://assets/audio/swords_blades/sword_whoosh_03.wav",
		0.0
	)
	if not samurai.feedback.get_action_audio_player() is AudioStreamPlayer:
		_fail("samurai normal swing: expected non-positional playback")
	samurai.global_position.x += 10000.0
	samurai.feedback.play_melee_swing()
	await process_frame
	await process_frame
	_check_player(
		samurai.feedback.get_action_audio_player(),
		"distant samurai normal swing",
		"res://assets/audio/swords_blades/sword_whoosh_03.wav",
		0.0
	)
	await _let_audio_throttle_expire()

	# Enemy authored action set: light, heavy and energy attacks.
	var enemy := challenge.living_enemies[0] as Combatant
	enemy.controls_enabled = false
	await _check_action(
		enemy.feedback,
		&"play_enemy_attack_light",
		"enemy light attack",
		"res://assets/audio/strikes/library/WAV/strike (20).wav",
		-1.0
	)
	await _check_action(
		enemy.feedback,
		&"play_enemy_attack_heavy",
		"enemy heavy attack",
		"res://assets/audio/strikes/library/WAV/strike (2).wav",
		1.0
	)
	enemy.global_position = challenge.player.global_position + Vector2(180.0, 0.0)
	enemy.feedback.get_action_audio_player().stop()
	enemy.feedback.play_melee_swing()
	await process_frame
	await process_frame
	if enemy.feedback.get_action_audio_player().playing:
		_fail("unarmed robot swing produced an impact sound without a hit")
	if enemy.feedback.uses_blade_melee_audio():
		_fail("unarmed robot was incorrectly classified as a blade user")
	if enemy.melee_weapon.get_hit_damage_type() != &"physical":
		_fail("unarmed robot melee was incorrectly classified as sword damage")
	var samurai_impact_count: int = enemy.feedback.impact_sound_play_count
	enemy.feedback.play_damage(samurai, &"melee")
	await process_frame
	if enemy.feedback.impact_sound_play_count != samurai_impact_count:
		_fail("samurai normal swing layered an extra per-target sword impact")
	await _check_impact(
		enemy.feedback,
		challenge.player,
		&"physical",
		"player melee strike against robot",
		"res://assets/audio/strikes/player_bullet_impact.wav",
		7.0
	)
	await _check_impact(
		enemy.feedback,
		challenge.player,
		&"ballistic",
		"player bullet strike against robot",
		"res://assets/audio/strikes/player_bullet_impact.wav",
		7.0
	)
	var rapid_hit_count_before := enemy.feedback.impact_sound_play_count
	for _hit_index in 60:
		enemy.feedback.play_damage(challenge.player, &"ballistic")
		await process_frame
	if enemy.feedback.impact_sound_play_count != rapid_hit_count_before + 60:
		_fail("rapid player bullet impacts were throttled or dropped")
	_check_player(
		enemy.feedback.get_last_impact_audio_player(),
		"sixtieth consecutive player bullet strike",
		"res://assets/audio/strikes/player_bullet_impact.wav",
		7.0
	)
	var short_player_impact := enemy.feedback.get_last_impact_audio_player().stream as AudioStreamWAV
	if short_player_impact == null or short_player_impact.get_length() > 0.45:
		_fail("player bullet impact was not trimmed to one short hit")
	await _check_action(
		enemy.feedback,
		&"play_enemy_energy_attack",
			"enemy energy attack",
			"res://assets/user_provided/audio/futuristic_weapon_sfx_vol_1/Advanced_alien_energ_.wav",
			-1.0
		)
	var softened_laser_player := enemy.feedback.get_action_audio_player()
	if softened_laser_player.pitch_scale < 0.76 or softened_laser_player.pitch_scale > 0.82:
		_fail("enemy energy attack pitch was not softened")
	enemy.feedback.action_audio.stop()
	var active_camera := enemy.get_viewport().get_camera_2d()
	if active_camera != null:
		enemy.global_position = active_camera.global_position + Vector2(5000.0, 0.0)
	enemy.feedback.play_melee_swing()
	await process_frame
	await process_frame
	if enemy.feedback.action_audio.playing:
		_fail("off-screen non-samurai melee incorrectly produced a slash sound")

	# Use the player (a non-mechanical target) so ballistic selection has one
	# unambiguous expected stream. Each call also verifies play() took effect.
	await _check_impact(
		challenge.player.feedback,
		enemy,
		&"ballistic",
		"ballistic impact",
		"res://assets/audio/swords_blades/library/Sword Impact/Sword Impact 07.wav",
		0.0
	)
	await _check_impact(
		challenge.player.feedback,
		enemy,
		&"melee",
		"melee cut",
		"res://assets/audio/swords_blades/sword_hit_24.wav",
		-2.0
	)
	await _check_laser_impact(challenge.player.feedback, enemy)

	if _failures.is_empty():
		print(
			"Audio classification smoke test passed: BGM -12 dB; "
			+ "samurai/enemy actions; ballistic, melee and laser impacts all played."
		)
	else:
		for failure in _failures:
			push_error(failure)

	_stop_and_release_audio(challenge)
	current_scene = null
	challenge.queue_free()
	await process_frame
	await process_frame
	quit(0 if _failures.is_empty() else 1)


func _check_action(
		feedback: CombatFeedback,
		method: StringName,
		label: String,
		expected_path: String,
		expected_volume_db: float
	) -> void:
	feedback.call(method)
	await process_frame
	await process_frame
	_check_player(feedback.get_action_audio_player(), label, expected_path, expected_volume_db)
	await _let_audio_throttle_expire()


func _check_bgm(challenge: ChallengeMatch) -> void:
	var player := challenge.battle_music
	if player == null or player.stream == null:
		_fail("challenge BGM: missing player or stream")
		return
	# ChallengeMatch duplicates the imported stream to enable looping, so the
	# duplicate intentionally has no resource_path. The selected source remains
	# available through _active_music_source and is the authoritative identity.
	if challenge._active_music_source == null \
			or challenge._active_music_source.resource_path \
				!= "res://assets/audio/bgm/challenge_regular.mp3":
		_fail("challenge BGM: incorrect active music source")
	if not is_equal_approx(player.volume_db, -12.0):
		_fail("challenge BGM: volume %.2f dB, expected -12 dB" % player.volume_db)
	if not player.playing:
		_fail("challenge BGM: player did not enter playback")
	if player.get_playback_position() <= 0.0:
		_fail("challenge BGM: playback position did not advance")
	if not bool(player.stream.get("loop")):
		_fail("challenge BGM: duplicated stream is not looping")


func _check_impact(
		feedback: CombatFeedback,
		source: Combatant,
		damage_type: StringName,
		label: String,
		expected_path: String,
		expected_volume_db: float
	) -> void:
	feedback.play_damage(source, damage_type)
	await process_frame
	await process_frame
	_check_player(feedback.get_last_impact_audio_player(), label, expected_path, expected_volume_db)
	await _let_audio_throttle_expire()


func _check_laser_impact(
		feedback: CombatFeedback,
		source: Combatant
	) -> void:
	feedback.play_damage(source, &"laser")
	await process_frame
	var player := feedback.impact_audio
	if not player.playing:
		_fail("laser burn: AudioStreamPlayer2D did not enter playback")
	if not is_equal_approx(player.volume_db, -1.0):
		_fail("laser burn: volume %.2f dB, expected -1 dB" % player.volume_db)
	var stream := player.stream as AudioStreamWAV
	if stream == null:
		_fail("laser burn: expected generated AudioStreamWAV, got %s" % player.stream)
		return
	if stream.mix_rate != 22050:
		_fail("laser burn: mix rate %d, expected 22050" % stream.mix_rate)
	if stream.data.is_empty():
		_fail("laser burn: generated stream contains no audio samples")
	if stream.get_length() < 0.19:
		_fail("laser burn: stream length %.3fs, expected about 0.2s" % stream.get_length())
	if player.get_playback_position() <= 0.0:
		_fail("laser burn: playback position did not advance")


func _check_player(
		player: Variant,
		label: String,
		expected_path: String,
		expected_volume_db: float
	) -> void:
	if player == null:
		_fail("%s: missing audio player" % label)
		return
	if player.stream == null:
		_fail("%s: missing audio stream" % label)
		return
	if player.stream.resource_path != expected_path:
		_fail("%s: selected %s, expected %s" % [
			label, player.stream.resource_path, expected_path,
		])
	if not is_equal_approx(player.volume_db, expected_volume_db):
		_fail("%s: volume %.2f dB, expected %.2f dB" % [
			label, player.volume_db, expected_volume_db,
		])
	if not player.playing:
		_fail("%s: player did not enter playback" % label)
	if player.get_playback_position() <= 0.0:
		_fail("%s: playback position did not advance" % label)


func _let_audio_throttle_expire() -> void:
	for _frame in 4:
		await process_frame


func _stop_and_release_audio(challenge: ChallengeMatch) -> void:
	var players: Array[Node] = []
	players.append_array(challenge.find_children("*", "AudioStreamPlayer", true, false))
	players.append_array(challenge.find_children("*", "AudioStreamPlayer2D", true, false))
	for node in players:
		node.stop()
		node.stream = null
	challenge._active_music_source = null
	challenge._pending_music_source = null
	CombatFeedback._laser_burn_sound = null


func _fail(message: String) -> void:
	_failures.append(message)
