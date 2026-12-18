class_name CareerCatalog
extends RefCounted
## Second-round Freelancer-style career data: bases, commodities, ships,
## upgrades, supplies, reputation and the three job templates.
## Prices/values are original normalized numbers, not copied from the retail game.

## v2.0: station/commodity/market tables now live in UniverseCatalog
## (8 systems, 32 bases, 24 goods). CareerCatalog keeps the legacy API
## names used by Game, HUD, BaseMenu and the regression suite.
static var STATION_ORDER: Array = UniverseCatalog.base_order()
static var STATIONS: Dictionary = UniverseCatalog.bases()
static var COMMODITY_ORDER: Array = UniverseCatalog.COMMODITY_ORDER
static var COMMODITIES: Dictionary = UniverseCatalog.COMMODITIES
static var MARKETS: Dictionary = UniverseCatalog.markets()

const FACTION_ORDER: Array[String] = ["ofa", "helios", "frontier", "raiders"]
const FACTIONS: Dictionary = {
	"ofa": {"name": "OFA 轨道货运署", "short": "OFA"},
	"helios": {"name": "赫利俄斯采矿合作社", "short": "HELIOS"},
	"frontier": {"name": "边疆自由港联盟", "short": "FRONTIER"},
	"raiders": {"name": "碎石带掠夺者", "short": "RAIDERS"},
}
const START_REPUTATION: Dictionary = {"ofa": 0.45, "helios": 0.30, "frontier": 0.10, "raiders": -0.55}
const CONTRABAND_BY_FACTION: Dictionary = {
	"ofa": ["counterfeit", "alien_artifacts", "light_arms"],
	"helios": ["counterfeit", "alien_artifacts", "tobacco"],
	"frontier": ["alien_artifacts"],
	"raiders": [],
}

const SHIP_ORDER: Array[String] = [
	"kestrel", "swift", "talon", "peregrine", "mule", "warden", "clydesdale",
	"courier", "raptor", "prospector", "tempest", "hermes", "packhorse",
	"caravan", "lancer", "hauler", "nova", "aegis", "leviathan", "specter", "eidolon",
]
const SHIP_HARDPOINTS: Dictionary = {
	"kestrel": 8, "swift": 6, "talon": 8, "peregrine": 10, "mule": 4, "warden": 10, "clydesdale": 6,
	"courier": 6, "raptor": 8, "prospector": 4, "tempest": 10, "hermes": 8, "packhorse": 6,
	"caravan": 10, "lancer": 10, "hauler": 8, "nova": 10, "aegis": 12, "leviathan": 12, "specter": 12, "eidolon": 12,
}
const SHIP_TURRETS: Dictionary = {
	"kestrel": 1, "swift": 1, "talon": 1, "peregrine": 2, "mule": 2, "warden": 2, "clydesdale": 3,
	"courier": 2, "raptor": 2, "prospector": 2, "tempest": 3, "hermes": 2, "packhorse": 3,
	"caravan": 3, "lancer": 3, "hauler": 2, "nova": 3, "aegis": 4, "leviathan": 4, "specter": 4, "eidolon": 4,
}
const SHIP_FAMILIES: Dictionary = {
	"kestrel": "interceptor", "swift": "interceptor", "talon": "interceptor", "hermes": "interceptor",
	"peregrine": "assault", "warden": "assault", "raptor": "assault", "tempest": "assault", "lancer": "assault", "nova": "assault", "specter": "assault",
	"mule": "freighter", "clydesdale": "freighter", "courier": "freighter", "prospector": "freighter", "packhorse": "freighter", "caravan": "freighter", "hauler": "freighter", "leviathan": "freighter",
	"aegis": "flagship", "eidolon": "flagship",
}
const SHIP_MISSILE_SLOTS: Dictionary = {
	"kestrel": 3, "swift": 2, "talon": 3, "peregrine": 3, "mule": 2, "warden": 3, "clydesdale": 2,
	"courier": 2, "raptor": 3, "prospector": 2, "tempest": 3, "hermes": 2, "packhorse": 2,
	"caravan": 3, "lancer": 3, "hauler": 2, "nova": 3, "aegis": 3, "leviathan": 3, "specter": 3, "eidolon": 3,
}
const SHIPS: Dictionary = {
	"kestrel": {
		"name": "KESTREL-IX", "role": "护航截击机", "class": "轻型战机",
		"manufacturer": "OFA 标准舰体", "description": "试航标准机。均衡、易上手，升级模块可以一路沿用。",
		"hull": 100.0, "shield": 100.0, "power": 100.0, "shield_regen": 0.0, "power_regen": 0.0, "cargo": 20,
		"price": 0, "trade_in": 1500, "speed_scale": 1.0, "turn_scale": 1.0, "visual_scale": Vector3.ONE,
	},
	"swift": {
		"name": "SWIFT-ARROW", "role": "轻型侦察截击机", "class": "轻型战机",
		"manufacturer": "绿穹轻工", "description": "极速优先的侦察机。船体与货舱薄，转向和直线速度最快。",
		"hull": 70.0, "shield": 70.0, "power": 95.0, "shield_regen": 0.0, "power_regen": 0.0, "cargo": 15,
		"price": 2400, "trade_in": 900, "speed_scale": 1.20, "turn_scale": 1.20, "visual_scale": Vector3(0.84, 0.84, 0.84),
		"hull_color": "#7fa7c8", "hull_light_color": "#b8d8ee", "hull_dark_color": "#29425c", "accent_color": "#4bd7ff", "engine_color": "#66d9ff",
	},
	"talon": {
		"name": "TALON-III", "role": "中型多用途截击机", "class": "轻型战机",
		"manufacturer": "铸星船坞", "description": "便宜可靠的日常多用途机，比 Kestrel 更快，载荷略高。",
		"hull": 115.0, "shield": 110.0, "power": 105.0, "shield_regen": 0.2, "power_regen": 0.4, "cargo": 20,
		"price": 4600, "trade_in": 1900, "speed_scale": 1.08, "turn_scale": 1.08, "visual_scale": Vector3(0.96, 0.96, 0.96),
		"hull_color": "#8b9b7e", "hull_light_color": "#bfd1ad", "hull_dark_color": "#334235", "accent_color": "#d9ef6b", "engine_color": "#a5ff7c",
	},
	"peregrine": {
		"name": "PEREGRINE-II", "role": "游隼级重截击机", "class": "重型战机",
		"manufacturer": "子午线航太", "description": "第一艘真正能扛火力的战斗升级；更厚的盾与三条货舱增量。",
		"hull": 140.0, "shield": 130.0, "power": 120.0, "shield_regen": 0.6, "power_regen": 1.5, "cargo": 30,
		"price": 6800, "trade_in": 3500, "speed_scale": 0.96, "turn_scale": 0.93, "visual_scale": Vector3(1.06, 1.06, 1.06),
		"hull_color": "#8c7a95", "hull_light_color": "#c2afd0", "hull_dark_color": "#3d2e4c", "accent_color": "#ffb347", "engine_color": "#ffb36b",
	},
	"mule": {
		"name": "MULE", "role": "轻型武装货船", "class": "货船",
		"manufacturer": "维斯塔重工", "description": "入门货运路线。牺牲部分机动，换 55 格货舱与够用的自卫船体。",
		"hull": 160.0, "shield": 120.0, "power": 95.0, "shield_regen": 0.2, "power_regen": 0.2, "cargo": 55,
		"price": 8800, "trade_in": 3800, "speed_scale": 0.90, "turn_scale": 0.82, "visual_scale": Vector3(1.15, 1.15, 1.15),
		"hull_color": "#a48a64", "hull_light_color": "#d8ba8e", "hull_dark_color": "#4b3b28", "accent_color": "#ffc45c", "engine_color": "#ffd08a",
	},
	"warden": {
		"name": "WARDEN", "role": "重型护航截击机", "class": "重型战机",
		"manufacturer": "OFA 军工", "description": "护航队标准重机：高船体、稳定护盾，速度略慢于同价轻型机。",
		"hull": 180.0, "shield": 150.0, "power": 120.0, "shield_regen": 0.4, "power_regen": 0.8, "cargo": 25,
		"price": 9800, "trade_in": 4200, "speed_scale": 0.96, "turn_scale": 0.92, "visual_scale": Vector3(1.12, 1.12, 1.12),
		"hull_color": "#6f8398", "hull_light_color": "#a8bccc", "hull_dark_color": "#293848", "accent_color": "#ff7a45", "engine_color": "#ff9856",
	},
	"clydesdale": {
		"name": "CLYDESDALE", "role": "克莱兹代尔武装货船", "class": "货船",
		"manufacturer": "维斯塔重工", "description": "区域贸易主力。70 格货舱，船体 200，适合两站之间稳定跑货。",
		"hull": 200.0, "shield": 150.0, "power": 110.0, "shield_regen": 0.4, "power_regen": 1.0, "cargo": 70,
		"price": 11000, "trade_in": 5200, "speed_scale": 0.88, "turn_scale": 0.82, "visual_scale": Vector3(1.28, 1.28, 1.28),
		"hull_color": "#7d806d", "hull_light_color": "#b7bca2", "hull_dark_color": "#3a3a2d", "accent_color": "#e2b85c", "engine_color": "#ffda87",
	},
	"courier": {
		"name": "COURIER", "role": "高速邮船", "class": "货船",
		"manufacturer": "翠鸟联合船坞", "description": "快递与轻量高价货的座驾：45 格舱位，航速接近截击机。",
		"hull": 150.0, "shield": 155.0, "power": 140.0, "shield_regen": 0.5, "power_regen": 1.2, "cargo": 45,
		"price": 12500, "trade_in": 5300, "speed_scale": 1.10, "turn_scale": 0.98, "visual_scale": Vector3(1.03, 1.03, 1.03),
		"hull_color": "#628ca5", "hull_light_color": "#a1cce4", "hull_dark_color": "#234050", "accent_color": "#ffea7d", "engine_color": "#84e9ff",
	},
	"raptor": {
		"name": "RAPTOR-X", "role": "多用途突击机", "class": "重型战机",
		"manufacturer": "余烬动力", "description": "六向都能打的重战：均衡航速、30 格舱位与厚实护盾。",
		"hull": 170.0, "shield": 160.0, "power": 130.0, "shield_regen": 0.6, "power_regen": 1.2, "cargo": 30,
		"price": 13800, "trade_in": 5900, "speed_scale": 1.05, "turn_scale": 1.00, "visual_scale": Vector3(1.10, 1.10, 1.10),
		"hull_color": "#9a6a52", "hull_light_color": "#d99f7d", "hull_dark_color": "#432d24", "accent_color": "#ff6a3d", "engine_color": "#ff8f57",
	},
	"prospector": {
		"name": "PROSPECTOR", "role": "深空采矿船", "class": "货船",
		"manufacturer": "深渣机械", "description": "矿工的长途工作船：85 格货舱、加固船体，适合边疆高价值矿货。",
		"hull": 215.0, "shield": 165.0, "power": 115.0, "shield_regen": 0.3, "power_regen": 0.5, "cargo": 85,
		"price": 14800, "trade_in": 6200, "speed_scale": 0.83, "turn_scale": 0.78, "visual_scale": Vector3(1.27, 1.27, 1.27),
		"hull_color": "#9b8b52", "hull_light_color": "#d5c37c", "hull_dark_color": "#433c27", "accent_color": "#ffd34d", "engine_color": "#ffde79",
	},
	"tempest": {
		"name": "TEMPEST-ER", "role": "远程火力截击机", "class": "重型战机",
		"manufacturer": "子午线航太", "description": "大电容与高回充的远程炮台，船体与护盾全面强于 Peregrine。",
		"hull": 190.0, "shield": 170.0, "power": 145.0, "shield_regen": 0.5, "power_regen": 1.8, "cargo": 25,
		"price": 16500, "trade_in": 7000, "speed_scale": 0.98, "turn_scale": 0.91, "visual_scale": Vector3(1.14, 1.14, 1.14),
		"hull_color": "#6d7ca8", "hull_light_color": "#a6b9ec", "hull_dark_color": "#2f3658", "accent_color": "#7bb8ff", "engine_color": "#7fa9ff",
	},
	"hermes": {
		"name": "HERMES-R", "role": "高速竞速机", "class": "轻型战机",
		"manufacturer": "极光竞速", "description": "为速度和连续冲刺而生：1.25 倍航速、1.18 倍转向，用装甲换机动。",
		"hull": 145.0, "shield": 150.0, "power": 175.0, "shield_regen": 0.5, "power_regen": 2.0, "cargo": 25,
		"price": 17600, "trade_in": 7300, "speed_scale": 1.25, "turn_scale": 1.18, "visual_scale": Vector3(0.95, 0.95, 0.95),
		"hull_color": "#bb6c80", "hull_light_color": "#f0a9bb", "hull_dark_color": "#4e2430", "accent_color": "#ffc2dd", "engine_color": "#ff8cd4",
	},
	"packhorse": {
		"name": "PACKHORSE", "role": "重型货运船", "class": "货船",
		"manufacturer": "维斯塔重工", "description": "跨星域贸易的中坚。115 格货舱、260 船体，适合批量工业品。",
		"hull": 260.0, "shield": 180.0, "power": 120.0, "shield_regen": 0.3, "power_regen": 0.6, "cargo": 115,
		"price": 18500, "trade_in": 7800, "speed_scale": 0.84, "turn_scale": 0.76, "visual_scale": Vector3(1.34, 1.34, 1.34),
		"hull_color": "#80755f", "hull_light_color": "#c1b390", "hull_dark_color": "#393126", "accent_color": "#f1ba63", "engine_color": "#ffd38e",
	},
	"caravan": {
		"name": "CARAVAN", "role": "商队护卫舰", "class": "货船",
		"manufacturer": "翠鸟联合船坞", "description": "商队最爱：200 盾、230 船体、150 电容，还能装 80 格货。",
		"hull": 230.0, "shield": 200.0, "power": 150.0, "shield_regen": 0.6, "power_regen": 1.2, "cargo": 80,
		"price": 20500, "trade_in": 8600, "speed_scale": 0.95, "turn_scale": 0.87, "visual_scale": Vector3(1.25, 1.25, 1.25),
		"hull_color": "#69878a", "hull_light_color": "#a7ced0", "hull_dark_color": "#2b3e40", "accent_color": "#ffd166", "engine_color": "#82ffe7",
	},
	"lancer": {
		"name": "LANCER", "role": "装甲巡逻战机", "class": "重型战机",
		"manufacturer": "OFA 军工", "description": "巡逻队的铁砧。船体 225、盾 185，转向较钝但耐打。",
		"hull": 225.0, "shield": 185.0, "power": 135.0, "shield_regen": 0.5, "power_regen": 1.0, "cargo": 26,
		"price": 21500, "trade_in": 9200, "speed_scale": 0.90, "turn_scale": 0.88, "visual_scale": Vector3(1.18, 1.18, 1.18),
		"hull_color": "#6f7685", "hull_light_color": "#aab2c4", "hull_dark_color": "#30343e", "accent_color": "#ff8f4b", "engine_color": "#ffae6e",
	},
	"hauler": {
		"name": "HAULER", "role": "重工业运输船", "class": "货船",
		"manufacturer": "余烬动力", "description": "135 格重型货舱和高船体，慢但一趟能拉满工业品订单。",
		"hull": 300.0, "shield": 200.0, "power": 130.0, "shield_regen": 0.4, "power_regen": 0.8, "cargo": 135,
		"price": 25000, "trade_in": 10400, "speed_scale": 0.80, "turn_scale": 0.72, "visual_scale": Vector3(1.42, 1.42, 1.42),
		"hull_color": "#967950", "hull_light_color": "#d8b984", "hull_dark_color": "#443422", "accent_color": "#ffb653", "engine_color": "#ffca7a",
	},
	"nova": {
		"name": "NOVA-ARK", "role": "旗舰重型战机", "class": "重型战机",
		"manufacturer": "翠鸟精工", "description": "常规战机的旗舰。240 船体、215 盾、165 电容，30 格舱位。",
		"hull": 240.0, "shield": 215.0, "power": 165.0, "shield_regen": 0.8, "power_regen": 2.0, "cargo": 30,
		"price": 27000, "trade_in": 11500, "speed_scale": 1.00, "turn_scale": 0.90, "visual_scale": Vector3(1.22, 1.22, 1.22),
		"hull_color": "#7580b8", "hull_light_color": "#b5c1ff", "hull_dark_color": "#30345c", "accent_color": "#ffd86b", "engine_color": "#b0b3ff",
	},
	"aegis": {
		"name": "AEGIS", "role": "护盾平台舰", "class": "旗舰",
		"manufacturer": "极光药研·联合动力", "description": "310 护盾与全目录最高盾回充 +1.4/s，以机动换生存。",
		"hull": 285.0, "shield": 310.0, "power": 155.0, "shield_regen": 1.4, "power_regen": 1.2, "cargo": 55,
		"price": 30500, "trade_in": 12800, "speed_scale": 0.84, "turn_scale": 0.75, "visual_scale": Vector3(1.36, 1.36, 1.36),
		"hull_color": "#5f89a5", "hull_light_color": "#a6d2e8", "hull_dark_color": "#223c50", "accent_color": "#77fff0", "engine_color": "#7affff",
	},
	"leviathan": {
		"name": "LEVIATHAN", "role": "主力运输舰", "class": "货船",
		"manufacturer": "维斯塔重工", "description": "170 格超大型货舱、360 船体。最慢的转向，单趟利润的王者。",
		"hull": 360.0, "shield": 245.0, "power": 145.0, "shield_regen": 0.5, "power_regen": 1.0, "cargo": 170,
		"price": 32500, "trade_in": 13500, "speed_scale": 0.78, "turn_scale": 0.68, "visual_scale": Vector3(1.50, 1.50, 1.50),
		"hull_color": "#777a8f", "hull_light_color": "#bcc1d8", "hull_dark_color": "#333543", "accent_color": "#ffb56e", "engine_color": "#ffc884",
	},
	"specter": {
		"name": "SPECTER", "role": "隐身高速攻击机", "class": "重型战机",
		"manufacturer": "深渊工程院", "description": "1.12 倍速度与转向、0.9/2.0 回充；45 级最昂贵战机之一。",
		"hull": 220.0, "shield": 245.0, "power": 180.0, "shield_regen": 0.9, "power_regen": 2.0, "cargo": 35,
		"price": 38000, "trade_in": 15800, "speed_scale": 1.12, "turn_scale": 1.12, "visual_scale": Vector3(1.05, 1.05, 1.05),
		"hull_color": "#4c5166", "hull_light_color": "#8d96b3", "hull_dark_color": "#1d2030", "accent_color": "#c38bff", "engine_color": "#b384ff",
	},
	"eidolon": {
		"name": "EIDOLON", "role": "旗舰护航舰", "class": "旗舰",
		"manufacturer": "子午线航太·深渊分部", "description": "全目录最贵：430 船体、305 盾、75 格舱位，能远航也能独立作战。",
		"hull": 430.0, "shield": 305.0, "power": 185.0, "shield_regen": 1.0, "power_regen": 2.0, "cargo": 75,
		"price": 48000, "trade_in": 20000, "speed_scale": 0.93, "turn_scale": 0.82, "visual_scale": Vector3(1.55, 1.55, 1.55),
		"hull_color": "#68708d", "hull_light_color": "#b2bbdf", "hull_dark_color": "#292e45", "accent_color": "#ffe08a", "engine_color": "#ffe6a8",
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
	"sealed_case": {"name": "封存数据匣", "code": "Sealed Courier Case", "description": "任务物品：时限速递/主线，占用货舱，送达目的基地后交付。"},
	"escort_core": {"name": "护航核心", "code": "Convoy Core", "description": "任务物品：押运到目的基地；途中可能遇袭，核心到达才结算。"},
}

const BRIBE_COST: int = 500
const BRIBE_REPUTATION: float = 0.15
const WANTED_MAX_LEVEL: int = 5
const WANTED_COST_BASE: int = 300
const WANTED_COST_PER_LEVEL: int = 250
const MIN_JOB_REPUTATION: float = -0.25
const HULL_REPAIR_PRICE: int = 2

static func wanted_clear_cost(level: int) -> int:
	return WANTED_COST_BASE + WANTED_COST_PER_LEVEL * clampi(level, 1, WANTED_MAX_LEVEL)

# Three extra board job shapes shared by every regional profile.
# destination_station and waypoint_seed are filled by make_offers().
const _BOARD_EXTRAS: Array = [
	{
		"type": "delivery", "title": "时限速递 · 封存数据匣",
		"brief": "把封存数据匣送到 {destination}，限时靠港交付。{station} 的急件不等人。",
		"slots": [], "target_slot": -1, "required": 0, "reward": 1900, "rep_reward": 0.06,
		"mission_item": "sealed_case", "mission_item_qty": 2, "time_limit": 150.0,
		"destination_pool": "local", "difficulty": 1,
	},
	{
		"type": "escort", "title": "护航押运 · 密封核心",
		"brief": "携带护航核心运到 {destination}。三架掠夺者会尾随；未必要全灭，活着把货送到才结算。",
		"slots": [0, 1, 2], "target_slot": -1, "required": 0, "reward": 2700, "rep_reward": 0.09,
		"mission_item": "escort_core", "mission_item_qty": 1, "time_limit": 240.0,
		"destination_pool": "local", "difficulty": 3,
	},
	{
		"type": "patrol", "title": "航标巡查 · 三处信号源",
		"brief": "依次飞到三个巡查点（110m 范围）核对异常信号，然后回 {station} 交付。这一票没有护航火力。",
		"slots": [], "target_slot": -1, "required": 3, "reward": 2200, "rep_reward": 0.07,
		"mission_item": "", "time_limit": 180.0, "waypoint_count": 3, "waypoint_radius": 110.0,
		"difficulty": 2,
	},
]

# Original three-act campaign "失重回声 / The Weightless Echo".
# Names, dialogue and story are original; only the mission-chain structure
# follows Freelancer's campaign pacing (hub job -> clue -> border run -> finale).
const CAMPAIGN_STAGE_COUNT: int = 6
const ENDGAME_MAX_TIER: int = 12
const CAMPAIGN_STAGES: Array = [
	{
		"act": 1, "act_title": "第一幕 · 静默航标", "title": "主线 I-1 · 失真的遥测",
		"brief": "OFA 档案员米拉·梭恩发现开普勒外围航标反复播出一段不存在的遥测。把封存数据匣送到子午线精密所，让技师读出信号源头。",
		"type": "delivery", "issuer_station": "kepler7", "destination_station": "meridian_tech",
		"slots": [], "target_slot": -1, "required": 0, "reward": 2400, "rep_reward": 0.10,
		"mission_item": "sealed_case", "mission_item_qty": 1, "time_limit": 300.0, "allow_gate": true, "waypoint_count": 0,
	},
	{
		"act": 1, "act_title": "第一幕 · 静默航标", "title": "主线 I-2 · 被改写的信标",
		"brief": "精密所技师读出数据匣：有人在子午星域改写了一座掠夺者导航中继机。击毁 2 号机，按 B 牵引它的黑匣，带回子午线精密所。",
		"type": "recovery", "issuer_station": "meridian_tech", "destination_station": "",
		"slots": [1, 2, 3], "target_slot": 2, "required": 1, "reward": 2800, "rep_reward": 0.10,
		"mission_item": BLACKBOX_ITEM, "mission_item_qty": 1, "time_limit": 0.0, "allow_gate": true, "waypoint_count": 0,
	},
	{
		"act": 2, "act_title": "第二幕 · 灰烬回执", "title": "主线 II-1 · 穿越灰烬",
		"brief": "黑匣里的坐标指向灰烬边疆的自由港。把一枚“灰烬回执”核心经跳跃门送到灰烬自由港；尾随的掠夺者不必全灭，但核心要活着到。",
		"type": "escort", "issuer_station": "meridian_tech", "destination_station": "cinder_freeport",
		"slots": [0, 1, 2], "target_slot": -1, "required": 0, "reward": 3400, "rep_reward": 0.12,
		"mission_item": "escort_core", "mission_item_qty": 1, "time_limit": 360.0, "allow_gate": true, "waypoint_count": 0,
	},
	{
		"act": 2, "act_title": "第二幕 · 灰烬回执", "title": "主线 II-2 · 清账人",
		"brief": "自由港的收信人认出：替打捞团伙清账的“清账人·赫尔”正带护航在港外。只击毁槽位 4 的头目，回灰烬自由港领下一段坐标。",
		"type": "assassinate", "issuer_station": "cinder_freeport", "destination_station": "",
		"slots": [3, 4], "target_slot": 4, "required": 1, "reward": 4600, "rep_reward": 0.12,
		"mission_item": "", "time_limit": 0.0, "allow_gate": true, "waypoint_count": 0,
	},
	{
		"act": 3, "act_title": "第三幕 · 远星门", "title": "主线 III-1 · 远星门的三个刻度",
		"brief": "坐标指向深渊星域。远星门观测所请你依次飞到三个异常刻度（125m 范围）记录回波，再回深渊前哨交付。",
		"type": "patrol", "issuer_station": "abyss_watch", "destination_station": "",
		"slots": [], "target_slot": -1, "required": 3, "reward": 5600, "rep_reward": 0.15,
		"mission_item": "", "time_limit": 300.0, "allow_gate": true, "waypoint_count": 3, "waypoint_radius": 125.0, "waypoint_seed": 71,
	},
	{
		"act": 3, "act_title": "第三幕 · 远星门", "title": "主线 III-2 · 静默回声",
		"brief": "回波在三号刻度汇成一个正在回答信号的掠夺者指挥机“静默回声”。击毁槽位 4 头目，切断它对远星门的呼叫，回深渊前哨完成档案。",
		"type": "assassinate", "issuer_station": "abyss_watch", "destination_station": "",
		"slots": [1, 4], "target_slot": 4, "required": 1, "reward": 9500, "rep_reward": 0.20,
		"mission_item": "", "time_limit": 0.0, "allow_gate": true, "waypoint_count": 0,
	},
]

const _TEMPLATES: Dictionary = {
	"kepler7": [
		{
			"type": "clear", "title": "清剿巡逻队",
			"brief": "碎石带入口出现一支掠夺者巡逻队。清除全部三机后回{station}交付。",
			"slots": [0, 1, 2], "target_slot": -1, "required": 3,
			"reward": 1600, "rep_reward": 0.08, "mission_item": "", "difficulty": 1,
		},
		{
			"type": "recovery", "title": "回收失窃的黑匣",
			"brief": "击毁携带导航记录仪的 2 号掠夺者，按 B 牵引黑匣，带回{station}。",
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
			"brief": "外环的三机编队正在骚扰运输线，清掉后回{station}交付。",
			"slots": [1, 2, 3], "target_slot": -1, "required": 3,
			"reward": 1800, "rep_reward": 0.08, "mission_item": "", "difficulty": 1,
		},
		{
			"type": "recovery", "title": "夺回地质记录仪",
			"brief": "2 号掠夺者带着地质勘探黑匣。击毁并牵引回收，回{station}交付。",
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
	"frontier": [
		{
			"type": "clear", "title": "自由港护航清扫",
			"brief": "自由港外围的三机掠夺队威胁商队。清除后回{station}结账。",
			"slots": [0, 1, 2], "target_slot": -1, "required": 3,
			"reward": 2100, "rep_reward": 0.08, "mission_item": "", "difficulty": 1,
		},
		{
			"type": "recovery", "title": "追回走私记录仪",
			"brief": "目标 2 号机携带着黑匣。击毁、按 B 牵引，回{station}交给掮客。",
			"slots": [1, 2, 4], "target_slot": 2, "required": 1,
			"reward": 3000, "rep_reward": 0.10, "mission_item": BLACKBOX_ITEM, "difficulty": 2,
		},
		{
			"type": "assassinate", "title": "灰区悬赏 · 赤隼",
			"brief": "赤隼（槽位 4）与 3 号护航出现在自由港外。只计赤隼，回{station}领赏。",
			"slots": [3, 4], "target_slot": 4, "required": 1,
			"reward": 4000, "rep_reward": 0.12, "mission_item": "", "difficulty": 3,
		},
	],
}


static func station_title(station_id: String) -> String:
	return String(STATIONS.get(station_id, {}).get("title", station_id))


static func station_code(station_id: String) -> String:
	return String(STATIONS.get(station_id, {}).get("code", station_id))


static func system_id_for_station(station_id: String) -> String:
	return String(STATIONS.get(station_id, {}).get("system_id", "kepler"))


static func system_title(system_id: String) -> String:
	return String(UniverseCatalog.SYSTEMS.get(system_id, {}).get("title", system_id))


static func system_code(system_id: String) -> String:
	return String(UniverseCatalog.SYSTEMS.get(system_id, {}).get("code", system_id))


static func base_kind_text(station_id: String) -> String:
	return String(STATIONS.get(station_id, {}).get("kind", "基地"))


static func faction_name(faction_id: String) -> String:
	return String(FACTIONS.get(faction_id, {}).get("name", faction_id))


static func contraband_list(faction_id: String) -> Array:
	return CONTRABAND_BY_FACTION.get(faction_id, [])


static func is_contraband(faction_id: String, item_id: String) -> bool:
	return (CONTRABAND_BY_FACTION.get(faction_id, []) as Array).has(item_id)


static func market_items(station_id: String) -> Array:
	return (MARKETS.get(station_id, {}) as Dictionary).keys()


static func ship(ship_id: String) -> Dictionary:
	return SHIPS.get(ship_id, SHIPS["kestrel"])


static func ship_name(ship_id: String) -> String:
	return String(ship(ship_id).get("name", "KESTREL-IX"))


static func hardpoint_count(ship_id: String) -> int:
	return int(SHIP_HARDPOINTS.get(ship_id, 8))


static func turret_socket_count(ship_id: String) -> int:
	return int(SHIP_TURRETS.get(ship_id, 1))


static func ship_family(ship_id: String) -> String:
	return String(SHIP_FAMILIES.get(ship_id, "interceptor"))


static func ship_family_label(family: String) -> String:
	match family:
		"assault":
			return "突击机架构 / ASSAULT FRAME"
		"freighter":
			return "货船架构 / FREIGHTER FRAME"
		"flagship":
			return "旗舰架构 / FLAGSHIP FRAME"
		_:
			return "截击机架构 / INTERCEPTOR FRAME"


static func missile_slot_count(ship_id: String) -> int:
	return int(SHIP_MISSILE_SLOTS.get(ship_id, 3))


static func default_missile_loadout(ship_id: String) -> Array[String]:
	var defaults: Array[String] = ["javelin", "eraser", "stalker"]
	var result: Array[String] = []
	for slot_index: int in missile_slot_count(ship_id):
		result.append(defaults[slot_index % defaults.size()])
	return result


static func default_loadout(ship_id: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var count: int = hardpoint_count(ship_id)
	for index: int in count:
		if index < 8:
			result.append({
				"weapon": String(CombatCatalog.WEAPON_ORDER[index / 2]),
				"group": index / 2,
			})
		else:
			result.append({"weapon": "", "group": index % 4})
	return result


static func market_price(station_id: String, item_id: String) -> Array:
	var row: Array = MARKETS.get(station_id, {}).get(item_id, [0, 0])
	return row


static func commodity_name(item_id: String) -> String:
	if MISSION_ITEMS.has(item_id):
		return String(MISSION_ITEMS[item_id]["name"])
	return String(COMMODITIES.get(item_id, {}).get("name", item_id))


static func is_mission_item(item_id: String) -> bool:
	return MISSION_ITEMS.has(item_id)


static func compute_fit(ship_id: String, upgrades: Dictionary) -> Dictionary:
	var frame: Dictionary = ship(ship_id)
	var fit: Dictionary = {
		"ship_id": ship_id,
		"hull": float(frame["hull"]),
		"shield": float(frame["shield"]),
		"power": float(frame["power"]),
		"shield_regen": float(frame["shield_regen"]),
		"power_regen": float(frame["power_regen"]),
		"cargo": int(frame["cargo"]),
		"speed_scale": float(frame.get("speed_scale", 1.0)),
		"turn_scale": float(frame.get("turn_scale", 1.0)),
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


static func campaign_mission(stage: int) -> Dictionary:
	if stage < 0 or stage >= CAMPAIGN_STAGES.size():
		return {}
	var mission: Dictionary = (CAMPAIGN_STAGES[stage] as Dictionary).duplicate(true)
	mission["id"] = "campaign-%d" % (stage + 1)
	mission["campaign_stage"] = stage
	mission["is_campaign"] = true
	var issuer: String = String(mission.get("issuer_station", "kepler7"))
	mission["issuer_faction"] = String(STATIONS.get(issuer, {}).get("issuer", "ofa"))
	mission["progress"] = 0
	mission["mission_item_collected"] = false
	mission["mission_item_qty"] = int(mission.get("mission_item_qty", 1))
	mission["time_limit"] = float(mission.get("time_limit", 0.0))
	mission["allow_gate"] = bool(mission.get("allow_gate", false))
	return mission


static func endgame_reward(tier: int) -> int:
	return 3200 + clampi(tier, 1, ENDGAME_MAX_TIER) * 1800


static func endgame_mission(tier: int) -> Dictionary:
	var chosen_tier: int = clampi(tier, 1, ENDGAME_MAX_TIER)
	return {
		"id": "endgame-echo-rift-%d" % chosen_tier,
		"title": "终局行动 · 回声断层 T%d" % chosen_tier,
		"brief": "远星门沉默后，天顶星域的深空拓荒队再次收到周期性回声。跨越三波掠夺者断层：第一波2机、第二波3机、第三波5机（含头目）。每清一波增援在短暂信号延迟后抵达；清空10机后回天顶塔城结算。",
		"type": "endgame", "issuer_station": "zenith_spire", "issuer_faction": "ofa",
		"slots": [0, 1, 2, 3, 4], "target_slot": -1, "required": 10,
		"reward": endgame_reward(chosen_tier), "rep_reward": minf(0.24, 0.10 + 0.01 * float(chosen_tier)),
		"mission_item": "", "mission_item_qty": 1, "time_limit": 0.0, "allow_gate": false,
		"is_endgame": true, "tier": chosen_tier, "wave": 1, "wave_count": 3, "wave_delay": 0.0,
		"difficulty": min(10, 1 + chosen_tier / 2), "progress": 0, "mission_item_collected": false,
	}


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
	var profile: String = String(STATIONS.get(station_id, {}).get("job_profile", station_id))
	var templates: Array = (_TEMPLATES.get(profile, _TEMPLATES["frontier"]) as Array).duplicate(true)
	templates.append_array(_BOARD_EXTRAS)
	var station_issuer: String = String(STATIONS.get(station_id, {}).get("issuer", "ofa"))
	for offset: int in templates.size():
		var index: int = (job_serial + offset) % templates.size()
		var template: Dictionary = templates[index]
		var offer: Dictionary = template.duplicate(true)
		offer["id"] = "%s-%s-%d" % [station_id, String(offer["type"]), job_serial + offset]
		offer["issuer_station"] = station_id
		offer["issuer_faction"] = station_issuer
		offer["brief"] = String(offer.get("brief", "")).replace("{station}", station_title(station_id))
		offer["mission_item_qty"] = int(offer.get("mission_item_qty", 1))
		offer["time_limit"] = float(offer.get("time_limit", 0.0))
		if String(offer.get("destination_pool", "")) == "local" or offer.has("destination_station") and String(offer.get("destination_station", "")) == "" and String(offer.get("type", "")) in ["delivery", "escort"]:
			var system_id: String = system_id_for_station(station_id)
			var candidates: Array[String] = []
			for candidate_id: String in UniverseCatalog.bases_in_system(system_id):
				if candidate_id != station_id:
					candidates.append(candidate_id)
			if not candidates.is_empty():
				var destination: String = candidates[(job_serial + offset) % candidates.size()]
				offer["destination_station"] = destination
				offer["destination_system_id"] = system_id
				offer["brief"] = String(offer.get("brief", "")).replace("{destination}", station_title(destination))
		if String(offer.get("type", "")) == "patrol":
			offer["waypoint_seed"] = int(offer.get("waypoint_seed", 0)) + job_serial * 7 + offset * 13
		offer["progress"] = 0
		offer["mission_item_collected"] = false
		result.append(offer)
	return result


static func mission_target_text(mission: Dictionary) -> String:
	var required: int = int(mission.get("required", 0))
	var target_slot: int = int(mission.get("target_slot", -1))
	var type: String = String(mission.get("type", ""))
	if type == "delivery" or type == "escort":
		var destination: String = String(mission.get("destination_station", ""))
		var item_name: String = commodity_name(String(mission.get("mission_item", "")))
		var time_limit: float = float(mission.get("time_limit", 0.0))
		return "%s %s×%d → %s · 限时 %.0fs" % [
			"送达" if type == "delivery" else "押运", item_name, int(mission.get("mission_item_qty", 1)),
			station_title(destination), time_limit,
		]
	if type == "patrol":
		return "依次巡查 %d 个航点 · 半径 %.0fm · 限时 %.0fs" % [
			int(mission.get("waypoint_count", 3)), float(mission.get("waypoint_radius", 110.0)), float(mission.get("time_limit", 0.0)),
		]
	if type == "endgame":
		return "三波共 %d 架 · 每波清除后短暂延迟增援 · 档位 T%d" % [required, int(mission.get("tier", 1))]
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
		"delivery":
			return "时限速递 / COURIER"
		"escort":
			return "护航押运 / ESCORT"
		"patrol":
			return "航标巡查 / PATROL"
		"endgame":
			return "终局行动 / ECHO RIFT"
		_:
			return type_id.to_upper()
