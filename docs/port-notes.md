# 移植笔记

上游：`brihernandez/FreelancerFlightExample`，commit `29431d6`（2026-12-18 拉取），MIT，Unity 2017.3.1f1。目标：Godot 4.7.2，Forward+。

## 对照表

| Unity 原文件 / 数据 | Godot 对应 | 说明 |
| --- | --- | --- |
| `Scripts/Ship/ShipInput.cs` | `scripts/core/flight_model.gd` | 鼠标投影追点、双通道姿态指令、坡度、油门/滚轮/横移；纯函数形态便于无头测试 |
| `Scripts/Ship/Ship.cs` | `scripts/ship/player_ship.gd` | 把飞行输入施加到真实 `RigidBody3D` |
| `Scripts/Ship/ShipPhysics.cs` | `scripts/ship/player_ship.gd` 的力/力矩段 | `linearForce`、`angularForce` 的比例关系保留后重新按 Godot 单位校准 |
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
5. A/D 直接给 local X 的横移指令。

主要来源：上游 `ShipInput.cs:50-142`。相机来源 `CameraRig.cs:41-90`。

## 相机

全程只有一台 `Camera3D`，挂在 `FlightCameraRig → LookAheadRig` 下。

- `global_position` 每帧贴住飞船；`global_basis.y` 只从机头 forward 重建 yaw/pitch 分量，再以指数 Slerp 跟随，因此不会跟随机身滚转。这就是为什么同样 35° 的 bank 在画面上看得出来。
- 鼠标归一化到 [-1,1]，水平 look-ahead 5°，鼠标上方最大 10°、下方最大 2°（采用 `ComplexCameraRig.prefab` 的 5/2/10，不是脚本类默认 15/5/15）。
- 相机本地偏移 `(0, 6.73, 26.0)`：Y、距离由上游相机预制体 `(0, 6.73, -26.42)` 改到右手/Godot forward = -Z 坐标系。
- 相机每帧看向舰首正前方 100 单位处，up 取 look-ahead 机架自身的 up。源码见 `CameraRig.cs:84-89`。

## 物理参数：哪些数值搬了，哪些重新校准

上游 `PlayerShip.prefab`：`Rigidbody` 质量 100、重力关、Unity 旧版 Drag 2 / Angular Drag 5；`ShipPhysics`：`linearForce=(100,100,200)`、`angularForce=(100,100,100)`、`forceMultiplier=100`、`reverseMultiplier=1`。

Godot 不使用 Unity 5.x 的 `AddRelativeForce(... ForceMode.Force)` 线性阻尼历史，也没有 Unity 的自动惯量张量语义。直接照抄 2,000,000 N 会把这里 10 米级机模变成乱飞的弹珠。因此保留的是**比例与手感目标**：

- 质量 100、`gravity_scale=0`、`inertia=(1,1,1)`，无碰撞层（碰撞由世界脚本统一处理）。
- `linear_damp=0.62`；前进最大加速度 55，横移 24（约 2.3:1，对应上游 200:100 的纵向/横向比）。稳态满油门速度约 89 m/s。
- `angular_damp=4.2`；满杆稳态势：pitch 1.15 rad/s、yaw 1.0 rad/s、roll 2.3 rad/s。roll 误差 10° 就饱和，和 `ShipInput.cs:100` 的 0.1 增益一致。
- 额外加力 = 1.9 倍前进推力并额外耗 `boost`，最高约 168 m/s。这是新增游戏层，不属于上游。

结论：控制律和相机关系是可逐式对照的移植；原始力数字不是。若你更喜欢原示例那种更“轻”的手感，先改 `FlightModel` 的灵敏度和 `PlayerShip` 顶部常数，它们都集中在一处。

## 新增的游戏层

上游只是飞行示例，因此下面全是本项目新增：

- 瞄准与武器：双联脉冲炮、武器电容、提前量 `CombatMath.lead_position`、追踪导弹、目标循环。
- 掠夺者 AI：径向槽位绕飞、追点 Slerp、310 m 内点射、伤害与击毁信号。
- 合同闭环：5 目标（4 普通 + 1 头目）、打捞核心、信用点、结算与失败/重开。
- HUD / 菜单 / 中文简报：完全矢量绘制；字体取系统 `Microsoft YaHei UI` / `Bahnschrift`，不打包微软字体文件。
- 程序化视觉：`ship_builder.gd`、`mesh_kit.gd`、`asteroid_field.gd`、`relay_station.gd`，天空和行星是 `shaders/` 内的程序化着色器。
- 声音：`audio_director.gd` 在启动时把正弦/噪声/包络合成 `AudioStreamWAV`，包括引擎循环与 8 秒氛围音乐 loop。

## 验证与已知边界

- `tests/run_tests.gd` 是可重复的断言测试，覆盖纯数学和真实场景；`tests/playthrough.gd` 是使用真实控制、AI 和弹道的无头自动通关。当前结果：单元 + 场景 49 项全过；自动通关 `victory`，5/5 击毁，约 15 秒航时。
- `run_tests.ps1` 现在走 `tools/run_godot.ps1` 超时安全启动器：每一步 stdout/stderr 落盘，脚本退出后检查 `.log` 与 `.log.err` 中的 `ERROR|Parse Error|SCRIPT ERROR`。参数顺序固定为引擎参数（`--headless --fixed-fps 60 --script ...`）在 `--` 前，游戏参数在 `--` 后。
- 截图通过 `-- --capture=<png> --capture-mode=<title|help|flight|combat|pause|victory|dead>` 生成；`combat` 模式会把场景摆到进近航道以稳定构图，不会改变正常游玩流程。
- 仅支持键鼠；未做手柄映射。中文依赖系统字体回退，非 Windows 平台如缺字体需要换成自己的字体资源。
- 上游许可证的 “not sold on Unity Asset Store” 条款已保留在 `THIRD_PARTY_NOTICES.md`。本项目未打包任何上游二进制资产。
- 最终使用 `E:\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe`；它的 `editor_data\export_templates\4.7.2.stable` 自带 Windows 模板。`build/STARFALL.exe` 用这个 console exe 导出，实际启动后以 0 退出并产出 `--capture-mode=title` 截图；没有再把 4.6 模板的产物当作交付物。
- 导出 exe 在重定向 stdio 跑自动截图时仍会打几条 `user://logs` / 根证书读取告警（无视觉或玩法影响，退出码 0、截图成功），通过资源管理器双击没有控制台窗口。源工程和自动测试没有这些告警。
- 流程教训来自 `godot-procedural-arpg` SKILL：别用没有超时的直连管道；引擎参数和游戏参数必须分清 `--` 边界；每次改动补“import/解析日志干净 + 全量自动测试 + 截图实际看”三套证据，并先确认目标 Godot 版本。
