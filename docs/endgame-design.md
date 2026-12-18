# v2.8 终局行动「回声断层」— 三波试炼 / 档位成长 / 可重复后日谈

状态：2026-12-18，已实现并验收。对应 [alignment-review.md](alignment-review.md) v2.7 复盘的首选：星域规模刚扩到12/48，但主线终局仍停在Abyss，新边疆天顶没有专属后期目标。本轮在 **Zenith Crown 的天顶塔城（zenith_spire）** 加入原创可重复终局循环，完成《失重回声》三幕（`campaign_stage>=6`）后解锁。全原创名称/文本/数值。

## 对照原作

| 点 | 原版 Freelancer 2003 | v2.7 我们 | v2.8 本轮 |
| --- | --- | --- | --- |
| 主线结束后的后期目标 | 主线完成后仍可自由飞行/接高级赏金/收集顶级装备/探索更危险区域；终局不是简单关服 | 六段原创主线到Abyss后结束；`campaign_stage=6` 后游戏继续但只剩普通自由合同/贸易/探索；新天顶星域无专属目标 | **终局行动「回声断层」**：主线完成后在天顶塔城开放，T1–T12 档位可重复挑战；清除后保底奖励/声望，自动解锁下一档；无强制终点，可在已解锁档位重选再战。是后日谈/挑战循环而非盗版原版终章 |
| 后期战斗强度 | 后期更强敌机/更复杂战场 | 同一RaiderShip配置（非ace 180hull/不同盾；ace450hull/170shield等）贯穿全部任务 | **3波共10机**：wave1 `[0,1]`=2机 → 清完等1.5s → wave2 `[0,1,2]`=3机 → 等1.5s → wave3 `[0,1,2,3,4]`=5机（4号槽为ace）。进度跨波累计：2→5→10；最终回天顶塔城结算。
| 难度档位成长 | 等级/敌人强度随区域/任务提升 | 无难度档 | **T1–T12 确定性缩放**（`RaiderShip.set_endgame_tier`）：hull×`1+0.20*(T-1)`（180→T2 216、T12 576；ace450→T2 540、T12 1440），shield×`1+0.12*(T-1)`，bolt_damage×`1+0.06*(T-1)`，max_speed×`1+0.02*(T-1)`，fire_interval×`1-0.025*(T-1)`（下限0.8s）；最高T12为hull3.2×/盾2.32×/弹伤1.66×/速度1.22×/射速约1.38×。非endgame任务/新档会以tier0恢复基础值，旧战斗基线不变 |
| 奖励与解锁 | 后期任务给更好钱/装备，挑战越大回报越高 | 随机合同奖励不随难度档位 | `endgame_reward(T)=3200+1800*T`：T1 5000 CR、T2 6800…T12 24800 CR；声望 `min(.24,.10+.01*T)`（T1 .11，T12 .22）。每次完成都发钱/声望/计 `missions_completed`/`endgame_clears++`/`advance_world(1)`；`endgame_best_tier=max(old,T)`；首次通过该档标记`endgame_first_clear`并解锁下一档；可重打已解锁低档；最高可挑战 `min(12,best_tier+1)`（初始仅T1） |
| 解锁/入口 | Campaign完成后才给后期内容 | 无 | `get_endgame_status`: `unlocked=campaign_stage>=6`；`available_here=unlocked & state docked & docked_station_id=="zenith_spire" & active_mission empty`。酒吧顶部（campaign块之后）在完成主线后显示金色 **终局行动 // 回声断层 [已通关N次·最高TT]**、后日谈简报、当前档位/最高可挑战/奖励/声望、降档/升档按钮（到达边界禁用）、**开始终局行动**按钮；未完成主线不显示该块（不剧透/不增初始UI负担）；已解锁但人在别处/有active时显示前往天顶/先完成合同提示 |
| 存档/结局后状态 | 单人存档保留战役后状态 | save有campaign_stage | save新增 `endgame_tier`/`endgame_best_tier`/`endgame_clears`；load校验（tier限制在1..min(12,best+1)）；旧档默认tier1/best0/clears0；新档重置；`get_endgame_status`服务UI/测试；HUD胜利结算若`last_mission_result.endgame_clear`显示“终局行动「回声断层」T?已结算：累计通关N次，最高T?；[新一档解锁/可重选档位再战]” |
| 任务运行扩展 | 多阶段/多波/Boss | active_mission只有clear/recovery/assassinate/delivery/escort/patrol | 新type `endgame`：独立 `endgame_mission(tier)`；`is_endgame:true`；`slots=[0,1,2,3,4]`为全波合并槽域；`wave`1..3；`wave_count=3`；`wave_delay`1.5；`required=10`累计；`allow_gate=false`；不轮换job_serial。`_setup_mission_enemies`对endgame按当前波槽位生成并设置tier缩放；`_launch_active_mission`重置wave1/delay0；`_update_endgame_runtime`监测当前波存活归零→1.5s后下一波生成并选择目标/播报；HUD既有进度条10格显示总进度；目标文本：`回声断层 T2 · 第3/3波 · 敌机5 · 总进度5/10`或延迟“增援接近…”或完成“返回天顶塔城靠港结算”。`get_mission_panel_data` type label `终局行动 / ECHO RIFT` |

**仍未做/简化：** 敌人/掉落/弹道仍是现有RaiderShip与普通loot（没有终局专属Boss模型、专属新武器/装备/船、独立战场/竞技场边界或环境机制）；没有剧情对白/过场/角色配音；档位是确定性数值缩放而非随机词缀/多模式（没有限时、护航、平台防守等变体）；没有排行榜/无尽模式（上限T12）；奖励为CR+声望（首次通关无专属实物）；未改主线终局过场。后续可做独立船模/10级武器/移动派系巡逻舰，或继续加终局词缀/专属掉落。

## 数据/实现摘要

- `CareerCatalog`: `ENDGAME_MAX_TIER=12`；`endgame_reward(tier)`；`endgame_mission(tier)`生成type endgame的完整任务（title“终局行动 · 回声断层 T%d”、brief原创后日谈、issuer zenith_spire/OFA、slots5/target -1/required10/reward/rep/time_limit0/allow_gate false/is_endgame true/tier/wave1/wave_count3/wave_delay0/difficulty/progress0）；`mission_target_text`/`mission_type_label`支持endgame。
- `RaiderShip`: 新增base_max_hull/base_max_shield/base_bolt_damage/base_max_speed/base_fire_interval（configure_raider记录基础值）；`set_endgame_tier(tier)`按上面公式重算max/hull/shield/bolt/speed/fire_interval并回满；tier0/1=基础；每次`_setup_mission_enemies`先reset_raider再set_endgame_tier(tier if endgame且该槽当前波启用 else 0)，保证旧任务不被上次试炼缩放污染。
- `Game`: 常量`ENDGAME_WAVE_SLOTS=[[0,1],[0,1,2],[0,1,2,3,4]]`；vars `endgame_tier=1/endgame_best_tier=0/endgame_clears=0`；start_new_career重置；save/load三字段（load上限clamp）；`get_endgame_status`；`endgame_adjust_tier(delta)`（docked限定、clamp1..min(12,best+1)、save）；accept_mission对is_endgame不增job_serial；`_launch_active_mission`重置endgame wave/delay；`_endgame_wave_slots`；`_setup_mission_enemies`endgame特判；`_update_mission_runtime`调用`_update_endgame_runtime`；目标文本endgame；`_complete_active_mission`记录endgame_clear/cleared_tier/next_tier/first_clear/clears++/best/tier=cleared+1 clamp；奖励/声望照常；mission clearing后照常advance_world(1)。
- `Hud`胜利note加终局结算字符串；`BaseMenu._render_bar`campaign块之后插入终局块/档位按钮/开始按钮（只在unlocked时），`_on_endgame_tier(delta)` & `_on_accept_endgame()`；capture modes `endgame`（zenith_spire+stage6+best1+clears1+tier2 bar滚动显示档位）与`endgame_wave`（接受T2后截图准备：置wave3/progress5，_setup_mission_enemies T2缩放，显示HUD第3/3波·5敌·总进度5/10与5机雷达）。
- 纯测试：endgame_mission类型/is_endgame/required10/wave1/wave_count3/slots5/issuer zenith_spire；reward T1=5000,T2=6800,T12=24800 clamp99→T12；rep随T递增/mission_target_text含三波10机/type_label含ECHO RIFT。

## 验收

- 全量 `run_tests.ps1`：**1698 passed, 0 failed**（v2.7 1668 +30新终局断言；旧全保留）。自动通关bot仍 `victory kills=3/3 credits=2900 shots=136 hits=115 accuracy=84.6% time=37.5s wall_frames=1876`（普通intro不使用终局档位，基线不变）。
- `_test_endgame_trial`: 新档unlocked false/mission空/best0/clears0；进zenith_spire且campaign_stage未满→available false且不能调档；abandon intro→设campaign_stage6→status unlocked/available/tier1/max1/reward5000；bar渲染终局块（child>10）；T1调档上下都拒绝；job/credits/missions快照→`base_menu._on_accept_endgame()`→playing/type endgame/tier1/wave1/progress0/job_serial不变/is_endgame true；T1 wave1 active [0,1]且enemy0 max_hull180；目标含第1/3波且goal10；杀0/1→progress2/wave1/目标含增援接近；等≤130物理帧→wave2/active [0,1,2]/progress2；杀0/1/2→等→wave3/active [0,1,2,3,4]/progress5；杀全5→progress10/目标含返回天顶塔城；is_mission_ready_at zenith_spire true/kepler7 false；玩家移到天顶塔城+30 request_dock→victory/credits+5000/missions+1/result endgame_clear/cleared_tier1/first_clear true/next_tier2；best1/tier2/clears1；continue→docked zenith_spire/status available/tier2/max2/reward6800；bar降档到T1 status含T1/升档回T2再升被拒绝status含不能调整；save→清零三字段+campaign0→load恢复campaign6/tier2/best1/clears1；_enter_base zenith→bar→start endgame→T2 playing/wave1 active [0,1]，enemy0/1 max_hull216（180×1.2）、enemy0 bolt_damage>4.5，飞行中不能调档。
- 截图：**23张1440x900**（21旧图重拍 + 新增 `endgame.png` 酒吧终局行动档位/奖励/降升档/开始按钮；`endgame_wave.png` 实机HUD终局T2第3/3波·5机·总进度5/10、金色天顶星域天空/雷达5机）。预览确认中文无溢出、按钮禁用状态正确。
- 本地导出 `build\STARFALL.exe`（**109,620,040 bytes**）冒烟 `--resolution 1440x900 -- --capture-mode=endgame_wave` 退出0，产出1440×900终局到T2第3/3波5机/总进度5/10截图；**不上传exe、无v2.8 Release**，只推main+tag v2.8.0。
- 下一轮（第8/12轮起）：独立船模/专属炮位、10级武器梯度/卖回/导弹硬点、可移动派系巡逻舰与通缉/商船护航；终局可加专属奖励/词缀；最后留总复盘轮收口。
