# STARFALL // 星陨航线

把 Brian Hernandez 的 Unity 项目 [FreelancerFlightExample](https://github.com/brihernandez/FreelancerFlightExample) 的“鼠标指路、飞控追点、相对镜头压坡度”飞行方式移植到 **Godot 4.7.2**，再叠上一套以 **2003《Freelancer》** 系统结构为参照的战斗层，做成一段能完整游玩的试航。

飞行层按上游 C# 与 prefab 还原；上游只有飞控示例（没有战斗和目标）。**战斗层是重新设计与实现的 Freelancer 向垂直切片子集**，不是 Unity 上游内容，也不是整部《Freelancer》的完整复刻。对照、数值来源与边界见 [战斗设计文档](docs/combat-design.md)。

![标题画面](screenshots/title.png)

![缠斗画面](screenshots/combat.png)

## 立即运行

```powershell
cd E:\development\freelancer-flight-godot
.\run_game.ps1
```

也可以用 Godot 4.7.2 打开 [project.godot](project.godot)，按 `F5`。脚本默认使用本机的 `E:\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe`；换机器时设置 `GODOT_BIN`，或执行 `.\run_game.ps1 -Godot "D:\Godot\godot.exe"`。

已经用 Godot 4.7.2 自带的 Windows 模板导出并实际启动验证了 `STARFALL.exe`（约 110 MB，内嵌 PCK，直接双击即可）。当前版本下载见 [GitHub Release · v1.1.0（原作向战斗重做）](https://github.com/lemonhall/starfall-flight-godot/releases/tag/v1.1.0)；旧版 `v1.0.1` 与 `checkpoint-2026-12-18-good-feel` 标签保留可回退。想从源码启动则用上面的 `run_game.ps1`。

## 怎么玩

你驾驶 KESTREL-IX 从开普勒-7 中继站附近出发。**初始油门为 0，先按住 W 把油门推起来**（到满约 2 秒）。碎石带里有 4 架掠夺者和一架“赤隼”头目。清掉 5 架后回到中继站，进入 92 m 靠港圈按 `E` 交合同。击毁会掉可回收的打捞核心（飞近自动吸取）。

五架敌机各自带不同的护盾类型与炮族，目标框会显示盾型、弱点和实时容量。护盾在线时持续慢回；被打破后离线 8 秒才能重启（按 `F` 用护盾电池可立即恢复并上线）。靠港会修满船体、护盾、电容、加力，补满三类导弹、反制和消耗品，但在完成合同前不会结算尾款。

### 操作

| 操作 | 行为 |
| --- | --- |
| 移动鼠标 | 飞控追向光标；同时决定压坡度。**光标也是炮口汇聚点** |
| `W` / `S` | 加油门 / 收油门（每秒 0.5；滚轮每格微调 0.1） |
| `A` / `D` | 左 / 右横移喷口 |
| `鼠标右键` | 当前炮组开火；`空格` 是保留的辅助开火键 |
| `1` / `2` / `3` / `4` | 切换炮组：光子 / 脉冲 / 粒子 / 快子 |
| `5` / `6` / `7` | 切换导弹：标枪 / 抹除者 EMP / 潜行者 |
| `Q` | 发射当前导弹（三类各自独立库存） |
| `C` | 投放反制，使来袭导弹丢失制导 |
| `F` / `G` | 使用护盾电池（+55 盾）/ 纳米机器人（+35 船体）；库存有限 |
| `Shift` | 加力冲刺；消耗加力槽，松开后回充 |
| `Tab` | 轮换存活目标；击毁当前目标后自动选合适的一架 |
| `E` | 靠港维修补给 / 完成合同 |
| `H` | 打开操控简报（暂停时也能看） |
| `Esc` | 暂停 / 关闭简报 / 返回标题 |
| `R` 或 `Enter` | 在结果界面重新出击 |

**准星关系：** 带外圈的彩色十字就是鼠标光标，既给飞控指路，也是炮口要汇聚的世界点；没有单独的白色机头准星。目标旁的琥珀色菱形是**当前炮组弹速**算出的手动提前量标记：把光标压上去它会变绿，再按右键；离开就会打偏。机头还在追光标时只要光标压在提前量上，炮口仍会朝光标方向汇聚，所以可以横移或侧滑时偏轴开火。选中目标只用于 HUD、提前量提示和导弹，不再给你自动提前量或自动汇聚。

## 战斗系统（原作向重做）

系统结构以 2003《Freelancer》的公开评测/攻略/武器护盾资料为参照；船体、护盾与武器数值为了本作 100 刻度的短任务重新归一化，倍率与 20%/80% 关系保留。详细推导和 P2 未做项见 [docs/combat-design.md](docs/combat-design.md)。

- **三类护盾、三组克制：** 引力 Graviton 抗光子/脉冲、弱粒子/等离子；分子 Molecular 抗粒子/等离子、弱快子/中子；正电子 Positron 抗快子/中子、弱光子/脉冲。对盾伤害按 ±20% 修正；护盾在线时只吃对盾伤害且不溢出到船体，破盾后的命中才按对船体基础伤害扣。目标是 Graviton 还是 Positron，换错炮会明显更慢。
- **四种可选炮组：**

  | 键 | 炮组 | 射速/门 | 船体/发 | 护盾/发 | 耗电/发/门 | 弹速 | 射程 |
  | --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
  | 1 | 光子炮 PHOTON | 8.33/s | 6 | 3 | 1.2 | 660 m/s | 700 m |
  | 2 | 脉冲炮 PULSE | 4/s | 1 | 16 | 4.0 | 590 m/s | 600 m |
  | 3 | 粒子炮 PARTICLE | 4/s | 12 | 6 | 2.4 | 610 m/s | 600 m |
  | 4 | 快子炮 TACHYON | 4/s | 16 | 8 | 3.2 | 720 m/s | 750 m |

  两门炮同时开火。PULSE 是破盾特化、几乎不打船体：先用它拆盾，破盾后切 3/4 号炮收船体；光子是低耗电补刀。
- **武器电容真的会空：** 满电容 100，回充 16/s。双联 PULSE 毛耗 32/s，按住约 6.25 秒打空停止发射，需要停火或换低耗炮等回充；换炮不清空电容。HUD 左下显示实时电容。
- **有限防御消耗品：** 每趟/靠港补满 5 枚护盾电池、5 枚纳米机器人。`F` 立即回 55 盾并让离线护盾上线；`G` 立即回 35 船体。满盾/满血不浪费。
- **三类导弹：** 标枪 JAVELIN（×6，有限追踪、高船体伤害）、抹除者 EMP ERASER（×3，破盾特化）、潜行者 STALKER（×4，高追踪高速低单发）。按 `Q` 从当前类型库存发射；护盾在线时也按对盾伤害结算。`C` 反制会消耗库存并使 260 m 内追踪中的来袭导弹丢失制导；活着的敌机定时会发射来袭导弹。
- **敌机配装：** RDR-01 正电子盾/光子炮、RDR-02 引力盾/粒子炮、RDR-03 分子盾/快子炮、RDR-04 正电子盾/光子炮；头目赤隼是分子盾 170、船体 450、快子炮。头目和普通机船体分别为 450 / 180，普通盾量 90 / 125 / 90（正电子/引力/分子）。

**明确未做的原作系统（P2，不在这次切片）：** 装备商店/换船/挂点装卸、1–10 级武器挂点与武器分组同时开火、炮塔视角、engine-kill/巡航/惯性漂移解耦、货舱/牵引与装备掉落、派系声望与剧情任务链。这里的“四炮组”是切片里两个炮位的可切换弹道，不是完整 1–10 级挂点系统。飞控保持上一版（v1.0.1）已验收实现不动。

## 里面有什么

- `scripts/core/flight_model.gd`：纯 GDScript 的飞行控制律，Unity 的 `ShipInput` 的直接对应物。
- `scripts/core/ship_dynamics.gd`：原始质量/力/力矩/线阻尼/角阻尼、复合惯量与 A/D 轴平滑的单一数值来源。
- `scripts/core/combat_catalog.gd`：战斗唯一数据源：三盾、四炮、三类导弹、护盾/伤害倍率、消耗品与库存。
- `scripts/camera/flight_camera_rig.gd`：FOV 60、偏移 `(0,6.73,26.42)`；机架继承俯仰与偏航、不继承滚转；look-ahead 左右/上下方向与原版一致。
- `scripts/ship/player_ship.gd`：真实 `RigidBody3D` 飞行；每 0.02 秒复现 Unity 旧版 `1/(1+drag·dt)` 阻力。外加当前炮组、真实电容、盾型/离线重启/回充、护盾电池、纳米机器人。
- `scripts/ship/engine_trails.gd`：双引擎 2 秒世界空间白色尾迹（对应上游两个 TrailRenderer）。
- `scripts/ship/raider_ship.gd`：5 个绕飞缠斗的掠夺者 AI；三盾型/三炮族配装、短点射、拦截提前量、掉落与盾壳反馈。
- `scripts/game.gd`：合同、主循环、光标汇聚弹道、炮组/导弹选择、来袭导弹与反制、打捞核心、碰撞、靠港、胜负和 QA 舞台。
- `scripts/ui/hud.gd` 与 `hud_view.gd`：全矢量中文 HUD；目标盾型/弱点/容量、当前炮与数值、三类导弹库存、反制/消耗品、提前量、航向带、雷达和任务/暂停/帮助/结算界面。
- `scripts/world/` 与 `shaders/`：程序化飞船、低模碎石、开普勒-7 旋转空间站、冰巨星、星云程序化天空。
- `scripts/audio/audio_director.gd`：启动时合成 PCM 的激光、爆炸、引擎循环与氛围音乐；不依赖外部音频文件。

完整操控简报、暂停、合同完成、失败界面截图都在 [screenshots](screenshots/)；设计文档在 [docs/combat-design.md](docs/combat-design.md)。

## 验证

```powershell
.\run_tests.ps1
```

- 脚本使用 [tools/run_godot.ps1](tools/run_godot.ps1)（从 `godot-game-dev` SKILL 的超时安全启动器搬来）：console exe、日志写文件、超时杀进程树，避免 Godot 卡死把外层也拖住。日志在 `tests/logs/`，不入库。
- `tests/run_tests.gd`：**143 项断言**。原版飞控数值 oracle、真实 RigidBody 4 秒加速/1 秒滑行、A/D 60/50 插值平滑、look-ahead 屏幕投影；以及战斗对齐：光标汇聚（压 lead 命中、偏 200px 脱靶、离轴 24° 仍可命中）、三盾 ±20% 倍率、盾/船体分离、PULSE 破盾不溢出、电容耗尽停火/回充、护盾离线 8s 重启、F/G 消耗品与靠港补满、Eraser EMP→Javelin 两段导弹、三类库存不串、来袭导弹/C 反制、暂停/帮助/失败/重开。
- `tests/playthrough.gd`：无头自动驾驶，使用真实 W/S 油门、鼠标转向/提前量、1–4 切换炮组、真实开火入口（与右键共用的 `_fire_primary`）、F 电池、C 反制，清掉 5 架敌机后飞回中继站靠港。v1.1.0 实测：`state=victory kills=5/5 credits=8880 shots=342 hits=250 accuracy=73.1% time=35.1s countermeasures=1 batteries=1 nanobots=0`。
- `screenshots/title.png` 等七张图来自 **Godot 4.7.2** 实际 Forward+ 渲染（本轮窗口抓图 1440×900；之前也出现过 1440×881，UI 按锚点自适应，RTX 2070），已逐张看过中文排版、HUD、帮助页长句和战斗特效；导出的 exe 也跑过 `--capture-mode=combat` 并生成截图。
- 三件套复查：4.7.2 `--import` 日志无错误；**143 项断言全过**；自动通关 `victory, 5/5, 35.1s`；截图实际检查。`run_tests.ps1` 故意用 **60 fps 渲染 / 50 Hz 物理** 跑回归，专门捕获横移抖动。重导出命令：`.\tools\run_godot.ps1 -Headless -GodotArgs '--export-release Windows E:/development/freelancer-flight-godot/build/STARFALL.exe' -TimeoutSec 180 -LogPath build/export.log`。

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

这是一个可玩的垂直切片，不是完整的《自由枪骑兵》：飞行层已对齐上游 Unity 示例；战斗层只做到上述 Freelancer 向子集。贸易经济、完整装备/挂点/改装、剧情任务链、星系跃迁、多人、存档、派系声望与 engine-kill 等见战斗设计文档 P2。飞控/镜头/物理基准是上一版冻结的已验收内容，不应随战斗调平衡而改动。

## 许可

本项目 MIT。上游 MIT 文本与作者归属见 [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)。上游约定本项目及其衍生品不得发布或出售到 Unity Asset Store。

更细的逐文件移植对照、参数单位和刻意差异在 [docs/port-notes.md](docs/port-notes.md)。
