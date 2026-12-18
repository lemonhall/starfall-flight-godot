# v2.10 武器 Mk I–X 梯度 / 卖回 / 实时缩放

状态：2026-12-18，已实现并验收。对应 [alignment-review.md](alignment-review.md) v2.9 复盘的下一首选：逐炮硬点/商店/炮塔已有，但四种武器只有1档，缺少原版式等级成长与二手回收。本轮加入 **4家族 × Mk I–X 共40个装等档**（同一家族已装硬点/炮塔共享Mk等级）、库存武器60%卖回、装备商调校UI/实时缩放/存档。全原创数值，不改原版素材。

## 对照原作

| 点 | 原版 Freelancer 2003 | v2.9 我们 | v2.10 本轮 |
| --- | --- | --- | --- |
| 武器等级成长 | 武器有约10级/多型号梯度，后期更贵的武器伤害/耗电/射速不同；升级过程是装备构筑核心 | 4种炮各1档固定属性：光子 / 脉冲 / 粒子 / 快子；只能买/装/换组/卸下，不能升级 | 每家族 **Mk I–X**（`WEAPON_MAX_TIER=10`），共4×10=40个可升级档；Mk I与旧基线完全一致；每档：船体/护盾伤害 ×`1+.25*(T-1)`，耗电 ×`1+.08*(T-1)`，射速(refire) ×`1+.02*(T-1)`，弹速 ×`1+.02*(T-1)`，射程 ×`1+.03*(T-1)`；Mk X达3.25×伤害、1.72×耗电、1.18×射速/弹速、1.27×射程。四种炮基础特色（脉冲破盾/粒子船体/快子高伤等）保留 |
| 升级途径/费用 | 装备商买更高等级武器或卖掉旧装备 | 只能向库存购买基础炮，1200/1800/2400/3600 CR | `base_upgrade_weapon(family)`在基地装备商把该家族所有硬点/炮塔同步强化一级；费用 `round(WEAPON_PRICES[family] × (0.35 + 0.25*(current_tier-1)))`：光子 T1→2=420、T2→3=720…T9→10=2820；快子1260→8460；T10后返回-1，拒绝不再扣费；未知型号/钱不足/不在基地拒绝且不改等级 |
| 二手卖回 | 可把装备卖回，通常有折价 | 只能卸下回库存，无法换回CR | `base_sell_weapon(family)` 回收库存中1门该家族武器，返还购买价 **60%**：光子720 / 脉冲1080 / 粒子1440 / 快子2160 CR；库存0/未知/不在基地拒绝不扣钱；库存>1只减1。已安装的炮需先“卸下”回库存再卖回；强化投入不退费（文档明确） |
| 装备商UI | 商店列出各等级武器/属性/价格，可买卖 | 4行商店（当前属性/价格/库存/购买）+硬点/炮塔行 | 4行商店 **显示当前家族 Mk 档**、价格、库存、**当前档缩放后的**伤害/耗电/射速/射程；每行新增“卖回1门”按钮（无库存禁用）→ `_on_sell_weapon` 中文status；新增 **“武器调校 // WEAPON MK GRADES I–X”**区：每家族当前Mk、下一档强化费用/已满级、当前缩放数值、**“强化”**按钮（Mk X禁用）→`_on_upgrade_weapon`；已装硬点/炮塔行标题也显示 Mk档和缩放数值；装备页仍滚动可达，截图`grades.png`展示Photon Mk III/脉冲Mk I/快子库存1/卖回与强化按钮 |
| 战斗生效 | 更高等级武器实际更强 | 玩家开火/炮塔用基础 `WEAPONS[family]` | `PlayerShip.weapon_tiers`字典同步；`get_weapon_spec(family)=CombatCatalog.weapon_spec(family,tier)`；`active_weapon()`返回缩放规格；`_fire_primary`的每门炮/总耗电/瞄准提前量/弹速/射程/伤害/激光寿命全部用`player.get_weapon_spec(gun_weapon)`；turret `_update_turrets`同样用缩放规格（伤害/耗电/射程×1.1/提前量）；HUD主炮行显示 `... Mk III ... ×门数`，第二行显示缩放数值；敌方/普通基线不变（Mk I） |
| 存档/旧档 | 升级状态持久 | save v3三件装备字段 | save新增 `weapon_tiers:{family:tier}`；load对四家族clamp1..10（缺失/旧v1档→全Mk I）；start_new_career全Mk I；`_apply_career_fit`把weapon_tiers传入PlayerShip；`_load_career`重建PlayerShip后用Mk档计算active stats。旧档/试玩/主线/终局/新星域均兼容 |
| 测试/回归 | — | 4炮数学基线、混装/炮塔/硬点/战斗回归 | 新增纯断言：Mk I equal baseline；Mk II Photon 7.5/3.75/1.296/721/673.2；Mk X 19.5/9.75/2.064/9.8294(refire×1.18) ；升级费用420/720/-1/1260；卖回720/1080/1440/2160 / grade labels Mk I..Mk X。`_test_weapon_grades_and_sellback`完整runtime见验收。旧1729断言全保持→**1765** |

**仍未做/简化：** 本轮的“10级梯度”是 **按家族统一的 Mk 等级**（40个家族×档组合），不是40把逐把独立命名/独立外观的武器；同一Mk等级的光子/脉冲/粒子/快子仍是4种基础类型。没有导弹硬点/逐弹挂载（导弹仍3种统一库存+5–7选择）；炮塔用同家族Mk（无专属炮塔型号/独立Mk）；不能卖回已安装炮（先卸下）；强化/卖回没有二手市场波动；没有独立武器图标/模型变化；平衡上Mk X明显强于旧敌，但终局T12敌缩放仍为高难选项。

## 数据/实现摘要

- `CombatCatalog`: `WEAPON_MAX_TIER=10`；`weapon_grade_label(tier)`→"Mk I".."Mk X"；`weapon_spec(weapon_id,tier=1)`复制基础WEAPONS项并加`tier`与缩放后的hull/shield/power/refire/speed/range；`weapon_upgrade_cost(weapon_id,current_tier)`（超过/满级-1）；`weapon_sell_price`=60%；`default_weapon_tiers`四家族=1。
- `PlayerShip`: `weapon_tiers:Dictionary`，`_init`默认全1；`apply_fit`读fit.weapon_tiers或默认；`get_weapon_spec(weapon_id)`；`active_weapon()`=get_weapon_spec(group_weapon(selected_group))。
- `Game`: `weapon_tiers`；start_new_career默认；`_apply_career_fit` fit.weapon_tiers；`base_upgrade_weapon`/`base_sell_weapon`（docked/valid/credits/库存/save/apply_fit(false)同步）；save/load weapon_tiers（四家族clamp1..10，旧档1）；`_fire_primary`总耗电与逐炮spec用`player.get_weapon_spec`；`_update_turrets` tr_spec同；HUD主炮行加grade_label。
- `BaseMenu._render_equipment`: 商店显示Mk/缩放数值 + 购买 + 卖回1门按钮；新增武器调校区（当前Mk/下一档费用/缩放数值/强化按钮 Mk X禁用）；硬点/炮塔标题显示Mk、数值按档；回调`_on_sell_weapon`/`_on_upgrade_weapon`+中文状态+refresh；capture mode `grades`（买Tachyon1、光子两次强化到Mk III、滚动600显示商店/调校/部分硬点）。
- 纯：`weapon_spec`边界、5项缩放、升级费用、卖回价、grade labels、默认tiers。Runtime `_test_weapon_grades_and_sellback`：新档四家族Mk I/active6/1.2；进Kepler abandon→credits50000→空库存卖回拒绝；买Photon扣1200/库存1→卖回+720/清库存；equipment买Tachyon→库存1/status已购入→UI卖回+2160/status已卖回；base_upgrade_weapon("photon")扣420→tier2+player2+active7.5/1.296；未知炮升级拒绝；UI `_on_upgrade_weapon("pulse")`扣630→pulse2/status已强化/player同步；继续强化Photon至tier10→active hull19.5；MkX再强化拒绝不扣；离港免费→组1 MkX双光子：一次开火2发family photon、每发hull19.5/shield9.75、速度778.8、总耗电4.128(100→95.872)；进基地存档→默认tiers覆盖→load恢复Game+PlayerShip精确tiers/active hull19.5/pulse2；写旧v1档（无weapon_tiers）→load默认全Mk I/active6.0。
- 截图：**27张1440x900**（26旧图重拍 + 新增`grades.png`：武器商店Photon Mk III/库存Tachyon1/卖回按钮启用状态/调校区光子Mk III、脉冲Mk I费用与强化按钮）；本地导出 `build\STARFALL.exe`（**109,628,728 bytes**）运行 `--resolution 1440x900 -- --capture-mode=grades` 退出0并产出1440×900武器Mk商店/调校截图；**不上传exe、无v2.10 Release**，只推main+tag v2.10.0。
- 全量 `run_tests.ps1`：**1765 passed, 0 failed**；自动通关bot仍victory3/3,2900CR,136/115,84.6%,37.5s（默认Mk I基线不变）。下一轮（第10/12）首选移动派系巡逻/通缉追捕/贿赂通缉/商船运输护航；第11轮可做导弹硬点/炮塔专属/独立船模细化或平衡；第12轮做总复盘/最终验收/文档收束。
