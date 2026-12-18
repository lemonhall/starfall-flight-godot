# STARFALL // 星陨航线

把 Brian Hernandez 的 Unity 项目 [FreelancerFlightExample](https://github.com/brihernandez/FreelancerFlightExample) 的“鼠标指路、飞控追点、相对镜头压坡度”飞行方式移植到 **Godot 4.7.2**，再叠上两轮独立的游戏层：

1. **战斗层（v1.1.0）**：以 2003《Freelancer》的公开系统结构为参照重做——光标汇聚、三盾克制、真实电容、消耗品、三类导弹与反制。
2. **生涯层（v1.2.0）**：两个基地、五区服务（酒吧/任务、商品交易、装备商、船商、发射坪）、商品贸易、装备升级、换船、三类任务、声望、打捞牵引、自动存档与死亡回港。

飞行层按上游 C# / prefab 还原；上游只有飞控示例，没有战斗或生涯系统。详细对照、数值来源和边界见 [战斗设计](docs/combat-design.md) 与 [生涯设计](docs/career-design.md)。

![标题画面](screenshots/title.png)

![缠斗画面](screenshots/combat.png)

![基地酒吧任务板](screenshots/base-bar.png)

![商品交易](screenshots/base-trade.png)

## 立即运行

```powershell
cd E:\development\freelancer-flight-godot
.\run_game.ps1
```

也可以用 Godot 4.7.2 打开 [project.godot](project.godot)，按 `F5`。脚本默认使用本机的 `E:\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe`；换机器时设置 `GODOT_BIN`，或执行 `.\run_game.ps1 -Godot "D:\godot\godot.exe"`。

`build\STARFALL.exe` 用 Godot 4.7.2 的 Windows 模板导出，用于本地冒烟。**v1.2.0 按用户要求不再把 exe 上传 GitHub，也不建 v1.2.0 Release**；GitHub 上保留源码、文档、tag 与旧版本的只读历史（v1.1.0 及其之前的 Release 是旧战斗版）。想玩最新版请从源码 `run_game.ps1` 启动或本地导出。

## 怎么玩

### 新航程与基地循环

你驾驶 KESTREL-IX 从开普勒-7 中继站附近出发。**初始油门为 0，先按住 W 把油门推起来**（到满约 2 秒）。新档自动接受 **试航合同 · 清理三机编队**：只刷 3 架掠夺者（槽位 0/1/2），不像旧版一上来 5 架围攻；目标、进度和当前炮都显示在左上/右上。

清掉三架后回 **Kepler-7 中继站**，进入 92 m 靠港圈按 `E`：合同自动交付，结果面板奖励 **1,700 CR**；按 `R`/`Enter` 进入基地服务：

- **酒吧 / 任务板**：三个轮换合同（清剿三机、回收黑匣、斩首赤隼）；声望低于 −0.25 时签发方拒发任务，可花 500 CR 打点关系 +0.15；可放弃当前合同（−0.06 声望）。
- **商品交易**：6 种商品，Kepler 与 Helios 两地静态价差。例：Kepler 买水 14 CR → Helios 卖 38 CR；Helios 买舰船零件 50 CR → Kepler 卖 62 CR。每件占 1 货舱；按钮买/卖 1 或 5 件，钱或舱位不足整单拒绝。
- **装备商**：付费修船体（2 CR/点缺失）、购买 6 种补给/导弹、一次性升级（装甲 MkII、引力盾 MkII/MkIII、武器电容 MkII、货舱扩容）。**靠港不再免费回满**；新航程、换船、买升级才会按新容量回满对应状态。
- **船商**：Kestrel-IX（基础）、Peregrine-II 重截击机（6800 CR，船体140/盾130/电容120/货舱30）、Clydesdale 武装货船（11000 CR，船体200/盾150/电容110/货舱70）；旧船按折价换购。三艘共用已验收飞控平台，**质量、惯量、推力、阻尼、相机都没改**，只变容量与货舱（切片简化）。
- **发射坪**：离港/启动引擎（ESC）。没有合同时离港进入自由航行；有未完成合同时离港会把该合同从进度 0 重开（本切片不支持中途任务保存点）。

### 第二个基地与导航

**赫利俄斯前哨 HELIOS OUTPOST** 在外环（520, 95, −620），同一套 92 m 靠港规则，有自己的酒吧任务板、价差市场（水/口粮/药品/奢侈品更贵，舰船零件更便宜）与同一装备/船商服务。HUD 同时标出两个基地，当前导航点高亮；`T` 在 Kepler-7 / Helios 间切换导航点，雷达也指当前导航点。

### 操作

| 操作 | 行为 |
| --- | --- |
| 移动鼠标 | 飞控追向光标并压坡度；**光标也是炮口汇聚点** |
| `W` / `S` | 加油门 / 收油门（每秒 0.5；滚轮每格 0.1） |
| `A` / `D` | 左 / 右横移喷口 |
| `鼠标右键` | 当前炮组开火；`空格` 为辅助开火键 |
| `1` / `2` / `3` / `4` | 光子 / 脉冲 / 粒子 / 快子炮组 |
| `5` / `6` / `7` | 标枪 / 抹除者 EMP / 潜行者导弹 |
| `Q` | 发射当前导弹（三类各自独立库存） |
| `C` | 反制，使 260 m 内来袭导弹丢失制导 |
| `F` / `G` | 护盾电池 +55 盾（并让离线盾上线）/ 纳米机器人 +35 船体 |
| `B` | 牵引 220 m 内掉落的商品或合同黑匣（货舱满装不下） |
| `Shift` | 加力冲刺；消耗加力槽，松开后回充 |
| `Tab` | 轮换存活目标 |
| `T` | 切换导航基地（Kepler-7 / Helios） |
| `E` | 在任一基地 92 m 内靠港：交付已完成合同 / 打开基地服务 |
| `H` | 打开操控简报（标题/暂停时也能看） |
| `Esc` | 暂停 / 从基地离港 / 关闭简报 / 标题退出 |
| `R` / `Enter` | 结果面板：胜利→进入基地；死亡→在最近基地重新整备 |
| 标题 `ENTER` / `N` | ENTER：有存档继续到最近基地，无存档开新航程；N：新建并覆盖存档 |

**准星关系（战斗层保持 v1.1.0 不动）：** 带外圈的彩色十字是鼠标光标，也即炮口汇聚点；目标旁琥珀色菱形是按当前炮组弹速算的手动提前量，把光标压上去就变绿，再按右键。选中目标不再提供自动提前量/自动汇聚。三盾 ±20% 克制、PULSE 的 16 盾伤/1 船伤、电容净耗电 16/s、8 秒护盾重启、三类导弹与反制等完整数值见 [docs/combat-design.md](docs/combat-design.md)。

### 任务、货物、声望、死亡与存档

- **任务板**：每基地 3 个模板，按 `job_serial` 轮换；同时只能有一个活动任务。`clear` 清剿；`assassinate` 只计指定头目槽位（护航击毁不推进）；`recovery` 击毁目标掉 blackbox，须按 `B` 牵引并回**签发基地**交付。错误基地靠港只开服务，不结算。接受即从碎石带入口起飞；中途回港可整备，离港重开该合同进度。
- **战利品**：击毁敌机不再直接给信用点，而是掉货舱（商品；任务目标掉紫色黑匣）；按 `B` 把 220 m 内货物由近及远牵引入舱，再到商品商卖。货舱满会拒绝/部分收取并提示；任务黑匣不能当商品卖，交付时消耗。
- **声望**：OFA、Helios、Raiders 三条，范围 ±1；完成任务 +签发方、−掠夺者；击毁掠夺者 −Raiders/+OFA/Helios；死亡失败 −0.12 签发方；放弃 −0.06。酒吧可花 500 CR 给当前签发基地 +0.15；声望低于 −0.25 的签发基地任务板关闭。
- **死亡**：显示信号丢失面板；`R`/`Enter` 回到**最近停靠基地**，船体/护盾应急恢复，保留船、已装升级、信用点；**清空货舱、失败并清除当前任务、声望受罚**；已经消耗的护盾电池/纳米机器人/导弹/反制**不会免费补满**。
- **存档**：基地服务/离港/任务完成/死亡处理后自动写 `user://starfall_career.json`（JSON version 1：信用点、货舱、船、升级、消耗品、三类导弹、声望、job_serial、完成次数、最近基地、活动任务、船体）。标题 `ENTER` 有档继续到最近基地。新航程会覆盖旧档；测试用独立 `user://starfall_test_career_*.json`，不碰玩家真实档。运行 `--capture` 截图模式自动禁用实际存档写入。

## 里面有什么

- `scripts/core/flight_model.gd`、`ship_dynamics.gd`、`scripts/camera/flight_camera_rig.gd`：已验收飞控/相机/50 Hz 物理，v1.2.0 未改。
- `scripts/core/combat_catalog.gd`：三盾、四炮、三导弹、倍率、电容与消耗品数据。
- `scripts/core/career_catalog.gd`：两基地、六商品/两市场、三船、五升级、六补给、三派系、六任务模板、声望标签与容量计算。
- `scripts/ship/player_ship.gd`：刚体飞控资源 + 当前炮组/电容/盾型/离线重启/消耗品；`max_hull/max_shield/max_weapon_energy` 等实例容量由 ship_id+升级驱动。
- `scripts/ship/raider_ship.gd`、`scripts/game.gd`：敌机配装、任务槽位、掉落/牵引、三任务类型、声望、交易/升级/换船、存档、双基地、死亡回港。
- `scripts/ui/base_menu.gd`（新）：全矢量程序化基地五区界面，动态行按钮，鼠标操作。
- `scripts/ui/hud.gd`、`hud_view.gd`：标题（继续/新航程）、基地遮挡、动态任务面板、双基地/导航、当前船与升级容量读数、结果面板。
- `scripts/ship/engine_trails.gd`、`scripts/world/`、`shaders/`、`scripts/audio/`：尾迹、程序化模型/碎石/双站、天空/行星与合成音频。第二基地复用同一程序化模型（0.74 缩放）。

## 验证

```powershell
.\run_tests.ps1
```

- 启动/日志走 [tools/run_godot.ps1](tools/run_godot.ps1)（来自 `godot-game-dev` SKILL）：console exe、落盘日志、超时杀进程树。日志 `tests/logs/` 不入库。
- `tests/run_tests.gd`：**269 项断言，0 失败**（60 fps process / 50 Hz 物理）。覆盖：
  - 飞控：原版数值 oracle、50 Hz 阻尼、真实 RigidBody 4 秒加速/1 秒滑行、A/D 插值平滑二阶差分最大 0.187 px、相机 look-ahead 屏幕方向。
  - 战斗：手动提前量压 lead 命中 / 偏 200px 脱靶 / 离轴 24° 汇聚命中、三盾 ±20%、PULSE 破盾不溢出/船体1点、电容耗尽/回充/换炮不重置、护盾 8s 重启、F/G 消耗品/满值不浪费、Eraser→Javelin 两段、库存不串、来袭导弹/C 反制。
  - 生涯：商品两地买卖与利润（水 +120/5件、舰船零件 +60/5件）、钱/舱位不足拒绝、五项升级扣款/前置/实际容量、六种补给与上限、维修 160 CR、三船换购/折价/容量（并验证 mass/inertia 未变）、三类任务真实槽位/进度/交付/错误基地、黑匣掉落+牵引、声望奖励/失败/击杀/贿赂门槛、基地服务冻结与离港重开、死亡保留/清空规则、标题继续/新航程、临时存档全字段往返。
- `tests/playthrough.gd`：无头自动驾驶，用真实 W/S 油门、鼠标转向/提前量、1–4 换炮、开火入口清掉 intro 3 机后回 Kepler 靠港。v1.2.0 实测：`state=victory kills=3/3 credits=2900 shots=138 hits=115 accuracy=83.3% time=37.9s wall_frames=1896`。
- `screenshots/`：11 张实际 Godot 4.7.2 Forward+ 抓图（1440×900）——`title/help/flight/combat/pause/victory/dead` + `base-bar/base-trade/base-equipment/base-ship`，逐张看过中文排版、按钮、更新后的帮助 17 行、基地面板与滚轮区域；导出的本地 exe 也跑过 `--capture-mode=combat`。
- 复查记录：4.7.2 `--import` 日志无错误；全套断言 0 失败；自动通关 victory；导出 exe 退出 0 并产出 1440×900 截图。exe 不上传 GitHub（见上）。

## 手感校准与渲染平滑

飞控基准保持 v1.0.1：50 Hz、质量100/重力0、Unity 旧版 Drag 2/Angular Drag 5 每步 `1/(1+drag·dt)`；满油/半油/半横移稳态 100/50/50 m/s；满杆 pitch/yaw/roll 2.60/1.77/4.85 rad/s；惯量 `(769.8,1131.3,412.7)`；相机 FOV60、偏移 `(0,6.73,26.42)`、鼠标右移相机右侧绕飞。完整推导与偏差见 [上游手感审计](docs/upstream-flight-analysis.md)。

A/D 横移的“只有自己飞船卡帧”已用物理插值修复：相机/尾迹读 `get_global_transform_interpolated()`，`_process` 驱动的转子/拾取物/爆炸标 OFF，机体微振动移到 `_physics_process`；60 fps / 50 Hz 下横移 42 帧屏幕 x 二阶差分最大 **0.187 px**（修前几十像素）。详见 [docs/port-notes.md](docs/port-notes.md) 与 [docs/upstream-flight-analysis.md](docs/upstream-flight-analysis.md)。

## 范围 / 未做的下一轮

这是能完整循环的 Freelancer 向垂直切片，不是完整《自由枪骑兵》。v1.2.0 生涯轮**没做**（明确列在 [career-design §7](docs/career-design.md)）：

- 完整星图、多星系、jump gate / jump hole、贸易航道、自动驾驶/巡航导航；只有同星系第二基地与 `T` 导航点。
- 武器硬点装卸/逐炮买卖、1–10 级武器分组、炮塔视角、推进器改装、engine-kill/漂移/巡航、水雷/鱼雷/巡航干扰弹。
- Capture Prisoner / Destroy Loot / Kill Station 等剩余随机任务类型；动态经济/库存/供需；NPC 商船与护卫任务、盟友连带外交、警察扫描违禁品。
- 完整剧情战役、NPC 角色对白/配音、基地内部 3D 场景、多人联机。
- 三艘座驾共用同一已验收飞控平台（原版按船型有不同机动/外观/舱体）；这是切片简化，不声称 1:1。
- 新数值/商品价格/任务/声望是原创归一化切片数据，只保留原版结构，不是零售版数据表。

## 许可

本项目 MIT。上游 MIT 文本与作者归属见 [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)。上游约定本项目及其衍生品不得发布或出售到 Unity Asset Store。更细的逐文件记录见 [docs/port-notes.md](docs/port-notes.md)、[docs/combat-design.md](docs/combat-design.md)、[docs/career-design.md](docs/career-design.md)。
