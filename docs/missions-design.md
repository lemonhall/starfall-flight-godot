# v2.3 任务结构与原创三幕主线《失重回声》

状态：2026-12-18，已实现并验收。对应 [alignment-review.md](alignment-review.md) v2.2 复盘的最高优先 P0：在清剿/回收/斩首之外增加结构不同的合同，并补一条跨星域的原创三幕主线。**不复制《Freelancer》的角色、剧情、专有名词或对白；只模仿“主任务链 + 可重复随机合同 + 每阶段换基地/星域”的节奏。**

## 对照原作

| 点 | 原版 | v2.2 我们 | v2.3 本轮 |
| --- | --- | --- | --- |
| 随机合同 | 除赏金击毁外还有货运/押运/巡航等结构不同的工作；有难度/时限/区域 | 每基地3模板：clear / recovery / assassinate，全部击毁/牵引 | 每基地 **6模板**：原3类 + **时限速递 delivery**（真实货舱物品+目的地+倒计时）、**护航押运 escort**（带核心货物+3机尾随，不要求全灭，到目的港交货成功）、**航点巡查 patrol**（按顺序飞3个空间航点再回签发基地） |
| 任务时限 | 有任务失败条件/倒计时 | 无，除死亡不会失败 | 限时合同 HUD 顶部显示 `T-MM:SS`；`deadline_remaining` 每物理步递减；到时 `_fail_active_mission`：失败/扣声望/清货舱/显示“合同失败”，**不把飞行员炸死、不免费修船**，R回最近基地；非限时任务 `time_limit=0` 不变 |
| 主线战役 | 一条跨星域、多角色、多幕的 Campaign，任务之间有解锁/转场，不用无尽随机任务代替剧情 | 无；只有开场 intro 与无限board合同 | **原创三幕六段《失重回声》**：开普勒→子午→灰烬边疆→深渊；每幕2段，含速递/回收/跨星系押运/斩首/航点巡查/终局；完全原创角色与文本（档案员米拉·梭恩、清账人·赫尔、静默回声） |
| 任务 cargo | 货运有实际货舱占用/交付 | blackbox占1；投递类无 | delivery 带 `sealed_case`×2（占2格，容量不足不能接）；escort带 `escort_core`×1；接收时预装，完成/放弃/失败时清除；主线 I-1带1个封存数据匣；交付时按`mission_item_qty`移除 |
| 跨星系任务 | Campaign可带任务跨星系 | 任何active mission都禁门跳（防串状态） | `active_mission.allow_gate=true`的合同可带任务跃迁（仅主线/跨域护送）；普通board合同仍禁跳。`_perform_jump`不清active；到达新星域如任务有 slots 就重建敌机槽位；旅途保留cargo/progress；主线I-1/II-1真实跨星域 |
| 主线状态/UI | 有 journal/主线提示 | 无 | 存档 `campaign_stage` 0..6；酒吧顶部固定主线块：幕名/标题/简介/签发基地/奖励/声望；当state docked+当前基地为issuer+无active时出现“接取主线合同”；否则提示去哪个基地；完成后显示“主线档案 // 《失重回声》三幕已完成” |
| 结果面板 | 任务结算/失败原因 | 只区分胜利与“信号丢失” | 超时未死时显示 **合同失败**（原因/声望-0.12/货舱丢失/信用点船升级保留）；胜利最终段提示主线完成。原有死亡“信号丢失”路径保留 |
| 任务数据 | 多字段（目标/区域/难度） | 仅少量字段 | active_mission新增/使用 `destination_station/destination_system_id/time_limit/deadline_remaining/waypoint_count/waypoint_radius/waypoint_seed/waypoint_index/mission_item_qty/allow_gate/is_campaign/campaign_stage`；字典可JSON序列化，读档通用保留数值 |

**仍简化：** 没有独立友军护卫舰模型/真实拖航（escort是“携带护航核心，三机尾随；到达即成功”）；delivery不走NPC商船；patrol航点是固定半径球判定的空间点（无扫描小游戏）；campaign仅6段、无配音/分支对白/过场动画/QTE。

## 随机合同的新三种

定义在 `CareerCatalog._BOARD_EXTRAS`，附加到每个基地任务 profile 的3模板后，因此每基地展示 **6条**、随 `job_serial` 从6条整体轮换（原来3→6）。

1. **delivery 时限速递 · 封存数据匣**
   - `type=delivery, slots=[], target_slot=-1, required=0, reward=1900, rep=0.06, mission_item=sealed_case, mission_item_qty=2, time_limit=150.0, destination_pool=local`
   - `make_offers` 从同星域其它基地轮流选 `destination_station`（不重复issuer），替换 brief 中 `{destination}`；`destination_system_id`为同星域。
   - 接收：需2格空位，`add_cargo(sealed_case,2)`；飞控正常；目标 `限时速递 // 把 封存数据匣×2 送到 <destination> 靠港交付`；导航直接指向目的基地。
   - 判定：`is_mission_ready_at` 对delivery只认 `station_id == destination_station` 且cargo数量足；`request_dock` 到目的基地→`_complete_active_mission` 发钱/声望、扣货；其它基地靠港只开服务。
2. **escort 护航押运 · 密封核心**
   - `slots=[0,1,2], target_slot=-1, required=0, reward=2700, rep=0.09, mission_item=escort_core, qty=1, time_limit=240.0, destination_pool=local`
   - 接收：需1格，`add_cargo(escort_core,1)`；`_launch_active_mission` 仍 `_setup_mission_enemies()` 生成3个尾随掠夺者；`required=0` 所以不计“必须击杀”，`_update_objective` 对 required<=0 不提示返航；HUD显示“合同进行中”。
   - 目标：`护航押运 // 抵达 <destination> 靠港交付（可战可避）`；杀死敌人不会让 Mission progress>0（required0 clamp），到目的基地并仍有核心→成功；敌人未清也能靠港交付（测试显式验证）。
3. **patrol 航标巡查 · 三处信号源**
   - `slots=[], required=3, reward=2200, rep=0.07, time_limit=180.0, waypoint_count=3, waypoint_radius=110.0, waypoint_seed`
   - 航点 `UniverseCatalog.patrol_waypoints(current_system_id, seed, count)` 确定性生成：围绕星域中心，极角按 seed/系统/序号变化，半径310–494m，高度±135m；`make_offers`给seed加job_serial*7+offset*13。
   - `_launch_active_mission` 清 `waypoint_index=0`、progress=0；`_get_mission_waypoints` 返回3点。`_physics_process` 的 `_update_mission_runtime` 每步检查当前位置到当前waypoint距离<=radius；命中后waypoint_index++、progress、kills同步，提示“已记录异常回波 // 下一航点 x/3”；第3个后 `_update_objective` 提示返回issuer；回签发基地dock成功。
   - HUD目标实时显示 `巡查航点 i/3 · 距 NNNm`；无敌人。

## 原创三幕主线《失重回声》

`CareerCatalog.CAMPAIGN_STAGES`（6条）与 `campaign_mission(stage)`；Game `campaign_stage: int 0..6`。每段完成后 `campaign_stage=stage+1` 并保存；`get_campaign_status`返回当前stage/act/act_title/title/brief/issuer/available_here/mission；`completed`只在stage>=6。废弃/失败/死亡不推进stage，仍可在当前issuer重接。

| stage | 幕 | 标题 | 签发/目的地 | 类型/目标 | 奖励/声望 | 备注 |
| --- | --- | --- | --- | --- | --- | --- |
| 0 | 第一幕·静默航标 | I-1 失真的遥测 | kepler7 → meridian_tech | delivery: sealed_case×1, time300s, allow_gate | 2400 CR / +0.10 | 开普勒→子午1跳，真实跨域速递 |
| 1 | 第一幕·静默航标 | I-2 被改写的信标 | meridian_tech | recovery: slots[1,2,3], target_slot2, blackbox×1 | 2800 / +0.10 | 同星域，黑匣回收 |
| 2 | 第二幕·灰烬回执 | II-1 穿越灰烬 | meridian_tech → cinder_freeport | escort: escort_core×1, slots[0,1,2], required0, time360s, allow_gate | 3400 / +0.12 | 跨域押运（多跳）；每跳后新星域再刷3机 |
| 3 | 第二幕·灰烬回执 | II-2 清账人 | cinder_freeport | assassinate: slots[3,4], target_slot4 | 4600 / +0.12 | 护卫不计，头目“清账人·赫尔” |
| 4 | 第三幕·远星门 | III-1 远星门的三个刻度 | abyss_watch | patrol: 3点, radius125, seed71, time300s | 5600 / +0.15 | 位于深渊，需先自行飞至Abyss Watch（从Cinder自由港自由飞行，可星图规划） |
| 5 | 第三幕·远星门 | III-2 静默回声 | abyss_watch | assassinate: slots[1,4], target_slot4 | 9500 / +0.20 | 终局；完成后 `last_mission_result.campaign_complete=true`、HUD结果提示主线归档、酒吧显示“档案完成” |

剧情文本全原创：OFA档案员米拉·梭恩追查重复的伪遥测→子午精密所读出被改写的掠夺者导航中继→坐标指向灰烬边疆的自由港与“灰烬回执”核心→清账人·赫尔→深渊远星门的三个异常刻度→回答信号的指挥机“静默回声”。不使用原版角色/派系/台词/地名；「星域/基地」也沿用本项目自己的原创命名。

## 实现/数据流

- `CareerCatalog`：MISSION_ITEMS 加 `sealed_case`（封存数据匣）、`escort_core`（护航核心）；`commodity_name`也查 MISSION_ITEMS（否则HUD显示原始id）；`_BOARD_EXTRAS`、`CAMPAIGN_STAGE_COUNT/STAGES`、`campaign_mission(stage)`；`make_offers`合入extras、去重轮换、填destination/time/waypoint_seed；`mission_target_text`新增delivery/escort/patrol；`mission_type_label`新增中文/英文标签。
- `UniverseCatalog.patrol_waypoints(system_id, seed,count)`生成确定性3D航点。
- `Game`：新增 `campaign_stage`、get_campaign_status/get_mission_waypoints/_discard_mission_cargo；accept任务前检查投递/押运货物容量、add_cargo、campaign不轮换job_serial；_launch不删delivery/escort cargo（仅recovery清黑匣）、设置timer/waypoint_index/nav目的地（跨域调plan_route_to_system）；abandon移除mission cargo；`is_mission_ready_at` delivery/escort只认目的地+cargo、patrol走issuer+progress；目标文本/HUD timer；`_update_mission_runtime`巡逻capture+timer递减；`_fail_active_mission`（alive失败路径）；`_complete_active_mission`按mission_item_qty扣货、推进campaign_stage、标记campaign_complete；`request_jump`仅无active或allow_gate可跳；`_perform_jump`到达新星域为有slots的active重刷敌机；`continue_after_result`只有alive=false才repair（超时失败不免费修）；save/load campaign_stage。
- `BaseMenu._render_bar`顶部加主线块与“接取主线合同”；市场headline仍在；6条offers按原scroll列表显示。
- `HudView._draw_mission_panel`顶部支持timer `T-MM:SS`，无progress的delivery/escort显示“合同进行中”而不是“当前无合同”；`GameHUD._fill_result`支持alive超时失败“合同失败”与campaign完成note；死亡“信号丢失”保留。
- 新截图 `delivery.png`（限时速递HUD：T-02:xx、封存数据匣×2、目的地）与重拍 `base-bar.png`（主线入口+6任务板）；截图总数见README。

## 验收

- `run_tests.ps1` 当前全量见 README（v2.3新增后为 **1168** 项·0失败）。
- `_test_new_job_shapes`：基础仓库 abandon intro→bar campaign+6任务；delivery接取载入sealed_case×2/required0/timer>0/HUD目标含靠港交付/本地导航dest；到dest request_dock→victory/credits+reward/cargo consumed/进入dest基地；第二次delivery把deadline_remaining设0.05，4物理帧后→state dead、player.alive、active/cargo空、failure_reason含时限、credits不变、ofa−0.12、R回kepler、hull77不免费修；escort接取escort_core×1/required0/slots[0,1,2]刷3机/dest dock→victory发2700并扣core（敌未清）；patrol接取无敌人、三waypoint依次电传到点每点await2帧→progress1..3、目标变返回+靠港、回kepler dock发2200。
- `_test_original_campaign`：新档stage0→Kepler bar abandon后available_here；接I-1 campaign不增job_serial、载sealed_case1、dest meridian_tech、allow_gate/route≥2；真实1跳→meridian/nav meridian_tech/active与cargo完整；market ticks+1；dock Meridian Tech→victory stage1/credits+2400/货清除/未complete→enter base I-2 available；I-2杀2号→progress1→B牵引黑匣→回Meridian Tech→vic stage2/+2800/清除；II-1 escort到cinder_freeport跨多跳，每跳后active/escort_core保留、到cinder重刷[0,1,2]、dock victory stage3/+3400/清core；II-2 [3,4]杀3不推进、杀4推进、dock cinder freeport victory stage4/+4600；自由飞行cinder→abyss（星图规划）dock Abyss Watch；III-1 patrol无敌人3航点依序记录→dock abyss watch victory stage5/+5600；III-2终局[1,4]杀1不推进、杀4推进→dock abyss watch victory stage6/+9500/campaign_complete；完成态get_campaign_status.completed/title档案完成/bar归档块；存档→改campaign_stage0→load恢复6与last_station abyss_watch。
- 旧回归更新：全32基地make_offers现在size6且6种类型均合法（destination同星域非自身、qty/time、brief含dest；patrol count3/radius>=100/time>0）；bar opening offers 6、bribe后6；原有 clear/recovery/assassinate 流程保持。
- 自动通关bot仍 intro clear（不用campaign/新任务）输出见 README；本地导出 `build\STARFALL.exe`（**109,576,936 bytes**）实际运行 `--capture-mode=base` 退出0并产出1440×900主线酒吧截图；**不上传exe、无v2.3 Release**，只推main+tag v2.3.0。

## 仍未做 / 下一优先级

- Campaign为6段文本链，无独立NPC模型/对白轮播/过场/分支选择/配音；护航没有实体友军；无随机事件链、派系执法/巡逻遭遇；没有独立船模/硬点/炮塔；星域/基地规模仍8/32（原版约40+/100+）。下一轮首选：派系执法/巡逻/随机护航遭遇 + 经济事件（NPC商船/供给冲击），再向武器硬点/炮塔与星域扩量。
