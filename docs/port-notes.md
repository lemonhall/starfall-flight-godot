# 移植笔记

上游：`brihernandez/FreelancerFlightExample`，commit `29431d6`（2026-12-18 拉取），MIT，Unity 2017.3.1f1。目标：Godot 4.7.2，Forward+。

## 对照表

| Unity 原文件 / 数据 | Godot 对应 | 说明 |
| --- | --- | --- |
| `Scripts/Ship/ShipInput.cs` | `scripts/core/flight_model.gd` | 鼠标投影追点、双通道姿态指令、坡度、油门/滚轮/横移；纯函数形态便于无头测试 |
| `Scripts/Ship/Ship.cs` | `scripts/ship/player_ship.gd` | 把飞行输入施加到真实 `RigidBody3D` |
| `Scripts/Ship/ShipPhysics.cs` | `scripts/core/ship_dynamics.gd`、`scripts/ship/player_ship.gd` 的力/力矩段 | 直接采用原始力、力矩、质量、线/角阻尼；Godot 无内建阻尼，手动每步复现 Unity `1/(1+drag·dt)` |
| `Scripts/Camera/CameraRig.cs` | `scripts/camera/flight_camera_rig.gd` | 水平/俯仰跟随、相机 look-ahead 机架、查看前方一点 |
| `Scripts/Camera/SimpleCameraRig.cs` | `flight_camera_rig.gd` 的 `snap()` / 基座跟随 | 机架只继承机头的 pitch/yaw，不跟 roll |
| `Scripts/Utils/SmoothDamp.cs` | `flight_camera_rig.gd` 的 `1 - exp(-smoothSpeed * dt)` | 与源码相同的指数 Slerp |
| `Scripts/UI/SpeedUI.cs`, `InputUI.cs`, `BoresightCrosshair.cs`, `MouseCrosshairUI.cs` | `scripts/ui/hud_view.gd` | 速度/油门读数、机头与鼠标准星等，一并扩展成矢量 HUD |
| `RandomAreaSpawner/RandomAreaSpawner.cs` | `scripts/world/asteroid_field.gd` | 保留随机散布思路；改成固定种子 + 手工主构图 + 解析球碰撞 |
| `Content/Prefabs/PlayerShip.prefab` 参数 | `scripts/ship/player_ship.gd`、`scripts/core/flight_model.gd` | 见下 |

## 飞行控制律

上游 `PlayerShip.prefab` 实例覆盖后的值为：

- `bankLimit = 35`
- `pitchSensitivity = 2`、`yawSensitivity = 2`
- `rollSensitivity = 1`

源码（类默认值 2.5 被预制体覆盖为 2）：

1. 鼠标在屏幕上的位置经相机投影到前方 1000 单位的航点。
2. 把该航点变换到 ship local；local x 产生 yaw（clamp 到 [-1,1]），local y 产生 pitch。Godot 的 `-Z` 是前方，因此这里的符号约定是：正 yaw 向右、正 roll 向右；写入局部力矩时分别对应 `-Y`、`-Z`。
3. 坡度：`bankInfluence = clamp((mouseX - w/2)/(w/2), -1, 1) * throttle`，目标坡度角 = `bankInfluence * 35°`。当前坡度是“从相机 up 到 ship up、绕 ship forward 的带符号角”。`error = target - current`，`roll = clamp(errorDeg * 0.1, -1, 1) * rollSensitivity`。怠速时目标坡度为 0，所以机头还能 yaw、机身却会自动回平。
4. 油门：W 的目标是 1，S 的目标是0，`move_toward` 速度每秒 0.5；滚轮增量直接加并 clamp 到 [0,1]（Godot 每个 wheel notch 记 +0.1，对应 Unity 的 `Mouse ScrollWheel`）。
5. A/D 经 InputManager 的 Button 轴平滑（gravity 3、sensitivity 3、snap）后给 local X 的横移指令；按住约 0.33 s 到满偏，松开约 0.33 s 回零。

主要来源：上游 `ShipInput.cs:50-142`。相机来源 `CameraRig.cs:41-90`。

## 相机

全程只有一台 `Camera3D`，挂在 `FlightCameraRig → LookAheadRig` 下。

- `global_position` 每帧贴住飞船；`global_basis.y` 只从机头 forward 重建 yaw/pitch 分量，再以指数 Slerp 跟随，因此不会跟随机身滚转。这就是为什么同样 35° 的 bank 在画面上看得出来。
- 鼠标归一化到 [-1,1]，水平 look-ahead 5°，鼠标上方最大 10°、下方最大 2°（采用 `ComplexCameraRig.prefab` 的 5/2/10，不是脚本类默认 15/5/15）。
- 相机本地偏移 `(0, 6.73, 26.42)`：Y、距离取上游场景覆盖后的 `(0, 6.73, -26.42)`，Z 翻到 Godot forward = -Z 一侧。FOV 60、near 1、far 10000 与 prefab 一致。
- look-ahead 的 yaw 在 Godot 中取正号、pitch 取正号；照抄 Unity 的 yaw 负号会让镜头与鼠标方向相反。回归测试直接投影飞船屏幕坐标检查“鼠标右移 → 相机在飞船右侧、飞船在画面左移”。
- 相机每帧看向舰首正前方 100 单位处，up 取 look-ahead 机架自身的 up。源码见 `CameraRig.cs:84-89`。

## 物理参数：改用上游刚体语义

上游 `PlayerShip.prefab`：`Rigidbody` 质量 100、重力关、Unity 旧版 Drag 2 / Angular Drag 5；`ShipPhysics`：`linearForce=(100,100,200)`、`angularForce=(100,100,100)`、`forceMultiplier=100`、`reverseMultiplier=1`。

第一次移植把 2/5 的阻尼和手选角速度当成了“差不多”，这是手感发木、镜头反甩的主要原因，现已整体撤回。本轮按 prefab + 碰撞体完整恢复：

- `ProjectSettings` 物理频率是 **50 Hz**，对应 `TimeManager.asset` 的 Fixed Timestep 0.02。
- 质量 100、重力 0；Godot 内建 `linear_damp` / `angular_damp` 置 0。`PlayerShip` 每步先给当前速度乘 `r=1/(1+D·dt)`，并给本步力/力矩也乘 `r`；Godot 再积分后等价于 Unity 的 `v'=(v+F/m·dt)/(1+D·dt)`。
- 质量 100 + 原始线性力 → 满油门前向稳态 100 m/s、横移稳态 50 m/s。
- 七个原始 Collider（5 Cube + 2 Capsule）按体积分质量；数值积分得体轴惯量 `(Ixx,Iyy,Izz)=(769.8,1131.3,412.7) kg·m²`、质心 `(0,-0.012,+1.288)`（Godot 坐标）。原始 `angularForce*100` 下满杆稳态为 pitch 2.60 / yaw 1.77 / roll 4.85 rad/s。
- 新增加力层 = 1.9 倍前进推力；终端 190 m/s。它是游戏层，不属于上游。
- 上游初始 throttle=0，任务也从 0 开始，按住 W 后按 0.5/s 拉满；稳定飞行要求 0.33 s 的 A/D 轴平滑也一并补上。

完整推导、惯量分项和第一版错误对照见 [upstream-flight-analysis.md](upstream-flight-analysis.md)。

## 新增的游戏层

上游只是飞行示例，因此下面全是本项目新增：

- 战斗（v1.1.0 已按 Freelancer 2003 系统结构重做，详见 [combat-design.md](combat-design.md)）：光标即炮口汇聚点、手动提前量、右键开火、1–4 四炮组、三盾 ±20% 克制、真实武器电容、护盾离线/重启、护盾电池/纳米机器人、5–7 三类导弹、C 反制、活敌机的来袭导弹、按槽位不同的敌机盾/炮配装。飞控/镜头/50Hz 刚体不是这一层，保持 v1.0.1 冻结。
- 掠夺者 AI：径向槽位绕飞、追点 Slerp、310 m 内点射、伤害与击毁信号。
- 合同闭环：5 目标（4 普通 + 1 头目）、打捞核心、信用点、结算与失败/重开。
- HUD / 菜单 / 中文简报：完全矢量绘制；字体取系统 `Microsoft YaHei UI` / `Bahnschrift`，不打包微软字体文件。
- 程序化视觉：`ship_builder.gd`、`mesh_kit.gd`、`asteroid_field.gd`、`relay_station.gd`，天空和行星是 `shaders/` 内的程序化着色器。
- 速度感：`engine_trails.gd` 复现原版双 TrailRenderer 的 2 秒白色带状尾迹（宽度 0.517→1 ×2、alpha 0→0.549→0）。
- 声音：`audio_director.gd` 在启动时把正弦/噪声/包络合成 `AudioStreamWAV`，包括引擎循环与 8 秒氛围音乐 loop。

## 验证与已知边界

- `tests/run_tests.gd` 是可重复的断言测试，覆盖纯数学和真实场景；`tests/playthrough.gd` 是使用真实控制、AI 和弹道的无头自动通关。v2.12.0 当前结果：单元 + 场景 **1877 项全过**；自动通关（intro 3 机）`victory`，3/3击毁，2900 CR，shots 136 / hits 115 / accuracy 84.6%，37.5 秒航时，wall_frames1876。v2.11通缉轮1782、v2.10武器Mk轮1765、v2.9舰体轮1729、v2.8终局轮1698、v2.7扩容轮1668、v2.6炮塔轮1292、v2.5硬点轮1249、v2.4活世界轮1194、v2.3任务轮1168、v2.2经济轮1086、v2.1旅行轮1057、v2.0星系轮1036、v1.2生涯轮269项。
- 战斗回归覆盖：三种盾型对 Photon/Particle/Pulse 的 ±20% 现实节点伤害、护盾不溢出船体、Pulse 船伤1.0、125点盾被多发 Pulse 打破、玩家护盾离线后直伤船体、8s 重启、F电池+55/上线、G纳米机器人+35、满值不浪费、PULSE 持续32/s耗电（净16/s）约6.25s打空后停火/回充/换炮不重置、压手动 lead 命中、光标偏200px不中、24°离轴目标光标汇聚命中、Eraser EMP破盾不伤船后Javelin击杀、库存不串、来袭导弹丢失制导/无目标不扣（v1.1当时靠港补满，v1.2改为装备商付费补给/维修）。细节与实测数字在 [combat-design.md](combat-design.md)。
- `run_tests.ps1` 走 `tools/run_godot.ps1` 超时安全启动器：每一步 stdout/stderr 落盘，脚本退出后检查 `.log` 与 `.log.err` 中的 `ERROR|Parse Error|SCRIPT ERROR`。参数顺序固定为引擎参数（`--headless --fixed-fps 60 --script ...`）在 `--` 前，游戏参数在 `--` 后。默认用 60 fps 的 process 配 50 Hz 物理，覆盖渲染/物理拍频。
- 截图通过 `-- --capture=<png> --capture-mode=<title|help|flight|combat|pause|victory|dead>` 生成；`combat` 模式会把场景摆到进近航道以稳定构图，不会改变正常游玩流程。
- 仅支持键鼠；未做手柄映射。中文依赖系统字体回退，非 Windows 平台如缺字体需要换成自己的字体资源。
- 上游许可证的 “not sold on Unity Asset Store” 条款已保留在 `THIRD_PARTY_NOTICES.md`。本项目未打包任何上游二进制资产。
- 最终使用 `E:\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe`；它的 `editor_data\export_templates\4.7.2.stable` 自带 Windows 模板。`build/STARFALL.exe` 用这个 console exe 导出，实际启动后以 0 退出并产出 `--capture-mode=combat` 截图；没有再把 4.6 模板的产物当作交付物。
- 导出 exe 在重定向 stdio 跑自动截图时仍会打几条 `user://logs` / 根证书读取告警（无视觉或玩法影响，退出码 0、截图成功），通过资源管理器双击没有控制台窗口。源工程和自动测试没有这些告警。
- 流程教训来自 `godot-game-dev` SKILL（原名 `godot-procedural-arpg`）：别用没有超时的直连管道；引擎参数和游戏参数必须分清 `--` 边界；每次改动补“import/解析日志干净 + 全量自动测试 + 截图实际看”三套证据，并先确认目标 Godot 版本。
- 手感回归指标已固化在测试里：力/力矩/50 Hz/稳态速度/角速度/旧版阻尼因子/横移轴平滑；真实 RigidBody3D 4 秒满油门实测约 99.4 m/s、1 秒滑行后约 14.0 m/s；相机 look-ahead 的两个方向用屏幕投影实测。

## 渲染平滑：A/D 横移时“只有自己的飞船在抽”

原因不是 A/D 输入或机体模型，而是 **50 Hz 物理步进与 60+ fps 渲染的相位差**：

- `PlayerShip` 是 Rigidbody3D，位置在物理 tick 更新。第一版的相机在 `_process` 读取未经插值的 `ship.global_position`，飞船网格却由渲染器用新一步的物理姿态绘制。没有物理 tick 的渲染帧里，相机“追上”新位置而船没动；下一帧船又跨一步。于是飞船相对镜头左右来回跳。
- 概率上每 6 个 60 fps 渲染帧会撞上一次 50 Hz tick（60/50=1.2）。数值探针在 60 fps / 50 Hz 下看到 ship screen x 在无 tick 帧回跳 −4.6、−9、−13、−17、−21 px，下一帧又弹回。前景小行星和尾迹也在动，所以它看起来像“只有自己的船卡帧”。
- 修复：打开 `physics/common/physics_interpolation=true`。`FlightCameraRig` 的 `_process` 从 `ship.get_global_transform_interpolated().origin/basis` 取和渲染器同一份插值姿态；相机 rig 自己标 `PHYSICS_INTERPOLATION_MODE_OFF`，避免二次插值。`EngineTrails` 同样采样这个插值变换。
- 由 `_process` 驱动的转子、拾取物、爆炸 blob 都标 OFF；机体微振动从 `_process` 挪到 `_physics_process`，跟随身体一起被插值。子弹、导弹、敌机是在 `_physics_process`/物理步移动，自动享受插值。
- 回归测量：修复后同一 60/50 环境下横移 42 帧，飞船屏幕 x 二阶差分最大 **0.187 px**（阈值 1.5 px；未修时几十 px）。该断言固化在 `tests/run_tests.gd`，并由 `run_tests.ps1` 以 `--fixed-fps 60` 运行，防止以后把 `get_global_transform_interpolated()` 或物理插值开关弄丢。

## 战斗对齐（v1.1.0）

详见独立设计文档 [combat-design.md](combat-design.md)。关键结论：

- 原版《Freelancer》的核心是**鼠标光标即炮口汇聚点**，不是机头准星自动提前量。v1.1.0 删除了“选中目标在机头前时自动 lead”的旧逻辑；每个炮口朝光标射线在目标平面上的世界点汇聚，HUD 的琥珀菱形只是按当前炮速算出的信息标记，压上去才变绿。离轴目标也能打（实测 24°，超过旧自动提前量 ±22° 锥）。
- 武器只是结构照原作：四炮组（PHOTON/PULSE/PARTICLE/TACHYON）的射速、船体/护盾伤害、耗电、弹速、射程分开；PULSE 是16盾/1船体的破盾炮，三盾对盾伤害 ±20%（1.2 / 0.8 / 1.0，原始 weaponmoddb 的 ±20% 结构）。数值是为了 100 刻度短任务归一化的本作数据，不是原版原始整数。
- 电容不再是摆设：双联 PULSE 毛耗32/s、回充16/s，满100连续开火约6.25s打空并停止，回充后恢复；换炮不重置。旧数据耗17.4/s回18/s几乎无限。
- 护盾在线持续回充3.2/s；打空后离线8s才重启（短任务压缩，原作经典值45s）；F护盾电池立即+55并上线，最多5枚；G纳米机器人+35船体，最多5枚。v1.1 靠港补满；**v1.2 已改为装备商付费购买/维修**（见下节）。
- 导弹三家族：Javelin 标准（有限追踪/高船伤/6枚）、Eraser EMP（破盾/3枚）、Stalker 追踪（高追踪高速低伤害/4枚）；独立库存、Q发射、5/6/7选择、C反制（使260m内来袭导弹丢失制导，4枚）。活敌机约22s间隔发射来袭导弹；测试与bot都实际使用C。
- 敌机按槽位有不同盾型/炮族：三个盾族、三个炮族全部覆盖；普通船体180，盾90/125/90（正电子/引力/分子），头目分子盾170/船体450。首轮过脆（12.7s清场），调耐久后 bot 35.1s通关，反制1/电池1实际进入战斗。
- HUD：右上当前炮与基础数值、当前导弹/三弹库存/反制/航时；左下盾型/离线倒计时/船体/电容/加力/F-G计数；目标框盾型、弱点、容量；帮助14行新键位。已拍 1440×900 七图逐张看过。
- 未做（P2，不冒充原作）：商店/换船/挂点装卸、1–10级武器分组同时开火、炮塔视角、engine-kill/巡航/漂移、货舱/牵引/装备掉落、派系声望/剧情链。飞控/相机/50Hz 刚体未动。

## 生涯/基地经济（v1.2.0）

完整对照、数值、测试清单在 [career-design.md](career-design.md)。实施结果：

- 开场5机改为3机 intro（CLEAR slots0,1,2，reward1700）；其它合同从基地酒吧任务板接。只改职业/任务配置，**战斗规则、武器表与飞控未改**。
- 新增第二基地 Helios（`(520,95,-620)`，复用 RelayStation 模型0.74缩放）；两站均92m靠港。HUD 两站标记、导航点 `T`、雷达/罗盘指向导航点。
- 基地五区 `BaseMenu`：Bar/Job Board、Commodity Trader、Equipment Dealer、Ship Dealer、Launch Pad；全矢量程序化UI、鼠标按钮、状态反馈。`state=="docked"` 冻结飞控；ESC/离港回 playing。
- 贸易：6商品×2静态市场（水 Kepler买14→Helios卖38；零件 Helios买50→Kepler卖62）；货舱20起，每件1格；买卖1/5件按钮；钱/舱位不足拒绝；利润与拒绝路径有断言。
- 装备/船商：5升级（装甲+30 hull、盾MkII +35cap/+0.8regen、MkIII +45/+1.2且需MkII、电容+25/+2、货舱+20）；三船（Kestrel base、Peregrine 6800/旧折1500、Clydesdale11000/旧折3500，trade-in可抵/返还），换船改变 `max_hull/max_shield/max_weapon_energy/power_regen/cargo_capacity`，不改 mass/inertia/飞控常数。
- 靠港不再免费回满：维修 `ceil(2*missing hull)`；6补给（护盾电池140、纳米机器人180、反制80、Javelin180、Eraser300、Stalker240）逐项买，有上限。基地修船/升级/换船回满对应资源但不白送消耗品。
- 三类真实任务：CLEAR（杀3）、ASSASSINATE（仅目标槽位推进；护航不算）、RECOVERY（杀target→blackbox掉落→B牵引→回签发基地）；每基地3模板按job_serial轮换，错基地不结算，离港重启进度0；放弃-0.06声望，失败-0.12，完成+issuer任务rep、掠夺者-0.02；低于-0.25任务板关闭，500CR贿赂+0.15恢复。
- 掉落变为货物：击杀不再直接加CR；掉随机商品或任务黑匣；B牵引220m内由近及远，货舱满提示/部分收；黑匣不能卖、交付消耗。`get_result_stats`带reward/title，结果面板动态显示。
- 自动存档：每基地操作/离港/完成/死亡后写 `user://starfall_career.json`（credits/cargo/ship/upgrades/consumables/stock/reputation/job_serial/missions_completed/last_station/active_mission/hull）。标题有档ENTER继续到最近基地，N新航程；测试用独立临时路径并关闭默认存档写入；capture模式禁写。
- 死亡：保留船/升级/CR，清空cargo与任务、issuer-0.12；回last_station基地，hull/shield恢复，消耗品与导弹不补。
- 验证：`run_tests.ps1` 269 assertions 0 fail；intro bot victory 3/3 2900 CR 138 shots/115 hits 83.3% 37.9s；11张1440×900截图（7张旧界面重拍 + base-bar/base-trade/base-equipment/base-ship）实际查看；base/trade/equipment/ship capture均exit0。本地导出exe冒烟；按用户要求**不上传exe到GitHub、不建v1.2.0 Release**，只推源码/文档/tag。
- P3未做：完整星图/多星系/jump gate/贸易航道/自动驾驶、武器硬点装卸/炮塔/engine-kill/巡航、剩余任务类型（Capture Prisoner/Destroy Loot/Kill Station）、动态经济/NPC商船/警察扫描/剧情/多人。明确不声称完整复刻。

## 星系地基（v2.0.0）

原始对照、量级、拓扑与未做项在 [galaxy-design.md](galaxy-design.md)。实现摘要：

- `UniverseCatalog`：8星域（kepler/meridian/verdant/halcyon/ember/cinder/aurora/abyss）、32基地（每星域4）、24商品、7市场profile；`SYSTEMS`含独立天空/行星/太阳色板与 `map_pos`、门邻接；BFS `find_route`；`gates_for_system`按星图方向生成向外门坐标。`CareerCatalog`的旧 STATION_ORDER/STATIONS/MARKETS/COMMODITY_ORDER/COMMODITIES 变静态代理，旧 home 精确价保留。
- `_load_system_nodes(system_id)`：释放旧基地/门，重建当前星域4 RelayStation + 对应 JumpGate；背景 shader uniform/太阳灯色随星域改；`current_system_id`在基地、档与跃迁时维护。`request_dock`按`_station_nodes`反查真实 base id（修掉旧双基地三元判断）。
- `M`星图 `StarMap`（新CanvasLayer21）；8可点击节点、当前/选中/路线高亮、选中域详情与4基地按钮（设导航/飞往）、航线按钮、底部航线摘要；从docked打开会暂时隐藏BaseMenu，关闭恢复；进入state `star_map`，控制冻结。
- `request_jump`：140m门内、无active mission；`_perform_jump`切星域、清流星域转场、放玩家在返回门内230m、重建船姿态、航线推进、最终指向目的基地。active mission禁止门跳。`interact`先基地92m再门140m。
- `HudView`基地标记只遍历当前星域；新增 JumpGate 程序化环/门标、下一门琥珀高亮；罗盘/雷达/顶栏用 get_nav_target_info；T只轮换本星域基地/取消跨星域航线；help加M、E口径更新。标题 manifest 改8星域/32基地/21舰船。
- 船：21艘（轻型4/重型7/货船8/旗舰2），色板/visual_scale/价格/hull/shield/power/regen/cargo/speed_scale/turn_scale；旧3艘id/stat/price保留，新增18。`compute_fit`带 ship_id/speed_scale/turn_scale；`PlayerShip`施力/力矩乘倍率（Kestrel旧基线=1）；`ShipBuilder.build_player_ship(ship_id)`用色板与比例；`PlayerShip._rebuild_visual`换船/读档重绑视觉尾迹。
- 任务：加FRONTIER第4声望与frontier三模板；make_offers按基地 job_profile 并替换 brief 的{station}为当前基地名；花店/装备/船商全基地；货舱掉落池扩到14商品+ace钻石。
- 远端基地与存档：`save_career`存current_system_id，`_load_career`按last_station所属星域恢复并重建，清临时航路；飞船/货/升级/声望/信用点跨星域保留。
- 验证：1036 asserts 0 fail；3次真实跃迁路径、起点/落点/门数/基地/导航；远端Aurora Resort靠港/奢侈品购买/17商品/读档；Swift→Hermes→Clydesdale真实倍率/外观/容量检查；14张截图（新增 starmap/gate/base-trade-aurora，旧11重拍）。本地导出 exe 冒烟；**exe不上传GitHub、无v2.0.0 Release**，只推 main+tag v2.0.0（沿用用户要求）。
- 仍缺（下一层）：全量40+/100+规模、贸易航道/巡航/自动驾驶、动态经济/库存、违禁品扫描、独立船模/硬点/炮塔、剩余任务类型/派系/剧情/多人；数量对照与差距写 galaxy-design §1/§5。

## 旅行补完（v2.1.0）

详细对照/未做见 [travel-design.md](travel-design.md)，逐轮复盘见 [alignment-review.md](alignment-review.md)：

- `X`巡航：PlayerShip新cruise_enabled/cruise_blend/lane_tangent/lane_boost；force×lerp(1,4,blend)，1.6s spool；不与Shift加力叠加；主炮和导弹在Game入口离线提示；apply_damage(>0)、set_controls_active(false)、reset/prepare/repair取消；HUD速度面板显示 `巡航 CRUISE ×N.N`。正常Kestrel基线1.0未改。
- 每星域闭环贸易航道：`UniverseCatalog.trade_lane_for_system` 用4基地生成四段二次Bezier，每段3个程序化环→12环、17路径采样、切线归一；新 `TradeLane` 每环frame torus(27,36)+flux(25.5,27.2)+beacon共36子节点；Game `_load_system_nodes`重建/释放；`_update_trade_lane_assist` 对闭合路径做点到线段投影，46m内且forward·tangent>0.25或velocity·tangent>5 → lane_boost230、上限260，离开/反向失配为0；HUD显示 `贸易航道 BOOST`。
- 捕获新 cruise/lane（真实屏幕预览）；帮助加X共19行仍完整；全量1057断言0失败，bot `victory 3/3 2900CR shots136/hits115 84.6% 37.5s`；16张截图（旧14重拍+2新）。本地exe冒烟；**exe不上传、无v2.1 Release**，只推main+tag v2.1.0。
- 下一轮按 alignment-review P0：动态经济/库存，然后任务结构/原创三幕主线；旅行仍非自动载具，engine-kill/漂移/自动驾驶/干扰弹留P2。

## 动态经济（v2.2.0）

详细对照/公式/未做见 [economy-design.md](economy-design.md)，复盘见 [alignment-review.md](alignment-review.md)：

- `Game.market_state={base:{item:stock}}` 初始24，`market_ticks`；常量目标24/上限72/弹性0.22。`get_market_quote=基准 × clamp(pow(24/max(stock,1),0.22),.62,1.75)`，buy round/floor sell并保正价差；`advance_markets(tick)`每tick向24恢复18%（至少1），门跳/合同交付各+1 tick；新航程`_reset_market_state`；存档version2含market_state/market_ticks，旧档缺字段默认24/0。
- `base_buy_commodity`扣库存/按动态报价防超库存、超信用点、超货舱；`base_sell_commodity`加库存、stock+qty≤72、按动态卖价付、货不够/仓满拒绝。全单原子拒绝不扣钱不拿货。
- BaseMenu交易列“动态报价/库存”，买价相对基准高琥珀/低绿/基准淡蓝，状态消息显示成交后现价库存；酒吧顶部显示最紧俏本地行情（周期/百分比/库存）。截图新增 `economy.png`（买5水后15/10/存19）。
- 验证：`_test_dynamic_economy` 覆盖新航程基线全等、买5水→stock19→买价15/卖10≥基准、超库存买20拒绝、BaseMenu动态成交消息、Helios卖5水+190/stock29/quote[46,36]、stock70→72上限/超卖拒绝、奢侈品stock3/买3→stock0/价升、advance 0→5→13tick回≥21、全市场stock/spread边界、存档恢复、v1旧档默认。旧回归中Kepler水库存重置24用于货舱测试；galaxy三跳ticks+3。全量1086断言0失败。
- 下一轮P0任务结构/原创三幕；经济仍缺NPC商船/随机事件/生产链/扫描，列P1。

## 任务结构与原创三幕主线（v2.3.0）

完整对照/数据/流程/验收见 [missions-design.md](missions-design.md)，复盘见 [alignment-review.md](alignment-review.md)：

- `CareerCatalog`: MISSION_ITEMS加sealed_case/escort_core；commodity_name也查MISSION_ITEMS；_BOARD_EXTRAS3种（delivery: sealed_case×2,time150,同星域destination_pool local,reward1900/rep.06；escort: escort_core×1,slots[0,1,2],required0,time240,reward2700/rep.09；patrol: slots[],required3,waypoint_count3/radius110,time180,reward2200/rep.07）；make_offers把extras附加到每profile→6条，填destination/waypoint_seed/mission_item_qty；mission_target_text/type_label新文案。CAMPAIGN_STAGE_COUNT6、CAMPAIGN_STAGES六段原创《失重回声》（I-1 delivery kepler7→meridian_tech2400/.10；I-2 recovery meridian_tech2800/.10；II-1 escort meridian_tech→cinder_freeport3400/.12；II-2 assassinate cinder_freeport4600/.12；III-1 patrol abyss_watch5600/.15；III-2 assassinate abyss_watch9500/.20），campaign_mission(stage)填issuer_faction/is_campaign/campaign_stage/allow_gate true。
- `UniverseCatalog.patrol_waypoints(system_id,seed,count)`确定性3D航点；Game新campaign_stage 0..6，get_campaign_status、get_mission_waypoints、_discard_mission_cargo；accept_mission检查delivery/escort容量并add_cargo、campaign不增job_serial、launch设置timer/waypoint_index/dest nav（跨域plan_route_to_system）；abandon移除mission cargo；is_mission_ready_at区分delivery/escort目的地+cargo、patrol issuer+progress；get_mission_objective_text/HUD timer；_update_mission_runtime处理patrol进点与limit递减；_fail_active_mission（alive超时失败、扣0.12、清货舱、不修复/不死亡）；_complete按qty扣货、campaign_stage++/campaign_complete；request_jump仅无active或allow_gate；_perform_jump为有slots的active重刷敌机；continue_after_result仅alivefalse才repair；save/load campaign_stage。
- **真实bug修复**：`_ensure_system`只比较`current_system_id`会误信不一致变量导致错星域节点（由新任务测试暴露）；新增`_loaded_system_id`记录实际节点星域，ensure必须匹配它，否则重建。
- UI：BaseMenu酒吧顶部主线块（幕/标题/简介/签发/奖励；可接时按钮否则指路/已完成档案）；HudView mission panel top line显示`T-MM:SS`，无progress合同显示“合同进行中”；GameHUD结果面板支持alive超时“合同失败”（原因/声誉-0.12/货舱丢失/不免费修）与campaign_complete note。截图新增delivery、重拍base-bar含campaign+6任务。
- 验收：`_test_new_job_shapes`+`_test_original_campaign`完整覆盖（见README验证节与missions-design §验收）；全量1168断言0失败；bot仍intro 3/3,2900CR,136/115,84.6%,37.5s；18张截图实际看；本地exe冒烟。**exe不上传、无v2.3 Release**，只推main+tag v2.3.0。
- 下一轮P1：派系巡逻/检查点/违禁品扫描/随机商船护航/经济事件；再武器硬点/炮塔/独立船模/星域扩容/终局。Campaign尚无独立NPC模型/对白轮播/过场/分支/配音；护航无实体友军。

## 活世界（v2.4.0）

完整规则/实现/验收见 [living-universe-design.md](living-universe-design.md)，复盘见 [alignment-review.md](alignment-review.md)：

- `CareerCatalog.CONTRABAND_BY_FACTION`（OFA: counterfeit/alien_artifacts/light_arms；HELIOS: counterfeit/alien_artifacts/tobacco；FRONTIER: alien_artifacts；RAIDERS空）+ contraband_list/is_contraband。`UniverseCatalog.patrol_posts_for_system`每星域1座，position半径555m极角确定、y112+..., radius320m，faction来自SYSTEMS。
- 新 `scripts/world/patrol_post.gd`（class_name PatrolPost）程序化Hub球/ScannerBand/UpperRing/6 fins/4 beacons/OmniLight，accent按阵营。Game `_load_system_nodes`重建/释放post节点并存patrol_posts；`_set_trade_lanes_visible`控制显示（title/base隐藏）。HudView `_draw_patrol_markers`菱形/环/“巡查哨·NNNm”（1500m内）。
- Game `_update_checkpoint_scans(delta)`在playing physics中：cooldown递减；cargo非空且进320m → `_run_checkpoint_scan(post)`设cooldown18；无违禁→last_scan_result clean/放行notice；有违禁→没收全部违禁货物（保留合法货）、fine=min(credits,round(15%*credits))、声望faction−0.08、last_scan_result seized:<ids>、红notice、save_career。BaseMenu交易[禁运]红名/副标题提醒；bar新闻line。测试scan light_arms2/water3→credits1000→850/ofa−.08/water保留；clean scan资产不变。
- 自由巡逻：常量FREE_PATROL_INTERVAL40，`_encounter_timer`在load_system_nodes/新档重置；`_update_free_patrol_encounter(delta)`仅无active_mission且无敌机存活时递减，<=0→`_spawn_free_patrol`：enemies[0,1] `reset_raider`在玩家forward245/283±right58+up18/22生成、active、fire cooldown1.3/2.0、select_best_target、notice；active_mission保持空kill_goal0；击毁后正常掉落与声望。测试设timer0.05等4帧→[0,1]/target非空/kill_goal0。简化静态哨非移动警舰，无通缉/贿赂。
- 经济事件：`advance_world(ticks)`→每tick advance_markets(1)，每4ticks `_apply_market_event`: seed=ticks*37+11 → base=STATION_ORDER[seed%32], item=market_items(base)[(seed/3)%count]；shortage stock−9/surplus stock+12 clamp72；last_market_event文本（周期#/基地/商品/库存）；门跳/任务完成从advance_markets改调advance_world(1)；直接advance_markets旧单测保持。save/load last_market_event；_reset_market_state清空。BaseMenu bar在市场headline后紫字银河快讯。测试advance_world4→ticks4/快讯#4/1–3 stock偏离24，保存→reset→load ticks/news/stock map一致。
- 验证：纯+`_test_living_universe`→1194断言0失败；bot仍victory3/3/2900CR/136/115/84.6%/37.5s；截图新增inspection+18旧图重拍=19张1440×900全屏（base含#4快讯/主线/6任务；inspection查获后credits850）；本地exe exe size见living-universe-design验收（冒烟--capture-mode=base）；exe不上传/no release，只推main+tag v2.4.0。
- 下一轮P1：武器硬点/逐炮购买安装/炮塔视角/独立船模；再移动派系巡逻舰/通缉贿赂/商船运输/更多星域与终局。

## 武器硬点与逐炮改装（v2.5.0）

完整对照/数据/实现/验收见 [hardpoints-design.md](hardpoints-design.md)，复盘见 [alignment-review.md](alignment-review.md)：

- `CombatCatalog.WEAPON_PRICES`（PHOTON1200/PULSE1800/PARTICLE2400/TACHYON3600）+ weapon_price。`CareerCatalog.SHIP_HARDPOINTS`全21船4..12（Kestrel8/Swift6/Talon8/Peregrine10/Mule4/Warden10/Clydesdale6/Courier6/Raptor8/Prospector4/Tempest10/Hermes8/Packhorse6/Caravan10/Lancer10/Hauler8/Nova10/Aegis12/Leviathan12/Specter12/Eidolon12）；hardpoint_count；default_loadout(index<8按两门一组：photon/photon/pulse/pulse/particle/particle/tachyon/tachyon；index>=8空group=index%4)。
- `ShipBuilder.build_player_ship`：保留原MuzzleL/R和CannonPod；加HardpointMuzzle0..11 Marker3D（0/1=±4.42,-.035,-1.99与旧一致；2/3±2.85,.15,-2.35；4/5±5.15,.02,-.95；6/7±1.70,.38,-2.15；8/9±5.90,.05,.80；10/11±3.60,.10,-1.70）；index>=2加硬点小炮管HardpointPod+HardpointRing外观。
- `PlayerShip`：hardpoints Array[Dictionary]{weapon:String,group:0..3}、selected_group；_init默认Kestrel；set_hardpoints校验/复制/同步selected_weapon；group_weapon第一把有效或fallback PHOTON；_hardpoint_muzzle取HardpointMuzzle节点；armed_hardpoints当前组带有效武器行；muzzle_positions=armed的炮口；active_weapon=group_weapon；select_weapon(int)按组，默认组0/1/2/3对应旧光/脉冲/粒子/快子，select_weapon(String)找含该炮的组；reset_state/prepare_sortie重置group0；apply_fit(fit) set_hardpoints(fit.hardpoints)（无字段且空→默认）。
- `Game`: weapon_loadout/ weapon_inventory；start_new_career默认Kestrel8/空库存；_apply_career_fit fit.hardpoints；_resize_loadout_for_ship保留前缀/多出空槽/少掉回库存；base_buy_weapon扣款+库存；base_install_weapon(index,id,group)库存>0，旧炮回库存、新炮扣1、同步player/save；base_remove_weapon清槽回库存；base_cycle_hardpoint_group group+1 mod4；全部docked限定；base_buy_ship在换ship_id前resize；save v3 weapon_loadout+weapon_inventory；load验证/截断/溢出回库存/缺字段default；_fire_primary逐硬点gun_spec/耗电/瞄速/弹道/材质/炮口，空组提示不耗能，混合组总耗电=各炮和；HUD主炮[组]型号×已装数、空槽提示。
- `BaseMenu._render_equipment`武器商店4行（价格/库存/伤害/耗电/射速/射程）、目标火控组按钮1–4、硬点行（组/型号/数值/换组/卸下；空槽4个按库存启用的安装按钮）；回调 `_on_buy_weapon/_on_install_weapon/_on_remove_weapon/_on_cycle_hardpoint_group/_on_select_weapon_group`；capture mode `outfitting`。截图20张。
- 验证：纯全21船硬点/默认/价格；runtime `_test_hardpoint_outfitting`覆盖买炮/扣款/未知拒绝/卸下/空槽拒绝/零库存拒绝/安装扣库存/换组4循环/UI按钮回调+状态/目标组选择/离港混装3炮实弹families [particle,photon,tachyon]/shots+3/耗能6.8/空组不发射不耗能/精确存读档/旧v1档默认/换Peregrine10保留8+2空/换Swift6挤2快子入库存。1249断言全过；bot仍136/115/84.6/37.5；本地exe冒烟见hardpoints-design（不上传exe/无release）。
- 下一轮P1：独立炮塔旋转/自动跟踪、独立船模/专属炮位、10级武器梯度/卖回/导弹硬点；再移动派系巡逻舰/通缉贿赂/商船运输与星域扩量。

## 独立炮塔与自动追踪（v2.6.0）

完整对照/实现/验收见 [turrets-design.md](turrets-design.md)，复盘见 [alignment-review.md](alignment-review.md)：

- `CareerCatalog.SHIP_TURRETS`21船1..4（Kestrel1/Swift1/Talon1/Peregrine2/Mule2/Warden2/Clydesdale3/Courier2/Raptor2/Prospector2/Tempest3/Hermes2/Packhorse3/Caravan3/Lancer3/Hauler2/Nova3/Aegis4/Leviathan4/Specter4/Eidolon4）+ turret_socket_count。PlayerShip.turret_loadout空白位，set_turret_loadout按船型补齐/截断，installed_turrets读取`TurretHeadN/TurretMuzzleN`，aim_turrets_at将目标世界点转local后Basis.looking_at+slerp旋转head（近垂直换Right up）；apply_fit传turrets；ShipBuilder按socket数程序化生成TurretHead0..3(TurretBase cylinder/TurretCap sphere/双Barrel/Glow/Muzzle)。
- Game turret_loadout:Array[String]/turret_cooldowns4/TURRET_RANGE_SCALE1.1；_resize_loadout_for_ship同样保留炮塔前缀、新船多出空位、少位炮塔回weapon_inventory；base_install_turret(index,weapon)库存>0/旧炮回库存/扣新/同步/save，base_remove_turret清位回库存，docked限定；save v3 turret_loadout，load校验/截断/溢出回库存/旧档空位；start_new_career空炮塔位；_base_launch_prologue重置cooldowns；_physics_process调用_update_turrets(delta)→优先target存活，否则_nearest_turret_target820；aim_turrets_at；非cruise时才逐installed炮塔：cooldown≤0、dist≤spec.range*1.1、energy≥power→CombatMath.lead_position→spawn friendly bolt（自身family/hull/shield/speed/range/power/material）、shots_fired++、cooldown=1/refire、闪光、音效；能量不足提示；空位不参与。
- HudView右栏加“炮塔自动追踪 N/M 门 · 锁敌中/装备商炮塔位”；BaseMenu装备商在硬点后加“炮塔位 // TURRET SOCKETS”区域/共享库存安装按钮/已装卸下/状态；capture modes `turrets`（买粒子装炮塔→free patrol→自动开火8帧）与`outfitting`（滚动到硬点与炮塔区）。
- 验收：纯21船socket1..4+旧全部硬点；runtime`_test_turret_combat`完整（见README/文档）；1292断言0失败；bot仍victory3/3/2900CR/136/115/84.6%/37.5s；21张截图1440x900（新增turrets+重拍outfitting等）；本地exe冒烟（尺寸见提交说明，exe不上传/无release）；tag v2.6.0。
- 下一轮：独立船模/专属炮位或10级武器/卖回/导弹硬点/手动炮塔视角；派系动态（移动巡逻舰/通缉/贿赂/商船护航）与星域扩量/终局仍P1。

## 边疆扩容（v2.7.0）

完整新域/基地表/验收见 [frontier-expansion-design.md](frontier-expansion-design.md)，复盘见 [alignment-review.md](alignment-review.md)：

- `UniverseCatalog`: SYSTEM_ORDER+4 =>12；SYSTEMS增 frostveil(霜幕,HELIOS,map .91,.78)/lazarus(拉撒路深井,FRONTIER,.14,.82)/mycelia(菌穹,HELIOS,.12,.25)/zenith(天顶,OFA,.66,.94)各完整色板/描述/neighbors；abyss.neighbors追加frostveil；内部边frostveil↔abyss/lazarus/zenith；lazarus↔mycelia；mycelia↔zenith。只通过Abyss接旧世界→旧最短路径/Kepler→Aurora三跳不变；Kepler→Zenith≥5跳经Abyss/Frostveil。_BASE_ROWS追加16行：frostveil_anchor/whiteout_lab/glass_harbor/riven_dock；lazarus_pit/gravewind/pale_harvest/echo_quay；mycelia_core/spore_bloom/lichen_lab/amber_vault；zenith_spire/crown_yard/halo_exchange/aurora_archive；复用helios/kepler7/frontier job profiles与mining/hi_tech/frontier/industrial/agri/luxury/research市场profile/中文名/code/kind；_build_all自动生成位置/市场/每域4基地/新巡查哨/12环17点航道/门/BFS；商品仍24、船21。
- `StarMap`页脚改动态`%02d SYSTEMS`→12；4新map_pos避让原节点（850x560画布/142x54按钮）；星图顶部统计动态12/48。tests纯galaxy count改12/48+新增新4域/16基地/市场/任务/门/路线断言；星图按钮8→12；新增`_test_frontier_expansion`（Kepler→abandon→plan zenith_spire路线≥6经abyss/frostveil→真实门跳≥5→到zenith/nav zenith_spire→停靠→docked/当前4基地/市场≥6货/6任务/装备页6合同→trade/bar/equipment三页渲染）。旧循环自动覆盖新域/基地 → 1668断言0失败。
- 验收：bot仍victory3/3/2900CR/136/115/84.6%/37.5s；21张1440x900窗口模式重拍（starmap12节点/48基地/新边疆色/路线/详情正常）；本地exe冒烟`--capture-mode=starmap`（尺寸见frontier-expansion-design/现场日志）；exe不上传/无release，tag v2.7.0。
- 未做：仍<原版40+/100+；新4域只复用现有商品/船/任务模板、无专属敌人/独立主线；终局仍Abyss，新增天顶无后日谈/终局玩法。下一轮v2.8首选后日谈/深空危机终局循环。

## 终局行动「回声断层」（v2.8.0）

完整对照/数值/验收见 [endgame-design.md](endgame-design.md)，复盘见 [alignment-review.md](alignment-review.md)：

- `CareerCatalog`: ENDGAME_MAX_TIER12；endgame_reward(T)=3200+1800*clamp(T,1,12)（5000..24800）；endgame_mission(T)生成type=endgame/is_endgame=true/issuer zenith_spire/OFA/slots[0..4]/target-1/required10/reward/rep=min(.24,.10+.01*T)/allow_gate false/time_limit0/wave1/wave_count3/wave_delay0/tier/difficulty/progress0；mission_target_text“三波共10架…档位T”、type_label“终局行动 / ECHO RIFT”。
- RaiderShip: base_max_hull/base_max_shield/base_bolt_damage/base_max_speed/base_fire_interval在configure_raider记录；set_endgame_tier(tier)→hull×1+.20*(T-1)、shield×1+.12*(T-1)、bolt×1+.06*(T-1)、speed×1+.02*(T-1)、fire_interval×1-.025*(T-1)下限.8；回满hull/shield；tier0/1基础；每次_setup_mission_enemies reset后对启用endgame槽tier、其余0恢复。
- Game: ENDGAME_WAVE_SLOTS[[0,1],[0,1,2],[0,1,2,3,4]]；endgame_tier1/best0/clears0；start_new_career重置；save/load三字段（tier clamp到1..min(12,best+1)）；get_endgame_status(unlocked=campaign_stage>=6/station zenith_spire/available_here/tier/max_tier/best/clears/reward/brief/mission)；endgame_adjust_tier(delta)docked限定/clamp/save；accept_mission is_endgame不轮换job_serial；_launch_active_mission wave=1/delay0；_endgame_wave_slots；_setup_mission_enemies endgame按当前波启用并设tier；_update_mission_runtime→_update_endgame_runtime：当前波存活0→delay1.5s→下一波setup/select/notice（W1→2→3）；progress==required10终点；get_mission_objective_text endgame显示档位/第N/3波/敌机数/总进度、延迟增援、返回；_complete_active_mission endgame：clears++/best=max/tier=cleared+1 clamp/result endgame_clear/cleared_tier/next_tier/first_clear；奖励/声望照常+advance_world(1)。
- HUD胜利note终局结算；BaseMenu _render_bar campaign块后unlocked时显示金色终局块（通关次数/最高档/brief/当前档/最高可挑战/奖励/声望/降档升档边界禁用/开始终局行动），`_on_endgame_tier`/`_on_accept_endgame`；未解锁隐藏，别处/有active给提示；capture modes `endgame`(zenith_spire+stage6+best1+clears1+tier2 bar滚动190)与`endgame_wave`(接受T2后置wave3/progress5/setup→14物理帧)。
- 验收：纯endgame mission/reward/rep/label；runtime `_test_endgame_trial`全流程（见README/文档）；1698断言0失败；bot仍victory3/3/2900CR/136/115/84.6%/37.5s；截图23张（新增endgame/endgame_wave+21重拍1440x900窗口）；本地exe冒烟`--capture-mode=endgame_wave`；exe不上传/无release，tag v2.8.0。
- 下一轮（8/12起）：独立船模/专属炮位外观或10级武器梯度/卖回/导弹硬点；再移动派系巡逻舰/通缉/商船护航与终局专属奖励；最后留总复盘。

## 舰体架构家族（v2.9.0）

完整对照/结构/验收见 [hull-families-design.md](hull-families-design.md)，复盘见 [alignment-review.md](alignment-review.md)：

- CareerCatalog.SHIP_FAMILIES/ship_family/ship_family_label：interceptor4（kestrel/swift/talon/hermes）、assault7（peregrine/warden/raptor/tempest/lancer/nova/specter）、freighter8（mule/clydesdale/courier/prospector/packhorse/caravan/hauler/leviathan）、flagship2（aegis/eidolon）。
- ShipBuilder.build_player_ship按hull_family在硬点/炮塔后追加结构几何（全外观，不改数值/碰撞/物理/飞控）：interceptor无新增保留旧基线；assault：AssaultSpine/SpineCap、每侧AssaultPauldron/Blade/TailFin/TailCap/ChinCannon；freighter：CargoDorsal/DorsalStripe/BridgeMast、每侧CargoPodA/B、CargoRail、CargoStripeA/B、CargoClamp；flagship：FlagshipSpine/SpineCap/Prow、每侧FlagshipArmor/Fin/FinCap/Flank、FlagshipHalo0..2（torus玻璃rim）。旧MuzzleL/R/HardpointMuzzle0..11/TurretHead0..3节点/位置/颜色/scale保持；换船_rebuild_visual随船重建。
- BaseMenu船商每行新增家族标签/底部说明4架构非21独立；capture modes ship_assault(Peregrine紫黑装甲肩/双垂尾/机炮)、ship_freighter(Clydesdale米黄侧货柜/货轨/吊桥)、ship_flagship(Aegis三青环/高尾翼/装甲肩/撞角)，均实际截图预览。
- 验收：纯21船family合法/标签/数量4/7/8/2；runtime `_test_hull_families`验证Kestrel无他族节点/买Peregrine有AssaultSpine/TailFin/ChinCannon无CargoDorsal/买Clydesdale有CargoDorsal/CargoPodAL/BR/RailL无AssaultSpine/买Aegis有FlagshipHalo0/2/FinL/ArmorR无CargoDorsal/hardpoints12/turret4/买回Kestrel恢复旧剪影+8硬点1炮塔；1729断言0失败（v2.8 1698+31新）；bot仍victory3/3/2900CR/136/115/84.6%/37.5s；26张1440x900窗口截图（新增ship_assault/ship_freighter/ship_flagship+23重拍）；本地exe冒烟`--capture-mode=ship_flagship`；exe不上传/无release，tag v2.9.0。
- 未做：4架构族内仍共享基础几何，不是21套独立模型；无逐船专属驾驶舱/引擎/船损/内部场景。下一轮P1首选10级武器/装备梯度+卖回（保留旧4炮作Tier I基线或等价映射）；再移动派系巡逻舰/通缉/商船护航，最后总复盘。

## 武器Mk I–X梯级与卖回（v2.10.0）

完整规则/数值/验收见 [weapon-grades-design.md](weapon-grades-design.md)，复盘见 [alignment-review.md](alignment-review.md)：

- CombatCatalog: WEAPON_MAX_TIER10；weapon_grade_label(Roman I..X)；weapon_spec(weapon_id,tier)复制WEAPONS+加tier并缩放hull/shield×1+.25*steps、power×1+.08*steps、refire/speed×1+.02*steps、range×1+.03*steps；weapon_upgrade_cost=round(price*(.35+.25*(current_tier-1)))，满级/未知-1；weapon_sell_price=60% price；default_weapon_tiers四家族1。
- PlayerShip weapon_tiers字典，_init默认；apply_fit读fit.weapon_tiers或default；get_weapon_spec(id)返回缩放；active_weapon()=get_weapon_spec(group_weapon(selected_group))。Game weapon_tiers；start_new_career默认；_apply_career_fit fit.weapon_tiers；base_upgrade_weapon(family) docked/valid/credits/next cost≥0→扣费tier+1/_apply_career_fit(false)/save；base_sell_weapon(family) inventory count>0→加60%price/减1/erase/save；save/load weapon_tiers clamp1..10缺失默认1；_fire_primary volley_cost/逐炮spec用player.get_weapon_spec；_update_turrets tr_spec同；HUD主炮行加grade label。
- BaseMenu._render_equipment: 商店显示Mk+缩放数值+购买+卖回1门（无库存disabled）；新武器调校区I–X每家族当前Mk/下一档费用/缩放数值/强化按钮（MkX disabled）；已装硬点/炮塔标题/数值按Mk；回调`_on_sell_weapon/_on_upgrade_weapon`中文status+refresh；capture grades（买Tachyon库存1、光子强化2次到MkIII、滚动600）。
- 验收：纯/weapon_spec边界缩放/费用/卖回价；runtime `_test_weapon_grades_and_sellback`完整（见README/文档）；1765断言0失败；bot仍3/3/2900CR/136/115/84.6%/37.5s（MkI基线）；27张1440x900窗口图（新增grades.png+26重拍）；本地exe冒烟`--capture-mode=grades`；exe不上传/无release，tag v2.10.0。
- 下一轮（10/12）：活世界派系力度（移动巡逻/通缉/贿赂解除/商船护航）；第11轮补导弹硬点/炮塔专属/独立船模细化或平衡；第12轮总复盘/最终验收/文档收束。

## 通缉/机动派系巡逻艇/缴罚金（v2.11.0）

完整规则/实现/验收见 [wanted-patrols-design.md](wanted-patrols-design.md)，复盘见 [alignment-review.md](alignment-review.md)：

- CareerCatalog WANTED_MAX_LEVEL5/WANTED_COST_BASE300/WANTED_COST_PER_LEVEL250/wanted_clear_cost(level)=300+250*clamp(level,1,5)。新 scripts/world/faction_patrol.gd class FactionPatrol Node3D：Swift模型缩.78 +派系色OmniLight；Game移动/朝向。
- Game wanted三派系0/5/faction_patrols；start_new_career归零；save/load wanted clamp，缺省0。_load_system_nodes生成每域1艘FactionPatrol（center半径540m，orbit150–206m，speed.24–.29，phase .6+idx*.9，radius260，标题派系名机动巡逻艇），清旧/隐藏显示同其他地标；_update_faction_patrols(delta) physics绕轨道；HudView标记派系色菱形/环/短名巡逻艇距离。
- _update_checkpoint_scans：静态post后移动艇；进圈且(cargo非空 OR local wanted>0)才扫描、冷却18s；_run_checkpoint_scan用post.title：有禁品→旧没收/15%罚款/-.08 + _add_wanted(faction,1)/通知含通缉Lv；无禁品且wanted>0→20%信用罚款/-.06声望/last_scan_result wanted:<faction>/save；无禁品无wanted→clean。WANTED_SCAN_FINE_RATE.20/WANTED_SCAN_REP_PENALTY.06/FACTION_PATROL_SCAN_RADIUS260。get_wanted_status/_add_wanted/_highest_wanted_faction/base_clear_wanted（docked、issuer wanted>0、cost、credits、清wanted[issuer]、rep+.03、save）。
- _update_free_patrol_encounter计时到→最高wanted≥2时_spawn_wanted_patrol(faction,level)否则_spawn_free_patrol；普通spawn reset后set_endgame_tier(0)。通缉猎人spawn2机，reset后set_endgame_tier(level)、is_wanted_hunter=true、patrol_faction、display_name“<派系> 巡逻艇”、callsign“<SHORT>-PATROL-01/02”、active/fire cooldown；红色通知。RaiderShip新增base_display_name/base_callsign/is_wanted_hunter/patrol_faction并在configure保存base/reset恢复；_on_raider_destroyed branch hunter→adjust(faction,-.06)/raiders+.02/_add_wanted(faction,1)/红通知；普通→原三国声望调整不变。
- BaseMenu._render_bar通缉档案行/本地通缉缴罚金行+按钮; `_on_clear_wanted` status/refresh；capture wanted(Kepler bar credits5000+ofa2)、patrol_ship(离港把玩家置于faction_patrols[0]前方105m展示移动艇)；
- 测试：纯wanted_clear_cost；旧活世界scan test适配（确认查获通缉1→清零→clean）；新`_test_wanted_patrols`全流程（见README/文档）；1782断言0失败；bot仍3/3/2900CR/136/115/84.6%/37.5s；29张1440x900窗口图（新增wanted/patrol_ship+27重拍）；本地exe冒烟`--capture-mode=wanted`；exe不上传/无release，tag v2.11.0。
- 下一轮（11/12）：导弹硬点/逐弹种挂载或炮塔专属型号/平衡QA等聚焦收尾；第12轮全量总复盘/最终验收/文档收束。

## 逐船导弹挂架（v2.12.0）

完整规则/实现/验收见 [missile-racks-design.md](missile-racks-design.md)，复盘见 [alignment-review.md](alignment-review.md)：

- CareerCatalog.SHIP_MISSILE_SLOTS（21船2/3：8艘2挂架Swift/Mule/Clydesdale/Courier/Prospector/Hermes/Packhorse/Hauler；13艘3挂架其余）/missile_slot_count/default_missile_loadout(defaults [javelin,eraser,stalker]按槽；Kestrel三槽旧顺序；Swift两槽[javelin,eraser])。
- Game missile_loadout/selected_missile_slot；start_new_career默认slot0；_resize_loadout_for_ship换船保留旧挂架前缀去重、默认补齐到目标槽数、多余丢弃、selected_slot0/selected=首槽；base_cycle_missile_slot(docked、有效槽，按MISSILE_ORDER找未装候选替换并save；3槽已满无替代false)；_select_missile_slot(slot)读missile_loadout[slot]/设selected_slot+selected_missile，越界拒；HudView missile_slot=selected_missile_slot+5；save/load missile_loadout（校验MISSILES、旧档/缺字段默认、按槽数补齐、slot0）；_fire_missile沿用selected_missile共享弹药。
- BaseMenu._render_equipment导弹挂架区（逐槽按键[slot+5]/型号/弹药当前上限/船体护盾伤害/追踪/最高速/备注 + 切换型号按钮，3槽全齐禁用）；_on_cycle_missile_slot中文status+refresh；capture mode missiles（买Swift，装备商scroll100000展示导弹挂架、切换型号启用）；纯21船槽/默认/合法/数量/Kestrel与Swift顺序；runtime _test_missile_racks完整（Kestrel三槽旧键6/7、Swift两槽键6 Easer/键7拒、装备商切Stalker/Eraser status、无效slot拒、买回Kestrel补Javelin、3槽无替代、再买Swift切Javelin、save覆盖load exact、旧v1 default三槽）。
- 验收：1877断言0失败（v2.11 1782+95新）；bot仍3/3/2900CR/136/115/84.6%/37.5s；30张1440x900窗口图（29重拍+新增missiles.png）；本地exe冒烟`--capture-mode=missiles`；exe不上传/无release，tag v2.12.0。
- 下一轮（12/12最终）：全量对照复盘/最终验收/文档计数交叉核对/最终import+full tests+bot+exe smoke+远端/main/tag/无Release检查。

## 最终验收（v2.13.0，第12/12收束轮）

- 无新增玩法。最终复跑import退出0/错误0；`run_tests.ps1`1877 passed/0 failed；bot victory 3/3 credits2900 shots136 hits115 accuracy84.6% time37.5s wall_frames1876；最终exe 109,642,592 bytes SHA256 `96CF7692DA48C031C878D8240D6C0DBB5AA1B1AD329B4C4FFE95BE0FD6C97CBE`冒烟`--capture-mode=endgame_wave`退出0/1440×900；30张PNG全部实测1440×900无`.import`；重拍title/missiles到tests/logs；GitHub releases API仅3个旧Release无v2.x/无新Release；git ls-files无exe/build（`.gitignore:15:build/`）；最终只推main+tag v2.13.0；远端正引用与干净工作树核对。
- 最终评分卡/13版本交付清单/用户要求核对/剩余差距与恢复优先级见 [final-acceptance.md](final-acceptance.md)；goal在本轮完成并标记complete。
