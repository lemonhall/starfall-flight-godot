# v2.4 活世界：巡查哨/违禁品、自由航行遭遇、经济供给事件

状态：2026-12-18，已实现并验收。对应 [alignment-review.md](alignment-review.md) v2.3 复盘的下一优先 P1：给已有宇宙加入派系检查、随机敌意遭遇和与经济挂钩的供给冲击，让自由航行不是空场，贸易/走私/声望有后果。

## 对照原作

| 点 | 原版 | v2.3 我们 | v2.4 本轮 |
| --- | --- | --- | --- |
| 警察/巡逻检查 | 警察/执法舰在星域巡逻，可扫描非法货、罚款/没收、声望后果；不同势力禁运品不同 | 无；敌机只存在任务; 24商品都是合法静态货 | **每星域1座阵营巡查哨**（程序化PatrolPost，半径320m扫描）；按辖区禁运表扫描，查出后没收全部违禁货物、罚当前信用点15%、签发方声望−0.08并保存；干净货只放行。HUD显示巡查哨标记/距离；基地交易行 `[禁运]` 红字提示 |
| 违禁品/走私 | 某些货在特定势力非法，可绕巡逻/被扫描 | 无非法属性 | `CONTRABAND_BY_FACTION`: OFA禁 `counterfeit/alien_artifacts/light_arms`；HELIOS禁 `counterfeit/alien_artifacts/tobacco`；FRONTIER只禁 `alien_artifacts`；RAIDERS无可罚检查。同一货在不同辖区合法/非法；任务物品不算违禁品。跨星域可低买高卖同时承担不同辖区风险 |
| 自由航行敌意遭遇 | 星域中有巡逻/海盗/赏金 hunter 随机接触，非任务也交战 | 自由飞行无敌人（清场后永远空） | 无合同、无敌机存活时，**40秒自由飞行计时**到点生成2架掠夺者巡逻队（前方245/283m±58m），可锁定/击毁/掉落/声望，**不产生任务进度/奖励**；有任务或活的遭遇敌机时计时重置；切星域/靠基地重置。保留普通/巡航驾驶逃离或战斗 |
| 经济事件/供给冲击 | 基地新闻、货源/需求与事件，价格库存随NPC行为变化 | 玩家买卖改变库存+固定18%回补；没有独立供给事件 | `advance_world`在每次真实门跳/合同交付调 `advance_markets(1)`，**每4个周期**触发一次确定性供给冲击：选基地+当地挂货，短缺时库存−9（买价升）或过剩时库存+12上限72（卖价降）；`last_market_event`新闻存入存档，酒吧顶部“银河快讯”显示；后续周期仍按18%回补 |
| 导航/可视 | 警察哨/巡逻可见 | 基地/门/航道环/基地标记 | PatrolPost程序化扫描环+信标灯（OFA琥珀/HELIOS青/FRONTIER粉）；HUD菱形+“巡查哨 · NNNm”；在title/base不渲染；bar headline + flash news |
| 存档 | 世界状态 | v2.3 save：market_stock/ticks/campaign等 | 新增 `last_market_event` 到save/load；market_state本身已含事件后库存；`_reset_market_state`清新档新闻/ticks；last_scan_result不存档（瞬时反馈） |

**仍是简化：** 巡查哨是静态检查信标，不是会追人的巡逻舰/登舰动画；扫描只在进入320m圈且携带货物时触发、18s冷却，无躲扫描小游戏；违禁规则按辖区，不按基地个体；自由巡逻是2架复用RaiderShip，没有“投降/通信/赏金等级”；经济事件是确定性周期冲击，不是NPC商船实时搬运；无通缉令/监狱/贿赂撤销通缉。

## 规则/实现

### 巡查哨 + 违禁品
- `CareerCatalog.CONTRABAND_BY_FACTION`、`contraband_list(faction)`、`is_contraband(faction,item)`。
- `UniverseCatalog.patrol_posts_for_system(system_id)`：每星域1个，faction=SYSTEMS[system].faction，id `<system>_patrol_0`，title `<星域名> 联合巡查哨`，position半径555m的确定性极角（角1.13+sys_idx*0.83）、y=112+sys_idx%3*24；`radius=320.0`，rotation确定性。Game `_load_system_nodes` 重建并释放PatrolPost节点，存 `patrol_posts=[{node,position,radius,faction,title,id}]`；`_set_trade_lanes_visible`同时控制它们，title/base隐藏、飞行显示。
- `scripts/world/patrol_post.gd`（新）：Hub球、ScannerBand发光torus、UpperRing、6 fins、4 beacons、OmniLight；accent按faction。
- `Game._physics_process` (playing) → `_update_checkpoint_scans(delta)`：cooldown>0则递减；仅当player.alive、cargo非空时检查最近post，dist<=post.radius → `_run_checkpoint_scan(post)`，设cooldown=18s。
- `_run_checkpoint_scan(post)`：取post.faction和cargo keys；若没有contraband → `last_scan_result="clean"`、notice“巡查扫描 // <faction名>：货物合规 · 放行”，不改钱/货/声望。否则：遍历没收所有违禁货物（`remove_cargo(item,当前数量)`），合法货保留；`fine=min(credits, round(credits*0.15))`，credits-=fine；`_adjust_reputation(faction,-0.08)`；`last_scan_result="seized:<ids>"`；红色notice含faction名/货物中文名/罚款/声望；save_career。无违禁品时不会消耗cooldown?（仍会设18s冷却；免费再入需等）。
- HUD `_draw_patrol_markers`: 1500m内可见的菱形+环+“巡查哨 · NNNm”，按faction色；title/base不显示；不占用T导航（T只基地/门航线）。
- BaseMenu交易：每行名称若 `is_contraband(base.issuer,item)` 则显示红色 `[禁运]`并整行名称红；副标题提醒“买卖推动库存/报价…[禁运]品会被巡查哨扫描”。OFA Kepler的轻武器/仿制软件/异星遗物红标；Frontier只有异星遗物红标；Helios烟草红标。
- 测试（`_test_living_universe`）：Kepler加载1个OFA post；接ink→clear intro→free flight；cargo={light_arms2,water3}, credits1000进入post位置→light_arms没收/water保留/credits850/ofa−0.08/scan_result含light_arms/飞行员alive/无active；设cooldown0,cargo water3再进→scan clean/water3/credits850/ofa不变。纯测试检查OFA/HELIOS/FRONTIER表与每星域1 post faction一致 radius320 position>200。

### 自由飞行遭遇
- 常量 `FREE_PATROL_INTERVAL=40.0`；Game `_encounter_timer` 初始=40。`_load_system_nodes`每次重建重置40；`_base_launch_prologue`不特别改（换系统/leave已经经过load/之前free launch timer可保留？free flight离开base后 timer来自进入base前；在`_launch_free_flight`/`_launch_active_mission`最好也重置40。本轮代码在`_load_system_nodes`、任务为空且无敌机时递减；若任务中/遇敌alive则回40）。本段现状：`_physics_process` → `_update_free_patrol_encounter(delta)`。
- `_update_free_patrol_encounter`: 若active_mission非空 → timer=40 return；若任一raider.alive&&active → timer=40 return；否则timer-=delta，<=0 → `_spawn_free_patrol()`，timer=40。
- `_spawn_free_patrol`: forward/right基于玩家；enemies[0], enemies[1] 调 `reset_raider(player.pos + forward*(245/+38) + right*(∓58) + up(18/+22), player, asteroid_field, index, 0.4+index*1.7)`，set_active(true)，设置 `_fire_cooldown=1.3/2.0`，`_select_best_target()`，notice“自由航行遭遇 // 掠夺者巡逻队 2机接近”，音效。active_mission保持空，kill_goal保持0；击毁走正常声望/掉落但 `_on_raider_destroyed`的mission counts=false。两机击毁后`_ensure_target_valid`无目标，timer重新计时。
- 测试：新档clear intro→leave free；cargo空，设`_encounter_timer=0.05`等4物理帧→state playing/active空/_active_raider_slots==[0,1]/target非空/kill_goal==0。
- 简化：不是警察追捕；不按声望触发其他派系舰；遇敌可通过巡航离开，不是强制。

### 供给事件
- `advance_world(ticks=1)`：ensure market → for each tick `advance_markets(1)`，若 `market_ticks>0 && %4==0` → `_apply_market_event()`。门跳 `_perform_jump`、任务完成 `_complete_active_mission` 调用 `advance_world(1)`（替换原直接 advance_markets(1)）；直接 `advance_markets` 的旧经济测试/内部回补逻辑保持纯粹。
- `_apply_market_event()`：seed=market_ticks*37+11；base=STATION_ORDER[seed % 32]；items=market_items(base)；item=items[(seed/3)%count]；当前stock；seed偶数 → shortage `stock=max(0,stock-9)`；奇数→surplus `stock=min(72,stock+12)`；设置 `last_market_event` 文本（周期#、基地名、商品中文名、新库存、短缺买涨/过剩卖压）。例cycle4：`周期 #4 · 远星门观测所 的 仿制软件 到港超量，库存升至 36（过剩，卖价承压）`（Demo商店可能不同，确定性）。
- Save `last_market_event`；load恢复；`_reset_market_state`清空news与ticks。MarketState已保存，所以事件库存与后续回补一致；旧档缺字段默认空/0。
- BaseMenu `_render_bar`: 市场headline下方显示紫色“银河快讯 // last_market_event”；交易界面市场周期号同源。
- 测试：新档ticks0/news空；`advance_world(4)`→ticks4/news含“周期 #4”/有1–3个本地stock!=24；保存→reset(清ticks/news)→load→ticks4/news相同/market_state深等于保存前。截图 `inspection.png`（查获违禁品、credits850、巡查哨）与 `base-bar.png`（cycle#4银河快讯+主线+6任务）重拍预览通过。

## 验收
- 全量 `run_tests.ps1` 见 README（v2.4 本轮 **1194 passed, 0 failed** 量级）；自动通关 bot仍 intro clear：victory3/3, 2900CR, 136/115,84.6%,37.5s。
- 截图：18张旧图更新/保持 + 新增 `inspection.png` =19张（1440×900全屏重拍）；实际查看巡查哨/查获通知、街头银河快讯+主线+任务板、交易禁运红标（`base-trade`重拍）并确认不溢出。本地导出 `build\STARFALL.exe`（**109,586,072 bytes**）实际运行 `--capture-mode=inspection` 退出0并产出1440×900巡查哨查获截图；**exe不上传、无v2.4 Release**，只推main+tag v2.4.0。
- 纯/runtime tests: contraband/patrol rules, scan seize/clean, free patrol spawn, market event tick4/persistence.

## 下一优先级（v2.4复盘）
- v2.4补了“世界会检查/袭击/扰动市场”的被动层；仍缺可见的**移动派系巡逻舰/通缉追捕/贿赂撤销通缉/走私暗舱/扫描规避**，以及NPC商船护航/生产链。下一轮首选 **武器硬点/逐炮购买与安装/炮塔视角 + 更独立的船模型**（来源 alignment-review P1），然后更多派系动态与星域扩量；P2 engine-kill/漂移/水雷/巡航干扰弹/角色对白/多人保持。
