# v2.5 武器硬点与逐炮改装（hardpoints / gun outfitting）

状态：2026-12-18，已实现并验收。对应 [alignment-review.md](alignment-review.md) v2.4 复盘的首选 P1：此前座驾只有“按类型选的全船统一炮组”，玩家不能买炮、装炮、卸炮或把炮分配到不同火控组；本轮把武器从全局4个固定类型改成**逐门炮装在具体硬点上**，同时保留1–4火控组与旧基线。

## 对照原作

| 点 | 原版 Freelancer 2003 | v2.4 我们 | v2.5 本轮 |
| --- | --- | --- | --- |
| 硬点数量/座驾差异 | 每艘船有枪/炮塔/导弹等硬点，数量/位置/朝向按船体不同；可买卖装卸 | 21船仅数值/倍率/外观，所有船都直接以4种炮“类型”切换，2个固定炮口特效 | 每船 `SHIP_HARDPOINTS` **4–12个硬点**：Kestrel8/Swift6/Talon8/Peregrine10/Mule4/Warden10/Clydesdale6/Courier6/Raptor8/Prospector4/Tempest10/Hermes8/Packhorse6/Caravan10/Lancer10/Hauler8/Nova10/Aegis12/Leviathan12/Specter12/Eidolon12；换船按新船硬点数保留已装武器/空槽，装不下的炮回库存不丢失 |
| 逐门炮购买 | 装备商卖各型号枪炮；价格/伤害/射速/弹速/耗电不同 | 4种武器只是按键切换，不存在购买/库存 | 4种炮有明确价格：光子1200 / 脉冲1800 / 粒子2400 / 快子3600 CR；装备商可**购入到武器库存**（不是立刻装船）；库存数量逐型号显示，未知型号/钱不足拒绝不扣款 |
| 装卸/替换 | 把买到的炮装到指定硬点，旧炮可换下/卖回 | 无 | 装备商“武器商与硬点”面板：4个炮种购买行（属性/价格/库存）；目标安装组[1][2][3][4]；每硬点行显示 组/武器/伤害/耗电/射速；“卸下”回库存；空槽按库存可用性显示4个安装按钮（无库存禁用）；已装槽可“换组”在1→2→3→4→1循环；装到已占槽会先回旧炮再扣新炮库存；库存零/已空槽操作拒绝不改状态 |
| 1–4 火控组 | 玩家把武器分配到1–4组，按组射击；每门炮有自己的属性 | 按1–4直接选炮种；每组隐含2个同型号炮口 | **按1–4切火控组**；每组可混装不同炮种；默认Kestrel仍组1=双光子、组2=双脉冲、组3=双粒子、组4=双快子（保持旧测试/旧基线）；空组显示空槽，开火不发弹不耗能；HUD `主炮 [组号] 显示名 ×已装门数`；`PlayerShip.active_weapon()`=当前组第一门有效炮（冷却参考） |
| 开火 | 每门炮按安装型号/朝向发射 | `_fire_primary` 用单一选中武器属性×2炮口；消耗 `power*2` | `_fire_primary` 遍历当前组 `armed_hardpoints()`：**每门炮用自己型号的 hull/shield伤害、弹速、射程、耗电、材质**，从自己硬点炮口发射；总耗电=各炮power之和，不足整轮拒绝；一轮内逐炮扣能量，可能部分发射；混合组（光子+快子+粒子）单次开火=3发不同family、3种材质/属性，耗电6.8；冷却取当前组代表炮refire；空组提示“未安装武器”不扣能量 |
| 视觉 | 各船独立模型/炮位 | 程序化同一基础船体+21套色板/比例；2个MuzzleL/R | `ShipBuilder.build_player_ship` 生成 `HardpointMuzzle0..11` 12个命名炮口（前2个与原MuzzleL/R位置相同）；硬点2..11 增加小型炮管Pod/环外观（仍同一基础船体，不是独立船模）；实际开火从对应硬点节点位置发出 |
| 存档/旧档 | 装备状态持久化 | save只有船/升级/弹药等 | save `version:3` 新增 `weapon_loadout:[{weapon,group}...]` 与 `weapon_inventory:{id:count}`；load校验型号/组/硬点数并重建到PlayerShip；旧v1档缺两字段→按ship_id给 `default_loadout(ship_id)` 与空库存；升级/维修不影响loadout；`_apply_career_fit` 把hardpoints随fit下发，换船/读档/装卸后即时生效；库存只保存有效武器ID；溢出硬点在读档时也回库存 |
| 炮塔 | 炮塔独立旋转跟踪/不同朝向的自动武器 | 无炮塔 | **仍未做独立炮塔**：所有硬点目前按前向/准星会聚开火；本轮先补齐“买炮-库存-逐硬点装卸-混组射击-存档”；炮塔独立角度/自动跟踪、独立船模、武器等级10档留后 |

**简化/未做：** 4种炮只有1档（无原版10级武器梯度/弹药类型扩展）；没有导弹硬点/逐弹种挂载（3种导弹仍是统一库存+5–7选择）；炮塔没有独立底座旋转方向/自动锁敌；武器不卖回（可卸回库存但不能兑现）；卸下/换组不扣手续费；没有武器耐久/过热。程序化Pod只是硬点数量可视化，不是各船专属模型。

## 数据/实现

- `CombatCatalog.WEAPON_PRICES`：PHOTON1200/PULSE1800/PARTICLE2400/TACHYON3600；`weapon_price(id)`。
- `CareerCatalog.SHIP_HARDPOINTS`（21 id→4..12）、`hardpoint_count(ship_id)`、`default_loadout(ship_id)->Array[Dictionary]`：index<8 的每两门对应组0..3：`[photon,photon,pulse,pulse,particle,particle,tachyon,tachyon]`，group=index/2；index>=8为空槽group=index%4。Kestrel8默认全装；Swift6默认到组2（无快子）；Mule4默认两组；Peregrine10后2空；Aegis12后4空。旧Kestrel组1–4键位与双炮基线完全保持。
- `ShipBuilder.build_player_ship`：原CannonPod/MuzzleL/R保留；新增 `HardpointMuzzle0..11` Marker3D，位置（左/右成对）：0/1=±4.42,-0.035,-1.99（与旧炮口一致）；2/3=±2.85,0.15,-2.35；4/5=±5.15,0.02,-0.95；6/7=±1.70,0.38,-2.15；8/9=±5.90,0.05,0.80；10/11=±3.60,0.10,-1.70。index>=2增加 `HardpointPodXX` cylinder + `HardpointRingXX` torus小炮管/环（共享gunmetal/accent材质）。
- `PlayerShip`新状态：`hardpoints: Array[Dictionary]`每项`{"weapon": String(lowercase or ""),"group":0..3}`；`selected_group:0..3`。`_init`确保默认Kestrel loadout；`set_hardpoints(loadout)`校验/复制并同步`selected_weapon=group_weapon(selected_group)`；`group_weapon(group)`返回组内第一门有效炮，空组fallback PHOTON（只作HUD/冷却代表）；`_hardpoint_muzzle(index)`取HardpointMuzzle节点global位置；`armed_hardpoints()`只返回当前组、weapon有效、带muzzle的行；`muzzle_positions()`=armed的muzzle位置（默认组0两门）；`active_weapon()`=WEAPONS[group_weapon(selected_group)]；`select_weapon(int 0..3)`设置selected_group（旧测试`select_weapon(0/1)`依然映射到默认PHOTON/PULSE组）；`select_weapon("pulse")`找含该型号的第一组；`reset_state/prepare_sortie`重置selected_group0；`apply_fit(fit)`设置max等后`set_hardpoints(fit.hardpoints)`，visual重建后nodes跟随新船。
- `Game`: `weapon_loadout`/`weapon_inventory`；start_new_career重置default Kestrel+空库存；`_apply_career_fit`把loadout放入fit；`_resize_loadout_for_ship(new_id)`保留已有硬点前缀，新船多出的槽为空，少掉的槽已装炮回库存；`base_buy_weapon(id)`扣价加库存；`base_install_weapon(index,id,group=-1)`需库存>0，旧炮回库存、新炮扣1、写group（默认保留当前组，UI传当前目标组）；`base_remove_weapon(index)`回库存/清weapon；`base_cycle_hardpoint_group(index)`已装槽group=(group+1)%4；全部docked限定且`_apply_career_fit(false)`即时同步/`save_career()`；base_buy_ship在改ship_id前调用resize；save/load字段如上；旧档默认。
- `Game._fire_primary`：armed为空→cooldown0.2+提示；否则累加armed各炮power做volley_cost，能量不足整轮不发；cooldown=1/代表炮refire；对每门armed：gun_spec=WEAPONS[gun_weapon]，consume该炮power，`_gun_aim_point(mouse,gun_spec)`按其弹速求提前量会聚，从自己的hardpoint muzzle发 `_spawn_laser_bolt(...gun_weapon,bolt_life,对应材质)`；shots_fired逐发++；muzzle flash用armed轮换位置；激光颜色/材质逐型号。
- `HudView`主炮行：`主炮 [组号] 武器显示 ×已装数`；无武器显示`主炮 [组号] 空槽`与提示“按1–4切组·装备商可购买/安装/换组/卸下”；能量颜色取active_weapon。
- `BaseMenu._render_equipment`在升级模块后追加“武器商与硬点”：4行商店（显示名/价格/库存；船体/护盾伤害/耗电/射速/射程）；4个目标组按钮；每硬点一行（已装显示组/武器/数值 + 换组/卸下；空槽显示 4个“光子/脉冲/粒子/快子”安装按钮，无库存禁用）。回调 `_on_buy_weapon/_on_install_weapon/_on_remove_weapon/_on_cycle_hardpoint_group/_on_select_weapon_group` 全走Game方法并`_say`中文状态+refresh。截图 `outfitting.png`（装备商滚动到硬点区；进度见README）。

## 验收
- 全量 `run_tests.ps1` 见README（v2.5 **1249 passed, 0 failed**）；自动通关bot仍Kestrel默认组0双光子：victory3/3, 2900CR, 136/115, 84.6%,37.5s（工具/兼容改动不改基线）。
- 新增纯测试：21船全部`SHIP_HARDPOINTS`4..12、default_loadout长度/hp/valid weapon/group；Kestrel8默认双光/脉冲/粒子/快子分布；价格1200/1800/2400/3600；旧武器数学/四炮基线全保持（旧1194断言没有回归）。
- `_test_hardpoint_outfitting`: 新档8硬点空库存；group0两门muzzle；进基地abandon→set credits20000→买Tachyon扣3600/库存1；未知炮拒绝不扣；装备页渲染>10子；UI买Particle扣2400/库存1/status已购入；remove槽2回Photon inventory1/空槽；空槽再remove拒绝；install Tachyon到槽2 group0扣库存/清tachyon inventory/player.hardpoints同步；库存0装槽3拒绝；槽3循环换组4次1→2→3→4→1/同步player；UI remove Pulse回库存/status；UI install Particle槽3→group0/消耗particle/保留pulse库存/status含火控组1；selector group变1/回0；leave→group0 armed3=Photon+Tachyon+Particle；一次`_fire_primary`→3发family各[particle,photon,tachyon]/shots+3/能量100→93.2(减6.8)；切到已卸空的组3(槽索引4/5)→armed empty/发射不发弹/能量88不变；进kepler保存/读档精准恢复loadout+inventory并重放player；旧v1档（只credits/ship/last_station）→7777/空库存/默认Kestrel8；换Peregrine10→保留8炮+2空槽/player10；换Swift6→挤出2个Tachyon到inventory/player6。
- 截图：v2.5 20张1440x900全屏重拍（19旧图+新增`outfitting.png`）；实际查看装备商硬点区排版：购买Tachyon/Particle库存1、4组按钮、硬点1–8分组/属性/换组/卸下；战斗HUD `主炮 [1] 光子炮 PHOTON ×2`；旧界面未溢出。本地导出 `build\STARFALL.exe`（**109,598,744 bytes**）运行 `--capture-mode=outfitting` 退出0，产出1440×900硬点界面截图；**exe不上传、无v2.5 Release**，只推main+tag v2.5.0。
- 未做/下一优先级：独立炮塔（旋转/自动跟踪/朝向弧）、独立船模与专属炮位布局、10级武器梯度/卖回/导弹硬点仍缺；下一轮P1首选**炮塔/更多座驾差异+独立模型或星域扩量**。P2 engine-kill/漂移/水雷/巡航干扰弹/NPC对白轮播/多人保持。
