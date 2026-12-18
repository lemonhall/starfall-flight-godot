# v2.11 通缉等级 / 机动派系巡逻艇 / 缴罚金撤销 / 猎人升级

状态：2026-12-18，已实现并验收。对应 [alignment-review.md](alignment-review.md) v2.10 复盘的首选：活世界此前只有静态巡查哨、通用掠夺者和确定性供给事件；缺少按派系记录的通缉、会移动的派系巡逻艇、撤销通缉的出口，以及持续违法后的升级追捕。本轮完成一条原创“违法→通缉→缴罚金清通缉”的小循环，并把每星域加入一艘机动派系巡逻艇。

## 对照原作

| 点 | 原版 Freelancer 2003 | v2.10 我们 | v2.11 本轮 |
| --- | --- | --- | --- |
| 派系通缉/记录 | 每个势力对你的声望决定敌对/执法；违法/走私/攻击会被罚/被通缉，交罚款或改善关系可解除 | 4条声望(ofa/helios/frontier/raiders)影响任务板/贿赂；没有按派系的通缉等级；查封只扣声望/没收罚款 | `wanted:{"ofa":0,"helios":0,"frontier":0}` 0–5级。带违禁品被巡查哨/巡逻艇查获：原有没收违禁货+15%罚款+声望−0.08外，**该派系通缉 +1**（最高5）。通缉仅影响该派系；不改变旧4条声望含义 |
| 被通缉后的盘查 | 通缉/敌对时警察会主动拦截/追捕 | 只有带违禁货才扫描（无货永不查）；没有通缉状态 | 只要本地巡查哨或机动巡逻艇范围内且 **携带货物 或 当前派系通缉>0** 就触发扫描。通缉Lv.1+且无违禁货：罚款当前信用点**20%**、该派系声望−0.06、`last_scan_result="wanted:<faction>"`，通缉等级不自动变；无通缉且无货不扫描、干净货放行（旧行为）。高等级通缉(≥2)自由飞行时召来巡逻艇（见下） |
| 会移动的派系巡逻艇 | 各区域有巡逻舰船在航行 | 每域1座静态巡查哨(PatrolPost，320m) + 自由飞行40秒随机2掠夺者；没有移动的派系舰船 | 每星域1艘 **FactionPatrol 机动巡逻艇**（新脚本`scripts/world/faction_patrol.gd`，使用原创Swift造型缩小+派系色信标）；在系统中心外侧540m的轨道中心、150–206m半径上确定性环绕，Game每物理帧`_update_faction_patrols`更新位置/朝向；title/base隐藏、飞行可见。HUD显示派系色菱形/环/标签 `OFA 巡逻艇 · NNNm`；靠近≤**260m**且条件满足时触发移动盘查（与静态巡查共用18s冷却与`_run_checkpoint_scan`）。它本身不主动射击，属于环境/检查舰而非完整战斗巡逻舰 |
| 通缉巡逻/赏金猎人升级 | 高悬赏/敌对会派更强猎手/赏金 hunter | 自由飞行40秒只会刷2个普通掠夺者 | 无合同且无敌机时40秒遇敌计时到：若某派系通缉≥2，改为`_spawn_wanted_patrol(faction, level)`：2艘该派系的通缉巡逻艇（复用RaiderShip AI/模型，但callsign `<FACTION>-PATROL-01/02`、显示名`<faction> 巡逻艇`、`is_wanted_hunter=true`、`patrol_faction=faction`），`set_endgame_tier(level)`按通缉等级缩放（Lv2 hull216/盾/弹伤/速度/间隔相应提高；Lv5更高）；HUD红色通知“通缉巡逻 // … 2机接近 · Lv.N · 交火将提升通缉”。仍可战斗或巡航逃离；不属于任务/不计mission进度。击毁一艘：该派系声望−0.06、raiders声望+0.02、**通缉+1**（最高5）并红色通知；普通掠夺者掉落/声望分支不变。无通缉≥2则仍是普通2机掠夺者巡逻（v2.4行为） |
| 撤销通缉/缴罚金 | 可到治安机构/基地缴罚款清除通缉/保释 | 只有+0.15声望的500CR `base_bribe`，与通缉无关 | `base_clear_wanted`：在docked的当前基地签发派系（STATIONS[base].issuer）有通缉时可付费清除该派系通缉：费用`300+250×当前等级`（Lv1 550 / Lv2 800 / Lv3 1050 / Lv4 1300 / Lv5 1550 CR），成功扣款、`wanted[issuer]=0`、该派系声望+0.03、保存；无通缉/钱不足/不在基地拒绝且不改状态。不清其他派系/不补货/不改变raiders声望。既有500CR声望贿赂保留不变 |
| 酒吧UI | 可查看通缉/缴罚金 | 酒吧headline/快讯/主线/任务板；无通缉 | `BaseMenu._render_bar`顶部新增一行“通缉档案 // OFA n/5 · HELIOS n/5 · FRONTIER n/5 [· 高等级通缉会召来巡逻艇/无通缉]”；当前基地签发方有通缉时下面出现行“本地 <派系> 通缉 Lv.N：缴纳罚金 N CR 可撤销（声望+0.03）”及按钮 **缴纳罚金 · 撤销通缉**→`_on_clear_wanted`中文status+refresh。截图`wanted.png`（OFA Lv2/HELIOS0/FRONTIER0、按钮800CR） |
| 存档/旧档 | 保释/罚金记录持久 | save无wanted | save新增`wanted` dict；load三派系clamp0..5，缺失/旧v1默认全0；start_new_career重置全0；存档持久。`get_wanted_status()`供UI/测试（wanted/local_faction/local_title/local_level/any_wanted/max_level） |
| 测试/验收 | — | — | 新增纯：`wanted_clear_cost` 550/800/1550/clamp5；`_test_wanted_patrols`（见下）；已改旧活世界测试：查获违禁后先确认OFA wanted1，再清零wanted后做clean扫描（原行为仍成立）；新增机器巡逻/FactionPatrol可能改变旧截图HUD但不改旧玩法断言。总 **1782 passed,0 failed** |

**仍未做/简化：** 机动巡逻艇本身不参与击毁/射击（只有通缉≥2后由独立通缉巡逻艇用现有掠夺者AI战斗）；不是完整的警察追捕/监狱保释/通缉随时间衰减/跨派系引渡；通缉只由违禁查获+击毁通缉巡逻艇触发（没有因攻击民用舰/偷货等更多来源）；通缉猎人仍是2机、到点触发，不会全星域持续尾随/呼叫增援；缴罚金只能在签发派系基地，不能远程；`base_bribe`与缴罚金是两条独立花费，不能用声望贿赂自动清通缉；没有通缉赏金板/玩家被悬赏/其他势力引渡。派系巡逻艇视觉复用Swift程序化模型（缩小+信标），不是专属巡逻舰模型。

## 实现/数据摘要

- `CareerCatalog`: WANTED_MAX_LEVEL=5、WANTED_COST_BASE=300、WANTED_COST_PER_LEVEL=250；`wanted_clear_cost(level)=300+250*clamp(level,1,5)`（550..1550）。
- `scripts/world/faction_patrol.gd`（新，class_name FactionPatrol）：Node3D，faction_id/accent_color；_ready()用`ShipBuilder.build_player_ship("swift")`缩小.78为`PatrolCraftModel`，加派系色OmniLight beacon；位置/朝向由Game移动。
- `RaiderShip`: 新增base_display_name/base_callsign/is_wanted_hunter/patrol_faction；configure_raider记录base名字/callsign；reset_raider重置is_wanted_hunter=false/patrol_faction=""并恢复base display/callsign，确保通缉猎人名字不会污染普通任务/自由掠夺者。
- `Game`: 常量WANTED_SCAN_FINE_RATE=.20、WANTED_SCAN_REP_PENALTY=.06、FACTION_PATROL_SCAN_RADIUS=260；vars wanted三派系0..5、faction_patrols:Array[Dictionary]。`_load_system_nodes`清理旧FactionPatrol、每星域生成1艘（center 540m极角.7+idx*.57、orbit_radius150+(idx%3)*28、speed .24+(idx%3)*.025、phase .6+idx*.9、radius260、title“<派系名> 机动巡逻艇”）；`_set_trade_lanes_visible`同时隐藏/显示；`_update_faction_patrols(delta)`在physics推进位置/朝向；HudView `_draw_patrol_markers`追加派系色菱形/环/`<SHORT> 巡逻艇 · NNNm`标签。
- `_update_checkpoint_scans`: static posts先、faction_patrols后；进圈且(cargo非空 OR wanted[faction]>0)才扫描；成功扫描设CHECKPOINT_COOLDOWN18；`_run_checkpoint_scan(post)`用post.title作来源名；无禁品且wanted>0→扣20%信用点/声望-.06/last_scan_result wanted:<faction>/红通知/save；无禁品wanted0→clean；有禁品→旧没收/15%罚款/-.08+`_add_wanted(faction,1)`/通知含通缉Lv；save。
- `get_wanted_status`、`_add_wanted(faction,amount=1)` clamp0..5、`_highest_wanted_faction(min_level)`、`base_clear_wanted`；save/load wanted；start_new_career wanted0。
- `_update_free_patrol_encounter`: 计时<=0时若`_highest_wanted_faction(2)`非空→`_spawn_wanted_patrol(f,level)`否则`_spawn_free_patrol()`；`_spawn_free_patrol` reset后`set_endgame_tier(0)`恢复基础。`_spawn_wanted_patrol`:2机在玩家前250/286m±56，reset后set_endgame_tier(level)、is_wanted_hunter/patrol_faction/display_name`<派系> 巡逻艇`/callsign`<SHORT>-PATROL-01/02`、active/fire cooldown；通知/音效。`_on_raider_destroyed` branch: if raider.is_wanted_hunter→adjust(f.action,-.06)、raiders+.02、_add_wanted(f,1)、红通知；else原三国声望调整（raiders-.025/ofa+.005/helios+.003）不变。
- `BaseMenu._render_bar`: 通缉档案行+本地通缉缴罚金行/按钮，`_on_clear_wanted` status；capture modes `wanted`(Kepler bar + credits5000 + wanted ofa2)与`patrol_ship`（leaves Kepler、玩家置于faction_patrols[0].node前方105m展示移动巡逻艇HUD）。
- 纯：wanted_clear_cost边界。runtime `_test_wanted_patrols`: 新档wanted全0/any false；Kepler faction_patrols1且FactionPatrol/OFA标题；等2物理帧node位置移动>0.5；进Kepler abandon→leave显示巡逻艇；直接`_run_checkpoint_scan(post)`带light_arms1/credits1000→wanted ofa1/credits850/rep−.08；空cargo再扫→last_scan_result wanted:ofa/credits680/rep−.06/wanted1；进Kepler credits5000→base_clear_wanted true→wanted ofa0/credits4450/rep+.03；再次clear false不扣；设wanted ofa2/credits5000，bar→`_on_clear_wanted`扣800→credits4200、wanted0、status含撤销本地通缉；设wanted ofa2→leave free→encounter timer.05等4帧→active[0,1] is_wanted_hunter两架、display_name含OFA/巡逻艇、callsign前缀OFA-PATROL、hull216；杀第一架→wanted2→3、ofa声望−.06；进Kepler设wanted{ofa4,helios1,frontier0}→存档→清零→load恢复精确值。
- 验收：全量`run_tests.ps1` **1782 passed,0 failed**（v2.10 1765 +17新/调整）；bot仍victory3/3,2900CR,136/115,84.6%,37.5s；**29张1440x900**（27旧图重拍 + 新增`wanted.png`与`patrol_ship.png`）；本地导出 `build\STARFALL.exe`（**109,638,736 bytes**）运行 `--resolution 1440x900 -- --capture-mode=wanted` 退出0并产出1440×900通缉档案/撤销界面截图；**不外传exe、无v2.11 Release**，只推main+tag v2.11.0。
- 下一轮（第11/12）：补导弹硬点/炮塔专属型号或独立船模细化、平衡/小缺口；第12轮做全量总复盘/最终验收/文档收束。
