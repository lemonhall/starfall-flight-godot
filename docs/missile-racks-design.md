# v2.12 逐船导弹挂架（2–3个）/按键槽位/装备商切换型号

状态：2026-12-18，已实现并验收。对应 [alignment-review.md](alignment-review.md) v2.11 复盘最后聚焦装备轮的一部分：此前导弹只有全局库存与三种型号按键5–7，任何座驾都可用三种；没有逐船导弹挂架/挂载差异。本轮补上每船 **2或3个导弹挂架**、默认挂载、装备商切换未挂型号、按键槽按挂架映射、存档与换船适配。全原创数值，不改原版资产。

## 对照原作

| 点 | 原版 Freelancer 2003 | v2.11 我们 | v2.12 本轮 |
| --- | --- | --- | --- |
| 导弹发射硬点 | 各船有不同导弹/鱼雷挂架/发射位，部分船不适合/不能挂全部 | 所有船共享3种导弹库存，按键5–7直接选3种，没有硬点/挂架/逐船差异 | `CareerCatalog.SHIP_MISSILE_SLOTS`：**每船2或3个导弹挂架**（2挂架：Swift、Mule、Clydesdale、Courier、Prospector、Hermes、Packhorse、Hauler=8艘；3挂架：其余13艘含Kestrel/Peregrine/Aegis等）。新增 Game `missile_loadout:Array[String]`，长度=挂架数 |
| 默认挂载 | 船出厂/购买时有默认/可换装 | 无挂载概念 | `CareerCatalog.default_missile_loadout(ship_id)`：Kestrel3 → `["javelin","eraser","stalker"]`（与旧键5/6/7完全一致）；任何2挂架船默认 `["javelin","eraser"]`；3挂架船三种全装。新档/旧档缺字段按ship_id给默认 |
| 按键选择 | 按键切武器/导弹组，用当前选中发射器发射 | 固定按键5=标枪 6=抹除者 7=潜行者；任何船都可三选一 | `_select_missile_slot(slot)`现在按**挂架槽**读取`missile_loadout[slot]`并设`selected_missile_slot=slot`/`selected_missile`=该槽型号；HUD“副武器 [slot+5] 型号 ×弹药”用选中槽位。Kestrel默认三槽顺序不变→旧按键5/6/7与旧测试保持；2挂架Swift只有[5]/[6]，按7提示/无变化（`_select_missile_slot`拒绝越界）。Q `_fire_missile`仍发射当前`selected_missile`、扣除该型号共享弹药库存、计入 missiles_fired/missiles_by_type |
| 换装/差异 | 可在船厂/装备商换导弹；不同船挂载不同 | 无 | BaseMenu装备商新增 **“导弹挂架 // MISSILE PYLONS”** 区（硬点/炮塔之后）：说明2–3挂架/按键5–7/Q/库存共享；逐行显示 `挂架 NN · 按键 [slot+5] · 型号 · 弹药 当前/上限` 与该型号船体/护盾伤害、追踪、最高速、备注；每行“切换型号”按钮→`_on_cycle_missile_slot`→`base_cycle_missile_slot(index)`：docked限定、槽位有效，按MISSILE_ORDER顺序寻找**尚未装在本船其他槽**的下一型号并替换，返回true保存；3挂架船已装齐三种→无其他未装型号，按钮禁用；2挂架船可在3种里换掉某槽为第三种（例：Swift [Javelin,Eraser] → 槽2换Stalker → 槽1换Eraser → [Eraser,Stalker]）。空/无效索引拒绝 |
| 换船适配 | 换船后导弹能力随新船 | 换船无导弹差异 | `_resize_loadout_for_ship(new_id)`新增导弹挂架适配：保留旧挂载前缀（去重/有效），不足时用新船默认型号补齐未装类型到 `missile_slot_count(new_id)`，多余的丢弃（导弹是共享弹药库存不是硬件物品，无退款）；selected_slot重置0/selected_missile=新首槽；例Kestrel3全3→Swift2保留前两[Javelin,Eraser]；Swift2两型→Kestrel3保留两型并补缺失Javelin/依此；双向唯一不重复 |
| 存档/旧档 | 导弹/挂架状态持久 | save有missile_stock/selected_missile固定 | save新增 `"missile_loadout": missile_loadout.duplicate()`；load按ship_id槽数校验每项为MISSILES已知型号，缺失/非法槽用默认型号补齐，并设selected_slot0/selected_missile首槽；旧v1档无字段→按ship默认（Kestrel三挂架Javelin/Eraser/Stalker）；新档按船型默认；存档保留换装后的2挂架组合。弹药库存/上限仍按型号共享，不受挂架影响 |
| UI/验证 | — | HUD副武器行/装备商导弹补给 | HUD副武器槽位号用`selected_missile_slot+5`（2挂架船不会出现[7]）。截图 `missiles.png`：Swift 2挂架装备商界面：挂架01 Javelin 6/6、挂架02 Eraser 3/3、两个“切换型号”按钮启用；旧Kestrel `combat.png`仍显示标枪默认[5]；`outfitting.png`等重拍保持 |

**仍未做/简化：** 2–3挂架是上限差异，不是每船独立4挂架/专属发射器模型；没有逐挂架独立弹仓/装填时间（仍共享 `missile_stock` 按型号）；不能在装备商购买/卖回“发射架硬件”，只切换已有三种导弹的挂载组合；没有新增导弹型号（仍Javelin/Eraser/Stalker三种），没有鱼雷/水雷/哨兵/巡航干扰弹；没有各挂架不同发射位置/冷却；3挂架船无换装选择（默认全三型），只有2挂架船有实际换装自由度；按键7对2挂架船不可用；无 missile mastery/逐型号升级。下一轮（第12/12）是全量总复盘/最终验收/文档收束，不再新增大系统。

## 实现/数据摘要

- `CareerCatalog`: SHIP_MISSILE_SLOTS 21船2/3；`missile_slot_count(ship_id)`；`default_missile_loadout(ship_id)->Array[String]`（defaults `[javelin,eraser,stalker]` 按slot取模填充，Kestrel三槽=>旧顺序；Swift两槽=>[javelin,eraser]）。
- `Game`: vars `missile_loadout:Array[String]`、`selected_missile_slot:int=0`；start_new_career `missile_loadout=CareerCatalog.default_missile_loadout(ship_id); selected_missile_slot=0`；`_resize_loadout_for_ship`适配保留旧前缀/去重/默认补齐/重置slot0；`base_cycle_missile_slot(slot_index)`（docked、valid、找未装候选、替换、保存）；`_select_missile_slot(slot)`按 `missile_loadout[slot]` 设置 selected_missile_slot/selected_missile（越界/未知返回，不通知？保留原notice）；`_fire_missile`不变（仍用selected_missile库存/弹药）；save payload加missile_loadout；load校验型号/槽数/补齐/默认/selected_slot0；旧字段缺失默认。
- `BaseMenu._render_equipment`追加导弹挂架区（逐槽状态/数值/切换型号按钮；3挂架按钮禁用）；`_on_cycle_missile_slot(slot_index)`中文status（成功“导弹挂架 NN 已切换到 型号；飞行中按 [slot+5] 选择。”/失败提示）并refresh；HudView `missile_slot=selected_missile_slot+5`；capture mode `missiles`（买Swift，装备商滚到底部展示2挂架）。
- 纯：21船missile_slot_count全2/3、default长度=槽数、每项合法型号、2挂架8艘/3挂架13艘、Kestrel `[javelin,eraser,stalker]`/Swift `[javelin,eraser]`。
- Runtime `_test_missile_racks`: 新档Kestrel三挂架[标枪,抹除者,潜行者]/slot0/javelin；`_select_missile_slot(1)`→slot1/Eraser、`(2)`→slot2/Stalker（旧键6/7行为）；进Kepler credits200000→买Swift→loadout `[javelin,eraser]`/len2/slot0/javelin；leave→select1→slot1/Eraser；select2被拒保持slot1/Eraser；进Kepler equipment→`_on_cycle_missile_slot(1)`→`[javelin,stalker]`/status含导弹挂架02/STALKER；`_on_cycle_missile_slot(0)`→`[eraser,stalker]`/status含导弹挂架01；无效slot2/-1拒绝；买Kestrel→`[eraser,stalker,javelin]` len3（保留两型+补缺失Javelin）；Kestrel `base_cycle_missile_slot(0)`false（已满3型无替代）；再买Swift→`[eraser,stalker]`；cycle slot1→`[eraser,javelin]`；temp save→覆盖loadout→load恢复exact Swift两挂架/slot0/Eraser；写旧v1档→load默认Kestrel `[javelin,eraser,stalker]`。
- 验收：全量 `run_tests.ps1` **1877 passed,0 failed**（v2.11 1782 +95新，含21船纯循环+导弹runtime）；bot仍victory3/3,2900CR,136/115,84.6%,37.5s；**30张1440x900窗口截图**（29旧图重拍 + 新增`missiles.png`）；本地导出 `build\STARFALL.exe`（**109,642,592 bytes**）运行 `--resolution 1440x900 -- --capture-mode=missiles` 退出0并产出1440×900导弹挂架装备界面截图；**不上传exe、无v2.12 Release**，只推main+tag v2.12.0。
- 下一轮（12/12 最终）：全量对照/逐项复盘、README与所有文档/计数/截图/存档旧档最终复核、最终import/full tests/bot/exe smoke/远端tag与无Release/exe不上传检查、清楚说明“最高完成哪里/仍简化哪里”，不把未做的说成完成。
