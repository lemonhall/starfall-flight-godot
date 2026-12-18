class_name UniverseCatalog
extends RefCounted
## v2.0 galaxy foundation grown to twelve connected star regions, 48 bases, 24 goods
## and a pooled ship roster. Everything is original naming and normalized
## data modeled on Freelancer's structure, not copied retail tables.

const SYSTEM_ORDER: Array[String] = [
	"kepler", "meridian", "verdant", "halcyon", "ember", "cinder", "aurora", "abyss",
	"frostveil", "lazarus", "mycelia", "zenith",
]
const SYSTEMS: Dictionary = {
	"kepler": {
		"title": "开普勒星域", "code": "KEPLER REACH",
		"description": "OFA 的航道与 HELIOS 的采矿区交界。试航起点，水与药品偏便宜。",
		"faction": "ofa", "map_pos": Vector2(0.14, 0.55),
		"neighbors": ["meridian", "verdant"],
		"sky_deep": "#071126", "sky_zenith": "#0e1f3d", "nebula_teal": "#176b85",
		"nebula_violet": "#59398c", "planet_low": "#0b2148", "planet_high": "#4e7eac",
		"planet_atmo": "#47a8ff", "sun_color": "#ffe0b8",
	},
	"meridian": {
		"title": "子午星域", "code": "MERIDIAN CORE",
		"description": "OFA 的行政与轨船工业核心。舰船零件、引擎和工程机械最便宜。",
		"faction": "ofa", "map_pos": Vector2(0.34, 0.72),
		"neighbors": ["kepler", "halcyon", "ember"],
		"sky_deep": "#13121e", "sky_zenith": "#24243c", "nebula_teal": "#8a5a32",
		"nebula_violet": "#64448a", "planet_low": "#3a1f1a", "planet_high": "#bd7b52",
		"planet_atmo": "#ffad66", "sun_color": "#ffd29c",
	},
	"verdant": {
		"title": "苍翠星域", "code": "VERDANT BELT",
		"description": "农业、纺织与植物药联合体的粮仓。水、口粮、纺织品供给充足。",
		"faction": "helios", "map_pos": Vector2(0.34, 0.33),
		"neighbors": ["kepler", "halcyon", "cinder"],
		"sky_deep": "#06151a", "sky_zenith": "#0c2d33", "nebula_teal": "#1b9a83",
		"nebula_violet": "#346e9a", "planet_low": "#0b3b3c", "planet_high": "#66c5a4",
		"planet_atmo": "#70ffd6", "sun_color": "#d7ffe9",
	},
	"halcyon": {
		"title": "翠鸟星域", "code": "HALCYON WORKS",
		"description": "光电、超导、机器人与精密药品产区。技术品货源最集中。",
		"faction": "ofa", "map_pos": Vector2(0.56, 0.53),
		"neighbors": ["meridian", "verdant", "ember", "aurora"],
		"sky_deep": "#091128", "sky_zenith": "#12264a", "nebula_teal": "#3086b5",
		"nebula_violet": "#6545b0", "planet_low": "#12184a", "planet_high": "#6c8fd7",
		"planet_atmo": "#7bb7ff", "sun_color": "#dfe8ff",
	},
	"ember": {
		"title": "余烬星域", "code": "EMBER EXPANSE",
		"description": "燃料精炼、深井铀矿与重工业。能源和矿产便宜，药品昂贵。",
		"faction": "helios", "map_pos": Vector2(0.64, 0.79),
		"neighbors": ["meridian", "halcyon", "abyss"],
		"sky_deep": "#1a0d0c", "sky_zenith": "#351b16", "nebula_teal": "#a24e2c",
		"nebula_violet": "#7d375d", "planet_low": "#3a130d", "planet_high": "#d6814d",
		"planet_atmo": "#ff8c5b", "sun_color": "#ffc38e",
	},
	"cinder": {
		"title": "灰烬边疆", "code": "CINDER MARCH",
		"description": "自由港与灰色市场的矿工边疆。轻武器、仿制软件、烟草便宜。",
		"faction": "frontier", "map_pos": Vector2(0.57, 0.14),
		"neighbors": ["verdant", "aurora", "abyss"],
		"sky_deep": "#17110b", "sky_zenith": "#312618", "nebula_teal": "#80623b",
		"nebula_violet": "#713a4d", "planet_low": "#3a2812", "planet_high": "#bf9b61",
		"planet_atmo": "#ffcf86", "sun_color": "#ffe0aa",
	},
	"aurora": {
		"title": "极光星域", "code": "AURORA RIM",
		"description": "奢侈品、香料与度假环密集的观光带。高端消费品便宜，日用品昂贵。",
		"faction": "frontier", "map_pos": Vector2(0.82, 0.27),
		"neighbors": ["halcyon", "cinder", "abyss"],
		"sky_deep": "#1b0e24", "sky_zenith": "#371b45", "nebula_teal": "#a73c8d",
		"nebula_violet": "#4d45b8", "planet_low": "#36114a", "planet_high": "#d08de0",
		"planet_atmo": "#ff9be0", "sun_color": "#ffe2ff",
	},
	"abyss": {
		"title": "深渊星域", "code": "ABYSSAL REACH",
		"description": "异星遗物、超导研究与最后的远星门。风险最高，研究物资最集中。",
		"faction": "ofa", "map_pos": Vector2(0.88, 0.52),
		"neighbors": ["ember", "cinder", "aurora", "frostveil"],
		"sky_deep": "#100b24", "sky_zenith": "#241549", "nebula_teal": "#5f44b5",
		"nebula_violet": "#943d9e", "planet_low": "#22114c", "planet_high": "#9d85e6",
		"planet_atmo": "#b58cff", "sun_color": "#e5ddff",
	},
	"frostveil": {
		"title": "霜幕星域", "code": "FROSTVEIL DRIFT",
		"description": "深渊后的低温边疆：氦冰、稀土与远洋观测站。燃料和矿产便宜，药品、口粮与精密器材昂贵。",
		"faction": "helios", "map_pos": Vector2(0.91, 0.78),
		"neighbors": ["abyss", "lazarus", "zenith"],
		"sky_deep": "#071821", "sky_zenith": "#123440", "nebula_teal": "#2e9bb5",
		"nebula_violet": "#5366b8", "planet_low": "#0d2c3d", "planet_high": "#88d7e4",
		"planet_atmo": "#8cecff", "sun_color": "#e0f7ff",
	},
	"lazarus": {
		"title": "拉撒路深井", "code": "LAZARUS DEEP",
		"description": "被废弃又重启的深井采矿区。金属、铀矿和碳氢化合物丰富；黑市活跃，医疗与高端工业品多靠外运。",
		"faction": "frontier", "map_pos": Vector2(0.14, 0.82),
		"neighbors": ["frostveil", "mycelia"],
		"sky_deep": "#10150f", "sky_zenith": "#253127", "nebula_teal": "#497b5a",
		"nebula_violet": "#5c4a78", "planet_low": "#1c2b1c", "planet_high": "#9bb88e",
		"planet_atmo": "#9de5b5", "sun_color": "#e6ffd7",
	},
	"mycelia": {
		"title": "菌穹星域", "code": "MYCELIA VAULT",
		"description": "封闭式菌圃与生物算力农场组成的温室群。口粮、药品与仿生计算元件出产稳定，重工业品依赖输入。",
		"faction": "helios", "map_pos": Vector2(0.12, 0.25),
		"neighbors": ["lazarus", "zenith"],
		"sky_deep": "#150d22", "sky_zenith": "#2e1c46", "nebula_teal": "#7c5bc0",
		"nebula_violet": "#9b3f88", "planet_low": "#28173e", "planet_high": "#be96db",
		"planet_atmo": "#d49cff", "sun_color": "#f1dcff",
	},
	"zenith": {
		"title": "天顶星域", "code": "ZENITH CROWN",
		"description": "新边疆尽头的科研与财富汇聚地。超导、光电、异星遗物与奢侈品需求旺盛，日用品与轻工业品价格高昂。",
		"faction": "ofa", "map_pos": Vector2(0.66, 0.94),
		"neighbors": ["mycelia", "frostveil"],
		"sky_deep": "#1c130b", "sky_zenith": "#342513", "nebula_teal": "#c49645",
		"nebula_violet": "#7441a0", "planet_low": "#33220f", "planet_high": "#e2bd7d",
		"planet_atmo": "#ffd899", "sun_color": "#fff0c9",
	},
}

const COMMODITY_ORDER: Array[String] = [
	"water", "rations", "medicine", "ship_parts", "luxury", "light_arms",
	"oxygen", "h_fuel", "textiles", "construction", "industrial", "mining_equipment",
	"engines", "optronics", "robots", "superconductors", "tobacco", "diamonds",
	"gold", "silver", "uranium", "hydrocarbons", "alien_artifacts", "counterfeit",
]
const COMMODITIES: Dictionary = {
	"water": {"name": "水", "code": "Water", "description": "所有基地都需要的基础消耗品。", "base": 20, "category": "日用品"},
	"rations": {"name": "口粮", "code": "Food Rations", "description": "压缩配给，前哨与矿区需求稳定。", "base": 32, "category": "日用品"},
	"medicine": {"name": "药品", "code": "Pharmaceuticals", "description": "医疗与植物药制剂，矿区长期短缺。", "base": 112, "category": "医疗"},
	"ship_parts": {"name": "舰船零件", "code": "Ship Parts", "description": "船坞与维修站的硬通货。", "base": 68, "category": "工业"},
	"luxury": {"name": "奢侈品", "code": "Luxury Goods", "description": "矿区与边疆的高价消费品。", "base": 260, "category": "消费品"},
	"light_arms": {"name": "轻武器", "code": "Light Arms", "description": "民用防卫器材；边疆更便宜，核心区更贵。", "base": 180, "category": "军工"},
	"oxygen": {"name": "氧气", "code": "Oxygen", "description": "密闭基地与采矿船的呼吸供给。", "base": 46, "category": "日用品"},
	"h_fuel": {"name": "氢燃料", "code": "H-Fuel", "description": "反应堆与工业炉的通用燃料。", "base": 82, "category": "能源"},
	"textiles": {"name": "纺织品", "code": "Textiles", "description": "农业区的廉价轻工业货。", "base": 56, "category": "消费品"},
	"construction": {"name": "工程机械", "code": "Construction Machinery", "description": "大型施工与轨道建设设备。", "base": 140, "category": "工业"},
	"industrial": {"name": "工业材料", "code": "Industrial Materials", "description": "合金、复合材与结构件的总称。", "base": 66, "category": "工业"},
	"mining_equipment": {"name": "采矿设备", "code": "Mining Equipment", "description": "采掘机、钻头与选矿线。", "base": 224, "category": "工业"},
	"engines": {"name": "引擎总成", "code": "Engines", "description": "船用推进器与动能组件。", "base": 410, "category": "军工"},
	"optronics": {"name": "光电元件", "code": "Optronics", "description": "精密光学、传感与瞄准组件。", "base": 330, "category": "高科"},
	"robots": {"name": "机器人", "code": "Robots", "description": "通用工业与服务机器人。", "base": 292, "category": "高科"},
	"superconductors": {"name": "超导材料", "code": "Superconductors", "description": "高效磁约束与传输材料。", "base": 520, "category": "高科"},
	"tobacco": {"name": "烟草", "code": "Tobacco", "description": "农业带的嗜好品，港口需求高。", "base": 154, "category": "消费品"},
	"diamonds": {"name": "钻石", "code": "Diamonds", "description": "高温高压矿脉出产的高价宝石。", "base": 750, "category": "矿产"},
	"gold": {"name": "黄金", "code": "Gold", "description": "稳定的贵金属与工业导体。", "base": 480, "category": "矿产"},
	"silver": {"name": "白银", "code": "Silver", "description": "电子与珠宝通用的贵金属。", "base": 204, "category": "矿产"},
	"uranium": {"name": "铀矿", "code": "Uranium", "description": "裂变燃料原料，余烬与深渊较集中。", "base": 364, "category": "能源"},
	"hydrocarbons": {"name": "碳氢化合物", "code": "Hydrocarbons", "description": "塑料、燃料与化工的基础原料。", "base": 96, "category": "能源"},
	"alien_artifacts": {"name": "异星遗物", "code": "Alien Artifacts", "description": "深空遗址出土的不可复制器物。", "base": 1100, "category": "研究"},
	"counterfeit": {"name": "仿制软件", "code": "Counterfeit Software", "description": "灰色市场流通的破解软件包。", "base": 236, "category": "灰色"},
}

# profile -> commodity -> price multiplier. Price = base * multiplier.
# The home bases keep the exact tuned prices from round two.
const _PROFILES: Dictionary = {
	"mining": {
		"water": 1.4, "rations": 1.34, "medicine": 1.32, "oxygen": 1.28, "ship_parts": 1.08,
		"mining_equipment": 0.72, "industrial": 0.86, "engines": 1.08, "hydrocarbons": 0.68,
		"uranium": 0.72, "silver": 0.82, "gold": 0.88, "diamonds": 0.94, "construction": 1.04,
		"light_arms": 1.08, "h_fuel": 0.86,
	},
	"agri": {
		"water": 0.62, "rations": 0.68, "medicine": 0.9, "oxygen": 0.85, "textiles": 0.65,
		"tobacco": 0.75, "luxury": 0.9, "construction": 1.1, "mining_equipment": 1.18,
		"industrial": 1.05, "engines": 1.1, "ship_parts": 1.08, "light_arms": 0.95, "robots": 1.08,
	},
	"industrial": {
		"ship_parts": 0.68, "industrial": 0.7, "engines": 0.78, "robots": 0.85,
		"construction": 0.8, "optronics": 1.0, "mining_equipment": 0.82, "superconductors": 1.05,
		"hydrocarbons": 0.95, "water": 1.2, "rations": 1.2, "medicine": 1.1, "oxygen": 1.1,
		"textiles": 1.05, "luxury": 1.05, "light_arms": 0.9, "silver": 0.9, "uranium": 0.95, "h_fuel": 0.82,
	},
	"hi_tech": {
		"optronics": 0.66, "robots": 0.7, "superconductors": 0.72, "medicine": 0.72,
		"engines": 0.85, "counterfeit": 0.85, "ship_parts": 0.95, "luxury": 1.05,
		"water": 1.25, "rations": 1.25, "oxygen": 1.15, "textiles": 1.1, "industrial": 1.08,
		"diamonds": 1.28, "gold": 1.24, "hydrocarbons": 1.1, "silver": 1.22, "tobacco": 1.1,
	},
	"luxury": {
		"luxury": 0.7, "tobacco": 0.68, "diamonds": 0.78, "gold": 0.82, "silver": 0.9,
		"textiles": 0.82, "water": 1.22, "rations": 1.28, "medicine": 1.22, "oxygen": 1.2,
		"industrial": 1.12, "optronics": 1.1, "robots": 1.1, "superconductors": 1.12,
		"alien_artifacts": 1.1, "counterfeit": 1.0, "h_fuel": 1.12,
	},
	"frontier": {
		"light_arms": 0.68, "counterfeit": 0.72, "tobacco": 0.78, "ship_parts": 0.88,
		"industrial": 0.86, "mining_equipment": 0.85, "hydrocarbons": 0.8, "uranium": 0.82,
		"silver": 0.88, "gold": 0.92, "diamonds": 0.95, "luxury": 0.95, "alien_artifacts": 0.92,
		"water": 1.35, "rations": 1.32, "medicine": 1.35, "oxygen": 1.3, "engines": 1.15,
		"optronics": 1.15, "robots": 1.15, "superconductors": 1.2, "textiles": 1.1, "construction": 1.05, "h_fuel": 0.82,
	},
	"research": {
		"alien_artifacts": 0.7, "superconductors": 0.75, "optronics": 0.78, "medicine": 0.85,
		"robots": 0.9, "diamonds": 0.9, "gold": 0.92, "uranium": 0.95, "water": 1.3,
		"rations": 1.3, "oxygen": 1.25, "industrial": 1.12, "engines": 1.1, "ship_parts": 1.1,
		"luxury": 1.15, "construction": 1.15, "counterfeit": 1.05, "h_fuel": 1.12,
	},
}

const HOME_MARKETS: Dictionary = {
	"kepler7": {
		"water": [14, 10], "rations": [24, 18], "medicine": [90, 72],
		"ship_parts": [78, 62], "luxury": [220, 175], "light_arms": [150, 120],
	},
	"helios": {
		"water": [48, 38], "rations": [56, 45], "medicine": [168, 134],
		"ship_parts": [50, 40], "luxury": [340, 272], "light_arms": [232, 186],
	},
}

# id, display name, code, system, issuer, job profile, market profile, kind
const _BASE_ROWS: Array = [
	["kepler7", "开普勒-7 中继站", "KEPLER-7 RELAY", "kepler", "ofa", "kepler7", "home", "中继站"],
	["helios", "赫利俄斯前哨", "HELIOS OUTPOST", "kepler", "helios", "helios", "helios", "前哨"],
	["aurelia", "阿芙罗星际农场", "AURELIA HYDROPONICS", "kepler", "helios", "helios", "agri", "农业环"],
	["vesta_anchor", "维斯太重工锚地", "VESTA ANCHORAGE", "kepler", "ofa", "kepler7", "industrial", "船坞"],
	["meridian_core", "子午线中央站", "MERIDIAN CENTRAL", "meridian", "ofa", "kepler7", "industrial", "轨道城"],
	["forge_spar", "铸星船坞", "FORGESTAR SHIPYARD", "meridian", "ofa", "kepler7", "industrial", "船坞"],
	["cobalt_exchange", "钴蓝交易所", "COBALT EXCHANGE", "meridian", "frontier", "frontier", "luxury", "交易所"],
	["meridian_tech", "子午线精密所", "MERIDIAN PRECISION", "meridian", "ofa", "kepler7", "hi_tech", "光电厂"],
	["verdant_capital", "青穗轨道城", "VERDANT CAPITAL", "verdant", "helios", "helios", "agri", "轨道城"],
	["dewfield", "晨露农业环", "DEWFIELD AGRI RING", "verdant", "helios", "helios", "agri", "农业环"],
	["greenlab", "绿穹植物药所", "GREENLAB", "verdant", "helios", "helios", "hi_tech", "药研所"],
	["sporeport", "孢港自由站", "SPOREPORT", "verdant", "frontier", "frontier", "frontier", "自由港"],
	["halcyon_works", "翠鸟精工城", "HALCYON WORKS", "halcyon", "ofa", "kepler7", "hi_tech", "轨道城"],
	["optron_foundry", "光子铸备所", "OPTRON FOUNDRY", "halcyon", "ofa", "kepler7", "hi_tech", "光电厂"],
	["helios_yard", "翠鸟联合船坞", "HALCYON HELIOS YARD", "halcyon", "helios", "helios", "industrial", "船坞"],
	["pale_gate", "苍白中转港", "PALE GATE", "halcyon", "frontier", "frontier", "frontier", "中转港"],
	["ember_refinery", "余烬精炼枢纽", "EMBER REFINERY", "ember", "helios", "helios", "industrial", "精炼厂"],
	["slag_deep", "深渣采矿平台", "SLAGDEEP PLATFORM", "ember", "helios", "helios", "mining", "采矿站"],
	["ash_exchange", "灰烬交易坞", "ASH EXCHANGE", "ember", "frontier", "frontier", "frontier", "交易所"],
	["ember_forge", "炽炉动力厂", "EMBERFORGE", "ember", "ofa", "kepler7", "industrial", "动力厂"],
	["cinder_freeport", "灰烬自由港", "CINDER FREEPORT", "cinder", "frontier", "frontier", "frontier", "自由港"],
	["last_chance", "末路补给站", "LAST CHANCE", "cinder", "frontier", "frontier", "mining", "补给站"],
	["cinder_strip", "赤砂采矿城", "CINDER STRIP", "cinder", "frontier", "frontier", "mining", "采矿城"],
	["dust_orbit", "尘环轨道井", "DUST ORBIT", "cinder", "frontier", "frontier", "frontier", "轨道井"],
	["aurora_resort", "极光穹顶度假环", "AURORA DOME RESORT", "aurora", "frontier", "frontier", "luxury", "度假环"],
	["silk_orbit", "丝光商贸港", "SILK ORBIT", "aurora", "frontier", "frontier", "luxury", "商贸港"],
	["aurora_pharma", "极光药研院", "AURORA PHARMA", "aurora", "ofa", "kepler7", "hi_tech", "药研院"],
	["resort_dock", "天幕船坞", "SKYLINE DOCK", "aurora", "helios", "helios", "industrial", "船坞"],
	["abyss_watch", "深渊前哨", "ABYSS WATCH", "abyss", "ofa", "kepler7", "frontier", "前哨"],
	["relic_site", "遗珍研究站", "RELIC RESEARCH", "abyss", "ofa", "kepler7", "research", "研究站"],
	["black_quay", "黑水秘密船坞", "BLACKWATER QUAY", "abyss", "frontier", "frontier", "frontier", "船坞"],
	["far_gate", "远星门观测所", "FAR GATE OBSERVATORY", "abyss", "helios", "helios", "research", "观测所"],
	["frostveil_anchor", "霜幕锚地", "FROSTVEIL ANCHOR", "frostveil", "helios", "helios", "mining", "氦冰站"],
	["whiteout_lab", "白蚀低温所", "WHITEOUT CRYOLAB", "frostveil", "helios", "helios", "hi_tech", "研究所"],
	["glass_harbor", "冰镜港", "GLASS HARBOR", "frostveil", "frontier", "frontier", "frontier", "自由港"],
	["riven_dock", "裂冰船坞", "RIVEN DOCK", "frostveil", "ofa", "kepler7", "industrial", "船坞"],
	["lazarus_pit", "拉撒路一号井", "LAZARUS SHAFT ONE", "lazarus", "frontier", "frontier", "mining", "采矿城"],
	["gravewind", "墓风补给站", "GRAVEWIND POST", "lazarus", "frontier", "frontier", "frontier", "补给站"],
	["pale_harvest", "苍白回收厂", "PALE HARVEST WORKS", "lazarus", "helios", "helios", "industrial", "精炼厂"],
	["echo_quay", "回声交易坞", "ECHO QUAY", "lazarus", "frontier", "frontier", "frontier", "交易所"],
	["mycelia_core", "菌穹母港", "MYCELIA CORE", "mycelia", "helios", "helios", "hi_tech", "轨道城"],
	["spore_bloom", "孢华农场", "SPORE BLOOM", "mycelia", "helios", "helios", "agri", "农业环"],
	["lichen_lab", "地衣药理所", "LICHEN PHARMALAB", "mycelia", "helios", "helios", "hi_tech", "药研所"],
	["amber_vault", "琥珀金库", "AMBER VAULT", "mycelia", "frontier", "frontier", "luxury", "商贸港"],
	["zenith_spire", "天顶塔城", "ZENITH SPIRE", "zenith", "ofa", "kepler7", "hi_tech", "轨道城"],
	["crown_yard", "冠冕星坞", "CROWN YARD", "zenith", "ofa", "kepler7", "industrial", "船坞"],
	["halo_exchange", "光环交易所", "HALO EXCHANGE", "zenith", "frontier", "frontier", "luxury", "交易所"],
	["aurora_archive", "极昼档案馆", "AURORA ARCHIVE", "zenith", "ofa", "kepler7", "research", "研究站"],
]

const _HOME_POSITIONS: Dictionary = {
	"kepler7": Vector3(-155.0, 42.0, -125.0),
	"helios": Vector3(520.0, 95.0, -620.0),
}

static var _bases_cache: Dictionary = {}
static var _order_cache: Array[String] = []
static var _markets_cache: Dictionary = {}


static func _build_all() -> void:
	if not _bases_cache.is_empty():
		return
	for index: int in _BASE_ROWS.size():
		var row: Array = _BASE_ROWS[index]
		var base_id: String = String(row[0])
		var system_id: String = String(row[3])
		var position: Vector3
		if _HOME_POSITIONS.has(base_id):
			position = _HOME_POSITIONS[base_id]
		else:
			var sys_index: int = SYSTEM_ORDER.find(system_id)
			var angle: float = float(index) * 2.399 + float(sys_index) * 0.73
			var radius: float = 330.0 + float((index * 17 + sys_index * 13) % 5) * 78.0
			var y: float = sin(float(index) * 1.71 + float(sys_index)) * 190.0
			position = Vector3(cos(angle) * radius, y, sin(angle) * radius)
		var scale_value: float = 1.0 if base_id == "kepler7" else (0.74 if base_id == "helios" else 0.72 + float(index % 4) * 0.075)
		var market_profile: String = String(row[6])
		var base: Dictionary = {
			"title": String(row[1]), "code": String(row[2]), "system_id": system_id,
			"issuer": String(row[4]), "job_profile": String(row[5]), "market_profile": market_profile,
			"kind": String(row[7]), "position": position, "scale": scale_value,
			"rotation": Vector3(float((index * 17) % 37) - 18.0, float((index * 29) % 360), float((index * 11) % 25) - 12.0),
		}
		_bases_cache[base_id] = base
		_order_cache.append(base_id)
		if HOME_MARKETS.has(base_id):
			_markets_cache[base_id] = (HOME_MARKETS[base_id] as Dictionary).duplicate(true)
		else:
			_markets_cache[base_id] = _build_market(base_id, market_profile)


static func _build_market(base_id: String, profile_id: String) -> Dictionary:
	var result: Dictionary = {}
	var profile: Dictionary = _PROFILES.get(profile_id, _PROFILES["frontier"])
	for commodity_id: String in COMMODITY_ORDER:
		if not profile.has(commodity_id):
			continue
		var base_price: float = float(COMMODITIES[commodity_id]["base"])
		var buy_price: int = maxi(2, int(round(base_price * float(profile[commodity_id]) * 1.14)))
		var sell_price: int = maxi(1, int(round(buy_price * 0.82)))
		result[commodity_id] = [buy_price, sell_price]
	return result


static func base_order() -> Array[String]:
	_build_all()
	return _order_cache


static func bases() -> Dictionary:
	_build_all()
	return _bases_cache


static func markets() -> Dictionary:
	_build_all()
	return _markets_cache


static func bases_in_system(system_id: String) -> Array[String]:
	_build_all()
	var result: Array[String] = []
	for base_id: String in _order_cache:
		if String(_bases_cache[base_id]["system_id"]) == system_id:
			result.append(base_id)
	return result


static func gates_for_system(system_id: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var system: Dictionary = SYSTEMS.get(system_id, {})
	var origin: Vector2 = system.get("map_pos", Vector2.ZERO)
	var neighbors: Array = system.get("neighbors", [])
	for index: int in neighbors.size():
		var target: String = String(neighbors[index])
		var target_spec: Dictionary = SYSTEMS.get(target, {})
		var delta: Vector2 = (target_spec.get("map_pos", Vector2.ZERO) as Vector2) - origin
		var dir: Vector3 = Vector3(delta.x, 0.0, delta.y)
		if dir.length_squared() < 0.0001:
			dir = Vector3(1, 0, 0)
		dir = dir.normalized()
		var radius: float = 780.0 + float(index) * 32.0
		var pos: Vector3 = dir * radius + Vector3(0.0, 24.0 + float(index) * 17.0, 0.0)
		result.append({
			"system_id": system_id, "target_system_id": target, "position": pos,
			"rotation": Vector3(float(index * 7) - 9.0, float(index * 53 + 19), float(index * 5) - 4.0),
		})
	return result


static func patrol_posts_for_system(system_id: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if not SYSTEMS.has(system_id):
		return result
	var system_index: int = maxi(0, SYSTEM_ORDER.find(system_id))
	var system_spec: Dictionary = SYSTEMS[system_id]
	for post_index: int in 1:
		var angle: float = 1.13 + float(system_index) * 0.83 + float(post_index) * 2.17
		var radius: float = 555.0 + float(post_index) * 70.0
		var position: Vector3 = Vector3(cos(angle) * radius, 112.0 + float(system_index % 3) * 24.0, sin(angle) * radius)
		result.append({
			"id": "%s_patrol_%d" % [system_id, post_index],
			"system_id": system_id, "faction": String(system_spec.get("faction", "ofa")),
			"title": "%s 联合巡查哨" % String(system_spec.get("title", system_id)),
			"position": position, "radius": 320.0,
			"rotation": Vector3(5.0 * float(post_index), float(system_index * 37 + 23), 0.0),
		})
	return result


static func find_route(from_system: String, to_system: String) -> Array[String]:
	if from_system == to_system:
		return [from_system]
	var queue: Array[String] = [from_system]
	var came_from: Dictionary = {from_system: ""}
	while not queue.is_empty():
		var current: String = queue.pop_front()
		for neighbor_value: Variant in SYSTEMS.get(current, {}).get("neighbors", []):
			var neighbor: String = String(neighbor_value)
			if came_from.has(neighbor):
				continue
			came_from[neighbor] = current
			if neighbor == to_system:
				var path: Array[String] = [to_system]
				var walk: String = current
				while not walk.is_empty():
					path.push_front(walk)
					walk = String(came_from.get(walk, ""))
				return path
			queue.append(neighbor)
	return []


static func system_count() -> int:
	return SYSTEM_ORDER.size()


static func gate_neighbors(system_id: String) -> Array:
	return SYSTEMS.get(system_id, {}).get("neighbors", [])


static func trade_lane_for_system(system_id: String) -> Dictionary:
	_build_all()
	var ids: Array[String] = bases_in_system(system_id)
	var path: Array[Vector3] = []
	var tangents: Array[Vector3] = []
	var rings: Array[Vector3] = []
	var ring_tangents: Array[Vector3] = []
	if ids.is_empty():
		return {"path": path, "tangents": tangents, "rings": rings, "ring_tangents": ring_tangents, "base_ids": ids}
	for i: int in ids.size():
		var a: Vector3 = _bases_cache[ids[i]].position
		var b: Vector3 = _bases_cache[ids[(i + 1) % ids.size()]].position
		var mid: Vector3 = (a + b) * 0.5
		var outward: Vector3 = Vector3(mid.z, 0.0, -mid.x)
		if outward.length_squared() > 0.01:
			mid += outward.normalized() * 82.0
		mid += Vector3(0.0, 118.0 + float(i) * 21.0, 0.0)
		for step: int in 5:
			if i > 0 and step == 0:
				continue
			var t: float = float(step) / 4.0
			var p: Vector3 = _quadratic(a, mid, b, t)
			var tangent: Vector3 = (2.0 * (1.0 - t) * (mid - a) + 2.0 * t * (b - mid)).normalized()
			path.append(p)
			tangents.append(tangent)
		for ring_t: float in [0.25, 0.5, 0.75]:
			rings.append(_quadratic(a, mid, b, ring_t))
			ring_tangents.append((2.0 * (1.0 - ring_t) * (mid - a) + 2.0 * ring_t * (b - mid)).normalized())
	return {
		"path": path, "tangents": tangents, "rings": rings,
		"ring_tangents": ring_tangents, "base_ids": ids,
	}


static func _quadratic(a: Vector3, control: Vector3, b: Vector3, t: float) -> Vector3:
	var omt: float = 1.0 - t
	return a * omt * omt + control * 2.0 * omt * t + b * t * t


static func patrol_waypoints(system_id: String, seed_value: int, count: int = 3) -> Array[Vector3]:
	var result: Array[Vector3] = []
	if not SYSTEMS.has(system_id):
		return result
	var base_angle: float = float(seed_value % 17) * 0.73 + float(maxi(0, SYSTEM_ORDER.find(system_id))) * 0.41
	for index: int in count:
		var angle: float = base_angle + TAU * float(index) / float(maxi(1, count)) + 0.21 * float((seed_value + index) % 3)
		var radius: float = 310.0 + float((seed_value + index * 5) % 3) * 92.0
		var height: float = sin(float(seed_value + index * 3) * 1.31) * 135.0
		result.append(Vector3(cos(angle) * radius, height, sin(angle) * radius))
	return result
