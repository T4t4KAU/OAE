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
	for _frame in 55:
		await physics_frame
	var minion := challenge.living_enemies[0]
	challenge._spawn_support_ally("samurai")
	challenge._spawn_support_ally("cannoneer")
	challenge.current_wave = 10
	challenge._spawn_crimson_walker(0)
	var elite := challenge.living_enemies[-1]
	challenge._spawn_boss()
	var boss := challenge.boss
	print("=== 挑战模式角色属性 ===")
	print("玩家 | 生命 %.0f | 步枪伤害 %.1f | 手枪伤害 %.1f | 刺刀伤害 %.1f" % [
		challenge.player.health.max_health,
		challenge.player.primary_gun.gun_data.base_damage,
		challenge.player.gun_weapon.gun_data.base_damage,
		challenge.player.melee_weapon.data.base_damage,
	])
	print("第1波普通敌人 | 生命 %.0f | 近战伤害 %.1f | 赏金 %d" % [
		minion.health.max_health,
		minion.melee_weapon.data.base_damage,
		challenge.MINION_BOUNTY_BASE + challenge.MINION_BOUNTY_PER_WAVE,
	])
	print("光剑武士支援 | 生命 %.0f | 近战伤害 %.1f | 雇佣 %d" % [
		challenge.support_allies[0].health.max_health,
		challenge.support_allies[0].melee_weapon.data.base_damage,
		challenge.SUPPORT_SAMURAI_COST,
	])
	print("重型炮兵支援 | 生命 %.0f | 激光伤害 %.1f | 射击间隔 %.2fs | 雇佣 %d" % [
		challenge.support_allies[1].health.max_health,
		challenge.support_allies[1].primary_gun.gun_data.base_damage,
		challenge.support_allies[1].primary_gun.gun_data.fire_interval,
		challenge.SUPPORT_CANNONEER_COST,
	])
	print("赤红行者精英 | 生命 %.0f | 射击伤害 %.1f | 射击间隔 %.2fs | 赏金 %d" % [
		elite.health.max_health,
		elite.primary_gun.gun_data.base_damage,
		elite.primary_gun.gun_data.fire_interval,
		int(elite.get_meta("kill_bounty")),
	])
	print("赤红战士BOSS | 生命 %.0f | 射击伤害 %.1f | 射击间隔 %.2fs | 赏金 %d | 视觉缩放 %.2f" % [
		boss.health.max_health,
		boss.primary_gun.gun_data.base_damage,
		boss.primary_gun.gun_data.fire_interval,
		challenge.BOSS_BOUNTY,
		(boss.get_node("Visual") as Sprite2D).scale.x,
	])
	quit()
