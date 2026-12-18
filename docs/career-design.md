# STARFALL 第二轮：基地、职业与经济（Freelancer 系统回忆）

状态：v1.1，2026-12-18，已实现并验收。实现范围：基地服务、商品贸易、装备升级、换船、多类随机任务、声望、消耗品补给、货物/牵引、双基地航行、自动存档与死亡回港。战斗规则与飞控数值冻结在 `v1.1.0`（可在基地通过装备/换船提高耐久与容量，但不改命中、盾型倍率、武器基础表或飞控）。

> v2.0 更新：本页的“2基地/6商品/3船/三派系”记录是 v1.2 生涯轮的验收存档。v2.0 已扩为8星域/32基地/24商品/21船/4派系；v2.1加巡航/贸易航道，v2.2加动态库存/价格，v2.3加3种新任务与原创三幕主线，v2.4加巡查扫描/违禁品/自由巡逻/供给事件，v2.5加逐硬点武器购买安装/混合火控组/存档，v2.6加独立炮塔位/自动跟踪/自动开火/存档，v2.7扩为12星域/48基地，v2.8加主线后T1–T12三波可重复终局「回声断层」，v2.9分4种舰体结构家族，v2.10加武器家族Mk I–X共40档/强化/60%卖回，v2.11加三派系0–5通缉/每域1艘机动派系巡逻艇/通缉猎人/缴罚金撤销，v2.12加逐船2/3导弹挂架/装备商切换型号/`missile_loadout`存档；全量断言1877项。当前数量与差异见 [galaxy-design.md](galaxy-design.md)、[travel-design.md](travel-design.md)、[economy-design.md](economy-design.md)、[missions-design.md](missions-design.md)、[living-universe-design.md](living-universe-design.md)、[wanted-patrols-design.md](wanted-patrols-design.md)、[hardpoints-design.md](hardpoints-design.md)、[turrets-design.md](turrets-design.md)、[missile-racks-design.md](missile-racks-design.md)、[frontier-expansion-design.md](frontier-expansion-design.md)、[endgame-design.md](endgame-design.md)、[hull-families-design.md](hull-families-design.md)、[weapon-grades-design.md](weapon-grades-design.md)。

## 1. 《Freelancer》除缠斗外还有什么

| 系统 | 原作 2003 的做法 | 我们 v1.1.0 的状态 | 本轮 |
|---|---|---|---|
| 基地服务 | 星球/空间站有 Landing Pad、Bar、Commodity Trader、Equipment Dealer、Ship Dealer；酒吧卖情报/传闻/贿赂，也发随机任务 | 靠港只自动修船/补弹 | **做**：双基地、五区中的四区 + 发射坪入口；五区视觉逐个重做不在本轮 |
| 经济/贸易 | 商品有基础价格与各地买卖价差；价格原版是静态的，不会因玩家波动；货舱有限，可低买高卖 | 只有信用点和一种自动吸取核心 | **做**：6 种商品、2 个静态市场、货舱、买卖；价格不做动态模拟（原版也不动态） |
| 货物/打捞 | 击毁掉货舱，要用牵引光束（B）收；货舱满会装不下；可丢弃；初期主线给牵引光束 | 自动吸附核心换钱 | **做**：击毁掉商品/任务货物，B 牵引 220m；货舱满提示；不做太空丢货 |
| Equipment Dealer | 卖武器/护盾/推进器/消耗品/维修，收购旧装备；护盾升级通常最值 | 无 | **做**：护盾 MkII/MkIII、武器电容 MkII、装甲、货舱扩容、有限消耗品/导弹补给、船体维修；武器基础表不改 |
| Ship Dealer | 买/卖轻型/重型/超重型战斗机、货船等；旧船只按折价回收 | 固定 KESTREL-IX | **做**：3 个同级座驾（基础截击机/重截击机/武装货船）；本切片共用同一飞控平台，差异在耐久、盾容、电容、货舱与价格；不做不同座驾专属模型/速度 |
| 随机任务 | 酒吧/任务代理发动态任务，奖励信用点和声望；类型有 Assassinate、Capture Prisoner、Destroy Loot、Kill Ships、Kill Station、Tractor Loot | 固定 5 击杀→回港 | **做**：Clear（Kill Ships）、Assassinate、Recovery（Tractor Loot 的简化：击毁目标→牵引黑匣→回签发基地）；不做捕获逃生舱、炸物、空间站 |
| 声望/派系 | 杀/做/失败任务改变声望；敌对会开火、拒绝停靠/任务，盟友连带变化；酒吧有贿赂修复 | 无 | **做**：OFA / 赫利俄斯合作社 / 掠夺者三条声望；任务完成、击杀、失败、贿赂改声望；声望过低时任务商拒发（可用贿赂修复）；不做全星区派系外交矩阵/友军巡逻 |
| 补给 | 护盾电池、纳米机器人、反制、导弹按数量买；船体维修收费；靠港不等于免费满血 | 靠港自动免费补满 | **改**：Equipment Dealer 付费维修与逐项买补给；新船/新航程满配；死亡应急恢复船体但不补库存 |
| 导航/星图 | 星系、Nav Map、任务标记、行星/基地/跳跃门、贸易航道/跳跃洞、自动驾驶 | 单场景；只有固定中继站提示 | **部分**：同星系第二基地 Helios；HUD 同时标出两基地与可切换导航点（T）；驾驶到 92m 内 E 靠港。完整星图/跳跃门/贸易航道/自动驾驶留第三轮 |
| 死亡/存档 | 毁船后在上一停靠基地复活；保留船与已装装备、信用点，丢货舱/部分未装弹药；单机可存档 | 死亡→重新出击完全重置 | **做**：死亡→最近停靠基地复活；丢货舱、清空当前任务、声望受罚；船/已装升级/信用点保留。基地服务自动存档；标题可继续或新航程；存档 JSON 位于 `user://starfall_career.json` |
| 巡航/engine-kill/炮塔视角 | 巡航引擎、关闭引擎漂移、炮塔视角、反制/地雷/鱼雷/巡航干扰 | 仅有 1.9× 加力 | **不做，留第三轮**：飞控已验收，不把重力/阻尼/推进混进经济轮 |
| 剧情/角色/无线电 | 主线战役、过场、NPC 无线电/酒吧传闻/任务对白 | 只有系统提示 | **不做完整战役**：本轮只有简短任务简报和两条传闻文本；不伪造主线剧本 |
| 多人/联机 | 官方/自建服务器角色 | 无 | **不做** |

参考资料：

- GameSpy Freelancer Strategy Guide（Basic controls、Game Systems）：六种随机任务、声望作用/来源、Rumors/Information、Bribes、船/装备升级建议、牵引与消耗品。http://pc.gamespy.com/pc/freelancer/guide/page_2.html
- Freelancer Wiki Base Features：基地里 Launch Pad / Bar / Commodity Trader / Equipment Dealer / Ship Dealer 的交互。https://freelancer.fandom.com/wiki/Base_Features
- GameSpot Freelancer Review：鼠标战斗、可访问性、无强制锁定等（战斗部分已在前一轮对齐）。https://www.gamespot.com/reviews/freelancer-review/1900-2912041/
- 商品价格是原创归一化数值，仅保留“原版静态价差/低买高卖”的结构，不复制原版数百条商品价格表。

## 2. 本轮目标（Definition of Done）

1. 玩家从标题进入后，新航程仍有即时可玩的 3 机intro（比上一版 5 机更适合当前战斗基线）；完成后靠港自动交付→胜利面板→进入基地菜单。
2. 基地菜单可用鼠标操作：顶部显示基地、信用点、货舱、座驾、声望；左侧五区：酒吧/任务、商品交易、装备商、船商、发射坪（离港）。ESC 或“离港”起飞。
3. 两个基地有真实可飞的坐标、市场价差和不同任务模板：Kepler-7 Relay（起始）、Helios Outpost（第二个）。
4. 可买卖商品赚钱（至少水/口粮/药品从 Kepler 运到 Helios 正向利润，舰船零件反向利润）；有货舱上限、买不起/装不下/卖不存在的货都被拒绝并显示原因。
5. 可花信用点买护盾/电容/装甲/货舱升级，真实改变 `PlayerShip` 容量与回充；可买消耗品和三类导弹，价格、库存上限、扣款全部测试。
6. 可换船：三款座驾容量/货舱/价格不同；旧船折价；换船后 HUD、容量、护盾类型与存档一致。飞控数值不变。
7. 任务板有 3 类任务且动态轮换：清剿 N 机、斩首指定目标、回收黑匣并回签发基地。每类都实际驱动敌人槽位、进度、掉落、交付、奖励、声望。
8. 击毁敌机不再直接加信用点；掉落货物由 B 牵引入舱，可在基地卖钱。任务黑匣必须牵引并带回签发基地。
9. 声望三条：OFA、Helios、掠夺者；完成任务/击杀/失败/贿赂改变声望并显示；声望过低时任务板关闭。
10. 基地自动存 JSON；标题 `ENTER` 有存档则继续到最近的基地；`N`/“新航程”开新档。存档可恢复信用点、商品、货舱、座驾、升级、消耗品、声望、未完成任务、基地位置。测试用独立路径，不碰玩家存档。
11. 死亡：显示结果面板→“在基地重新整备”→回到最近停靠基地，保留船/升级/信用点，清空货舱和当前任务，声望受罚；弹药用过的消耗品不免费补。
12. 跑完 `--import`、全部断言、自动通关（新航程3机→回港→完成/存档）、交易/任务/换船/读档回归；重拍截图（至少 combat/help/base/trade/victory/dead）并实际看；本地导出 exe 冒烟，打 `v1.2.0`（旧 tag 不动）。**按用户 2026-12-18 指示：exe 不上传 GitHub，v1.2.0 不建 Release 资产；只推源码/文档/tag。**

## 3. 数据（唯一来源：`scripts/core/career_catalog.gd`）

### 3.1 基地

| id | 名称 | 位置（同星系） | 角色 | 任务签发 | 主市场 |
|---|---|---|---|---|---|
| `kepler7` | 开普勒-7 中继站 KEPLER-7 RELAY | 沿用 `STATION_POSITION (-155,42,-125)` | 起始港/工业枢纽 | OFA | 便宜：水、口粮、药品 |
| `helios` | 赫利俄斯前哨 HELIOS OUTPOST | `(520, 95, -620)`（实际障碍检查后定） | 外环采矿站 | Helios 合作社 | 贵卖：水、口粮、药品；便宜卖：舰船零件 |

飞控/靠港半径沿用 `RelayStation.DOCK_RADIUS=92m`；两站可分别靠港。第二站复用同一程序化空间站模型（缩放 0.74、换旋转），诚实标注为“小前哨/复用模型”；不做新基地内部实时场景。

### 3.2 商品（单位 CR；buy=玩家买入价，sell=玩家卖给基地）

| id | 名称 | Kepler buy/sell | Helios buy/sell | 说明 |
|---|---|---:|---:|---|
| `water` | 水 Water | 14 / 10 | 48 / 38 | Kepler→Helios 毛利 24/件 |
| `rations` | 口粮 Food Rations | 24 / 18 | 56 / 45 | Kepler→Helios 毛利 21/件 |
| `medicine` | 药品 Pharmaceuticals | 90 / 72 | 168 / 134 | Kepler→Helios 毛利 44/件 |
| `ship_parts` | 舰船零件 Ship Parts | 78 / 62 | 50 / 40 | Helios→Kepler 毛利 12/件 |
| `luxury` | 奢侈品 Luxury Goods | 220 / 175 | 340 / 272 | Kepler→Helios 毛利 52/件 |
| `light_arms` | 轻武器 Light Arms | 150 / 120 | 232 / 186 | Kepler→Helios 毛利 36/件 |

- 每件占 1 货舱；各基地库存无限、价格静态（原版也是静态价差）。
- 新航程基础货舱 20，初始 cargo 空。买/卖按钮提供 1 和 5 件；买入按总价扣款、空间不足/钱不够整单拒绝；卖出按持有数量/总价封顶。
- 打捞掉落只进货物，不进信用点；任务黑匣是独立任务货物 `blackbox`，不能作为商品卖，交付时扣除1。

### 3.3 座驾（本轮共用同一飞控刚体平台，不改质量/惯量/推力/阻尼/相机；差异只在本表容量）

| id | 名称 | 定位 | 船体上限 | 引力盾上限 | 武器电容 | 盾回充加成 | 电回充加成 | 货舱 | 基础价 | 旧船折价 |
|---|---|---|---:|---:|---:|---:|---:|---:|---:|---:|
| `kestrel` | KESTREL-IX 护航截击机 | 起始 | 100 | 100 | 100 | 0 | 0 | 20 | 0 | 1500 |
| `peregrine` | PEREGRINE-II 游隼级重截击机 | 战斗升级 | 140 | 130 | 120 | +0.6 | +1.5 | 30 | 6800 | 3500 |
| `clydesdale` | CLYDESDALE 克莱兹代尔武装货船 | 贸易升级 | 200 | 150 | 110 | +0.4 | +1.0 | 70 | 11000 | 5200 |

换船价 = `target.price - current.trade_in`；买不起拒绝。换船后以新容量满血满盾；保留升级（全局模块）与货舱货物（新货舱容量必须≥当前货物数，本表目标都更大，所以没问题）。飞控不变以免破坏已验证手感；文档与 README 明说这是切片简化，不声称原版货船/重战机机动一致。

### 3.4 装备升级（Equipment Dealer；一次性、全局有效、可存档）

| id | 名称 | 价格 | 需求 | 效果 |
|---|---|---:|---|---|
| `armor_mk2` | 复合装甲层 Mk II | 2400 | 无 | 船体上限 +30 |
| `shield_mk2` | 引力盾发生器 Mk II | 3000 | 无 | 护盾上限 +35，盾回充 +0.8/s |
| `shield_mk3` | 引力盾发生器 Mk III | 6800 | 已装 Mk II | 护盾上限 +45，盾回充 +1.2/s |
| `capacitor_mk2` | 武器电容 Mk II | 2600 | 无 | 武器电容上限 +25，回充 +2.0/s |
| `cargo_mk2` | 货舱扩容模块 | 1800 | 无 | 货舱 +20 |

升级购买后立刻按新容量回满对应资源与货舱容量；一次只能买未安装项。

### 3.5 消耗品/导弹补给（Equipment Dealer）

| id | 名称 | 单价 CR | 上限/效果 |
|---|---|---:|---|
| `shield_battery` | 护盾电池 | 140 | 上限5；F +55盾并上线 |
| `nanobot` | 纳米机器人 | 180 | 上限5；G +35船体 |
| `countermeasure` | 反制弹 | 80 | 上限4；C |
| `javelin` | 标枪导弹 | 180 | 上限6 |
| `eraser` | 抹除者 EMP | 300 | 上限3 |
| `stalker` | 潜行者 | 240 | 上限4 |

- 船体维修：`ceil((max_hull - hull) * 2.0)` CR，全额修满；船体已满不收费。护盾/电容在离港时满值（护盾可自然回充）。
- 新航程初始满配；使用过就要重新买。靠港不再免费补满。

### 3.6 声望

| id | 名称 | 初始 | 变化 |
|---|---|---:|---|
| `ofa` | OFA 轨道货运署 | +0.45 | 完成 OFA 任务 +任务值；击毁掠夺者 +0.005；在 OFA 基地行贿 +0.15（500CR）；任务失败 −0.12 |
| `helios` | 赫利俄斯采矿合作社 | +0.30 | 完成 Helios 任务 +任务值；击毁掠夺者 +0.003；在 Helios 行贿 +0.15；失败 −0.12 |
| `raiders` | 碎石带掠夺者 | −0.55 | 击毁掠夺者 −0.025；完成 OFA/Helios 任务 −0.02；失败 +0.01（他们乐见你失败） |

声望范围 clamp [-1,1]；显示为“敌对 / 冷淡 / 中立 / 友善 / 盟友”。签发基地声望 < −0.25 时酒吧任务板显示“拒绝合作”，可用 `打点关系（500 CR）` 将签发方 +0.15（可重复到 >=−0.25）。不做派系盟友传播、NPC 执法、炮台；掠夺者始终是当前任务敌人。

### 3.7 随机任务（酒吧任务板）

每类任务字段：`id,title,brief,type,issuer_station,issuer_faction,slots,target_slot,required,reward,rep_reward,mission_item,difficulty,progress`。
`slots` 决定本任务激活哪几个 `RaiderShip`（0..4，4=赤隼头目），其余隐藏/不生。`target_slot=-1` 表示所有激活敌机都计数；否则只有指定槽位击毁推进 progress。`

| 基地 | 类型 | 标题示例 | slots / target | required | 奖励 CR | 声望 | 说明 |
|---|---|---|---|---:|---:|---:|---|
| Kepler | clear | 清剿巡逻队 | [0,1,2] / all | 3 | 1600 | ofa +0.08 | 基础清剿 |
| Kepler | recovery | 回收失窃的黑匣 | [1,2,3] / 2, mission_item=blackbox | 1 | 2300 | ofa +0.10 | 击毁 2 号目标，B 牵引黑匣，回 Kepler 交 |
| Kepler | assassinate | 斩首 · 赤隼 | [1,4] / 4 | 1 | 3200 | ofa +0.12 | 头目+1护航 |
| Helios | clear | 清理矿道掠夺者 | [1,2,3] / all | 3 | 1800 | helios +0.08 | |
| Helios | recovery | 夺回地质记录仪 | [0,2,4] / 2, mission_item=blackbox | 1 | 2700 | helios +0.10 | |
| Helios | assassinate | 赏金 · 赤隼 | [3,4] / 4 | 1 | 3600 | helios +0.12 | |

- 每个基地显示3个模板，按 `job_serial` 轮换顺序；接受任务时 `job_serial += 1`，存档。
- `new career` 自动接受 intro：clear `slots [0,1,2]`, required3, reward1700, issuer kepler7, title "试航合同 · 清理三机编队"；初始在太空，保持原“启动引擎→飞出去”的即时入口。完成后靠港：奖励/声望结算→胜利结果面板，按 R/Enter 进入 Kepler 基地，可交易/升级/再接任务。
- 接受任务后立刻从碎石带入口起飞（沿用 origin+identity，初始油门0）；同一时间只能有一个活动任务；基地酒吧可“放弃合同”（声望 −0.06，清空任务；不消耗船）。
- 回港时如果活动任务已完成且停靠签发基地：完成（奖励、声望、`missions_completed +=1`、清任务）；若在别处靠港，只进入基地，任务保留。
- 回港时活动任务未完成：可正常使用基地（交易/维修/补给），离港会重新从入口起飞，**进度重置为0、敌机重置**（原版任务没有中途读档；本切片不支持中途任务存档进度；存档写的是任务配置与是否完成已处理，active任务进度不保留）。

## 4. 状态与接口

### 4.1 Game 新增 career 字段

```gdscript
var credits: int = 1200                  # 已有，改为生涯持久
var cargo: Dictionary = {}              # item_id(String)->qty
var ship_id: String = "kestrel"
var upgrades: Dictionary = {}           # id(String)->true
var reputation: Dictionary = {"ofa":0.45,"helios":0.30,"raiders":-0.55}
var active_mission: Dictionary = {}     # {} = free flight
var job_serial: int = 0
var missions_completed: int = 0
var last_station_id: String = "kepler7"
var docked_station_id: String = ""
var nav_station_id: String = "kepler7"
var save_enabled: bool = true
var save_path: String = "user://starfall_career.json"
```

保留 `station` 为 Kepler 以兼容已有场景/旧测试；新增 `stations: Array[RelayStation]`、`helios_station`、`base_menu: BaseMenu`。`kills/kill_goal` 继续是当前任务进度/目标；无任务时 0/0。

Game API（BaseMenu/测试调用）：

- `has_save() -> bool`, `start_game(from_title=true)`, `start_new_career(from_title=false)`, `_enter_base(station_id)`, `leave_base()`, `continue_after_result()`, `request_dock() -> bool`
- `_complete_active_mission()`, `is_mission_ready_at(station_id) -> bool`, `get_mission_panel_data() -> Dictionary`, `get_mission_objective_text() -> String`, `_launch_active_mission()`, `_launch_free_flight()`, `_setup_mission_enemies()`
- `get_offers_for_station(station_id) -> Array`, `accept_mission(offer: Dictionary)`, `abandon_active_mission()`
- `cargo_used() -> int`, `cargo_capacity() -> int`, `add_cargo(item_id, qty) -> int`, `remove_cargo(item_id, qty) -> int`, `_tractor_loot() -> int`
- `base_buy_commodity(item_id, qty) -> bool`, `base_sell_commodity(item_id, qty) -> bool`
- `base_buy_upgrade(upgrade_id) -> bool`, `base_buy_supply(supply_id) -> bool`, `base_repair_hull() -> bool`, `base_buy_ship(ship_id) -> bool`, `base_bribe() -> bool`
- `bribe_cost() -> int`, `repair_cost() -> int`, `get_player_stats_summary() -> String`
- `save_career() -> bool`, `_load_career() -> bool`, `_apply_career_fit(refill: bool = true)`

### 4.2 PlayerShip 容量改为实例变量

- 保留 `MAX_HULL=100 / MAX_SHIELD=100 / MAX_WEAPON_ENERGY=100 / MAX_BOOST=100` 作为基础常数。
- 新增 `max_hull: float = MAX_HULL`、`max_shield: float = MAX_SHIELD`、`max_weapon_energy: float = MAX_WEAPON_ENERGY`、`shield_regen_rate: float = SHIELD_REGEN_RATE`、`power_regen_rate: float = CombatCatalog.POWER_REGEN`。
- `set_fit(ship_stats: Dictionary, upgrade_stats: Dictionary)` 或等价的 `set_capacities(...)` 更新这些值；所有回充/上限/护盾电池判断/`repair()` 用实例容量。
- `repair()` 只修满船体/护盾/能量/加力并上线，不再白送消耗品/导弹。
- 新增 `prepare_sortie(spawn_transform)`：重置位置/速度/姿态/油门、满盾满电容满加力/上线、alive=true，但保留生涯的 hull、消耗品、导弹、已装升级；也不重置护盾电池/纳米机器人计数。
- 新增 `reset_state()` 保留旧测试用：完全新开，满船体/满消耗品/默认容量；新航程由 Game 调用后按 ship/upgrades fit。
- HUD 的玩家盾/体/电容条改读 `player.max_hull/max_shield/max_weapon_energy`；底截名称读当前 `ship_id` 的显示名。
- 飞控：`set_fit` 不改 mass/inertia/force/torque，不碰 camera。

### 4.3 RaiderShip / 任务槽位

- `configure_raider(index, ace)` 已固定每槽 shield_type / weapon_family；任务只决定哪些槽位激活。
- `Game._setup_mission_enemies()`：所有5架 `reset_raider`/隐藏→只把 active_mission.slots 的槽位置 visible/alive/active 并按 SPAWN_POINTS 与 SPAWN_PHASES 设置；`kill_goal=required`; `kills=0`; progress=0。
- `_on_raider_destroyed`: 不再 `credits += kill_reward`；检查槽位是否计数；掉落任务黑匣或普通商品；声望按击杀减掠夺者/加OFA/Helios；不自动拾取。
- `_spawn_pickup(position, item_id, qty, initial_velocity)`，`_pickups` 字段由 `{value:int}` 改为 `{item_id:String, qty:int, color:Color, ...}`。视觉继续用打捞核心/货舱模型，颜色按商品/任务物品区分。
- `_update_pickups` 不再 19m 自动入账；只做惯性/年龄/旋转/消除；寿命45s。
- `_tractor_loot()`：将 220m 内（由近到远）的 pickup 尝试装入 cargo；任务黑匣/商品都占货舱；货舱满/没空间停止并提示。B 键触发。
- `get_result_stats()` 保留现有键并加 `mission_title/reward` 等结果读取；结算面板用 `last_mission_result`。

### 4.4 BaseMenu（新脚本 `scripts/ui/base_menu.gd`, `class_name BaseMenu`, CanvasLayer layer 20）

- 全屏暗幕 + 居中 Panel 约1280×760，顶部基地名/基地区号/信用点/货舱/座驾/声望摘要；左侧按钮：酒吧与任务、商品交易、装备商、船商、发射坪（离港）；右侧 ScrollContainer 动态行；底部状态提示与离港按钮。
- `_ready` 构建空壳，全部按钮用程序化 StyleBoxFlat（继承当前 HUD 深蓝/琥珀/青色调，系统字体），不依赖贴图。
- `open(station_id, tab="bar")`、`close()`、`refresh()`；`_set_tab(tab)` 重建内容；点击动作后 `refresh()`。
- 状态提示 `_feedback`（成功/失败原因）保持到下一次操作；`game.last_base_notice` 或 BaseMenu 自带。
- 按钮文字、价格、拥有数量、上限、禁用状态都从 CareerCatalog/Game 实时读。
- 游戏 state=="docked" 时 BaseMenu 可见、鼠标可见、飞控冻结；BaseMenu 的按钮是真实 mouse_filter=STOP。
- GameHUD/HudView 在 docked 时隐藏飞行提示/结果/暂停 overlay，只保留暗底；退出基地后恢复。
- 基地标签不要在按钮 `pressed` 的 lambda 里捕获循环变量错值：用 `.bind(item_id)` 或工厂 helper。

### 4.5 HUD/流程

- 标题：`ENTER` = 有存档继续到最近基地/无存档新航程；新增按钮/`N` = 新航程（覆盖旧档，需从标题主动选）；按钮文字有/无存档时更新；H 简报、Esc退出照旧。
- 左上任务面板：当前任务标题、进度 n/goal、动态目标文本；无任务“自由航行 / 在基地酒吧接取合同”；显示当前导航点/距离。
- 右上：当前炮、导弹/库存、信用点、货舱 used/max、航时；可压缩原备注/说明。
- HUD 同时显示两个基地标记（Kepler-7 与 Helios Outpost），当前导航点高亮；T 切换导航点；靠港提示读最近站名与任务交付。
- 结果面板：胜利标题/奖励读 `last_mission_result`，按钮“进入基地 [R]”；死亡标题说明将回最近基地，按钮“在基地重新整备 [R]”；`_fill_result` 不要写死“开普勒-7”或“合同完成”。
- 帮助页新增 B 牵引、T 导航、基地服务提示；更新 2 行提示为基地/贸易说明。保持可读（1440×900截图检查）。

## 5. 存档格式（`user://starfall_career.json`，version 1）

```json
{
  "version": 1,
  "credits": 2900,
  "cargo": {"water": 10},
  "ship_id": "kestrel",
  "upgrades": {"shield_mk2": true},
  "shield_batteries": 4, "nanobots": 4, "countermeasures": 3,
  "missile_stock": {"javelin": 5, "eraser": 2, "stalker": 4},
  "reputation": {"ofa": 0.53, "helios": 0.31, "raiders": -0.625},
  "job_serial": 2, "missions_completed": 1,
  "last_station_id": "kepler7", "active_mission": {},
  "hull": 100.0
}
```

- 只在基地服务/离港/任务完成/死亡处理后自动写；不用清空玩家真实存档进行测试。
- `_load_career` 校验版本，逐字段取默认值；未知/缺字段不崩。存档损坏返回 false 并新航程。
- 读档后 `PlayerShip` 容量/护盾类型按 ship_id+upgrades 重建；库存/商品/声望/未完成任务恢复；进入 `last_station_id` 基地；active_mission 若存在保留配置，离港重新开始进度。
- 标题只在 `has_save()` 为真时显示继续；新航程按钮会新建并覆盖旧档（点击即明确选择）。

## 6. 测试计划（实现后填数）

验收结果（2026-12-18）：`run_tests.ps1` = **269 passed, 0 failed**；自动通关（新航程 intro 3 机）`victory kills=3/3 credits=2900 shots=138 hits=115 accuracy=83.3% time=37.9s wall_frames=1896`（bot 未用消耗品/反制；这一轮 intro 更短，不触发 14s 后的首枚来袭导弹）。下面各条由断言/实际截图覆盖；未做声明见 §7。

### 6.1 纯函数/目录
- 商品/市场价差：Kepler→Helios 水/口粮/药品/奢侈品/轻武器正向利润；Helios→Kepler 舰船零件正向利润；buy>sell 每地。
- 三艘船容量/货舱/价格/折价单调；升级价格、前置、效果数值；补给价格/上限。
- 任务模板6个：slots合法、target_slot在slots或-1、required>0、reward>0、recovery有blackbox；三基地各3个。
- 声望 clamp、标签；任务奖励/失败/击杀/贿赂变化（真实 Game 调用后）。

### 6.2 基地/经济/成长行为
- 真实 `request_dock` 在 92m 内进入 docked（不直接 victory/repair）；BaseMenu 可见；离港回 playing；基地外拒绝。
- 买水5：扣70 CR，cargo water5，cargo_used5；钱不足/货舱不足整单拒绝；在 Helios 卖水5 收190 CR（毛利120）并清空；卖不存在的货拒绝。反向舰船零件5件：Helios 花250、Kepler 卖310（毛利60）。
- 买升级：扣款、安装标记、`player.max_shield`/`max_weapon_energy`/`max_hull`/cargo_capacity 改变，护盾满；买第二次拒绝；缺前置 MkIII 拒绝；钱不足拒绝。
- 补给：买护盾电池/纳米机器人/反制/三类导弹各一次，库存+1，扣款对；超过上限/钱不足拒绝；维修：扣2×缺血，hull满；不自动补别人。
- 换船：Peregrine 与 Clydesdale 购买后 ship_id、max_hull/max_shield/max_weapon_energy/cargo_capacity 变化、credit差额正确（trade-in），不能买当前/钱不足；换船不改变飞行 mass/inertia/ShipDynamics 基准。
- 飞控不变：已有全部飞控/oracle/插值/相机测试仍过；升级/换船不影响 `ShipDynamics` 常数。

### 6.3 任务/战利品/声望行为
- 新航程 active intro：slots0,1,2，其余敌机不可见/不活跃；kill_goal3；杀掉非目标或清完进度正确。
- `clear`：激活3个，杀3→progress3；击杀奖励不再直接进信用点；drop商品，B牵引到cargo，自动入账不再发生。
- `assassinate`：slots [1,4] target4；杀护航1不推进，杀ace推进完成；`kill_goal1`。
- `recovery`：slots [1,2,3] target2；杀2号掉blackbox（不直接进 cargo），B牵引后 cargo含blackbox，progress1；空手或未完成/错基地不可交付；回签发基地结算才清黑匣+发奖励+声望。
- 击毁掠夺者：raiders声望下降、ofa/helios升；任务完成 issuer升/raiders降；失败 issuer降/raiders升；声望低于−0.25任务板拒绝（API/offer为空），贿赂500→+0.15且能恢复接单（若过线）。
- 任务板按 job_serial 轮换且每基地3个；接受后 active_mission设置并出击；同时只能一个；放弃罚声望/清任务并回基地。

### 6.4 存档/死亡/标题流程
- 测试用 `save_path="user://starfall_test_career.json"`（`save_enabled=true`仅在临时用例），不写默认路径；测完删除。基地买卖/升级/换船/任务完成自动写；修改内存后 `_load_career` 恢复全部字段+容量+库存+声望+未完成任务+last_station；进入基地。
- 菜单调用（BaseMenu 按钮/刷新）真实执行交易/升级/补给/换船/任务板刷新不崩；headless 269 项断言 + 11 张实际屏幕截图检视。
- 死亡：设 hull低→die；state dead，active_mission清空、cargo清空、issuer声望降；`continue_after_result` 进入 last_station基地、hull满/护盾满/库存不补(保持之前消耗)/船和升级保留/信用点保留；可从基地重新接任务。
- 标题/新航程：标题 `has_save` 语义；`start_game(false)`总是新航程不读存档；`start_game(true)`有临时存档→进基地，无存档→新航程；N/新航程覆盖；不触碰真实 user://starfall_career.json（测试里禁用默认 save）。
- 自动通关：新航程 intro3机→回港 victory，`credits=2900`；B 牵引、交易/升级/换船、三类任务、错误基地、死亡与存读档继续由 269 项断言覆盖（自动通关不用于替代这些分支）。
- `--import` 无错；全套断言269项0失败；截图：帮助、combat、基地酒吧/商品交易/装备商/船商、victory、dead、title、flight/pause 共11张（实际抓图1440×900），实际看中文/按钮不重叠；本地导出 `build/STARFALL.exe` **109,487,800 bytes**，实际运行 `--capture-mode=combat` 退出0并产出新HUD截图。
- 发布：main 源码/文档更新，annotated tag `v1.2.0`；**不上传 exe、不建 v1.2.0 GitHub Release**。旧 `checkpoint-2026-12-18-good-feel`、`v1.0.1`、`v1.1.0` 及其历史 Release 均不动。

## 7. 本轮明确不做/保留 P3

- 完整星图、多个星系、jump gate/jump hole、trade lane、autopilot/巡航导航、行星表面/基地内部 3D。
- 装备武器挂点/逐炮买卖、炮塔视角、推进器改装、engine-kill/漂移/巡航、水雷/鱼雷/巡航干扰弹、Capture Prisoner/Destroy Loot/Kill Station 等剩余随机任务类型。
- 动态经济/供需波动、玩家跑商影响价格、市场库存、NPC 商船/护卫任务、派系盟友连带外交、警察扫描违禁品、全剧情战役/角色对白/配音、多人。
- 原版六种任务名称/奖励与商品价格表只用结构参考；我们的商品、价格、任务、声望和座驾容量是 100 刻度切片原创数值，不声称 1:1。
- 飞控/相机/50Hz 物理/已验收 combat 规则不动；只改容量上限、存档、基地菜单与职业循环。
