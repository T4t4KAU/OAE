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
	var action_player = samurai.feedback.get_action_audio_player()
	print("action playing=%s position=%.2f length=%.2f volume=%.1f stream=%s" % [
		action_player.playing,
		action_player.get_playback_position(),
		action_player.stream.get_length(),
		action_player.volume_db,
		action_player.stream.resource_path,
	])
	samurai.feedback.play_damage(challenge.player)
	for _frame in 6:
		await process_frame
	var impact_player = samurai.feedback.get_last_impact_audio_player()
	print("impact playing=%s position=%.2f length=%.2f volume=%.1f stream=%s" % [
		impact_player.playing,
		impact_player.get_playback_position(),
		impact_player.stream.get_length(),
		impact_player.volume_db,
		impact_player.stream.resource_path,
	])
	quit()
