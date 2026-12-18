# v2.6 独立炮塔硬点与自动追踪（turret sockets）

状态：2026-12-18，已实现并验收。对应 [alignment-review.md](alignment-review.md) v2.5 复盘的首选缺口：逐炮硬点/装备商已经落地，但所有硬化武器仍是前向手动炮组；本轮加入**独立炮塔位**（与手动硬点分开）、自动锁敌/提前量/独立转塔旋转和自动开火，继续向 2003《Freelancer》“前向枪 + 可自动跟踪炮塔”的混合火力结构靠近。全部为原创数值/程序化模型。

## 对照原作

| 点 | 原版 Freelancer 2003 | v2.5 我们 | v2.6 本轮 |
| --- | --- | --- | --- |
| 炮塔硬点 | 每艘船有独立 spear/turret 安装位（数量和朝向随船），可装炮塔用于自动跟踪/不同方向交火 | 只有向前枪硬点；全部手动瞄准 | 每船独立 `SHIP_TURRETS` **1–4 个炮塔位**（Kestrel1 / Swift1 / Talon1 / Peregrine2 / Mule2 / Warden2 / Clydesdale3 / Courier2 / Raptor2 / Prospector2 / Tempest3 / Hermes2 / Packhorse3 / Caravan3 / Lancer3 / Hauler2 / Nova3 / Aegis4 / Leviathan4 / Specter4 / Eidolon4）。默认全部为空炮塔位（不破坏旧前向双炮基线），需到装备商安装 |
| 炮塔购买/安装/卸下/库存 | 装备商品类管理炮/炮塔 | v2.5只有前向硬点使用库存 | 炮塔位共享 `weapon_inventory`；装备商新增“炮塔位 // TURRET SOCKETS”区：已装行显示型号/自动锁敌/射程×1.1/耗电/射速+“卸下炮塔”；空炮塔位按库存启用光子/脉冲/粒子/快子安装按钮；`base_install_turret(index,weapon)` 扣库存/旧炮回库存/同步PlayerShip；`base_remove_turret(index)` 回库存；无效位/零库存/空位卸下拒绝；不适用于1–4火控组（独立自动） |
| 自动跟踪/开火 | 炮塔自动转向锁敌（通常独立于鼠标瞄准），有装填/射程/朝向限制 | 无自动武器；导弹是唯一自动追踪弹 | `Game._update_turrets(delta)`每物理步：优先当前target（存活RaiderShip），否则取820m内最近活跃掠夺者；调用`player.aim_turrets_at(target.global_position,delta)`使各`TurretHeadN`独立slerp转向；无目标时慢慢朝前。有目标且非cruise时遍历`player.installed_turrets()`：该位冷却≤0、玩家到目标距离≤`spec.range * 1.1`、主电容≥spec.power → `CombatMath.lead_position(origin,target.pos,target.velocity,spec.speed)`算提前量→从该炮塔`TurretMuzzle`发自己的炮种bolt（伤害/弹速/射程/耗电/材质都取该炮种）→扣主电容、shots_fired++、该位cooldown=1/spec.refire、炮口闪光、激光音效（更轻音量）。不消耗鼠标/不改主炮组、仍占主电容；能量不足提示“炮塔电容不足”并跳过等待回充 |
| 炮塔视角/旋转素材 | 炮塔视觉自带独立转轴、不同船有不同炮位 | 无炮塔 | `ShipBuilder.build_player_ship` 按 `turret_socket_count(ship_id)` 生成 `TurretHead0..3`（Node3D，4个固定程序化位置：背脊前/后、左/右肩），带`TurretBase` cylinder、`TurretCap` sphere、双`TurretBarrelL/R`、双发光口和子节点`TurretMuzzleN`。PlayerShip旋转每个head朝向世界目标（转成visual局部方向；方向近垂直时改用Right up避免奇异）；开火位置为旋转后的真实muzzle世界坐标。视觉是程序化通用炮塔不是独立船模专属炮位 |
| 失效/边界 | 炮塔可能受射界/被停用等限制 | — | 巡航时只跟踪不开火（`player.cruise_enabled`直接跳过）；无目标/目标死亡后自动重新找或朝前不射；死亡不更新；空位不参与；每炮位独立cooldown；武器能量不足不发射（等回充）；目标超出1.1倍射程不发射；对玩家不耗弹（能量武器）；不使用目标以外敌对自动索敌（无通缉/派系） |
| HUD/UI | 炮塔状态/数量可见 | v2.5主炮组显示 | 右栏主炮/导弹下面新增一行“炮塔自动追踪 N/M 门 · 锁敌中”或“· 装备商炮塔位”（金色/灰色）；装备商目标火控组、武器商店照旧；截图 `turrets.png` 实机自动交火，重拍 `outfitting.png` 显示炮塔位空槽与可用安装按钮 |
| 存档/换船 | 炮塔状态保存 | v2.5 save v3武器字段 | save v3新增 `turret_loadout:[weaponString或""...]`；load校验炮种、socket数量、实际装到PlayerShip；旧v1档缺字段→空炮塔位；换船 `_resize_loadout_for_ship` 同样保留炮塔前缀，新船更多位补空，少位时炮塔回 `weapon_inventory`不丢失；卸下炮塔/武器共享库存 |

**仍未做：** 炮塔没有专属型号/炮塔版属性（使用同型号4种炮，射程×1.1是唯一差异）；没有独立弹药/过热/弹药仓；没有真实遮挡/射界弧/发射弧限制（除射程/行驶方向无关）；没有360°炮塔视角/独立控制模式（是自动炮塔而非手动炮塔视角）；炮塔模型共用模板，不是每船独立模型；没有10级武器梯度/炮塔卖回现金（卸下只回库存）；导弹仍统一弹库。所有这些留作后续结构改进。

## 数据/实现摘要

- `CareerCatalog.SHIP_TURRETS`21船容量1..4；`turret_socket_count(ship_id)`。`PlayerShip.turret_loadout:Array[String]`（每socket有效炮id或""）；`_init/set_turret_loadout`按当前visual船型补齐/截断到socket数；`installed_turrets()->Array[Dictionary]{index,weapon,muzzle}`取`visual/TurretHeadN/TurretMuzzleN`全局坐标；`aim_turrets_at(world_point,delta)`对每个head算local方向、Basis.looking_at、quaternion.slerp(delta*9 clamp)；`apply_fit(fit)`传`fit.turrets`（否则保持并适配新船）；`_rebuild_visual`重建turret heads由ShipBuilder提供。
- `ShipBuilder.build_player_ship`: 在硬点Pod后按船型socket数生成TurretHead0..3程序化battlement；现有原MuzzleL/R、HardpointMuzzle0..11保持。
- `Game`: 常量TURRET_RANGE_SCALE=1.1；vars turret_loadout:Array[String]、turret_cooldowns:Array[float] len4；start_new_career空炮塔位+`_reset_turret_cooldowns`；`_apply_career_fit` fit.turrets；`_resize_loadout_for_ship`炮塔保留/溢出回库存；`base_install_turret/base_remove_turret`（docked、库存、换炮、即时application/save）；save/load turret_loadout含旧档空位；`_base_launch_prologue`重置炮塔cooldowns；`_physics_process`调用`_update_turrets`在免费遭遇后、主炮开火前；`_nearest_turret_target(max_distance)`；`_update_turrets(delta)`自动锁敌/朝向/逐炮塔装填/射程×1.1/lead/耗电/发bolt/shots/闪光/音效/电容不足notice。
- `HudView`右栏炮塔状态行；`BaseMenu._render_equipment`炮塔区与 `_on_install_turret/_on_remove_turret`回调+status文案+refresh；capture mode `turrets`（新Kestrel买粒子安装炮塔→leave→触发free patrol→等8物理帧抓拍自动开火/锁敌）与`outfitting`滚动到硬点/炮塔区。
- 旧前向武器/商店/硬点测试全部保持：默认 ship turrets空，不改变bot的Kestrel组1双光子/老基线。

## 验收

- 全量 `run_tests.ps1`：**1292 passed, 0 failed**（v2.5 1249 +新增43）。自动通关 bot 仍 `victory kills=3/3 credits=2900 shots=136 hits=115 accuracy=84.6% time=37.5s wall_frames=1876`（默认无炮塔，不改前向基线）。
- 纯测试：全21船各 `SHIP_TURRETS` 1..4（Kestrel1/Mule2/Clydesdale3/Aegis4）；原有硬点/默认loadout/价格断言。
- `_test_turret_combat`: 新档Kestrel1空炮塔位/无installed/PlayerShip空；进Kepler abandon→credits20000→买Particle入库1；非法位1/零库存装Tachyon拒绝；装Particle到槽0→库存清空/player.turret_loadout粒子/installed1；装备页卸下炮塔→库存Particle1/status已卸下；UI装回→库存空/status自动跟踪已启用；save→清空→load恢复炮塔与live PlayerShip；离Kepler free flight后设`_encounter_timer=0.05`等6物理帧→两个raiders[0,1]且target非空→炮塔自动发bolts(family particle)≥1/shots+ /主电容减/turret_cooldowns[0]>0；`TurretHead0.quaternion`离开rest朝向目标；设`player.cruise_enabled=true`等24帧→shots不再增（巡航停火）；释放等10帧→shots恢复增；进Kepler卸炮塔→库存Particle1/空槽再卸拒绝；再装回→买Peregrine→turret_loadout2(粒子+空)/player2/installed1；买Tachyon装第二炮塔→installed2；换回Kestrel→turret_loadout1(粒子)/installed1/溢出Tachyon回武器库存1。
- 截图：21张1440x900（窗口模式 `--resolution 1440x900`，桌面分辨率改变后全屏输出会变2560x1440，故本轮统一窗口抓图；20旧图重拍+新增`turrets.png`）；实际看 `turrets`：HUD右栏“炮塔自动追踪 1/1 门 · 锁敌中”、掠夺者锁定框/粒子弹道/实际目标/能量；`outfitting`：硬点1–8区下方“炮塔位 01·空槽”四个按钮（有库存的粒子/快子高亮可点，光子/脉冲禁用暗）；无溢出。本地导出 `build\STARFALL.exe`（**109,607,768 bytes**）运行 `--resolution 1440x900 -- --capture-mode=turrets` 退出0，产出1440×900炮塔自动交火截图；**不上传exe、无v2.6 Release**，只推main+tag v2.6.0。
- 下一轮优先级：独立船模/专属炮位与船体差异，或10级武器梯度/卖回/导弹硬点/炮塔手动视角。更多派系动态（移动巡逻舰/通缉/贿赂/商船护航）与星域扩量/终局仍列 P1。
