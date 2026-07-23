extends Node

signal profile_changed

const SAVE_PATH := "user://player_profile.cfg"
const STARTING_CREDITS := 1200
const MAX_WEAPON_LEVEL := 5
const STARTER_WEAPON_ID := "neon_dagger"
const DEFERRED_SAVE_DELAY := 1.0
const SECONDARY_WEAPON_IDS: Array[String] = ["magnum", "rezok_g17", "rezok_model500"]

var credits := STARTING_CREDITS
var weapon_levels: Dictionary = {}
var catalog: Array[Dictionary] = []
var persistence_enabled := true
var selected_challenge_map := "industrial"
var _save_pending := false
var _save_remaining := 0.0

func _ready() -> void:
	persistence_enabled = not OS.get_cmdline_args().has("--script")
	_build_catalog()
	_load_profile()

func _process(delta: float) -> void:
	if not _save_pending:
		return
	_save_remaining = maxf(0.0, _save_remaining - delta)
	if _save_remaining <= 0.0:
		flush_pending_save()

func _exit_tree() -> void:
	flush_pending_save()

func get_catalog() -> Array[Dictionary]:
	return catalog

func get_weapon(weapon_id: String) -> Dictionary:
	for weapon in catalog:
		if str(weapon.id) == weapon_id:
			return weapon
	return {}

func get_weapon_name(weapon: Dictionary, language: String) -> String:
	return str(weapon.get("name_en" if language == "en" else "name_zh", weapon.get("id", "")))

func get_weapon_description(weapon: Dictionary, language: String) -> String:
	return str(weapon.get("description_en" if language == "en" else "description_zh", ""))

func get_weapon_tooltip(weapon: Dictionary, language: String) -> String:
	if weapon.is_empty():
		return ""
	var weapon_id := str(weapon.id)
	var stats := get_weapon_combat_stats(weapon_id)
	var description := get_weapon_description(weapon, language)
	var level := maxi(1, get_weapon_level(weapon_id))
	var power := get_weapon_power(weapon_id)
	if str(weapon.category) == "melee":
		if language == "en":
			return "%s\n\nLEVEL %d · POWER %d\nDAMAGE %.1f · ATTACK RATE %.2f/s\nREACH %.1f · BLOCK REDUCTION %d%%" % [
				description, level, power, stats.damage, stats.attacks_per_second,
				stats.attack_range, stats.block_reduction,
			]
		return "%s\n\n当前等级 %d · 战力 %d\n攻击伤害 %.1f · 攻击速度 %.2f次/秒\n攻击距离 %.1f · 格挡减伤 %d%%" % [
			description, level, power, stats.damage, stats.attacks_per_second,
			stats.attack_range, stats.block_reduction,
		]
	var fire_mode := "AUTOMATIC" if bool(stats.automatic) else "SEMI-AUTO"
	if language == "en":
		return "%s\n\nLEVEL %d · POWER %d\nDAMAGE %.1f · FIRE RATE %.2f rounds/s\nINTERVAL %.3fs · MAGAZINE %d · %s" % [
			description, level, power, stats.damage, stats.shots_per_second,
			stats.fire_interval, stats.magazine_size, fire_mode,
		]
	return "%s\n\n当前等级 %d · 战力 %d\n攻击伤害 %.1f · 射速 %.2f发/秒\n开火间隔 %.3f秒 · 弹匣 %d · %s" % [
		description, level, power, stats.damage, stats.shots_per_second,
		stats.fire_interval, stats.magazine_size,
		"自动" if bool(stats.automatic) else "半自动",
	]

func get_weapon_combat_stats(weapon_id: String) -> Dictionary:
	var weapon := get_weapon(weapon_id)
	if weapon.is_empty():
		return {}
	var power := get_weapon_power(weapon_id)
	if str(weapon.category) == "melee":
		var attack_cycle := 0.12 + 0.10 + 0.28
		return {
			"damage": maxf(22.0, 14.0 + power * 0.65),
			"attacks_per_second": 1.0 / attack_cycle,
			"attack_range": 66.0 + minf(10.0, power * 0.16),
			"block_reduction": 70,
		}
	var uses_secondary := weapon_id in SECONDARY_WEAPON_IDS
	var damage := maxf(16.0 if uses_secondary else 12.0, power * (0.70 if uses_secondary else 0.60))
	var fire_interval := 0.18 if uses_secondary else 0.11
	var magazine_size := 12 if uses_secondary else 24
	var automatic := not uses_secondary
	match weapon_id:
		"mini_uzi", "rezok_mp5":
			damage = maxf(10.0, power * 0.40)
			fire_interval = 0.075
			magazine_size = 36
			automatic = true
		"sniper_rifle", "rezok_scarh":
			damage = power * 0.82
			fire_interval = 0.42
			magazine_size = 8
			automatic = false
		"plasma_rifle":
			damage = 150.0
			fire_interval = 0.28 / 1.2
			magazine_size = 10
			automatic = false
		"blue_laser":
			damage = power * 0.48
			fire_interval = 0.085
			magazine_size = 32
			automatic = true
		"magnum", "rezok_model500":
			damage = power * 0.80
			fire_interval = 0.34
			magazine_size = 6
			automatic = false
	return {
		"damage": damage,
		"fire_interval": fire_interval,
		"shots_per_second": 1.0 / fire_interval,
		"magazine_size": magazine_size,
		"automatic": automatic,
	}

func get_rarity_name(weapon: Dictionary, language: String) -> String:
	return str(weapon.get("rarity_en" if language == "en" else "rarity_zh", ""))

func is_owned(weapon_id: String) -> bool:
	return get_weapon_level(weapon_id) > 0

func get_weapon_level(weapon_id: String) -> int:
	return clampi(int(weapon_levels.get(weapon_id, 0)), 0, MAX_WEAPON_LEVEL)

func get_weapon_power(weapon_id: String) -> int:
	var weapon := get_weapon(weapon_id)
	if weapon.is_empty():
		return 0
	var level := maxi(1, get_weapon_level(weapon_id))
	var base_power := int(weapon.get("base_power", 0))
	return base_power + int(ceil(base_power * 0.12)) * (level - 1)

func get_upgrade_cost(weapon_id: String) -> int:
	var weapon := get_weapon(weapon_id)
	var level := get_weapon_level(weapon_id)
	if weapon.is_empty() or level <= 0 or level >= MAX_WEAPON_LEVEL:
		return 0
	return int(weapon.get("upgrade_base", 100)) * level

func purchase_weapon(weapon_id: String) -> StringName:
	var weapon := get_weapon(weapon_id)
	if weapon.is_empty():
		return &"missing"
	if is_owned(weapon_id):
		return &"owned"
	var price := int(weapon.get("price", 0))
	if credits < price:
		return &"insufficient"
	credits -= price
	weapon_levels[weapon_id] = 1
	_commit_change()
	return &"purchased"

func upgrade_weapon(weapon_id: String) -> StringName:
	if not is_owned(weapon_id):
		return &"not_owned"
	var level := get_weapon_level(weapon_id)
	if level >= MAX_WEAPON_LEVEL:
		return &"max_level"
	var cost := get_upgrade_cost(weapon_id)
	if credits < cost:
		return &"insufficient"
	credits -= cost
	weapon_levels[weapon_id] = level + 1
	_commit_change()
	return &"upgraded"

func grant_credits(amount: int, defer_persistence := false) -> int:
	var granted := maxi(0, amount)
	if granted == 0:
		return 0
	credits += granted
	_commit_change(defer_persistence)
	return granted

func spend_credits(amount: int) -> bool:
	var cost := maxi(0, amount)
	if cost == 0:
		return true
	if credits < cost:
		return false
	credits -= cost
	_commit_change()
	return true

func _commit_change(defer_persistence := false) -> void:
	if persistence_enabled:
		if defer_persistence:
			_save_pending = true
			_save_remaining = DEFERRED_SAVE_DELAY
		else:
			_save_pending = false
			_save_remaining = 0.0
			_save_profile()
	profile_changed.emit()

func flush_pending_save() -> void:
	if not _save_pending:
		return
	_save_pending = false
	_save_remaining = 0.0
	if persistence_enabled:
		_save_profile()

func _load_profile() -> void:
	credits = STARTING_CREDITS
	weapon_levels = {STARTER_WEAPON_ID: 1}
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) != OK:
		return
	credits = maxi(0, int(config.get_value("economy", "credits", STARTING_CREDITS)))
	for weapon in catalog:
		var weapon_id := str(weapon.id)
		var saved_level := int(config.get_value("weapons", weapon_id, weapon_levels.get(weapon_id, 0)))
		if saved_level > 0:
			weapon_levels[weapon_id] = clampi(saved_level, 1, MAX_WEAPON_LEVEL)
	weapon_levels[STARTER_WEAPON_ID] = maxi(1, get_weapon_level(STARTER_WEAPON_ID))

func _save_profile() -> void:
	var config := ConfigFile.new()
	config.set_value("economy", "credits", credits)
	for weapon_id in weapon_levels:
		config.set_value("weapons", str(weapon_id), get_weapon_level(str(weapon_id)))
	var error := config.save(SAVE_PATH)
	if error != OK:
		push_warning("Could not save player profile: %s" % error_string(error))

func _build_catalog() -> void:
	catalog = [
		_weapon("neon_dagger", 1, "霓虹短刃", "Neon Dagger", "标准", "STANDARD", 0, 110, 20,
			"初始武器。轻巧、稳定，适合作为升级系统的基准。",
			"Starter weapon. Light and reliable; the baseline for upgrades."),
		_weapon("blue_arc_katana", 2, "蓝弧太刀", "Blue Arc Katana", "标准", "STANDARD", 280, 140, 24,
			"强调速度与连续攻击的蓝色高频刀。",
			"A blue high-frequency blade built for speed and chained attacks."),
		_weapon("crimson_twin_edge", 4, "赤焰双刃", "Crimson Twin Edge", "精良", "REFINED", 420, 180, 29,
			"双向刃面带来更高输出，升级费用也更高。",
			"Twin cutting edges offer more power at a higher upgrade cost."),
		_weapon("eclipse_scythe", 8, "月蚀镰刀", "Eclipse Scythe", "稀有", "RARE", 720, 250, 38,
			"长柄控制型武器，为未来范围招式预留。",
			"A long-reach control weapon reserved for future sweeping moves."),
		_weapon("pulse_mace", 10, "脉冲钉锤", "Pulse Mace", "精良", "REFINED", 480, 210, 34,
			"以冲击和硬直为核心的近战武器。",
			"A close-combat weapon focused on impact and stagger."),
		_weapon("emerald_energy_blade", 12, "翠光能量剑", "Emerald Energy Blade", "稀有", "RARE", 760, 260, 40,
			"稳定的能量刃，兼顾攻击、格挡与反击。",
			"A stable energy blade balancing offense, guard and counterplay."),
		_weapon("alloy_cleaver", 16, "合金砍刀", "Alloy Cleaver", "标准", "STANDARD", 340, 160, 28,
			"动作沉重但维护简单，擅长制造击退。",
			"Heavy but easy to maintain, with strong knockback potential."),
		_weapon("cyan_crystal_sword", 22, "青晶长剑", "Cyan Crystal Sword", "稀有", "RARE", 820, 280, 43,
			"高纯度晶体刃，拥有优秀的成长潜力。",
			"A high-purity crystal blade with excellent growth potential."),
		_weapon("blacksteel_katana", 23, "黑钢太刀", "Blacksteel Katana", "精良", "REFINED", 560, 220, 35,
			"针对精准格挡与快速反击设计。",
			"Designed for precise guards and fast counterattacks."),
		_weapon("electromagnetic_greatblade", 29, "电磁重剑", "Electromagnetic Greatblade", "史诗", "EPIC", 1100, 340, 52,
			"重型科技剑，具有最高等级的基础战力。",
			"A heavy techno-blade with top-tier base power."),
		_weapon("kinetic_hammer", 33, "动能战锤", "Kinetic Hammer", "稀有", "RARE", 850, 300, 46,
			"储存动能并在命中时释放，偏向击退与破防。",
			"Stores kinetic energy for knockback and guard-breaking strikes."),
		_weapon("blue_core_axe", 38, "蓝芯战斧", "Blue-Core Axe", "史诗", "EPIC", 1200, 360, 55,
			"蓝色动力核心驱动的实验型重武器。",
			"An experimental heavy weapon powered by a blue energy core."),
	]
	catalog.append_array([
		_gun("ak47", "cyberpunk/AK-47.png", "AK-47", "AK-47", "标准", "STANDARD", 300, 110, 24,
			"可靠的自动步枪，作为枪械升级路线的基础。",
			"A reliable automatic rifle and baseline for firearm upgrades."),
		_gun("blue_laser", "cyberpunk/BlueLaser.png", "蓝光激光枪", "Blue Laser", "稀有", "RARE", 900, 300, 48,
			"蓝色能量武器，未来可用于低后坐力射击路线。",
			"A blue energy weapon reserved for a low-recoil firing path."),
		_gun("plasma_rifle", "cyberpunk/HighQualityPlasma.png", "高能等离子枪", "High-Energy Plasma", "史诗", "EPIC", 1400, 420, 62,
			"高战力实验枪械，升级成本较高。",
			"An experimental high-power gun with expensive upgrades."),
		_gun("magnum", "cyberpunk/Magnum.png", "马格南左轮", "Magnum Revolver", "精良", "REFINED", 380, 150, 30,
			"低射速、高单发威力的副武器方案。",
			"A low-rate, high-impact secondary weapon concept."),
		_gun("sniper_rifle", "cyberpunk/SniperRifle.png", "工业狙击枪", "Industrial Sniper", "精良", "REFINED", 600, 220, 38,
			"强调精确瞄准与远距离伤害。",
			"Focused on precision aiming and long-range damage."),
		_gun("mini_uzi", "cyberpunk/miniUzi.png", "微型冲锋枪", "Mini Uzi", "标准", "STANDARD", 420, 140, 27,
			"射速较高，适合近距离压制。",
			"A high-rate weapon intended for close-range pressure."),
		_gun("rezok_akm", "rezok/AKM.png", "改装 AKM", "Modified AKM", "标准", "STANDARD", 450, 150, 29,
			"具有独立弹匣与空枪素材的传统步枪。",
			"A conventional rifle with separate magazine and empty variants."),
		_gun("rezok_g17", "rezok/G17.png", "G17 手枪", "G17 Pistol", "标准", "STANDARD", 220, 90, 18,
			"轻型制式手枪，升级费用较低。",
			"A light service pistol with inexpensive upgrades."),
		_gun("rezok_m4a1", "rezok/M4A1.png", "战术 M4A1", "Tactical M4A1", "精良", "REFINED", 520, 180, 33,
			"均衡的战术步枪，适合作为主武器成长线。",
			"A balanced tactical rifle for the primary-weapon progression path."),
		_gun("rezok_mp5", "rezok/MP5.png", "战术 MP5", "Tactical MP5", "标准", "STANDARD", 400, 130, 26,
			"兼顾操控与连射能力的冲锋枪。",
			"A controllable submachine gun with sustained-fire potential."),
		_gun("rezok_scarh", "rezok/SCAR-H.png", "沙色 SCAR-H", "Tan SCAR-H", "精良", "REFINED", 620, 210, 37,
			"大口径主武器，偏向伤害和后坐力成长。",
			"A battle rifle focused on damage and recoil progression."),
		_gun("rezok_model500", "rezok/Model500.png", "Model 500", "Model 500", "精良", "REFINED", 480, 170, 31,
			"高威力左轮，适合作为重型副武器。",
			"A high-power revolver concept for the heavy secondary slot."),
	])

func _weapon(
		weapon_id: String,
		icon_number: int,
		name_zh: String,
		name_en: String,
		rarity_zh: String,
		rarity_en: String,
		price: int,
		upgrade_base: int,
		base_power: int,
		description_zh: String,
		description_en: String
	) -> Dictionary:
	return {
		"id": weapon_id,
		"icon_path": "res://assets/craftpix/melee_icons/Icon28_%02d.png" % icon_number,
		"name_zh": name_zh,
		"name_en": name_en,
		"rarity_zh": rarity_zh,
		"rarity_en": rarity_en,
		"price": price,
		"upgrade_base": upgrade_base,
		"base_power": base_power,
		"description_zh": description_zh,
		"description_en": description_en,
		"category": "melee",
	}

func _gun(
		weapon_id: String,
		icon_relative_path: String,
		name_zh: String,
		name_en: String,
		rarity_zh: String,
		rarity_en: String,
		price: int,
		upgrade_base: int,
		base_power: int,
		description_zh: String,
		description_en: String
	) -> Dictionary:
	var technology := "cyberpunk" if weapon_id in ["blue_laser", "plasma_rifle"] else "traditional"
	return {
		"id": weapon_id,
		"icon_path": "res://assets/user_provided/guns/%s" % icon_relative_path,
		"name_zh": name_zh,
		"name_en": name_en,
		"rarity_zh": rarity_zh,
		"rarity_en": rarity_en,
		"price": price,
		"upgrade_base": upgrade_base,
		"base_power": base_power,
		"description_zh": description_zh,
		"description_en": description_en,
		"category": "gun",
		"technology": technology,
	}
