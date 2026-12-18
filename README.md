# STARFALL // 星陨航线

把 Brian Hernandez 的 Unity 项目 [FreelancerFlightExample](https://github.com/brihernandez/FreelancerFlightExample) 的“鼠标指路、飞控追点、相对镜头压坡度”飞行方式移植到 **Godot 4.7.2**，并围绕它做成了一段能完整游玩的自由枪骑兵式试航。

不是把 Unity 的飞船与场景一比一搬过来：上游仓库本身只有飞行控制示例（没有战斗和目标）。核心控制律、50 Hz 刚体参数、复合碰撞体惯量和追尾/ look-ahead 镜头关系按 prefab 与 C# 还原；机模、星空、小行星、空间站、音效与清剿 → 打捞 → 靠港结算的闭环为重新制作。

![标题画面](screenshots/title.png)

![缠斗画面](screenshots/combat.png)

## 立即运行

```powershell
cd E:\development\freelancer-flight-godot
.\run_game.ps1
```

也可以用 Godot 4.7.2 打开 [project.godot](project.godot)，按 `F5`。脚本默认使用本机的 `E:\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe`；换机器时设置 `GODOT_BIN`，或执行 `.\run_game.ps1 -Godot "D:\Godot\godot.exe"`。

已经用 Godot 4.7.2 自带的 Windows 模板导出并实际启动验证了 `STARFALL.exe`（约 110 MB，内嵌 PCK，直接双击即可）。可在 [GitHub Release · v1.0.1（A/D 横移平滑）](https://github.com/lemonhall/starfall-flight-godot/releases/tag/v1.0.1) 下载；想从源码启动则用上面的 `run_game.ps1`。

## 怎么玩

你驾驶 KESTREL-IX 从开普勒-7 中继站附近出发。**初始油门为 0，先按住 W 把油门推起来**（到满约 2 秒）。碎石带里有 4 架掠夺者和一架“赤隼”头目。清掉 5 架后回到中继站，进入 92 m 靠港圈按 `E` 交合同。击毁会掉可回收的打捞核心（飞近自动吸取）。护盾脱战 4.5 秒后回充；靠港能修船、补导弹，但完成合同前不会结算尾款。

| 操作 | 行为 |
| --- | --- |
| 移动鼠标 | 指定远处航点，机头追向该点；左右位置同时控制压坡度 |
| `W` / `S` | 加油门 / 收油门（每秒 0.5；滚轮每格微调 0.1） |
| `A` / `D` | 左 / 右横移喷口 |
| `空格` | 双联脉冲炮；从炮口向提前量收敛，消耗武器电容 |
| `Shift` | 加力冲刺；消耗加力槽，松开后回充 |
| `Q` | 发射追踪导弹，锁定当前目标；每趟带 4 发，靠港补满 |
| `Tab` | 轮换存活目标；击毁当前目标后自动选视野内最合适的一架 |
| `E` | 靠港维修 / 完成合同 |
| `H` | 打开操控简报（暂停时也能看） |
| `Esc` | 暂停 / 关闭简报 / 返回标题 |
| `R` 或 `Enter` | 在结果界面重新出击 |

**准星关系：** 带外圈的青色十字是鼠标飞控光标。细小的白圈才是机头炮口实际指向。目标旁的琥珀色菱形是炮弹提前量；把白圈压到菱形附近再开火。右下显示速度与油门，下方雷达按机头水平朝向投影。

## 里面有什么

- `scripts/core/flight_model.gd`：纯 GDScript 的飞行控制律，Unity 的 `ShipInput` 的直接对应物。
- `scripts/core/ship_dynamics.gd`：原始质量/力/力矩/线阻尼/角阻尼、复合惯量与 A/D 轴平滑的单一数值来源。
- `scripts/camera/flight_camera_rig.gd`：FOV 60、偏移 `(0,6.73,26.42)`；机架继承俯仰与偏航、不继承滚转；look-ahead 左右/上下方向与原版一致。
- `scripts/ship/player_ship.gd`：真实 `RigidBody3D` 飞行；每 0.02 秒复现 Unity 旧版 `1/(1+drag·dt)` 阻力，力与力矩直接用原 prefab 数值。外加鼠标/键盘/滚轮输入、武器电容、护盾、船体、加力与引擎反馈。
- `scripts/ship/engine_trails.gd`：双引擎 2 秒世界空间白色尾迹（对应上游两个 TrailRenderer）。
- `scripts/ship/raider_ship.gd`：5 个绕飞缠斗的掠夺者 AI，带头目、短点射、拦截提前量、掉落与受击护盾壳。
- `scripts/game.gd`：合同、主循环、弹道/导弹/打捞、碰撞、靠港、胜负和 QA 舞台。
- `scripts/ui/hud.gd` 与 `hud_view.gd`：全矢量中文 HUD、航向带、雷达、锁定框、提前量标记、任务/暂停/帮助/结算界面。
- `scripts/world/` 与 `shaders/`：程序化飞船、低模碎石、开普勒-7 旋转空间站、冰巨星、星云程序化天空。
- `scripts/audio/audio_director.gd`：启动时合成 PCM 的激光、爆炸、引擎循环与氛围音乐；不依赖外部音频文件。

完整操作简报、暂停、合同完成、失败界面截图都在 [screenshots](screenshots/)。

## 验证

```powershell
.\run_tests.ps1
```

- 脚本使用 [tools/run_godot.ps1](tools/run_godot.ps1)（从 `godot-procedural-arpg` SKILL 的超时安全启动器搬来）：console exe、日志写文件、超时杀进程树，避免 Godot 卡死把外层也拖住。日志在 `tests/logs/`，不入库。
- `tests/run_tests.gd`：原版参数数值 oracle、真实 RigidBody 4 秒加速/1 秒滑行实测、look-ahead 屏幕投影方向、飞行控制律、提前量、雷达坐标、真实炮口弹道、AI 火力、导弹、敌人击毁、掉落、靠港与维修、暂停/帮助、失败与重开。
- `tests/playthrough.gd`：无头自动驾驶，用真实 W/S 油门、鼠标转向和武器清掉 5 架敌机，再飞回中继站靠港。新物理下实测 `state=victory, kills=5/5, 36.4s, shield=64, hull=100`。
- `screenshots/title.png` 等七张图来自 **Godot 4.7.2** 实际 Forward+ 渲染（本机窗口实际抓图 1440×881；窗口受桌面可用高度裁切，UI 按锚点自适应，RTX 2070），已逐张看过中文排版、HUD 和战斗特效；导出的 exe 也跑过自动截图。

三件套复查：4.7.2 `--import` 日志无错误；**80 项断言全过**；自动通关 `victory, 5/5, 36.4s`；截图实际检查。`run_tests.ps1` 故意用 **60 fps 渲染 / 50 Hz 物理** 跑回归，专门捕获下面的横移抖动。重导出命令：`.\tools\run_godot.ps1 -Headless -GodotArgs '--export-release Windows E:/development/freelancer-flight-godot/build/STARFALL.exe' -TimeoutSec 180 -LogPath build/export.log`。

## 手感校准

第一版为了让数值“顺眼”私自把线阻尼降到 0.62、把惯量设成单位阵并手定角速度；事后核对 prefab 碰撞体，发现角速度只有原版的约 44% / 57% / 47%，相机 yaw look-ahead 还写反了。本轮已全部改回：

| 项目 | 现在（与上游刚体/镜头一致） |
| --- | --- |
| 物理步长 | 0.02 s（50 Hz） |
| 质量 / 重力 | 100 / 关闭 |
| 线阻尼、角阻尼 | Unity 旧版 Drag 2、Angular Drag 5（每步 `1/(1+drag·dt)`） |
| 满油 / 半油 / 满横移稳态 | 100 / 50 / 50 m/s |
| 满杆 pitch / yaw / roll 稳态 | 2.60 / 1.77 / 4.85 rad/s |
| 7 个原始碰撞体估算的体轴惯量 | `(769.8, 1131.3, 412.7) kg·m²` |
| 相机 | FOV 60；鼠标右移，相机右侧绕飞、飞船在画面里向左摆 |

完整对照、惯量推导和仍存在的偏差见 [上游手感审计](docs/upstream-flight-analysis.md)。

### 渲染平滑

50 Hz 物理和 60+ fps 渲染的节拍差曾让 A/D 横移时**自己的飞船**在画面上来回抖：相机、尾迹和机体视觉动画在 `_process` 直接读未经插值的物理位置，物理 tick 落在两帧之间时，飞船相对镜头一跳再弹回；背景太大、流得太快，所以反而不容易看出来。现在项目启用 Godot 物理插值，相机、尾迹都从 `ship.get_global_transform_interpolated()` 取同一份渲染姿态，`_process` 驱动的转子/拾取物/爆炸特效和 `_physics_process` 驱动的机体微振动分别标清了插值模式。回归实测：60 fps / 50 Hz 下横移 42 帧，飞船屏幕 x 的二阶差分最大值从修复前几十像素降到 **0.187 px**。

## 范围

这是一个可玩的垂直切片，不是完整的《自由枪骑兵》：没有贸易经济、剧情任务链、星系跃迁、多人、存档或派系系统。自由的种子已经有了：控制律与数据都在纯脚本中，下一阶段可以直接在 `scripts/game.gd` 外扩合同/星系数据，把 `RaiderShip` 换为派系单位，再给 `RelayStation` 加交易与改船界面。

## 许可

本项目 MIT。上游 MIT 文本与作者归属见 [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)。上游约定本项目及其衍生品不得发布或出售到 Unity Asset Store。

更细的逐文件移植对照、参数单位和刻意差异在 [docs/port-notes.md](docs/port-notes.md)。
