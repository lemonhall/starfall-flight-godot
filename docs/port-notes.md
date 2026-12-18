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

- 瞄准与武器：双联脉冲炮、武器电容、提前量 `CombatMath.lead_position`、追踪导弹、目标循环。
- 掠夺者 AI：径向槽位绕飞、追点 Slerp、310 m 内点射、伤害与击毁信号。
- 合同闭环：5 目标（4 普通 + 1 头目）、打捞核心、信用点、结算与失败/重开。
- HUD / 菜单 / 中文简报：完全矢量绘制；字体取系统 `Microsoft YaHei UI` / `Bahnschrift`，不打包微软字体文件。
- 程序化视觉：`ship_builder.gd`、`mesh_kit.gd`、`asteroid_field.gd`、`relay_station.gd`，天空和行星是 `shaders/` 内的程序化着色器。
- 速度感：`engine_trails.gd` 复现原版双 TrailRenderer 的 2 秒白色带状尾迹（宽度 0.517→1 ×2、alpha 0→0.549→0）。
- 声音：`audio_director.gd` 在启动时把正弦/噪声/包络合成 `AudioStreamWAV`，包括引擎循环与 8 秒氛围音乐 loop。

## 验证与已知边界

- `tests/run_tests.gd` 是可重复的断言测试，覆盖纯数学和真实场景；`tests/playthrough.gd` 是使用真实控制、AI 和弹道的无头自动通关。当前结果：单元 + 场景 **80 项全过**；新物理下自动通关 `victory`，5/5 击毁，约 36 秒航时，护盾 64 / 船体 100。
- `run_tests.ps1` 走 `tools/run_godot.ps1` 超时安全启动器：每一步 stdout/stderr 落盘，脚本退出后检查 `.log` 与 `.log.err` 中的 `ERROR|Parse Error|SCRIPT ERROR`。参数顺序固定为引擎参数（`--headless --fixed-fps 60 --script ...`）在 `--` 前，游戏参数在 `--` 后。默认用 60 fps 的 process 配 50 Hz 物理，覆盖渲染/物理拍频。
- 截图通过 `-- --capture=<png> --capture-mode=<title|help|flight|combat|pause|victory|dead>` 生成；`combat` 模式会把场景摆到进近航道以稳定构图，不会改变正常游玩流程。
- 仅支持键鼠；未做手柄映射。中文依赖系统字体回退，非 Windows 平台如缺字体需要换成自己的字体资源。
- 上游许可证的 “not sold on Unity Asset Store” 条款已保留在 `THIRD_PARTY_NOTICES.md`。本项目未打包任何上游二进制资产。
- 最终使用 `E:\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe`；它的 `editor_data\export_templates\4.7.2.stable` 自带 Windows 模板。`build/STARFALL.exe` 用这个 console exe 导出，实际启动后以 0 退出并产出 `--capture-mode=title` 截图；没有再把 4.6 模板的产物当作交付物。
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
