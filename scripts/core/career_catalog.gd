class_name CareerCatalog
extends RefCounted
## Second-round Freelancer-style career data: bases, commodities, ships,
## upgrades, supplies, reputation and the three job templates.
## Prices/values are original normalized numbers, not copied from the retail game.

const STATION_ORDER: Array[String] = ["kepler7", "helios"]
const STATIONS: Dictionary = {
	"kepler7": {"title": "开普勒-7 中继站", "code": "KEPLER-7 RELAY", "issuer": "ofa"},
	"helios": {"title": "赫利俄斯前哨", "code": "HELIOS OUTPOST", "issuer": "helios"},
}

const FACTION_ORDER: Array[String] = ["ofa", "helios", "raiders"]
const FACTIONS: Dictionary = {
	"ofa": {"name": "OFA 轨道货运署", "short": "OFA"},
	"helios": {"name": "赫利俄斯采矿合作社", "short": "HELIOS"},
	"raiders": {"name": "碎石带掠夺者", "short": "RAIDERS"},
}
const START_REPUTATION: Dictionary = {"ofa": 0.45, "helios": 0.30, "raiders": -0.55}

const SHIP_ORDER: Array[String] = ["kestrel", "peregrine", "clydesdale"]
const SHIPS: Dictionary = {
	"kestrel": {
		"name": "KESTREL-IX",
		"role": "护航截击机",
		"hull": 100.0,
		"shield": 100.0,
		"power": 100.0,
		"shield_regen": 0.0,
		"power_regen": 0.0,
		"cargo": 20,
		"price": 0,
		"trade_in": 1500,
	},
	"peregrine": {
		"name": "PEREGRINE-II",
		"role": "游隼级重截击机",
		"hull": 140.0,
		"shield": 130.0,
		"power": 120.0,
		"shield_regen": 0.6,
		"power_regen": 1.5,
		"cargo": 30,
		"price": 6800,
		"trade_in": 3500,
	},
	"clydesdale": {
		"name": "CLYDESDALE",
		"role": "克莱兹代尔武装货船",
		"hull": 200.0,
		"shield": 150.0,
		"power": 110.0,
		"shield_regen": 0.4,
		"power_regen": 1.0,
		"cargo": 70,
		"price": 11000,
		"trade_in": 5200,
	},
}

const UPGRADE_ORDER: Array[String] = ["armor_mk2", "shield_mk2", "shield_mk3", "capacitor_mk2", "cargo_mk2"]
const UPGRADES: Dictionary = {
	"armor_mk2": {
		"name": "复合装甲层 Mk II",
		"description": "船体容量 +30",
		"price": 2400,
		"requires": "",
		"hull": 30.0,
	},
	"shield_mk2": {
		"name": "引力盾发生器 Mk II",
		"description": "护盾容量 +35，盾回充 +0.8/s",
		"price": 3000,
		"requires": "",
		"shield": 35.0,
		"shield_regen": 0.8,
	},
	"shield_mk3": {
		"name": "引力盾发生器 Mk III",
		"description": "护盾容量 +45，盾回充 +1.2/s",
		"price": 6800,
		"requires": "shield_mk2",
		"shield": 45.0,
		"shield_regen": 1.2,
	},
	"capacitor_mk2": {
		"name": "武器电容 Mk II",
		"description": "武器电容 +25，回充 +2.0/s",
		"price": 2600,
		"requires": "",
		"power": 25.0,
		"power_regen": 2.0,
	},
	"cargo_mk2": {
		"name": "货舱扩容模块",
		"description": "货舱容量 +20",
		"price": 1800,
		"requires": "",
		"cargo": 20,
	},
}

const COMMODITY_ORDER: Array[String] = ["water", "rations", "medicine", "ship_parts", "luxury", "light_arms"]
const COMMODITIES: Dictionary = {
	"water": {"name": "水", "code": "Water", "description": "外环前哨的硬通货。"},
	"rations": {"name": "口粮", "code": "Food Rations", "description": "压缩配给，不奢侈但能填饱矿工。"},
	"medicine": {"name": "药品", "code": "Pharmaceuticals", "description": "赫利俄斯采矿队常年短缺。"},
	"ship_parts": {"name": "舰船零件", "code": "Ship Parts", "description": "外环便宜，工业枢纽回收价更高。"},
	"luxury": {"name": "奢侈品", "code": "Luxury Goods", "description": "在矿工前哨能卖出高价。"},
	"light_arms": {"name": "轻武器", "code": "Light Arms", "description": "合法民用防卫器材，价差不错。"},
}

# buy = player pays the base; sell = base pays the player.
const MARKETS: Dictionary = {
	"kepler7": {
		"water": [14, 10], "rations": [24, 18], "medicine": [90, 72],
		"ship_parts": [78, 62], "luxury": [220, 175], "light_arms": [150, 120],
	},
	"helios": {
		"water": [48, 38], "rations": [56, 45], "medicine": [168, 134],
		"ship_parts": [50, 40], "luxury": [340, 272], "light_arms": [232, 186],
	},
}

const SUPPLY_ORDER: Array[String] = ["shield_battery", "nanobot", "countermeasure", "javelin", "eraser", "stalker"]
const SUPPLIES: Dictionary = {
	"shield_battery": {"name": "护盾电池", "price": 140, "kind": "consumable", "max": 5, "description": "F：立即 +55 护盾并让离线盾上线"},
	"nanobot": {"name": "纳米机器人", "price": 180, "kind": "consumable", "max": 5, "description": "G：立即 +35 船体"},
	"countermeasure": {"name": "反制弹", "price": 80, "kind": "countermeasure", "max": 4, "description": "C：诱骗 260m 内来袭导弹"},
	"javelin": {"name": "标枪导弹", "price": 180, "kind": "missile", "max": 6, "description": "有限追踪 · 高船体伤害"},
	"eraser": {"name": "抹除者 EMP 导弹", "price": 300, "kind": "missile", "max": 3, "description": "破盾专精 · 几乎不伤船体"},
	"stalker": {"name": "潜行者追踪导弹", "price": 240, "kind": "missile", "max": 4, "description": "高追踪高速 · 单发低"},
}

const BLACKBOX_ITEM: String = "blackbox"
const MISSION_ITEMS: Dictionary = {
	BLACKBOX_ITEM: {"name": "加密航行黑匣", "code": "Black Box", "description": "任务物品：带回签发基地交付，不能当商品出售。"},
}

const BRIBE_COST: int = 500
const BRIBE_REPUTATION: float = 0.15
const MIN_JOB_REPUTATION: float = -0.25
const HULL_REPAIR_PRICE: int = 2

const _TEMPLATES: Dictionary = {
	"kepler7": [
		{
			"type": "clear", "title": "清剿巡逻队",
			"brief": "碎石带入口出现一支掠夺者巡逻队。清除全部三机后回开普勒-7 交付。",
			"slots": [0, 1, 2], "target_slot": -1, "required": 3,
			"reward": 1600, "rep_reward": 0.08, "mission_item": "", "difficulty": 1,
		},
		{
			"type": "recovery", "title": "回收失窃的黑匣",
			"brief": "击毁携带导航记录仪的 2 号掠夺者，按 B 牵引黑匣，带回开普勒-7。",
			"slots": [1, 2, 3], "target_slot": 2, "required": 1,
			"reward": 2300, "rep_reward": 0.10, "mission_item": BLACKBOX_ITEM, "difficulty": 2,
		},
		{
			"type": "assassinate", "title": "斩首 · 赤隼",
			"brief": "头目赤隼带着一名护航出现。只计赤隼本人，护航可以不管。",
			"slots": [1, 4], "target_slot": 4, "required": 1,
			"reward": 3200, "rep_reward": 0.12, "mission_item": "", "difficulty": 3,
		},
	],
	"helios": [
		{
			"type": "clear", "title": "清理矿道掠夺者",
			"brief": "赫利俄斯外环的三机编队正在骚扰运输线，清掉后回前哨交付。",
			"slots": [1, 2, 3], "target_slot": -1, "required": 3,
			"reward": 1800, "rep_reward": 0.08, "mission_item": "", "difficulty": 1,
		},
		{
			"type": "recovery", "title": "夺回地质记录仪",
			"brief": "2 号掠夺者带着地质勘探黑匣。击毁并牵引回收，回赫利俄斯前哨交付。",
			"slots": [0, 2, 4], "target_slot": 2, "required": 1,
			"reward": 2700, "rep_reward": 0.10, "mission_item": BLACKBOX_ITEM, "difficulty": 2,
		},
		{
			"type": "assassinate", "title": "赏金 · 赤隼",
			"brief": "赤隼和 3 号机一起出现。赏金只要求击毁赤隼（槽位 4）。",
			"slots": [3, 4], "target_slot": 4, "required": 1,
			"reward": 3600, "rep_reward": 0.12, "mission_item": "", "difficulty": 3,
		},
	],
}


static func station_title(station_id: String) -> String:
	return String(STATIONS.get(station_id, {}).get("title", station_id))


static func station_code(station_id: String) -> String:
	return String(STATIONS.get(station_id, {}).get("code", station_id))


static func ship(ship_id: String) -> Dictionary:
	return SHIPS.get(ship_id, SHIPS["kestrel"])


static func ship_name(ship_id: String) -> String:
	return String(ship(ship_id).get("name", "KESTREL-IX"))


static func market_price(station_id: String, item_id: String) -> Array:
	var row: Array = MARKETS.get(station_id, {}).get(item_id, [0, 0])
	return row


static func commodity_name(item_id: String) -> String:
	if item_id == BLACKBOX_ITEM:
		return String(MISSION_ITEMS[BLACKBOX_ITEM]["name"])
	return String(COMMODITIES.get(item_id, {}).get("name", item_id))


static func is_mission_item(item_id: String) -> bool:
	return MISSION_ITEMS.has(item_id)


static func compute_fit(ship_id: String, upgrades: Dictionary) -> Dictionary:
	var frame: Dictionary = ship(ship_id)
	var fit: Dictionary = {
		"hull": float(frame["hull"]),
		"shield": float(frame["shield"]),
		"power": float(frame["power"]),
		"shield_regen": float(frame["shield_regen"]),
		"power_regen": float(frame["power_regen"]),
		"cargo": int(frame["cargo"]),
	}
	for upgrade_id: String in UPGRADE_ORDER:
		if not bool(upgrades.get(upgrade_id, false)):
			continue
		var spec: Dictionary = UPGRADES[upgrade_id]
		fit.hull = float(fit.hull) + float(spec.get("hull", 0.0))
		fit.shield = float(fit.shield) + float(spec.get("shield", 0.0))
		fit.power = float(fit.power) + float(spec.get("power", 0.0))
		fit.shield_regen = float(fit.shield_regen) + float(spec.get("shield_regen", 0.0))
		fit.power_regen = float(fit.power_regen) + float(spec.get("power_regen", 0.0))
		fit.cargo = int(fit.cargo) + int(spec.get("cargo", 0))
	return fit


static func reputation_label(value: float) -> String:
	if value <= -0.6:
		return "敌对"
	if value < -0.25:
		return "冷淡"
	if value < 0.25:
		return "中立"
	if value < 0.6:
		return "友善"
	return "盟友"


static func starter_mission() -> Dictionary:
	var mission: Dictionary = _TEMPLATES["kepler7"][0].duplicate(true)
	mission["id"] = "intro-clear-3"
	mission["title"] = "试航合同 · 清理三机编队"
	mission["brief"] = "三架掠夺者正在碎石带入口集结。切炮、看盾型、手动提前量，清掉后回开普勒-7 中继站交付。"
	mission["reward"] = 1700
	mission["issuer_station"] = "kepler7"
	mission["issuer_faction"] = "ofa"
	mission["progress"] = 0
	mission["mission_item_collected"] = false
	return mission


static func make_offers(station_id: String, job_serial: int) -> Array:
	var result: Array = []
	var templates: Array = _TEMPLATES.get(station_id, [])
	var station_issuer: String = String(STATIONS.get(station_id, {}).get("issuer", "ofa"))
	for offset: int in templates.size():
		var index: int = (job_serial + offset) % templates.size()
		var template: Dictionary = templates[index]
		var offer: Dictionary = template.duplicate(true)
		offer["id"] = "%s-%s-%d" % [station_id, String(offer["type"]), job_serial + offset]
		offer["issuer_station"] = station_id
		offer["issuer_faction"] = station_issuer
		offer["progress"] = 0
		offer["mission_item_collected"] = false
		result.append(offer)
	return result


static func mission_target_text(mission: Dictionary) -> String:
	var required: int = int(mission.get("required", 0))
	var target_slot: int = int(mission.get("target_slot", -1))
	var station: String = String(mission.get("issuer_station", "kepler7"))
	if target_slot >= 0:
		return "击毁指定目标（槽位 %d）" % target_slot
	return "击毁 %d 架掠夺者" % required


static func mission_type_label(type_id: String) -> String:
	match type_id:
		"clear":
			return "清剿 / KILL SHIPS"
		"recovery":
			return "回收 / TRACTOR LOOT"
		"assassinate":
			return "斩首 / ASSASSINATE"
		_:
			return type_id.to_upper()
