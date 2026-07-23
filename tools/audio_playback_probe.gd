extends SceneTree

const CHALLENGE_SCENE := preload("res://game/challenge/challenge_match.tscn")

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var profile = root.get_node("PlayerProfile")
	profile.persistence_enabled = false
	profile.selected_challenge_map = "chinese_street"
	var challenge := CHALLENGE_SCENE.instantiate() as ChallengeMatch
	root.add_child(challenge)
	current_scene = challenge
	for _frame in 90:
		await process_frame
	var master_index := AudioServer.get_bus_index("Master")
	print("audio_driver=%s master_mute=%s master_volume=%.1f" % [
		AudioServer.get_driver_name(),
		AudioServer.is_bus_mute(master_index),
		AudioServer.get_bus_volume_db(master_index),
	])
	print("music playing=%s position=%.2f length=%.2f volume=%.1f stream=%s" % [
		challenge.battle_music.playing,
		challenge.battle_music.get_playback_position(),
		challenge.battle_music.stream.get_length(),
		challenge.battle_music.volume_db,
		challenge._active_music_source.resource_path,
	])
	challenge._spawn_support_ally("samurai")
	var samurai := challenge.support_allies[-1]
	samurai.feedback.play_dragon_draw()
	for _frame in 12:
		await process_frame
	print("action playing=%s position=%.2f length=%.2f volume=%.1f stream=%s" % [
		samurai.feedback.action_audio.playing,
		samurai.feedback.action_audio.get_playback_position(),
		samurai.feedback.action_audio.stream.get_length(),
		samurai.feedback.action_audio.volume_db,
		samurai.feedback.action_audio.stream.resource_path,
	])
	samurai.feedback.play_damage(challenge.player)
	for _frame in 6:
		await process_frame
	print("impact playing=%s position=%.2f length=%.2f volume=%.1f stream=%s" % [
		samurai.feedback.impact_audio.playing,
		samurai.feedback.impact_audio.get_playback_position(),
		samurai.feedback.impact_audio.stream.get_length(),
		samurai.feedback.impact_audio.volume_db,
		samurai.feedback.impact_audio.stream.resource_path,
	])
	quit()
