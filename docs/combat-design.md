# STARFALL 战斗系统对齐设计（Freelancer 2003）

状态：v1.1 战斗轮已实现并验收（实测见 §5）。v1.2–v2.4没有改战斗武器表或敌人AI交战规则；v2.5逐硬点各型号伤害/弹速/射程/耗电/材质+1–4混装；v2.6独立炮塔位/自动锁敌/提前量/旋转/射程×1.1/共享主电容；v2.7只扩数据；v2.8终局敌方T1–T12数值缩放（hull +20%/档、盾+12%/档、弹伤+6%/档、速度+2%/档、间隔−2.5%/档，T0/T1=旧基线）；v2.9只改家族外观/船商标籤；v2.10武器家族Mk I–X玩家主炮/炮塔逐档缩放（MkI严格旧基线；伤害×1+.25*(T-1)、耗电×1+.08*(T-1)、refire/速度×1+.02*(T-1)、射程×1+.03*(T-1)）；v2.11通缉≥2自由飞行遭敌改为2架Faction通缉巡逻艇使用RaiderShip AI/`set_endgame_tier(wanted_level)`缩放（Lv2 hull216等）；v2.12只改玩家逐船导弹挂架（2/3槽/按键槽映射/2挂架装备商切换型号/换船适配/存档），弹种基础数值/敌方AI/普通掠夺者/默认Kestrel MkI三导弹旧顺序不变。v2.12全量断言1877项。本页 143项/5机/35.1s 是 v1.1 战斗轮的验收记录；硬点/炮塔/终局/舰体/Mk/通缉/导弹挂架见 [hardpoints-design.md](hardpoints-design.md)、[turrets-design.md](turrets-design.md)、[endgame-design.md](endgame-design.md)、[hull-families-design.md](hull-families-design.md)、[weapon-grades-design.md](weapon-grades-design.md)、[wanted-patrols-design.md](wanted-patrols-design.md)、[missile-racks-design.md](missile-racks-design.md)。适用范围：`scripts/core/combat_catalog.gd`、`scripts/game.gd`、`scripts/ship/player_ship.gd`、`scripts/ship/raider_ship.gd`、`scripts/ui/hud.gd`、`scripts/ui/hud_view.gd` 及对应测试。

> v1.2.0 补给口径变更：**靠港不再自动补满**。船体维修/护盾电池/纳米机器人/反制/三类导弹改为装备商付费购买；新航程、换船、买升级才按新容量回满。下文 §2.5/§2.6/§4.4/§5 中“靠港补满”的条目是 v1.1 历史断言，现以 [career-design.md](career-design.md) 为准。

## 0. 结论先行

飞控层不动。`scripts/core/ship_dynamics.gd`、`scripts/core/flight_model.gd`、`scripts/camera/flight_camera_rig.gd` 的 50 Hz 刚体/力矩/legacy drag/鼠标追点/压坡度/look-ahead 保持当前已验收实现。

重做的是**叠在飞控上的战斗层**。上一版把 Unity `FreelancerFlightExample`（上游只有飞控示例，没有战斗）的移植成果，与《Freelancer》的战斗玩法混在一起说成“原作”，这是错误的。本设计以 2003 年《Freelancer》公开可查的系统结构为参照，做一个单机垂直切片能承载的忠实子集；没有把没做的系统说成“已还原”。

参考资料（2026-12-18 核对）：

- GameSpot 2003-03-04 Review：鼠标可直接向视野内目标射击；空格切换鼠标飞行模式；护盾/船体有即时消耗品；导弹/鱼雷不需要等待锁定。https://www.gamespot.com/reviews/freelancer-review/1900-2912041/
- GameSpy 操作攻略：A/D 横移、右键开火、护盾电池 F、纳米机器人 G、引擎关闭/巡航等。http://pc.gamespy.com/pc/freelancer/guide/page_2.html
- 4Gamer / 玩家讨论：子弹在光标/提前量标记处汇聚，不是永远随机头直射。https://www.4gamer.net/patch/demo/freelancer.html 、https://forum.quartertothree.com/t/freelancer-controls/2758/5
- Freelancer Wiki Weapons：六大能量炮族 + Pulse；射速、耗能、船体/护盾伤害分离；导弹 Javelin / Eraser / Stalker 三类。https://freelancer.fandom.com/wiki/Weapons
- Freelancer Wiki Shields：Graviton / Molecular / Positron 三类；各自对一类武器族强、一类弱。https://freelancer.fandom.com/wiki/Shields
- 武器/护盾具体倍率：原始 `weaponmoddb.ini` 为 ±20%（强 1.2、弱 0.8、其余 1.0）；玩家资料与 Wiki 一致。https://www.neoseeker.com/freelancer/faqs/207536-weapon.html

## 1. 旧版战斗的问题（逐条）

| 编号 | 旧版实现 | 原作 | 处理 |
|---|---|---|---|
| C1 | 光标只管飞控；弹道对准机头；选中目标在机头前 ±22° 内时 `_fire_primary` 自动算 lead_position 并向它汇聚 | 光标就是炮口汇聚点；船头追光标只是飞控；提前量由玩家把光标放到 lead 标记上；右键开火 | P0 必改。去掉选中目标的自动提前量；子弹从每个炮口射向光标射线上的世界点；右键开火；手动 lead 标记 |
| C2 | 固定一种“双联脉冲炮”，所有目标同一种伤害 | 能量炮族有多种；Pulse 是破盾特化、船体伤害极低；武器有射速/耗电/射程 | P0 必改。四种可选炮组，伤害/耗电/射速/弹速/射程分开；Pulse 接近零船体伤害 |
| C3 | 只有一个通用护盾池；任何伤害都被护盾吸收 | 三盾三系：Graviton / Molecular / Positron；能量武器对盾伤害 ±20% | P0 必改。玩家与敌机都有盾型；伤害先看盾型；破盾/离线/重启/回充 |
| C4 | 武器电容耗 17.4/s、回 18/s，按住几乎无限；电容只是 UI 弧线 | 反应堆电容是有意义的资源，高耗能炮持续打会空 | P0 必改。各武器单发耗能表；持续开火会打空；断射等回充 |
| C5 | 护盾脱战 4.5s 自动回 8/s；船体只能回港免费修；没有电池、纳米机器人 | 护盾自身有容量和回充；Shield Battery 即时回盾；Nanobot 即时修船；数量有限 | P0 必改。消耗品计数、F/G 使用、靠港补满、护盾离线重启 |
| C6 | Q 只有一种即时追踪弹，4 发，靠港免费满 | Javelin 标准（有限追踪、船体伤害）、Eraser EMP（破盾）、Stalker 追踪（快、追踪强、单发低）；有反制武器 | P0 必改。三种弹、独立库存、Q 发射、5/6/7 选择、C 反制；敌机也会发射来袭导弹 |
| C7 | 敌机全部同一种武器，只有“头目”加血 | 不同敌对单位有不同武器/护盾配装，属性克制有意义 | P1 本切片内做。5 架分别配盾型与炮族；HUD 明示 |
| C8 | 固定 Kestrel、固定双炮，无商店/挂点/炮塔视角/武器分组 | 可换船、换炮、换盾、推进器；挂点与武器分组；炮塔 | 明确**不在本次切片**，列 P2；不假称已还原 |
| C9 | 没有 engine-kill / 巡航 / 惯性漂移解耦 | 关闭引擎可滑行并对侧面/后方开火 | 不影响已验收飞控的范围内先不做；列 P2，要另开飞控分支评估 |
| C10 | 击毁只掉一个自动吸取核心换钱 | 货舱、装备/消耗品掉落、牵引、任务与声望 | P2。本次保留合同/打捞核心的竖切循环，不为还原原作把任务结构推翻 |

## 2. 术语与数据源

所有战斗数值集中在新文件 `scripts/core/combat_catalog.gd`（`class_name CombatCatalog`），是唯一数据源。HUD 只读目录/玩家/敌机状态，不写伤害常数。

### 2.1 护盾类型

| id | 中文 | 强抗（该类武器打盾 ×0.8） | 弱点（该类武器打盾 ×1.2） | 基础容量（普通敌机） | 回充（普通敌机） |
|---|---|---|---|---:|---:|
| `graviton` | 引力盾 GRAVITON | 光子 / 脉冲 | 粒子 / 等离子 | 125 | 1.0/s |
| `molecular` | 分子盾 MOLECULAR | 粒子 / 等离子 | 快子 / 中子 | 90 | 0.8/s |
| `positron` | 正电子盾 POSITRON | 快子 / 中子 | 光子 / 脉冲 | 90 | 0.8/s |

倍率来源：原始 `weaponmoddb.ini` 的 ±20%（不是凭感觉的 30%/50%）。只影响**对护盾的伤害**；护盾没破时伤害不会溢出到船体（同一次命中先由护盾承担）；护盾破了以后，后续命中才按武器对**船体基础伤害**扣船体。

本次实际实现了四类能量炮（光子/脉冲/粒子/快子），等离子与中子只写倍率表，留给后续扩展；不在 HUD 假装可选。

### 2.2 玩家与敌机护盾

- 玩家 KESTREL-IX：Graviton 盾，容量 100，回充 **3.2/s**（持续回充，不再“脱战 4.5 秒后”才开始）。
- 玩家护盾被打到 0 时离线，**8.0 s 重启**（原作有破盾后重启/等待的时间；本切片把等待按短合同压缩到 8 s）。期间全部伤害直接进船体。
- Shield Battery 可让离线护盾立即恢复并上线：每枚 +55 护盾，容量封顶 100；不会超过上限。
- 普通敌机：船体 180；盾容量 Positron 90、Graviton 125、Molecular 90；回充 0.8/1.0/s，但**归零后不自动重启**（近似原作 NPC 护盾低回充/低威胁的表现，避免拖长缠斗）。
- 头目：Molecular 盾 170、船体 450、回充 1.2/s；仍不掉额外战利品种类（P2）。
- 首轮平衡（旧数值：普通船体 70、盾 28–38）下，真实瞄准+切炮让 bot 只用 12.7 s 清场，第一枚来袭导弹（14 s）与消耗品/电容管理根本来不及进入实战。因此只拉高敌机耐久，不改武器表、不改飞控；复测 bot 35.1 s 通关，并实际使用反制 1、护盾电池 1。
- HUD 必须显示敌我盾型；目标框下方显示盾条与船体条。HUD 的克制提示只显示“该盾怕哪个炮族”，不自动切炮、不自动提前量。

### 2.3 能量炮组（玩家可选 4 种）

数字是本作的**100 刻度船体/护盾标尺**下重新归一化的垂直切片数值，不是原版武器文件里的原始整数（原版船体容量是数百到数千）。保留原作的结构：射速、单发船体伤害、单发护盾伤害、耗电、弹速、射程分别独立，脉冲炮几乎不伤船体。两门炮同时开火，每一发分别扣耗电、分别生成弹丸。

| 键 | id | 名称 | 射速（发/秒/门） | 船体伤害/发 | 护盾基础伤害/发 | 耗电/发/门 | 弹速 m/s | 射程 m |
|---:|---|---|---:|---:|---:|---:|---:|---:|
| 1 | `photon` | 光子炮 PHOTON | 8.33 | 6.0 | 3.0 | 1.2 | 660 | 700 |
| 2 | `pulse` | 脉冲炮 PULSE | 4.0 | 1.0 | 16.0 | 4.0 | 590 | 600 |
| 3 | `particle` | 粒子炮 PARTICLE | 4.0 | 12.0 | 6.0 | 2.4 | 610 | 600 |
| 4 | `tachyon` | 快子炮 TACHYON | 4.0 | 16.0 | 8.0 | 3.2 | 720 | 750 |

- 满弹匣 100 电容；回充 **16.0/s**（`PlayerShip.MAX_WEAPON_ENERGY` 不变）。未开火时回充；开火消耗先于产生弹丸。若当前电容不足以支付本轮两门炮（`power*2`），本轮不发射并提示“武器电容充电中”。
- 单位时间耗能（两门都开）：光子 20.0/s（净 -4.0/s，约 25 s 打空）、脉冲 32.0/s（净 -16.0/s，约 6.25 s 打空）、粒子 19.2/s（净 -3.2/s）、快子 25.6/s（净 -9.6/s，约 10.4 s 打空）。HUD 必须实时显示；不能再是无限电。
- 切换键不会中断冷却、不重置电容、不清空弹药。
- 弹丸受射程限制：生命周期 `range / projectile_speed`；不实现“距离越远威力衰减”（原版有伤害 falloff 说法但本切片先不做，列为边界）。
- 两门炮的位置：继续用现有 `MuzzleL/MuzzleR`；枪口闪光和弹丸颜色按当前炮族区分。命中时 `shots_hit` 对每颗命中的友方弹丸计一次。

### 2.4 瞄准 / 提前量 / 开火

**光标是炮口汇聚点。** 飞控继续拿同一个光标位置驱动 `FlightModel.update_from_screen`，但战斗弹道不再随机头/选中目标自动调整：

```text
active = player.selected_weapon
speed = active.projectile_speed
target_lead = lead_position(player.pos, target.pos, target.velocity, speed)   # 仅用于画标记
mouse_world = 相机光标射线与“过 target_lead 的相机前向深度平面”的交点
            （无目标时用 700m 深度）
每个炮口: direction = normalize(mouse_world - muzzle_position)
```

- 玩家要**自己**把准星（鼠标光标）放到目标旁的琥珀色 lead 标记上；放上后标记转绿，表示“按当前炮族弹速，这个光标方向的提前量点重合”。如果放错位置/用错提前量（比如切换了炮族仍看旧弹速），子弹就沿着光标方向飞偏。没有任何基于机头角度的自动汇聚、自动提前量、吸附。
- 光标与机头快照不同步时（机头还在甩），只要光标在提前量标记上，子弹仍从各炮口向光标方向汇聚，允许横移/侧滑时偏轴开火。这是原作“fly-by-wire + 鼠标即瞄准”的关键；飞控本身不改。
- `_fire_primary` 只做：状态/冷却/电容检查 → 取得当前光标汇聚点 → 从每个炮口向该点发射 → 扣电/冷却 → 统计。
- `fire_primary` 输入：`鼠标右键` 为主；`空格` 只作为保留的辅助开火键（帮助里注明右键为主）。按住持续开火，受炮族射速限制。
- `1`/`2`/`3`/`4` 选炮组；`TAB` 仍轮换目标（只影响 HUD 信息、标记和导弹当前目标，不影响炮口方向）。切目标时不会自动改弹道。
- 提前量标记弹速 = 当前炮组 `projectile_speed`。HUD 必须显示当前炮组名、代码和基础伤害/耗电（至少代码与当前数），否则玩家无法解释为什么换炮后提前量变了。

### 2.5 护盾电池 / Nanobot

- 初始与靠港补满：`shield_batteries = 5`，`nanobots = 5`。
- `F`：使用一枚护盾电池；若护盾未满（或离线），`shield += 55` 并上线，`shield_batteries -= 1`；满盾/离线且失败不扣。成功提示剩余数。
- `G`：使用一枚纳米机器人；若船体未满，`hull += 35`（封顶 100），`nanobots -= 1`；满血不扣。成功提示剩余数。
- 二者都是即时生效，不受冷却、不消耗武器电容。它们不绕过死亡：hull 0 已死亡后不能使用。HUD 左下常驻显示两枚计数。
- 靠港（未完成合同）仍修满船体/护盾/电容/加力、补满三种导弹、反制与消耗品；这是本竖切已有“回港整备”的简化（P2 再讨论是否改成信用点购买/逐项补给）。

### 2.6 导弹家族、库存与反制

三类飞弹共用“当前选择”，`Q` 从对应库存发射一枚，库存独立；`5` 标枪、`6` 抹除者 EMP、`7` 潜行者。靠港补满。对应 `MISSILES` 表是唯一数据源，HUD 展示当前弹名/余量/类型效果（可用文字或代码）；不虚构等待锁定——本作按下 Q 即离架，但 Javelin/EMP 追踪能力有限，并非必中。

| 键 | id | 名称 | 初始/上限 | 追踪角速度 rad/s | 起始→最大速度 m/s | 加速 m/s² | 船体伤害 | 护盾伤害 | 说明 |
|---:|---|---|---:|---:|---:|---:|---:|---:|---|
| 5 | `javelin` | 标枪 · 标准 JAVELIN | 6 | 1.15 | 125 → 250 | 110 | 78 | 38 | 有限追踪，船体伤害高，较慢 |
| 6 | `eraser` | 抹除者 · EMP ERASER | 3 | 1.25 | 125 → 260 | 120 | 3 | 82 | 破盾专精，几乎不伤船体 |
| 7 | `stalker` | 潜行者 · 追踪 STALKER | 4 | 3.8 | 140 → 335 | 170 | 42 | 22 | 高追踪/高速/低单发伤害 |

- 导弹命中同样走 `apply_hit` 分盾/体两条伤害，EMP/爆炸弹对所有盾型倍率 1.0（EMP 的设计目标是护盾/发电机而不是某一种盾色）。护盾没过则伤害不会溢出船体。
- 导弹爆炸半径沿用当前近似（目标球半径+5.2m）；打中陨石/超时则自毁；目标中途死亡后不再追踪新目标（直飞、超时爆炸）。
- `C` 投放一枚反制：初始/上限 4；没有来袭威胁或计数 0 时不消耗。它让 260m 内追踪中的来袭导弹**丢失制导**（转为直飞、1.4s 后自毁），并显示诱饵闪光/提示；不删除玩家的导弹。
- 敌机来袭：活着的敌机每 22s 可发射一枚简易追踪弹（首轮延迟 14s），同一时间最多一枚来袭；HUD 右侧显示“来袭导弹 // C 反制”或告警。伤害：船体 18 / 护盾 16、爆炸族、追踪 1.5 rad/s、最大 220 m/s、寿命 5s。它是本切片的敌人威胁，不声称等于原版某具体型号数值。
- 自动通关 bot 使用真实输入钩子：根据目标盾型/剩余盾与当前电容选择 1–4 炮，按当前炮速算标记放光标，受到来袭时调用 C。这样测试的是玩家实际能用的战斗闭环，不是绕过。

### 2.7 敌机配装

按槽位固定，不刷新随机：

| 槽位 | 呼号/名字 | 盾型 | 盾量 | 武器族 |
|---:|---|---|---:|---|
| 0 | RDR-01 恶犬 | Positron | 90 | Photon |
| 1 | RDR-02 红隼 | Graviton | 125 | Particle |
| 2 | RDR-03 裂爪 | Molecular | 90 | Tachyon |
| 3 | RDR-04 灰烬 | Positron | 90 | Photon |
| 4 | RDR-ACE 赤隼·头目 | Molecular | 170（船体450） | Tachyon（较强） |

- 保留原有绕飞运动学与 AI 机动，只给 `RaiderShip.bolt_damage` 增加独立 `bolt_shield_damage` 与 `weapon_family`；敌机射击继续有提前量与散布（AI 不是玩家，不对它套“必须手动压提前量”的限制）。
- 敌弹命中玩家时按玩家 Graviton 盾的倍率计算盾伤：Photon ×0.8、Particle ×1.2、Tachyon ×1.0。盾离线/击穿后按敌弹船体伤害进船体。数值先在当前 4.5–6 单发伤害量级上换算，随后以 bot 通关验证，不追求比旧版更疼。

## 3. 非目标 / 保持不动

- **飞控不改**：不碰 `ship_dynamics.gd`、`flight_model.gd`、相机 rig 的反馈律。右键/数字键只是新增战斗输入，不改变鼠标驱动飞行的函数。`IMMEDIATE_INTERPOLATION`/`reset_physics_interpolation()` 保持不变。
- **不引入装备商店/船只购买/武器挂点装卸/炮塔视角/武器分组同时开火**（P2）。玩家有四个可直接切换的炮族弹道和三种导弹，不等于原版完整 1–10 级挂点系统。
- **不加引擎关闭/巡航/漂移解耦**（P2；会影响已验收飞控，不在这一轮混入）。
- **不改合同主线**：5 架掠夺者 → 打捞核心 → 靠港结算。击毁掉落仍是自动吸取核心；P2 再讨论货舱/牵引/声望。
- 不把新数值/新模型称作“原版精确数值复刻”；HUD/README 用“Freelancer 结构对齐 / 垂直切片子集”，列出未做的部分。

## 4. 状态与接口（实现前契约）

### 4.1 `CombatCatalog`

```gdscript
class_name CombatCatalog
const WEAPON_ORDER := [&"photon", &"pulse", &"particle", &"tachyon"]
const MISSILE_ORDER := [&"javelin", &"eraser", &"stalker"]
const SHIELD_ORDER := [&"graviton", &"molecular", &"positron"]
const WEAPONS: Dictionary      # 每项含 display_name/code/refire/hull_damage/shield_damage/power/speed/range/color
const SHIELDS: Dictionary       # display_name/code/base_capacity/regen_rate/weak_to
const MISSILES: Dictionary      # display_name/code/stock/turn_rate/speed_start/speed_max/accel/life/hull_damage/shield_damage
static func shield_multiplier(weapon_family: StringName, shield_type: StringName) -> float
static func shield_display(shield_type: StringName) -> String
static func weapon_display(weapon_id: StringName) -> String
static func missile_display(missile_id: StringName) -> String
```

### 4.2 `PlayerShip`

- 新增 `selected_weapon: StringName = &"photon"`、`shield_type = &"graviton"`、`shield_online: bool = true`、`shield_reboot_remaining: float`、`shield_batteries: int = 5`、`nanobots: int = 5`。
- `select_weapon(index_or_id)`、`active_weapon() -> Dictionary`、`use_shield_battery() -> bool`、`use_nanobot() -> bool`、`reset_shield_state()` / `repair()`。
- `weapon_energy` 由 `_physics_process` 回 16/s；`shield` 上线时以 3.2/s 回充；离线倒计时到 0 后重新上线从 0 继续回充。
- `apply_hit(hull_damage, shield_damage, family, source) -> Dictionary`（typed damage）与 `apply_damage(amount, source) -> float`（raw/碰撞/脚本，不走盾型克制并允许溢出）并存；旧调用 `apply_damage` 继续可用。

### 4.3 `RaiderShip`

- `shield_type`、`weapon_family`、`bolt_shield_damage`；`take_hit(hull, shield, family, source) -> Dictionary` 与旧 `take_damage`（raw）并存。
- signal `fired(muzzle_position, direction, hull_damage, shield_damage, family, is_ace)`；玩家命中/敌方命中统一走带盾型倍率的路径。
- `configure_raider` 的数值与第 2.7 节一致；`reset_raider` 重置盾与回充状态。

### 4.4 `Game`

- 删除旧 `missiles/max_missiles` 单库存；改为 `missile_stock: Dictionary`、`selected_missile: StringName = &"javelin"`、`countermeasures: int = 4`、`max_countermeasures: int = 4`。
- `_fire_primary` 不再有自动 lead/目标收敛；新增 `_gun_aim_point(mouse_pos, weapon_spec) -> Vector3`、`_select_weapon(slot_1_to_4)`、`_select_missile(slot_5_to_7)`、`_use_shield_battery()`、`_use_nanobot()`、`_use_countermeasure()`，以及 `_incoming_missiles`、`_update_incoming_missiles`、`_launch_enemy_missile`。
- `_on_raider_fired` 接收新敌弹参数；`_spawn_laser_bolt` 携带 `hull_damage/shield_damage/family` 与寿命（友方=射程/弹速，敌方沿用1.9s）。
- 靠港/重开补满三种导弹、反制、护盾电池、纳米机器人；`get_result_stats` 增加 `shield_batteries_used/nanobots_used/missiles_by_type/countermeasures_used` 可选项（不破坏旧键）。
- `get_result_stats` 保留旧字段 `shots_fired/shots_hit/missiles_fired/pickups_collected/mission_time/credits`，供现有 bot 打印。

### 4.5 HUD / 简报

- 鼠标弧环仍是飞控+炮口共用光标；删除“细白圈机头准星”；提前量用当前炮速；琥珀=没压上，绿色=压上。
- 右上：当前主炮（键+名+基础伤害/耗电）、当前导弹与三弹库存、反制/航时；可将航时/TAB 下移，通知下移避免重叠。
- 左下：盾（盾型/离线重启倒计时）、船体、武器电容、加力、护盾电池/纳米机器人计数。
- 目标框：盾条用盾型色/字，目标盾型 + 弱点提示；船体条保留；显示“护盾离线”时不要显示假的盾值。
- 帮助页和 README 更新：右键主开火、空格辅助、1-4 炮、5-7 导弹、Q、C、F、G；“脉冲只破盾，破盾换高船体伤害炮”。保留对旧“空格机头准星”的错误说明删除。

## 5. 验收计划（实现后逐项填实测）

### 5.1 单元/纯函数

- [x] 护盾倍率表：光子/脉冲对 Positron 1.2、对 Graviton 0.8、Molecular 1.0；粒子对 Graviton 1.2、Molecular 0.8；快子对 Molecular 1.2、Positron 0.8；中立/爆炸/EMP 对全部 1.0。
- [x] 武器目录：四种炮的 hull_damage/shield_damage/refire/power/speed/range 正数；脉冲盾伤远大于船伤；满电容光子净耗电 >0、脉冲约 6.25s 打空。
- [x] `lead_position` 仍正确；纯函数测试证明光标压在目标当前位置时，汇聚点保持在当前位置而不会自动移到 lead；真实弹丸压 lead 命中、偏 200px 脱靶、离轴约24°（旧自动提前量锥外）压目标命中。
- [x] 导弹三类数值/库存正数；Javelin 船伤高、Eraser 盾伤高且船伤近 0、Stalker 追踪角速度最高。

### 5.2 场景/行为回归（真实节点）

- [x] 玩家右键 InputMap 含 MOUSE_BUTTON_RIGHT；Space 仍可辅助；电容在不开火时回充，持续 PULSE 后从不足回充到能继续发射。
- [x] 真实弹丸手动 lead：静止靶光标压提前量，真实炮弹从炮口方向飞向光标世界点并命中；光标移到靶旁 200px 空点，单次齐射后靶的盾/体不下降（无自动瞄准）。
- [x] 目标在机头外约24°（超过旧自动提前量 ±22° 锥）但光标在其 lead 标记上时，真实炮弹仍命中。
- [x] 真实 Raider.take_hit：Positron 盾吃 Photon 的盾伤 ×1.2；Graviton 盾吃 Photon ×0.8 / Particle ×1.2；护盾没破时 hull 不变；125 点盾被多发 Pulse 打破不溢出；shield=0 后 Pulse 只扣1.0船体。
- [x] 玩家 apply_hit：Graviton 对 Particle ×1.2 / Photon ×0.8；离线时护盾不吸伤直接掉 hull；8s 重启计时/回充；Battery 立即回55并上线，数量-1；满盾不扣；Nanobot +35，数量-1，满血不扣；靠港补满所有消耗品/导弹/反制。
- [x] 真实持续开火（PULSE，`_capture_auto_fire` 驱动同一输入通道）使电容降到不足8、弹丸停发；回充后继续；换炮不重置电容。
- [x] 真实导弹：Eraser EMP 对 70 点残余盾 (Graviton) 每发82破盾且船体不损；其后 Javelin 对裸船体60一发送走；库存扣减不串（Eraser 3→2，Javelin 6→5）；靠港补满三类。
- [x] 来袭导弹/C：活敌机发射生成1枚 seeking 弹；C 扣1枚并把 seeking 置 false；无追踪目标时 C 不扣；bot 实测用掉反制1枚。
- [x] 5 架敌机按槽位配置覆盖三盾三炮族；真实敌弹仍能命中并降低玩家盾/船体。
- [x] 保留旧三件套：50Hz 物理 & 刚体基准、A/D 60/50 插值平滑回归、相机 look-ahead、暂停/帮助/失败/重开。
- [x] `tests/playthrough.gd` 自动通关：`victory 5/5, credits 8880, shots 342, hits 250, accuracy 73.1%, time 35.1s`；bot 真实切炮、按当前炮速放光标提前量、F 电池1次、C 反制1次；真实 AI/弹道/护盾/导弹/靠港。

### 5.3 视觉/交付

- [x] Godot 4.7.2 `--import` 日志无错误；v1.1 战斗轮当时 headless 全量测试 **143 项 0 失败**（v1.2 生涯轮全量 **269 项 0 失败**）；60 fps process / 50 Hz 回归通过。
- [x] 重拍 `title/help/flight/combat/pause/victory/dead`（实际抓图 1440×900）并实际看图：帮助页 14 行键位 + 两行提示不重叠；目标盾型/弱点/容量、当前炮与统计、三类弹库存/消耗品计数可读；死亡页“护盾离线 8.0s后重启”正常。
- [x] 重导出 `build/STARFALL.exe`（109,438,352 bytes）；导出版 `--capture-mode=combat` 以 0 退出并产出 1440×900 截图，实际看过是新 HUD；README 已更新并指明未做的 P2。
- [x] 提交 main（`7e66f96`）、打新 annotated tag `v1.1.0`（不移动 `checkpoint-2026-12-18-good-feel` 和 `v1.0.1`）、GitHub Release + `STARFALL.exe`（109,438,352 bytes，asset state `uploaded`）。

## 6. 主要风险

- 光标世界点的深度：若光标射线与相机前向近乎平行/反向，取相机前向点防倒射；目标 lead 在相机后方时 `is_position_behind` 不画标记，按最大700m深度处理。必须用测试/截图盯住子弹方向。
- 敌机与 bot 平衡：新增三盾/能耗/来袭导弹可能拖长通关或把 bot 打死。调平衡只改 `CombatCatalog`/敌弹小表并重跑 bot；不改飞控或偷偷回退自动瞄准。
- HUD 顶部/底部与通知重叠：右下/左上现有信息密集，新增文字需实际截图看实际窗口尺寸（本轮 1440×900，之前也出现过 1440×881）。
- 早期粗心错误：脚本中若仍残留 `game.missiles`、`PLAYER_BOLT_SPEED`、`take_damage(...)` 旧签名调用，import/parse 会抓；必须在整个工程搜索并更新。
- 把“垂直切片对齐”说成“完整复刻”会误导用户；README/交付列边界。
