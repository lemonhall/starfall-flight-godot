# v2.0 星系地基：星图、星域、基地、商品与飞行器

状态：2026-12-18，已实现并验收。目标是把 v1.2.0 的“一星域双基地”扩成可以支撑职业循环的星系列表基础层。**先量级和结构对齐，再谈剩余模拟。**

> v2.1 已补巡航/贸易航道（[travel-design.md](travel-design.md)）；v2.2 已把本页写的“静态市场/库存未做”补成动态库存/价格/周期（[economy-design.md](economy-design.md)）。本页正文保留 v2.0 当时的验收记录，当前全量数字以 README 为准。
>
> v2.7 已把本页的 8星域/32基地扩为 **12星域/48基地**（新增 Frostveil/Lazarus/Mycelia/Zenith 四域16基地，从Abyss后的远端接入；旧8域最短路径/价格不变），详见 [frontier-expansion-design.md](frontier-expansion-design.md)。本页正文的8/32是v2.0历史验收记录。

## 1. 和原作比，这一轮补到哪

原版《Freelancer》(2003) 是完整商业游戏，公开资料/社区攻略常见量级约为 **40 个命名星系、100+ 个可停靠地点、几十种交易商品、几十艘按轻型/重型/极重型战机和货船分类的可购舰船**；有全银河星图、跳跃门、贸易航道、巡航、动态的基地库存/价格、派系和剧情。这里不复制其名称、地图、模型或零售数据表；只对照系统结构。下表的“原版”是量级和机制参照，不是逐项数据审计。

| 系统 | 原版结构 | v1.2.0 我们的状态 | v2.0 本轮 |
| --- | --- | --- | --- |
| 星域 | 约 40 个命名星系，多 House / 边境 / 独立区 | 1 个（Kepler + Helios 同星系） | **8 个**连通星域，全部有独立背景色板、方位和基地/门网络 |
| 星图 | 全银河地图、航线、选中目标、基地信息 | 仅 T 在两个基地间切换 | **`M` 星图**：8 节点星系图、当前/选中/航线高亮、8×4 基地目录与按钮、BFS 航线规划、可达跳跃数 |
| 银河尺度 | 40 星系 / 100+ 基地 | 2 基地 | **8 星域 / 32 基地 / 24 商品 / 21 舰船**；数据驱动，加行即可扩 |
| 基地 | 行星、轨道站、采矿平台、船坞、自由港、研究所等，100+ | 2 个（都是 Relay 中继站模型） | **32 个**：中继站、前哨、农业环、船坞、交易所、轨道城、采矿站、精炼厂、自由港、药研所、研究站、观测所 |
| 星系内导航 | 基地/行星/跳跃门/贸易航道 | 双基地标记 + T | 当前星域全部基地标记、跳跃门环状信标、`T` 轮换当前星域基地、`M` 选远端基地为终点；雷达/罗盘/顶栏统一指向星图航点 |
| 星域间旅行 | 跳跃门、轨道/跳跃点，途中可能遇袭 | 无 | **真实跳跃门**：接近门 140m 按 `E`，走 BFS 规划的门路径，跨界加载新的星域节点、基地、门、背景色板；到达后自动指向终点基地。合同进行中禁止跃迁（防状态串），先交付或放弃 |
| 商品 | 几十种，按基地专业化，买卖价/库存/非法品/扫描 | 6 种，两个固定市场（每基地都全 6 种） | **24 种**，7 个市场画像（home/helios 保留旧价，mining/agri/industrial/hi_tech/luxury/frontier/research 通过倍率生成静态价），每基地只列本地 12–19 种（home 仍 6），每商品至少 3 个基地报价且存在跨基地正价差 |
| 飞船 | 轻型/重型/极重型战斗机、货船、运输船等几十种；不同船体/炮位/货舱/操纵 | 3 艘（同一外观与飞控，只有容量差异） | **21 艘**：轻型战机 4、重型战机 7、货船 8、旗舰 2（轻型/重型/货船/旗舰四类）；价格 0→48,000，真实 `speed_scale`/`turn_scale`、货舱/船体/盾/电容/回充差异；21 套 hull/accent/engine 色板与逐船外观缩放；换船重建程序化机体不影响基准 `mass/inertia` 常量 |
| 声望/派系 | 多派系、任务、警察/海盗行为链 | 3 条（OFA/HELIOS/RAIDERS） | 加第 4 条 **FRONTIER 边疆自由港联盟**；32 基地分配 OFA/HELIOS/FRONTIER 签发方；任务板 profile 由 base.job_profile 决定，新增 frontier 三模板（2100/3000/4000 CR） |
| 存档 | 舰船/装备/任务/声望/位置等 | v1 JSON，双基地 | 保存 `current_system_id`，读档按最近基地恢复所属星域并重建场景；旧 v1.2 档字段保持可读并有默认值 |
| 战斗/飞控 | 原版是另一套 | v1.1 冻结，v1.2 未动 | 武器/盾/电容/导弹/敌方 AI/相机/50Hz 物理未改；Kestrel 基准倍率=1.0。非 Kestrel 仅用船表的航速/转向倍率体现船型，不改命中表 |

**结论：**基础“星图 + 足够大的宇宙 + 多基地 + 多商品 + 多飞行器”已经从 1 星系/2 基地/6 商品/3 船扩到 8/32/24/21，是原版结构的可扩展竖切；数量仍低于原版全量，剩余差距明确列在 §5，不冒充 1:1。

## 2. 宇宙数据（`scripts/core/universe_catalog.gd`）

- `SYSTEM_ORDER` 8 个：kepler 开普勒、meridian 子午、verdant 苍翠、halcyon 翠鸟、ember 余烬、cinder 灰烬边疆、aurora 极光、abyss 深渊。
- `SYSTEMS[id]`：`title/code/description/faction/map_pos/neighbors` + 背景色板 `sky_deep/sky_zenith/nebula_teal/nebula_violet/planet_low/planet_high/planet_atmo/sun_color`。切星域时实际写入 `space_sky.gdshader` 与 `planet.gdshader` 的 uniform，并改太阳灯颜色；不是只换 UI 字符串。
- 门图（对称）：
  - kepler ↔ meridian, verdant
  - meridian ↔ halcyon, ember
  - verdant ↔ halcyon, cinder
  - halcyon ↔ aurora, ember
  - ember ↔ abyss
  - cinder ↔ aurora, abyss
  - aurora ↔ abyss
  - `UniverseCatalog.find_route(from,to)` 是 BFS，返回 `[from,...,to]`；`gates_for_system(id)` 根据星图方向生成本地 3D 门坐标（门环半径约 780–844m，检查可达且不会与 ≤660m 的基地生成环重叠）。
- `_BASE_ROWS` 32 行：id、中文名、英文 code、所属星域、签发 faction、任务 profile、市场 profile、基地 kind。Kepler-7(-155,42,-125) 与 Helios(520,95,-620) 保留 v1.2 坐标；其它基地由确定性角度/半径/高度公式生成（不依赖运行时随机，不写存档），scale 0.72–0.97。每星域恰好 4 基地。
- `COMMODITY_ORDER` 24 种：水、口粮、药品、舰船零件、奢侈品、轻武器、氧气、氢燃料、纺织品、工程机械、工业材料、采矿设备、引擎总成、光电元件、机器人、超导材料、烟草、钻石、黄金、白银、铀矿、碳氢化合物、异星遗物、仿制软件。每种有 `name/code/description/base/category`。
- 市场：`HOME_MARKETS` 保留 v1.2 两个基地的精确6商品价；其他基地用 `_PROFILES` 乘 `base` 后生成买卖价（buy=round(base×mult×1.14), sell=round(buy×0.82)）。本地 `MARKETS[base]` 只含 profile 列出的货，`CareerCatalog.market_items(base)` 是唯一 UI 列表来源。所有商品在 ≥3 基地挂牌，有跨基地正价差；旧 home 路线（Kepler 买水14→Helios 卖38；Helios 买零件50→Kepler 卖62）不变。
- `CareerCatalog.STATION_ORDER/STATIONS/MARKETS/COMMODITY_ORDER/COMMODITIES` 仍是旧名字，现在指向 UniverseCatalog 的表；旧接口 `station_title/code/market_price/commodity_name/make_offers` 保持。

## 3. 运行时：切换星域与星图

### 3.1 场景与存档

- `Game._build_environment` 创建环境/行星/小行星后，调 `_load_system_nodes("kepler")` 建当前星域节点。
- `_load_system_nodes(system_id)`：释放旧基地 + 旧 JumpGate 节点，清空 `_station_nodes`/`stations`/`gates`，按 `UniverseCatalog.bases_in_system(system_id)` 建 4 个 `RelayStation`（用 base.position/rotation/scale）；按 `gates_for_system()` 建 `JumpGate`（程序化门环 + 门灯，target_system_id）；更新 `station`/`helios_station` 兼容别名（home 有效，其他星域 `station`=本星域首基地、helios_station=null）；写背景 uniform。
- `get_current_bases()` 返回当前星域的 `{id,node,spec}` 列表；`get_station_by_id(id)` 只解析当前已加载基地节点。`request_dock()` 用 `_station_nodes` 反查真实 base id（修复旧的两基地三元判断，否则远端基地会误判）。
- `Game.current_system_id` 启动/新航程=kepler；`_enter_base(station_id)` 先 `_ensure_system(system_for_station(station_id))`，`_load_career` 根据 `last_station_id` 恢复当前星域并重建场景。`save_career` 写 `current_system_id`；读档清空临时 `travel_route`。
- 基地市场/任务/装备/升级/换船动作全部在远端基地照常工作，因为 base_id→STATIONS/system 是数据驱动；BaseMenu 标题加系统 code。

### 3.2 星图 `M` 与航线

- 新 `scripts/ui/star_map.gd`（`class_name StarMap`, CanvasLayer 21）：1320×790 程序化面板；左侧星图画布画门图边 + 8 个可点击系统按钮（当前青/选中琥珀/其它灰蓝）；右侧选中星域详情、邻接、控制势力、基地列表和“规划航线/飞往/设导航”；底部航线摘要与状态。
- `Game.open_star_map()`：state `playing` 或 `docked` 可开；保存 `_map_return_state`；进入 `state="star_map"`，冻结飞行 controls、camera off、关 HUD 飞行绘制；docked 则隐藏 BaseMenu。`close_star_map()` 恢复原态；从 BaseMenu 侧栏“星图导航 [M]”也能进。`M`/`Esc` 关闭。
- `plan_route_to_system(target, destination_base_id="")`：当前星域则直接把目的基地设 `nav_station_id`；跨星域用 BFS，保存 `travel_route=[current,...,target]` 与 `travel_destination_base_id`。`get_route_summary` → `A → B → C · N 次跃迁`。`get_nav_target_info()` 在航线中返回下一门的三维位置/标题；否则返回当前星域目标基地。
- `HudView`：基地标记只遍历当前星域；新增门标记（所有门小圆环，选中下一门为琥珀+文字+距离）；雷达/罗盘/顶栏统一用 `get_nav_target_info`；底部提示靠港或跃迁（140m）；帮助加入 `M`，`T` 改为当前星域轮换/取消跨星域航线。
- `StarMap` 截图验收：8 节点、选中 Aurora、Kepler→Meridian→Halcyon→Aurora 琥珀路线、右侧 4 个基地与可用按钮、底部“3 次跃迁”均实际显示。

### 3.3 跳跃门旅行

- `gates` 运行时字典数组 `{node, position, target_system_id}`；`JumpGate` 是新程序化节点（外环 torus17/21.5、内环、通量环、8支杆、4信标、点光；颜色按门序号变化）。
- `_gate_in_range()`：140m 内；`request_jump()` 要求 state playing、alive、**active_mission 为空**。合同进行中提示先交付/放弃。`interact()` 优先基地92m靠港，其次门140m跃迁，否则提示。
- `_perform_jump(gate)`：记 previous/target；推进/清空航路；`_clear_transients`；`kills/kill_goal=0`；`_load_system_nodes(target)`；按目标星域中返回 previous 的门，把玩家放在 `gate_pos - normalized(gate_pos)*230m`（门内230m）；`player.prepare_sortie()`、`camera_rig.snap()`、mouse capture；最终到达有终点基地则 `nav_station_id=destination_base`，否则本星域首基地；清航路；提示“跃迁完成 // 抵达 星域 · 导航 基地”。船/货/升级/声望/信用点都保留（只冻结合同，不丢职业）。
- 测试真实 3 次跃迁 kepler→meridian→halcyon→aurora：逐跳验证 current_system、节点属于目标星域、4基地+门数匹配、到达点在返回门230m、最终 nav=aurora_resort、船与货保留。

## 4. 飞行器目录与换装

- `CareerCatalog.SHIPS` 21 项，按 `SHIP_ORDER` 价格升序：
  - 轻型：Kestrel-IX(0), Swift-Arrow(2400), Talon-III(4600), Hermes-R(17600)。
  - 重型：Peregrine-II(6800), Warden(9800), Raptor-X(13800), Tempest-ER(16500), Lancer(21500), Nova-Ark(27000), Specter(38000)。
  - 货船：Mule(8800), Clydesdale(11000), Courier(12500), Prospector(14800), Packhorse(18500), Caravan(20500), Hauler(25000), Leviathan(32500)。
  - 旗舰：Aegis(30500), Eidolon(48000)。
  - 共 21 艘（实际 classes：轻型战机、重型战机、货船、旗舰）。
- 字段：`name/role/class/manufacturer/description/hull/shield/power/shield_regen/power_regen/cargo/price/trade_in/speed_scale/turn_scale/visual_scale` + `hull_color/hull_light_color/hull_dark_color/accent_color/engine_color`。旧三艘 stats/price/trade_in 保留。旗舰不是新操控层，而是高容量高价格顶阶。
- `compute_fit` 加 `ship_id/speed_scale/turn_scale`；`PlayerShip.speed_scale/handling_scale` 在 `_physics_process` 乘施力/力矩（Kestrel=1.0 完全等于旧飞控）。`mass=100`、`inertia=ShipDynamics.INERTIA_TENSOR`、质心/阻尼不变。
- `ShipBuilder.build_player_ship(ship_id)` 用船表色板建同一鲨鱼式低模，`root.scale=visual_scale`（0.84–1.55）；`PlayerShip.apply_fit` 在船 id 变更时 `_rebuild_visual`: 清尾迹/旧视觉→建新视觉→重新绑定引擎光/尾迹/光照；换船/读档能看见不同尺寸与配色。
- Ship Dealer 现在列 21 艘，显示 class/role/hull/shield/power/regen/cargo/航速/转向/制造商/折价/换购价；旧船 trade_in 抵价，买更便宜船返还差额（`net_cost=target.price-current.trade_in` 可为负）。
- 实际购买验证：Swift-Arrow→speed1.20/turn1.20/visual0.84/cargo15；Hermes-R→1.25/1.18/0.95/25；Clydesdale→0.88/0.82/1.28/70；并断言 mass/inertia 基线未重写。

## 5. 明确仍是下一层（不是这一轮已完成）

- **星域数量仍低于原版全量**：现在 8 星域/32 基地，原版约 40/100+；数据表可继续加系统/基地，但需要更多手工命名、平衡与布局，不声称全地图复刻。
- 没有贸易航道（trade lane 自动加速带）、巡航引擎/自动驾驶、engine-kill/惯性漂移、行星/基地内部场景、跳跃动画（当前是到达后瞬间加载 + 新门入口）。
- 没有随机遭遇护航/商船、动态供需/库存、违禁品扫描、派系间外交连带、警察执法；24 商品是静态价格切片。
- 飞船 21 艘共享同一程序化基础外形，仅色板+比例+容量/操控倍率不同；没有逐船独立模型、武器硬点装卸、逐炮买卖、炮塔视角。原版每船外观/炮位/操控都不同，这里仍是简化但有真实数值/视觉差异。
- 派系仍为4条声望，不包含原版所有 House/犯罪组织/公司；32 基地只按 OFA/HELIOS/FRONTIER 三签发方分任务 profile，没有每基地独立合同对白/角色。
- 战斗规则冻结在 v1.1；星域间旅行当前不影响战斗（合同进行中禁止跃迁），后续若要“途中遇袭”需要新的遭遇状态机。

## 6. 验收

- 纯函数：8 星域/32 基地（每星域4）/24 商品/21 舰船；每个商品≥3基地报价、buy>sell、至少一条跨基地正价差；home 保留旧价；全基地有≥6 本地商品；所有星域通过真实门边对称连通；21艘价格升序、四类舰船、有速度/转向/外观倍率；offer 模板所有基地3个合法（CLEAR/RECOVERY/ASSASSINATE）。
- 运行：新航程 Kepler 4基地+2门；active mission 禁止跃迁；星图打开冻结 controls、8按钮、BFS 路线 `[kepler,meridian,halcyon,aurora]`；3 次真实 request_jump 逐跳检查；到 Aurora 4基地+3门、目标 aurora_resort；靠港真实 base id；远端基地买本地奢侈品、卖价差；远端存档/读档保持 Aurora/基地/credits/cargo；Swift/Hermes/Clydesdale 换船后倍率/外观/容量正确；离开远端基地回 Aurora。
- 全量：**1036 passed, 0 failed**；自动通关 intro 仍 `victory kills=3/3 credits=2900 shots=138 hits=115 accuracy=83.3% time=37.9s`（飞控/战斗未改）。截图 14 张（1440×900，见 README）新增 `starmap`、`gate`、`base-trade-aurora` 并逐张查看。
- 本地导出 `build\STARFALL.exe`（**109,540,248 bytes**）实际运行 `--capture-mode=combat` 退出0，产出1440×900新 HUD 截图（可见新增门环/门标记）；**按用户要求 exe 不上传 GitHub、不建 v2.0.0 GitHub Release**，只推 main + annotated tag `v2.0.0`；旧 tags/releases（v1.1.0/v1.0.1/checkpoint 与 v1.2.0 tag）保持不动。
