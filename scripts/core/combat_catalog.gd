class_name CombatCatalog
extends RefCounted
## Single source of truth for the Freelancer-aligned combat slice.
## Weapon numbers are normalized to this game's 100-point hull/shield scale;
## the type structure and the +/-20% shield modifiers follow Freelancer 2003.

const GRAVITON: StringName = &"graviton"
const MOLECULAR: StringName = &"molecular"
const POSITRON: StringName = &"positron"

const PHOTON: StringName = &"photon"
const PULSE: StringName = &"pulse"
const PARTICLE: StringName = &"particle"
const TACHYON: StringName = &"tachyon"

const JAVELIN: StringName = &"javelin"
const ERASER: StringName = &"eraser"
const STALKER: StringName = &"stalker"

const SHIELD_ORDER: Array[StringName] = [GRAVITON, MOLECULAR, POSITRON]
const WEAPON_ORDER: Array[StringName] = [PHOTON, PULSE, PARTICLE, TACHYON]
const WEAPON_PRICES: Dictionary = {
	PHOTON: 1200,
	PULSE: 1800,
	PARTICLE: 2400,
	TACHYON: 3600,
}
const WEAPON_MAX_TIER: int = 10
const MISSILE_ORDER: Array[StringName] = [JAVELIN, ERASER, STALKER]

const POWER_REGEN: float = 16.0
const SHIELD_BATTERY_RESTORE: float = 55.0
const NANOBOT_RESTORE: float = 35.0
const MAX_SHIELD_BATTERIES: int = 5
const MAX_NANOBOTS: int = 5
const MAX_COUNTERMEASURES: int = 4
const ENEMY_MISSILE_INTERVAL: float = 22.0
const ENEMY_MISSILE_FIRST_DELAY: float = 14.0

const SHIELDS: Dictionary = {
	GRAVITON: {
		"display_name": "引力盾",
		"code": "GRAVITON",
		"capacity": 125.0,
		"regen_rate": 1.0,
		"weak_to": "粒子 / 等离子",
		"resists": "光子 / 脉冲",
		"ui_color": Color("#ffb454"),
	},
	MOLECULAR: {
		"display_name": "分子盾",
		"code": "MOLECULAR",
		"capacity": 90.0,
		"regen_rate": 0.8,
		"weak_to": "快子 / 中子",
		"resists": "粒子 / 等离子",
		"ui_color": Color("#8af7c7"),
	},
	POSITRON: {
		"display_name": "正电子盾",
		"code": "POSITRON",
		"capacity": 90.0,
		"regen_rate": 0.8,
		"weak_to": "光子 / 脉冲",
		"resists": "快子 / 中子",
		"ui_color": Color("#73e9ff"),
	},
}

# Shield-only multipliers from Freelancer's weaponmoddb: +20% / -20%.
# Explosive and EMP missiles are neutral against all three shield families.
const SHIELD_MODIFIERS: Dictionary = {
	PHOTON: {POSITRON: 1.2, GRAVITON: 0.8, MOLECULAR: 1.0, "explosive": 1.0, "emp": 1.0},
	PULSE: {POSITRON: 1.2, GRAVITON: 0.8, MOLECULAR: 1.0, "explosive": 1.0, "emp": 1.0},
	PARTICLE: {GRAVITON: 1.2, MOLECULAR: 0.8, POSITRON: 1.0, "explosive": 1.0, "emp": 1.0},
	TACHYON: {MOLECULAR: 1.2, POSITRON: 0.8, GRAVITON: 1.0, "explosive": 1.0, "emp": 1.0},
	# Not selectable in the slice yet; kept so the counter table is complete.
	&"plasma": {GRAVITON: 1.2, MOLECULAR: 0.8, POSITRON: 1.0, "explosive": 1.0, "emp": 1.0},
	&"neutron": {MOLECULAR: 1.2, POSITRON: 0.8, GRAVITON: 1.0, "explosive": 1.0, "emp": 1.0},
	&"explosive": {GRAVITON: 1.0, MOLECULAR: 1.0, POSITRON: 1.0},
	&"emp": {GRAVITON: 1.0, MOLECULAR: 1.0, POSITRON: 1.0},
}

const WEAPONS: Dictionary = {
	PHOTON: {
		"display_name": "光子炮",
		"code": "PHOTON",
		"refire": 8.33,
		"hull_damage": 6.0,
		"shield_damage": 3.0,
		"power": 1.2,
		"speed": 660.0,
		"range": 700.0,
		"ui_color": Color("#7de8ff"),
		"color": Color(0.42, 1.45, 2.75, 1.0),
	},
	PULSE: {
		"display_name": "脉冲炮",
		"code": "PULSE",
		"refire": 4.0,
		"hull_damage": 1.0,
		"shield_damage": 16.0,
		"power": 4.0,
		"speed": 590.0,
		"range": 600.0,
		"ui_color": Color("#d99cff"),
		"color": Color(1.45, 0.68, 2.8, 1.0),
	},
	PARTICLE: {
		"display_name": "粒子炮",
		"code": "PARTICLE",
		"refire": 4.0,
		"hull_damage": 12.0,
		"shield_damage": 6.0,
		"power": 2.4,
		"speed": 610.0,
		"range": 600.0,
		"ui_color": Color("#76f0b3"),
		"color": Color(0.28, 2.25, 0.92, 1.0),
	},
	TACHYON: {
		"display_name": "快子炮",
		"code": "TACHYON",
		"refire": 4.0,
		"hull_damage": 16.0,
		"shield_damage": 8.0,
		"power": 3.2,
		"speed": 720.0,
		"range": 750.0,
		"ui_color": Color("#ffc46b"),
		"color": Color(2.7, 1.25, 0.32, 1.0),
	},
}

const MISSILES: Dictionary = {
	JAVELIN: {
		"display_name": "标枪 · 标准",
		"code": "JAVELIN",
		"stock": 6,
		"turn_rate": 1.15,
		"speed_start": 125.0,
		"speed_max": 250.0,
		"accel": 110.0,
		"life": 5.5,
		"hull_damage": 78.0,
		"shield_damage": 38.0,
		"family": &"explosive",
		"color": Color(1.9, 0.8, 0.32, 0.9),
		"note": "有限追踪 · 高船体伤害",
	},
	ERASER: {
		"display_name": "抹除者 · EMP",
		"code": "ERASER",
		"stock": 3,
		"turn_rate": 1.25,
		"speed_start": 125.0,
		"speed_max": 260.0,
		"accel": 120.0,
		"life": 5.5,
		"hull_damage": 3.0,
		"shield_damage": 82.0,
		"family": &"emp",
		"color": Color(0.75, 0.55, 2.4, 0.9),
		"note": "破盾专精 · 几乎不伤船体",
	},
	STALKER: {
		"display_name": "潜行者 · 追踪",
		"code": "STALKER",
		"stock": 4,
		"turn_rate": 3.8,
		"speed_start": 140.0,
		"speed_max": 335.0,
		"accel": 170.0,
		"life": 5.5,
		"hull_damage": 42.0,
		"shield_damage": 22.0,
		"family": &"explosive",
		"color": Color(1.8, 1.1, 0.5, 0.9),
		"note": "高追踪 · 高速 · 单发低",
	},
}


static func shield_multiplier(weapon_family: StringName, shield_type: StringName) -> float:
	var row: Dictionary = SHIELD_MODIFIERS.get(weapon_family, {})
	return float(row.get(shield_type, 1.0))


static func shield_display(shield_type: StringName) -> String:
	var spec: Dictionary = SHIELDS.get(shield_type, {})
	return "%s %s" % [String(spec.get("display_name", "未知盾")), String(spec.get("code", "?"))]


static func shield_color(shield_type: StringName) -> Color:
	return SHIELDS.get(shield_type, {}).get("ui_color", Color("#73e9ff"))


static func weapon_display(weapon_id: StringName) -> String:
	var spec: Dictionary = WEAPONS.get(weapon_id, {})
	return "%s %s" % [String(spec.get("display_name", "未知炮")), String(spec.get("code", "?"))]


static func weapon_price(weapon_id: StringName) -> int:
	return int(WEAPON_PRICES.get(weapon_id, 0))


static func weapon_grade_label(tier: int) -> String:
	var labels: Array[String] = ["I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X"]
	return "Mk " + labels[clampi(tier, 1, WEAPON_MAX_TIER) - 1]


static func weapon_spec(weapon_id: StringName, tier: int = 1) -> Dictionary:
	var base: Dictionary = WEAPONS.get(weapon_id, {})
	if base.is_empty():
		return {}
	var working_tier: int = clampi(tier, 1, WEAPON_MAX_TIER)
	var steps: float = float(working_tier - 1)
	var result: Dictionary = base.duplicate(true)
	result["tier"] = working_tier
	result["hull_damage"] = float(base["hull_damage"]) * (1.0 + 0.25 * steps)
	result["shield_damage"] = float(base["shield_damage"]) * (1.0 + 0.25 * steps)
	result["power"] = float(base["power"]) * (1.0 + 0.08 * steps)
	result["refire"] = float(base["refire"]) * (1.0 + 0.02 * steps)
	result["speed"] = float(base["speed"]) * (1.0 + 0.02 * steps)
	result["range"] = float(base["range"]) * (1.0 + 0.03 * steps)
	return result


static func weapon_upgrade_cost(weapon_id: StringName, current_tier: int) -> int:
	if not WEAPONS.has(weapon_id) or current_tier >= WEAPON_MAX_TIER:
		return -1
	var price: float = float(WEAPON_PRICES.get(weapon_id, 0))
	return maxi(1, int(round(price * (0.35 + 0.25 * float(maxi(1, current_tier) - 1)))))


static func weapon_sell_price(weapon_id: StringName) -> int:
	return int(round(float(WEAPON_PRICES.get(weapon_id, 0)) * 0.6))


static func default_weapon_tiers() -> Dictionary:
	var tiers: Dictionary = {}
	for weapon_id: StringName in WEAPON_ORDER:
		tiers[String(weapon_id)] = 1
	return tiers


static func missile_display(missile_id: StringName) -> String:
	var spec: Dictionary = MISSILES.get(missile_id, {})
	return "%s %s" % [String(spec.get("display_name", "未知弹")), String(spec.get("code", "?"))]


static func default_missile_stock() -> Dictionary:
	var result: Dictionary = {}
	for id: StringName in MISSILE_ORDER:
		result[id] = int(MISSILES[id]["stock"])
	return result
