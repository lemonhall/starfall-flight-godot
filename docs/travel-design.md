# v2.1 旅行补完：巡航引擎与贸易航道光环

状态：2026-12-18，已实现并验收。对应 [alignment-review.md](alignment-review.md) 的 v2.0 复盘 P0#1：“日常星系内旅行要像原作，不只靠慢速直飞和门跳”。**这是简化版旅行，不是完整原版 Trade Lane 自动载具/接口。**

## 对照原作

| 点 | 原版 | 我们的 v2.0 | 本轮 v2.1 |
| --- | --- | --- | --- |
| 巡航 | Cruise Engine：比普通推力高得多的巡航速度，开火受限制，受击/关闭退出 | 无，只有 Shift 短时加力1.9× | **`X` 巡航**：force×4、1.6s spool，速度从正常~100逐渐上到约4×；不占加力槽；武器/导弹离线；再按X、受击、靠泊/进菜单等控制关闭都取消 |
| 贸易航道 | 基地/行星间的 Trade Lane 环列，进入后由环链高速带到下一环，可被干扰/退出 | 无 | **每星域一条闭环航道光环**（4基地按顺序连成闭合二次曲线，每段3环=12环，程序化大环+通量环+信标）；玩家在46m走廊内且朝向或速度对齐就获230m/s²加速、上限260m/s；离开/反向失配/失速立即无加速。**不自动转向，不自动入环，不能从门直连** |
| 速度显示 | 有速度/巡航状态 | 速度仪、加力 | 速度仪继续显示绝对速度；同一面板右上显示 `巡航 CRUISE ×N.N` 或 `贸易航道 BOOST` |
| 引擎关闭/漂移/自动导航 | 有 | 无 | 仍无（P2） |

数值是原创归一化：4.0× / spool1.6s / 230m/s² / 260m/s / 46m corridor / 环外半径36m、内半径27m。巡航的 force 仍乘船表 `speed_scale`；所以普通 Kestrel=1.0 的满杆2.60/1.77/4.85 rad/s、100m/s稳态、质量/惯量不变；非Kestrel倍率会分别作用普通与巡航速度，不新增战斗武器规则。

## 实现

- `PlayerShip`：
  - 新 `CRUISE_SPEED_MULTIPLIER=4.0`、`CRUISE_SPOOL_SECONDS=1.6`、`LANE_MAX_SPEED=260.0`；`cruise_enabled/cruise_blend/lane_tangent/lane_boost`。
  - `_physics_process` 顶部推进 `cruise_blend` 朝 target（1/1.6每秒）；force乘 `lerp(1,4,blend)`；cruise时禁用 wants_boost（不与afterburner叠加）。lane_boost>0且controls时沿lane_tangent增加速度，直到LANE_MAX_SPEED。
  - `set_cruise(enabled)/toggle_cruise()`；`set_controls_active(false)`、`reset_state`、`prepare_sortie`、`repair`清巡航/航道状态；`apply_damage(amount>0)`立即取消cruise。
  - `flight.reset(1.0)`普通最大前进仍100m/s（speed_scale基准）；巡航更高。船体/盾/电容/回充表不改。
- `UniverseCatalog.trade_lane_for_system(system_id)`：
  - `bases_in_system` 4基地按表顺序成环；每对 A→B 以控制点 `mid + outward*82 + up*(118+21i)` 做二次Bezier；每段路径采样5点（相邻段去重首点）→`path` 17点、`tangents`17、`rings` 3×4=12、`ring_tangents`12、`base_ids`4。
  - 纯测试检查每星域12环、17路径点、4基地、12切线长度1。
- `TradeLane`（`scripts/world/trade_lane.gd`，新）：`_ready` 对每环建 frame torus(27,36)+flux torus(25.5,27.2)+beacon 三件，共36子节点；用切线作局部Y轴构造正交基，环面法向沿航道；frame青蓝自发光，每三环一个琥珀flux/信标。相对世界坐标由Game放到当前星域；切星域重建/释放。
- `Game._load_system_nodes(system_id)`：除4 RelayStation+JumpGate外建1个 `TradeLaneLoop`，存 `trade_lanes=[{node,path,tangents}]`。切星域释放旧lane；reset `_lane_boost_was_active`。
- `Game._update_trade_lane_assist(delta)`（只在state playing的`_physics_process`调用）：对闭合折线所有非零段做点到线段投影，取最近距离；<46m且（forward·tangent>0.25 或 velocity·tangent>5）→ `player.lane_boost=230, lane_tangent=tangent`；进入时显示“贸易航道 // 加速走廊 · 保持在光环内”；否则 lane_boost=0。
- `Game._toggle_cruise()`：X键/测试入口；通知启动/关闭并播音。`_fire_primary/_fire_missile` 在cruise_enabled时不出弹/不耗弹/不耗电容并提示；X取消后重新可用。
- `HudView._draw_throttle`：右上状态文字 `贸易航道 BOOST`（青）或 `巡航 CRUISE ×N.N`（琥珀）；帮助加 `X` 行共19行，截图检查未溢出。HUD顶栏/其余不变。
- 捕获：新增 `--capture-mode=cruise`（安全空域、油门1、开巡航摆拍~108物理帧）与 `lane`（停航道起点、偏航16°、32帧）用于视觉验收；不写真实存档。

## 验收

- `run_tests.ps1`：**1057 passed, 0 failed**；自动通关仍 `victory kills=3/3 credits=2900 shots=136 hits=115 accuracy=84.6% time=37.5s`（加入航道后 bot 回港经过走廊，时间略变0.4s，仍通关；没有改正常战斗数值）。
- `_test_travel_assists`：初始 cruise off/blend0；开启后112帧 blend>0.95且速度>125，明确超过普通100的1.35×；巡航中 `_fire_primary/_fire_missile` 不产弹、不小于开火前能量；apply_damage(6)取消；再次toggle可再开；85帧后blend>0.7、速度>110；`set_controls_active(false)`清状态。航道：12环、36子节点；在path中间点、沿tangent+油门0.55的60帧里lane_boost曾激活且峰值>125m/s；移出走廊后lane_boost==0。纯函数：每星域 lane 12环/17路径点/4基地/切线归一化。
- 截图16张：在v2.0的14张基础上加`cruise.png`、`lane.png`，并重拍旧14张（标题背景能看到航道环，帮助19行仍完整，正常飞行/基地UI未回归）。实际预览确认HUD能看到 `巡航 CRUISE ×4.0`（速度242）与 `贸易航道 BOOST`（速度121），航道环在视野中可见。
- 本地导出 `build\STARFALL.exe`（**109,547,736 bytes**）实际运行 `--capture-mode=cruise` 退出0，产出1440×900新HUD截图（可见巡航×4.0速度264与航道环）；不上传 GitHub、不建Release，只推 main + tag v2.1.0（沿用用户指示）。

## 没做的

- Trade Lane 不自动转向/不自动连到下一环；需要玩家飞在走廊里、保持大致切线。没有tractor/入环动画、航道被打断、lane hacker 事件。
- 没有 Cruise Disruptor/水雷/鱼雷；没有引擎关闭滑行/减速漂移、自动巡航导航点到点（导航只给方向，不替你飞）。
- 没有动态经济/库存、警察/海盗遭遇、更多任务模板、独立模型/硬点、剧情链；这些按 alignment-review 的优先级下一轮起继续。
