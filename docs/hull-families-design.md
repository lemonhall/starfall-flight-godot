# v2.9 舰体架构家族（4种结构剪影）与船商标识

状态：2026-12-18，已实现并验收。对应 [alignment-review.md](alignment-review.md) v2.8 复盘的首选缺口之一：21艘座驾仍共享同一程序化基础外形，只靠色板/比例/硬点数/炮塔数区分。本轮把21艘按角色分为 **截击机 interceptor / 突击机 assault / 货船 freighter / 旗舰 flagship** 四种结构家族，为后三种加入独立的结构几何套件（不是21套完全独立模型；Kestrel/截击机保留旧基线剪影），并在船商每行显示架构标签。全程序化原创几何，无原版素材。

## 对照原作

| 点 | 原版 Freelancer 2003 | v2.8 我们 | v2.9 本轮 |
| --- | --- | --- | --- |
| 舰体外形 | 各厂商/型号有不同机身/机翼/引擎/轮廓，21+独特模型 | 21艘全部共享 `ShipBuilder.build_player_ship` 的同一机身/机翼/双引擎基础形状；差别只有21套色板/visual_scale/真实航速转向倍率/4–12硬点/额外炮管Pod/1–4炮塔位 | **4种结构家族**：截击机（旧基线）、突击机（装甲背脊/肩甲/尾翼/机炮）、货船（背脊货舱/4个侧货柜/货轨/吊桥）、旗舰（三层光环/高尾翼/装甲肩/舷侧板/首部撞角）；同家族内仍共享套件、靠色板/比例/硬点/炮塔数量区分。仍非21个独立模型，但已从“1个基础剪影”变为4种明显不同轮廓 |
| 角色→架构映射 | 型号之间层级/角色明确 | 只有 class/role 文本 | `CareerCatalog.SHIP_FAMILIES` / `ship_family()` / `ship_family_label()`：**4拦截机**（kestrel, swift, talon, hermes）；**7突击机**（peregrine, warden, raptor, tempest, lancer, nova, specter）；**8货船**（mule, clydesdale, courier, prospector, packhorse, caravan, hauler, leviathan）；**2旗舰**（aegis, eidolon）。船商每艘显示“截击机架构 / INTERCEPTOR FRAME”等标签 |
| 视觉结构 | 有独立模型/引擎/武器硬点 | 单一机体+统一机炮/炮塔 | `ShipBuilder.build_player_ship` 在既有 fuselage/wings/nacelles/旧Muzzle+HardpointMuzzle+TurretHead基础上按family追加：见下。原有21套 hull/light/dark/accent/engine颜色与visual_scale不变；旧碰撞半径/飞控/航速/转向/货舱/护盾/电容/硬点/炮塔/武器数值不变（纯外观家族套件，不改变玩法平衡） |
| 旧基线兼容 | — | Kestrel旧剪影/数值与所有测试基线 | 截击机族不加任何v2.9套件→Kestrel/Swift/Talon/Hermes轮廓保持原样；旧MuzzleL/R、HardpointMuzzle0..11、TurretHead0..3节点名/位置不变；切换船只仍通过 `_rebuild_visual`，套件随船重建；旧存档/试玩全部兼容 |
| 船商UI | 船厂展示各船 | 显示船名/class/role/数值/改造价格 | 船商每行第三行新增家族标签；底部说明更新为4架构/不同结构几何/色板比例/硬点炮塔数量、明确不是21套完全独立模型。铁砧等旗舰大光环让Aegis/Eidolon一眼可辨；货船Clydesdale/Mule等清晰挂载货柜；突击机Peregrine/Warden等有尾翼/肩甲/机炮 |

**仍未做/简化：** 仍只有4套结构家族，不是每艘独立模型；同家族内（如Swift vs Kestrel，或Mule vs Clydesdale）主要差色板/缩放/硬点/炮塔；没有独立驾驶舱/引擎尾焰颜色差异（沿用原调色）；几何共用飞船碰撞半径/物理形状；没有船体损伤可视化/起落架/内部场景/独立模型动画；没有改变船体数值/飞控。下一轮应补 **10级武器梯度/卖回/导弹硬点**，再做移动派系巡逻/通缉/商船运输，最后总复盘。

## 各家族结构套件（ShipBuilder）

共用变量材质：`hull` 深色蒙皮、`hull_light` 浅色蒙皮、`hull_dark` 暗部结构、`accent` 强调色、`gunmetal` 炮金属、`glass_rim` 发光青边缘。套件在硬点/炮塔头之后、EngineLight之前添加，随root的visual_scale/旋转缩放。

### interceptor 截击机（4艘：Kestrel-IX、Swift-Arrow、Talon-III、Hermes-R）
不添加v2.9套件，保留原始流线机身/后掠翼/双引擎/鸭翼/炮管。`flight.png`/`combat.png`/`turrets.png`旧图仍是此剪影（重拍）。

### assault 突击机（7艘：Peregrine-II、Warden、Raptor-X、Tempest-ER、Lancer、Nova-Ark、Specter）
- `AssaultSpine`：box(1.4,0.36,2.5) hull_dark，位置(0,0.78,0.8)，背部装甲隆起；`AssaultSpineCap` accent box(0.7,0.12,1.6) y1.0。
- 每侧：`AssaultPauldronL/R` box(1.9,0.18,1.7) hull_light，位置(±2.3,0.52,0.65)，旋转(0,∓12°,∓6°) 肩部装甲；`AssaultBladeL/R` box(3.8,0.13,0.45) hull_light，位置(±3.7,-0.02,-1.05) 旋转(0,∓18°,0) 前缘刃片；`AssaultTailFinL/R` box(0.18,1.35,1.9) hull_dark，位置(±5.6,0.98,2.9) 旋转(-12°,0,∓18°) 双垂尾；`AssaultTailCapL/R` accent box(0.2,0.16,1.1) 位置(±5.78,1.62,3.0) 尾翼帽；`AssaultChinCannonL/R` cylinder(0.12,0.16,2.2,8) gunmetal，位置(±2.6,-0.27,-2.0) 旋转(90,0,0) 机首机炮。
- 视觉：更低矮厚重、双垂尾+肩甲/机炮，区别于截击机。截图 `ship_assault.png`（Peregrine）。

### freighter 货船（8艘：Mule、Clydesdale、Courier、Prospector、Packhorse、Caravan、Hauler、Leviathan）
- `CargoDorsal`：box(1.55,0.5,3.2) hull_dark，位置(0,0.86,0.7)；`CargoDorsalStripe` accent box(1.35,0.09,2.4) y1.14；`CargoBridgeMast` hull_light box(0.22,0.95,0.28) 位置(0,1.38,0.25)。
- 每侧：`CargoPodAL/R` box(1.45,1.15,2.25) hull_light，位置(±2.35,-0.27,0.05)；`CargoPodBL/R` box(1.35,0.95,1.8) hull_dark，位置(±2.3,-0.35,2.15)；`CargoRailL/R` gunmetal box(0.2,0.26,4.9) 位置(±1.58,0.45,1.1)；`CargoStripeAL/R` accent box(1.0,0.09,1.5) 位置(±2.36,0.31,0.05)；`CargoStripeBL/R` accent box(0.9,0.08,1.1) 位置(±2.32,0.13,2.15)；`CargoClampL/R` gunmetal box(0.22,1.1,0.28) 位置(±2.36,-0.27,-0.95)。
- 视觉：带背脊货舱/四个侧货柜/货轨与吊桥的运输轮廓。截图 `ship_freighter.png`（Clydesdale）。

### flagship 旗舰（2艘：Aegis、Eidolon）
- `FlagshipSpine` hull_light box(1.8,0.28,4.0) 位置(0,0.9,0.55)；`FlagshipSpineCap` accent box(1.1,0.12,2.4) y1.08；`FlagshipProw` gunmetal box(0.8,0.28,2.2) 位置(0,-0.28,-3.35)。
- 每侧：`FlagshipArmorL/R` hull_light box(0.95,0.24,2.1) 位置(±4.65,0.27,1.35) 旋转(0,∓21°,0)；`FlagshipFinL/R` hull_dark box(0.2,1.8,2.2) 位置(±6.0,1.18,2.8) 旋转(-15°,0,∓20°) 高尾翼；`FlagshipFinCapL/R` accent box(0.22,0.18,1.3) 位置(±6.22,2.02,2.94)；`FlagshipFlankL/R` gunmetal box(0.38,0.55,2.4) 位置(±1.58,-0.18,-0.2) 旋转(0,±5°,∓7°)。
- `FlagshipHalo0..2`：`MeshKit.torus(3.55+i*.42, 3.72+i*.42, 32, 8)` glass_rim，位置(0,0.02,-2.4+i*2.6)，旋转(90,0,0)，三层发光约束环。
- 视觉：三环+高尾翼+装甲肩+首部撞角，旗舰明显更大更重。截图 `ship_flagship.png`（Aegis）。

## 验收

- 纯：21船全部 `ship_family` 合法且 `ship_family_label` 非空；数量 **interceptor4 / assault7 / freighter8 / flagship2**；旧硬点/炮塔/价格/loadout纯测试全保留。
- `_test_hull_families`: 新档Kestrel（interceptor）visual无AssaultSpine/CargoDorsal/FlagshipHalo0且有Fuselage/MuzzleL；credits999999→进Kepler→买Peregrine（assault）：有AssaultSpine/AssaultTailFinL/AssaultChinCannonR且无CargoDorsal；买Clydesdale（freighter）：有CargoDorsal/4个CargoPod/CargoRailL且无AssaultSpine；买Aegis（flagship）：有FlagshipHalo0/2、FlagshipFinL、FlagshipArmorR且无CargoDorsal；Aegis hardpoints12/turret4/loadout12；换回Kestrel恢复无FlagshipHalo0、有MuzzleL、hardpoints8/turret1。
- 全量 `run_tests.ps1`：**1729 passed, 0 failed**（v2.8 1698 +31新家族/节点检查）；自动通关 bot 仍 `victory kills=3/3 credits=2900 shots=136 hits=115 accuracy=84.6% time=37.5s wall_frames=1876`（Kestrel截击机基线不变）。
- 截图：**26张1440x900**（23旧图重拍 + 新增 `ship_assault.png` Peregrine、`ship_freighter.png` Clydesdale、`ship_flagship.png` Aegis 三张实机飞行外观；`flight/combat/turrets`保留截击机基线）。实际查看三图：Peregrine肩甲双垂尾橙黑、Clydesdale四货柜货轨米黄、Aegis三层青色光环；HUD显示对应船名、硬点/炮塔数量，无错误/无溢出。
- 本地导出 `build\STARFALL.exe`（**109,623,800 bytes**）运行 `--resolution 1440x900 -- --capture-mode=ship_flagship` 退出0，产出1440×900 Aegis三层光环旗舰实机图；**不上传exe、无v2.9 Release**，只推main+tag v2.9.0。
