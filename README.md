# STARFALL // 星陨航线

把 Brian Hernandez 的 Unity 项目 [FreelancerFlightExample](https://github.com/brihernandez/FreelancerFlightExample) 的“鼠标指路、飞控追点、相对镜头压坡度”飞行方式移植到 **Godot 4.7.2**，并围绕它做成了一段能完整游玩的自由枪骑兵式试航。

不是把 Unity 的飞船与场景一比一搬过来：上游仓库本身只有飞行控制示例（没有战斗和目标）。这里保留了核心控制律和镜头关系，重新制作了程序化机模、星空、小行星、空间站、音效与一段清剿 → 打捞 → 靠港结算的闭环。

![标题画面](screenshots/title.png)

![缠斗画面](screenshots/combat.png)

## 立即运行

```powershell
cd E:\development\freelancer-flight-godot
.\run_game.ps1
```

也可以用 Godot 4.7.2 打开 [project.godot](project.godot)，按 `F5`。脚本默认使用本机的 `E:\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe`；换机器时设置 `GODOT_BIN`，或执行 `.\run_game.ps1 -Godot "D:\Godot\godot.exe"`。

已经用 Godot 4.7.2 自带的 Windows 模板导出并实际启动验证了 [STARFALL.exe](build/STARFALL.exe)（约 110 MB，内嵌 PCK，直接双击即可）。想从源码启动则用上面的 `run_game.ps1`。

## 怎么玩

你驾驶 KESTREL-IX 从开普勒-7 中继站附近出发。碎石带里有 4 架掠夺者和一架“赤隼”头目。清掉 5 架后回到中继站，进入 92 m 靠港圈按 `E` 交合同。击毁会掉可回收的打捞核心（飞近自动吸取）。护盾脱战 4.5 秒后回充；靠港能修船、补导弹，但完成合同前不会结算尾款。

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
- `scripts/camera/flight_camera_rig.gd`：相机机架继承俯仰与偏航，不继承滚转；另加追尾镜头偏移与鼠标 look-ahead。
- `scripts/ship/player_ship.gd`：真实 `RigidBody3D` 飞行、鼠标/键盘/滚轮输入、武器电容、护盾、船体、加力与引擎反馈。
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
- `tests/run_tests.gd`：飞行控制律、提前量、雷达坐标、RigidBody 移动、真实炮口弹道、AI 火力、导弹、敌人击毁、掉落、靠港与维修、暂停/帮助、失败与重开。
- `tests/playthrough.gd`：无头自动驾驶，用真实控制和武器清掉 5 架敌机，再飞回中继站靠港。最终 `state=victory, kills=5/5`。
- `screenshots/title.png` 等七张图来自 **Godot 4.7.2** 实际 Forward+ 渲染（1440×900，RTX 2070），已逐张看过中文排版、HUD 和战斗特效；导出的 exe 也跑过 `--capture-mode=title` 并生成截图。

三件套复查：4.7.2 `--import` 日志无错误；49 项断言全过；自动通关 `victory, 5/5, 14.6s`；截图实际检查。重导出命令：`.\tools\run_godot.ps1 -Headless -GodotArgs '--export-release Windows E:/development/freelancer-flight-godot/build/STARFALL.exe' -TimeoutSec 180 -LogPath build/export.log`。

## 范围

这是一个可玩的垂直切片，不是完整的《自由枪骑兵》：没有贸易经济、剧情任务链、星系跃迁、多人、存档或派系系统。自由的种子已经有了：控制律与数据都在纯脚本中，下一阶段可以直接在 `scripts/game.gd` 外扩合同/星系数据，把 `RaiderShip` 换为派系单位，再给 `RelayStation` 加交易与改船界面。

## 许可

本项目 MIT。上游 MIT 文本与作者归属见 [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)。上游约定本项目及其衍生品不得发布或出售到 Unity Asset Store。

更细的逐文件移植对照、参数单位和刻意差异在 [docs/port-notes.md](docs/port-notes.md)。
