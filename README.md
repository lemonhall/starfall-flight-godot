# STARFALL // 星陨航线

把 Brian Hernandez 的 Unity 项目 [FreelancerFlightExample](https://github.com/brihernandez/FreelancerFlightExample) 的“鼠标指路、飞控追点、相对镜头压坡度”飞行方式移植到 **Godot 4.7.2**，再叠上两轮独立的游戏层：

1. **战斗层（v1.1.0）**：以 2003《Freelancer》的公开系统结构为参照重做——光标汇聚、三盾克制、真实电容、消耗品、三类导弹与反制。
2. **生涯层（v1.2.0）**：基地五区服务（酒吧/任务、商品交易、装备商、船商、发射坪）、商品贸易、装备升级、换船、三类任务、声望、打捞牵引、自动存档与死亡回港。
3. **银河地基（v2.0.0）**：8 个连通星域、32 个基地、24 种商品、21 艘飞行器；可点击星图、BFS 跨星域航线、真实跳跃门、4 条声望与各基地本地市场/任务板。对照原版量级与剩余差距见 [星系地基设计](docs/galaxy-design.md)。
4. **旅行补完（v2.1.0）**：`X` 4×巡航、每星域一条 12 环贸易航道加速走廊、HUD巡航/BOOST状态；对应 [旅行设计](docs/travel-design.md) 与 [逐轮对齐复盘/优先级](docs/alignment-review.md)。
5. **动态经济（v2.2.0）**：各基地商品有库存0..72（目标24），买卖推动本地报价；跨星域跃迁/交付合同推进18%回补周期；报价/库存/周期可存读档，旧v1档兼容。见 [经济设计](docs/economy-design.md)。
6. **任务结构与原创主线（v2.3.0）**：随机合同由3增到6（时限速递/护航押运/航点巡查）；原创三幕六段《失重回声》跨开普勒→子午→灰烬→深渊；限时失败/合同货物/带合同过门/主线进度存档。见 [任务与主线设计](docs/missions-design.md)。
7. **活世界（v2.4.0）**：每星域有阵营巡查哨与分辖区违禁品扫描/没收/罚款；自由飞行40秒随机遭遇两架掠夺者巡逻；每4周期确定性供给冲击与“银河快讯”；巡查哨HUD标记与禁运货红标。见 [活世界设计](docs/living-universe-design.md)。
8. **武器硬点与逐炮改装（v2.5.0）**：每艘船4–12个硬点；装备商逐门买炮入库、安装/替换/换组/卸下；1–4火控组可混装，单次开火逐炮按各自型号伤害/弹速/射程/耗电/材质从自己炮口发射；Kestrel 8硬点默认保持双光子/脉冲/粒子/快子；硬点与库存存档、换船保留。见 [硬点设计](docs/hardpoints-design.md)。
9. **独立炮塔/自动追踪（v2.6.0）**：每船1–4个独立炮塔位，装备商共享武器库存可装/卸；炮塔头独立旋转、自动锁敌/提前量、射程×1.1、按炮种耗主电容开火；巡航停火、无目标不射；HUD炮塔/锁敌状态；炮塔位存档与换船保留。见 [炮塔设计](docs/turrets-design.md)。
10. **边疆扩容（v2.7.0）**：星域 **8→12**、基地 **32→48**（+50%）；新增霜幕 Frostveil、拉撒路深井 Lazarus、菌穹 Mycelia、天顶 Zenith 四星域各4基地，从Abyss后的远端集群接入，旧8星域最短路径/价格不变；12节点星图与全服务/动态市场/任务板自动覆盖。见 [边疆扩容设计](docs/frontier-expansion-design.md)。
11. **终局行动「回声断层」（v2.8.0）**：完成三幕主线后在天顶塔城解锁可重复 T1–T12 终局试炼；三波 2→3→5 共10机、1.5秒增援延迟、逐档敌人 hull/盾/伤害/速度/射速缩放；奖励5000→24800 CR + 声望，通关自动解锁下一档；`endgame_tier/best_tier/clears` 存档；酒吧终局档位面板/HUD波次/胜利结算。见 [终局设计](docs/endgame-design.md)。
12. **舰体架构家族（v2.9.0）**：21艘分4种结构家族：截击机4（旧基线）、突击机7（装甲脊/肩甲/双垂尾/机炮）、货船8（背脊货舱/4侧货柜/货轨/吊桥）、旗舰2（三层光环/高尾翼/装甲肩/撞角）；船商标家族标签，纯外观不改数值/飞控。仍非21套完全独立模型。见 [舰体家族设计](docs/hull-families-design.md)。
13. **武器 Mk I–X 梯度与卖回（v2.10.0）**：4种炮家族各有 Mk I–X 共10档（40个家族×档组合）；装备商可付费调校，逐档提升伤害/耗电/射速/弹速/射程；库存武器按购买价60%卖回；HUD/硬点/炮塔实时缩放，存档`weapon_tiers`；Mk I保持旧基线，自动通关不变。见 [武器Mk设计](docs/weapon-grades-design.md)。
14. **通缉/机动派系巡逻艇/缴罚金撤销（v2.11.0）**：OFA/HELIOS/FRONTIER各0–5级通缉；违禁查获+1，带通缉进入检查圈会被罚20%信用−0.06声望；每星域1艘移动派系巡逻艇(FactionPatrol，260m移动盘查，HUD显示距离)；通缉≥2自由飞行遭遇改为2艘该派系通缉巡逻艇（等级缩放hull，击毁+1通缉/声望−0.06）；酒吧显示通缉档案，可在签发派系基地付550..1550 CR撤销本派系通缉并+0.03声望；`wanted`存档。见 [通缉与巡逻设计](docs/wanted-patrols-design.md)。
15. **逐船导弹挂架（v2.12.0）**：每船2或3个导弹挂架（8艘2挂架/13艘3挂架）；Kestrel三挂架默认`[标枪,抹除者,潜行者]`保留旧键5/6/7；2挂架Swift默认标枪+抹除者，按7无效。装备商新增“导弹挂架 // MISSILE PYLONS”区，2挂架船可“切换型号”为尚未安装的第三型；HUD/选择按挂架槽映射；换船保留旧挂载前缀并默认补齐；`missile_loadout`存档、旧档按船默认。见 [导弹挂架设计](docs/missile-racks-design.md)。
16. **最终验收（v2.13.0，第12/12收束）**：不新增玩法；复跑import(错误0)、**1877断言0失败**、bot `victory 3/3 / 2900 CR / 136-115 / 84.6% / 37.5s`；30张PNG实测1440×900；本地`build/STARFALL.exe`109,642,592 bytes/冒烟`endgame_wave`退出0；核验无exe被git跟踪、GitHub仅3个旧Release（无v2.x/无新Release）；完整对照评分卡/交付清单/剩余差距见 [最终验收](docs/final-acceptance.md)。

飞行层按上游 C# / prefab 还原；上游只有飞控示例，没有战斗或生涯系统。详细对照、数值来源和边界见 [战斗设计](docs/combat-design.md) 与 [生涯设计](docs/career-design.md)。

![标题画面](screenshots/title.png)

![星图与跨星域航线规划](screenshots/starmap.png)

![巡航引擎与速度状态](screenshots/cruise.png)

![贸易航道光环加速](screenshots/lane.png)

![缠斗画面](screenshots/combat.png)

![跳跃门与航线导航](screenshots/gate.png)

![基地酒吧任务板](screenshots/base-bar.png)

![商品交易](screenshots/base-trade.png)

## 立即运行

```powershell
cd E:\development\freelancer-flight-godot
.\run_game.ps1
```

也可以用 Godot 4.7.2 打开 [project.godot](project.godot)，按 `F5`。脚本默认使用本机的 `E:\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe`；换机器时设置 `GODOT_BIN`，或执行 `.\run_game.ps1 -Godot "D:\godot\godot.exe"`。

`build\STARFALL.exe` 用 Godot 4.7.2 的 Windows 模板导出，用于本地冒烟。**按用户要求，从 v1.2.0 起不再把 exe 上传 GitHub，也不建任何新 Release**；GitHub 上保留源码、文档、tag 与旧版本的只读历史（v1.1.0 及其之前的 Release 是旧战斗版）。想玩最新版请从源码 `run_game.ps1` 启动或本地导出。

## 怎么玩

### 新航程与基地循环

你驾驶 KESTREL-IX 从开普勒-7 中继站附近出发。**初始油门为 0，先按住 W 把油门推起来**（到满约 2 秒）。新档自动接受 **试航合同 · 清理三机编队**：只刷 3 架掠夺者（槽位 0/1/2），不像旧版一上来 5 架围攻；目标、进度和当前炮都显示在左上/右上。

清掉三架后回 **Kepler-7 中继站**，进入 92 m 靠港圈按 `E`：合同自动交付，结果面板奖励 **1,700 CR**；按 `R`/`Enter` 进入基地服务：

- **酒吧 / 任务板**：**每基地6条轮换合同**——清剿三机、回收黑匣、斩首赤隼、**时限速递**（携带封存数据匣×2，150秒内送到同星域另一基地）、**护航押运**（携带护航核心×1，三架掠夺者尾随；不要求全灭，到目的港靠港交付）、**航标巡查**（依序飞到3个110m航点再回签发基地）。声望低于 −0.25 时签发方拒发任务，可花 500 CR 打点关系 +0.15；可放弃当前合同（−0.06 声望，任务货物一并移除）。酒吧顶部固定 **原创三幕六段《失重回声》**主线块（奖励/声望/签发基地/接取按钮或指路）；跨星域主线允许带合同过门，HUD显示限时 `T-MM:SS` 与当前巡查航点距离。市场headline下显示 **“银河快讯”** 最近一次供给事件。
- **商品交易**：全银河 **24 种商品**；Kepler-7 与 Helios 各挂旧6种，基准例：Kepler 买水 14 CR → Helios 卖 38 CR；Helios 买舰船零件 50 CR → Kepler 卖 62 CR。其它基地按本地 profile 挂 12–19 种（采矿站卖便宜矿产/燃料，农业带卖水/口粮/纺织，技术城卖光电/机器人/超导，奢华港卖珠宝/奢侈品/烟草）。**v2.2 起有动态库存**：每基地每商品 stock 0..72、目标24；买入扣库存/推高报价，卖出加库存/压低报价，买价低时绿、高时琥珀，行内显示“买 X / 卖 Y · 存Z”。库存不足、收购已满72、钱或舱位不足整单拒绝。跨星域跃迁每跳1 tick、合同交付1 tick，库存每tick向24回补18%；**v2.4起每4周期触发一次供给冲击**：某基地某货短缺库存−9（买价涨）或过剩+12（卖价承压），新闻随存档保存。酒吧顶部显示本地最紧俏的行情headline与快讯。**分辖区禁运**：OFA禁轻武器/仿制软件/异星遗物，HELIOS禁仿制软件/异星遗物/烟草，FRONTIER只禁异星遗物；交易行红字 `[禁运]`。
- **巡查哨与自由遭遇**：每星域1座阵营巡查哨（HUD菱形“巡查哨·NNNm”，320m扫描圈）；携带违禁品被查获时**没收全部违禁货、罚款当前信用点15%、对应阵营声望−0.08**，合法货保留；干净货物直接放行，18秒冷却。自由飞行（无合同且无敌机）每40秒可能出现**2架掠夺者巡逻队**，击毁正常掉落/声望但不计任务；有任务或遇敌时计时重置。
- **装备商**：付费修船体（2 CR/点缺失）、购买 6 种补给/导弹、一次性升级（装甲 MkII、引力盾 MkII/MkIII、武器电容 MkII、货舱扩容）。**v2.5起新增“武器商与硬点”**：四种炮可逐门购入库存（光子1200 / 脉冲1800 / 粒子2400 / 快子3600 CR）；每艘船4–12硬点（Kestrel8、Peregrine10、Aegis12、Swift6、Mule4…），显示每个硬点的组/型号/伤害/耗电/射速；可卸下回库存、选目标火控组[1–4]、从库存安装到空槽、用“换组”循环、或用新炮替换旧炮（旧炮回库存）。空槽按钮按库存启用；未知型号/无库存/空槽卸下拒绝不扣款。**靠港不再免费回满**；新航程、换船、买升级才会按新容量回满对应状态。
- **火控组与混合炮**：飞行中按1–4选火控组（HUD显示`主炮 [组号] 型号 ×已装门数`）。默认Kestrel仍组1=双光子、组2=双脉冲、组3=双粒子、组4=双快子，保持旧四炮基线；混装组按每门炮自己的伤害/弹速/射程/耗电/材质各自从对应硬点炮口开火，一轮耗电为总和；空组显示空槽，开火提示未安装且不耗能。默认Kestrel载入有8门已装武器；新船多余硬点空置可购炮填充，换船时装不下的炮进入库存不丢失（save v3 持久化）。
- **独立炮塔**：每船1–4个炮塔位（Kestrel1、Mule2、Clydesdale3、Aegis4…），初始为空，可在装备商“炮塔位 // TURRET SOCKETS”用**共享武器库存**安装四种炮之一或卸下回库存；`TurretHead0..3`炮塔头独立slerp转向目标，`TurretMuzzle`随旋转更新。`_update_turrets`每物理步自动锁当前目标或820m内最近活跃掠夺者：各炮塔独立装填（1/refire），玩家距离≤射程×1.1，主电容≥该炮power，按自身炮种伤害/弹速发bolt，使用CombatMath提前量；消耗主电容/计入 shots_fired/有炮口闪光与轻音效；巡航或死亡/无目标不射；能量不足提示等回充；不占用1–4火控组。HUD右上方显示`炮塔自动追踪 N/M 门 · 锁敌中`或`· 装备商炮塔位`；save v3新增`turret_loadout`，换船保留前缀/溢出炮塔回库存，旧档空炮塔位。
- **终局行动「回声断层」**：完成原创主线（`campaign_stage>=6`）后在 **Zenith Crown 天顶塔城** 酒吧出现终局块：已通关次数/最高档、后日谈简报、当前 T? / 最高可挑战 T?、奖励/声望、降档/升档（边界禁用）、开始终局行动。T1–T12；每档三波：W1 2机([0,1]) → 清空等1.5秒 → W2 3机([0,1,2]) → 等1.5秒 → W3 5机([0,1,2,3,4]，含头目)；总进度10跨波累计，最后回天顶塔城靠港结算。奖励 `3200+1800*T`（T1 5000、T2 6800…T12 24800 CR），声望 `min(.24,.10+.01*T)`；首次通关解锁下一档，可重复刷已解锁档；`endgame_tier/best_tier/clears` 存档。敌机按档缩放：hull×`1+.20*(T-1)`、盾×`1+.12*(T-1)`、弹伤×`1+.06*(T-1)`、速度×`1+.02*(T-1)`、射击间隔×`1-.025*(T-1)`（下限0.8s）；T2普通hull216/ace540。HUD目标如“回声断层 T2 · 第3/3波 · 敌机5 · 总进度5/10”，胜利note显示终局结算；旧任务/新档仍用基础敌机数值。
- **舰体架构家族**：**截击机4**（Kestrel-IX/Swift-Arrow/Talon-III/Hermes-R，保留旧剪影）、**突击机7**（Peregrine-II/Warden/Raptor-X/Tempest-ER/Lancer/Nova-Ark/Specter：装甲背脊/肩甲/前缘刃片/双垂尾/机首机炮）、**货船8**（Mule/Clydesdale/Courier/Prospector/Packhorse/Caravan/Hauler/Leviathan：背脊货舱/四侧货柜/货轨/货柜条/吊桥/夹箍）、**旗舰2**（Aegis/Eidolon：三层光环/高尾翼/装甲肩/舷侧板/首部撞角/背脊）。只新增结构几何，不改航速/转向/护盾/硬点/炮塔/碰撞数值；`CareerCatalog.ship_family()`映射与船商家族标签；同家族内部仍靠色板/比例/硬点数/炮塔数区分，不是21套独立模型。
- **武器 Mk I–X 梯度**：4种炮家族（光子/脉冲/粒子/快子）各有 Mk I–X 10档（共40个家族×档组合）；Mk I严格等于旧 `WEAPONS` 基线。每档：船体/护盾伤害×`1+.25*(T-1)`（Mk X 3.25×），耗电×`1+.08*(T-1)`（1.72×），射速(refire)×`1+.02*(T-1)`（1.18×），弹速×`1+.02*(T-1)`，射程×`1+.03*(T-1)`（1.27×）。装备商“武器调校 // WEAPON MK GRADES I–X”显示当前Mk/下一档费用/缩放数值/“强化”按钮；费用 `round(基础价×(0.35+0.25*(当前档-1)))`（光子T1→2 420、T9→10 2820；快子1260→8460），Mk X满级拒绝不扣费。同型号所有已装硬点和炮塔同步生效（`PlayerShip.weapon_tiers` / `get_weapon_spec`；`_fire_primary`与`_update_turrets`逐炮使用缩放伤害/耗电/提前量/弹速/射程）。HUD主炮行显示 `Mk III`等档位；已装硬点/炮塔行同。
- **武器卖回**：装备商每行“卖回1门”按钮，库存中1门按购买价60%回收（光子720/脉冲1080/粒子1440/快子2160 CR）；空库存/未知/不在基地拒绝；已装炮需先卸下回库存。强化投入不退费。存档`weapon_tiers`（旧v1档/缺字段→全Mk I，clamp1..10）；新档全Mk I；初始/旧基线通关不变。仍为按家族统一等级，不是逐把独立命名的40个模型；无导弹硬点/炮塔专属Mk。
- **通缉/机动巡逻艇**：`wanted`三派系各0–5级，新档0，存读档/旧档默认0。带违禁货被巡查哨/巡逻艇查获后除没收+15%罚款+声望−0.08外，该派系通缉+1；通缉>0时即使空货舱进入检查圈也会被查：扣当前信用20%、声望−0.06、`last_scan_result=wanted:<faction>`。每星域有1艘 **FactionPatrol 机动巡逻艇**（Swift程序化舰缩小+派系信标，绕系统中心外540m的确定性轨道150–206m半径移动；title/base隐藏、飞行可见；HUD派系色菱形+`OFA 巡逻艇 · NNNm`）；靠近≤260m且携带货物或本地通缉>0时触发移动盘查，与静态巡查共享18s冷却。无通缉空货不扫描、干净货放行。通缉≥2且自由飞行40s遇敌计时到：改为召来2艘该派系通缉巡逻艇（显示`<派系> 巡逻艇`、callsign `<SHORT>-PATROL-01/02`、hull=180×(1+.2×(level-1))等缩放），不再刷普通掠夺者；击毁一艘：该派系声望−0.06、raiders+.02、通缉+1；可战可逃、不计任务。酒吧顶部显示`通缉档案 // OFA n/5 · HELIOS n/5 · FRONTIER n/5`；当前基地签发派系有通缉时出现“缴纳罚金·撤销通缉”按钮：费用`300+250×等级`（Lv1 550..Lv5 1550 CR），成功清本派系通缉+声望0.03；无通缉/不足/不在基地拒绝；原有500CR声望贿赂保留。
- **逐船导弹挂架**：`CareerCatalog.SHIP_MISSILE_SLOTS`：2挂架8艘（Swift/Mule/Clydesdale/Courier/Prospector/Hermes/Packhorse/Hauler），3挂架13艘（Kestrel/Peregrine/Aegis等）；`default_missile_loadout`：Kestrel `[javelin,eraser,stalker]`（旧键5/6/7顺序）、2挂架默认`[javelin,eraser]`、3挂架默认装齐三种。Game `missile_loadout:Array[String]`/`selected_missile_slot`；`_select_missile_slot(slot)`按挂架取型号/HUD `[slot+5]`（2挂架按7无效）；Q仍发射选中型号、共享`missile_stock`按型号弹药。装备商“导弹挂架 // MISSILE PYLONS”区逐槽显示按键/型号/弹药/船体&护盾伤害/追踪/最高速，2挂架船“切换型号”按钮在3种中换成尚未装在别槽的下一型号（`base_cycle_missile_slot`，docked/有效槽，保存；3挂架满三型按钮禁用）；`_on_cycle_missile_slot`中文status。换船`_resize_loadout_for_ship`保留旧挂载前缀去重、默认补齐/截断到新船槽数并重置slot0；save/load `missile_loadout`（校验/补齐/旧档按船默认）；截图`missiles.png` Swift两挂架Javelin6/6、Eraser3/3、切换按钮启用。仍非每船专属发射器模型、无独立弹仓/装填/新导弹型号。
- **船商**：v2.0 扩为 **21 艘**，按价格从0到48,000：4艘轻型战机（Kestrel-IX、Swift-Arrow、Talon-III、Hermes-R）、7艘重型战机（Peregrine-II、Warden、Raptor-X、Tempest-ER、Lancer、Nova-Ark、Specter）、8艘货船（Mule、Clydesdale、Courier、Prospector、Packhorse、Caravan、Hauler、Leviathan）、2艘旗舰（Aegis、Eidolon）。除船体/护盾/电容/回充/货舱外，真实带 `航速×`/`转向×` 倍率、各自色板与比例外观（Kestrel 1.0/1.0 为基准）；例子：Swift 1.20/1.20、货舱15；Leviathan 0.78/0.68、货舱170；Eidolon 430船体/305盾/货舱75。旧船折价换购；买更便宜船会返还差额。`mass=100`、惯量和相机基准未改。
- **发射坪**：离港/启动引擎（ESC）。没有合同时离港进入自由航行；有未完成合同时离港会把该合同从进度 0 重开（本切片不支持中途任务保存点）。

### 星图、12 个星域与跳跃门（v2.0 起步8 → v2.7 扩容12）

打开 **`M` 星图**：左边是 12 星域门图（当前青色、选中/航线琥珀色，点击节点查看），右边是选中星域的说明、控制势力、邻接与基地目录；每行基地有“设导航/飞往”，也有“规划航线到本星域”。底部显示 `A → B → C · N 次跃迁`。从基地菜单侧栏“星图导航 [M]”也能打开；星图打开时飞控冻结，`M`/`Esc` 关闭。

- **12 星域/48基地**：原8域 开普勒 Kepler Reach、子午 Meridian Core、苍翠 Verdant Belt、翠鸟 Halcyon Works、余烬 Ember Expanse、灰烬边疆 Cinder March、极光 Aurora Rim、深渊 Abyssal Reach；v2.7新增4域 **霜幕 Frostveil Drift（HELIOS）**、**拉撒路深井 Lazarus Deep（FRONTIER）**、**菌穹 Mycelia Vault（HELIOS）**、**天顶 Zenith Crown（OFA）**。新群只从 Abyss→Frostveil 接出并在新域内部成环（Frostveil↔Lazarus/Mycelia/Zenith）；Kepler→Aurora仍3跳、Kepler→Zenith≥5跳经Abyss/Frostveil。每星域4基地（共 **48**），有各自门邻接与天空/行星/太阳色板；16个新基地由现有职业/市场 profile 自动生成6类合同/动态库存/五区服务/巡查哨/12环贸易航道；原8域数据/价格/最短路径不变。
- **星图航线**：选远端星域→规划；BFS 找门路径（例如 Kepler→Meridian→Halcyon→Aurora=3次跃迁）。HUD 顶栏 `T → 下一星域`、雷达/罗盘和跳跃门标记指向下一道门；到最终星域后自动指向你选的终点基地。当前星域内可点基地“设导航”，或在太空按 `T` 轮换本星域基地/取消跨星域航线。
- **跳跃门**：每星域外围有对应的程序化门环（按门序号着色）。进入门 **140m** 显示 `E 跃迁 → 目标星域`；按 `E` 切换到目标星域（加载其4基地/门/背景，从返回门内侧230m出发）。**合同进行中不能跃迁**，先交付或放弃；旅行保留船、货、升级、信用点和声望。
- **32 基地**：除 Kepler-7 中继站与 Helios 前哨，新增农业环、船坞、交易所、轨道城、光电厂、药研所、自由港、采矿站、精炼厂、动力厂、轨道井、度假环、商贸港、前哨、研究站、观测所等；每基地有本地市场与任务板（OFA/HELIOS/FRONTIER 三签发派系，任务模板含新 frontier 档）。装备商/船商全部基地可用。
- 与 2003 原作相比：**结构上补齐了星图、门网络、多基地、多商品、多船型、旅行、动态库存、多形状任务、原创三幕主线、活世界、硬点/炮塔的骨架**；原版约40星域/100+基地，我们扩到 **12/48**（相对v2.6 +50%，相对原版仍约30%/45%，详见 [frontier-expansion-design.md](docs/frontier-expansion-design.md)），不是1:1复刻。NPC商船实际运输/派系移动追捕、独立船模/10级武器与后日谈终局仍属下一层。

### 巡航与贸易航道（v2.1）

- **巡航引擎 `X`**：再按一次 X、受击、靠泊或进入星图/基地等关闭控制都会取消。启动约1.6秒spool到4×推力/极速，不占Shift加力槽，但**主炮和导弹离线**（尝试开火只出提示不耗弹）；HUD速度面板显示 `巡航 CRUISE ×N.N`。正常Kestrel100m/s基线和Shift1.9×短加力不变。
- **贸易航道**：每星域沿4基地生成一条闭合二次曲线光环链，每段3环=共12个大型程序化环（青蓝框架+通量环+信标）。飞进46m宽的走廊并保持大致沿光环切线方向，会得到230m/s²、上限260m/s的沿航道加速；HUD显示 `贸易航道 BOOST`。离开走廊/失配（或速度反向）即无加速。它不会自动接管转向：更像“光环加速走廊”，不是原版完整自动载具。
- 每星域一个环，所以12星域都有（新4域各由4基地自动生成12环/17点）；切星域时和基地/门一起重建。导航/战斗规则不变，巡航中开火被禁用，受击/离港即解除。

### 操作

| 操作 | 行为 |
| --- | --- |
| 移动鼠标 | 飞控追向光标并压坡度；**光标也是炮口汇聚点** |
| `W` / `S` | 加油门 / 收油门（每秒 0.5；滚轮每格 0.1） |
| `A` / `D` | 左 / 右横移喷口 |
| `鼠标右键` | 当前炮组开火；`空格` 为辅助开火键 |
| `1` / `2` / `3` / `4` | 光子 / 脉冲 / 粒子 / 快子炮组 |
| `5` / `6` / `7` | 标枪 / 抹除者 EMP / 潜行者导弹 |
| `Q` | 发射当前导弹（三类各自独立库存） |
| `C` | 反制，使 260 m 内来袭导弹丢失制导 |
| `F` / `G` | 护盾电池 +55 盾（并让离线盾上线）/ 纳米机器人 +35 船体 |
| `B` | 牵引 220 m 内掉落的商品或合同黑匣（货舱满装不下） |
| `Shift` | 加力冲刺；消耗加力槽，松开后回充 |
| `X` | 巡航引擎：约4倍极速、主炮/导弹离线；再按/受击/靠港解除 |
| `Tab` | 轮换存活目标 |
| `T` | 轮换当前星域的导航基地 / 取消跨星域航线 |
| `M` | 打开/关闭星图；`Esc` 也可关闭 |
| `E` | 基地 92 m 内靠港（交付/基地服务）；跳跃门 140 m 内跃迁到目标星域 |
| `H` | 打开操控简报（标题/暂停时也能看） |
| `Esc` | 暂停 / 从基地离港 / 关闭简报 / 标题退出 |
| `R` / `Enter` | 结果面板：胜利→进入基地；死亡→在最近基地重新整备 |
| 标题 `ENTER` / `N` | ENTER：有存档继续到最近基地，无存档开新航程；N：新建并覆盖存档 |

**准星关系（战斗层保持 v1.1.0 不动）：** 带外圈的彩色十字是鼠标光标，也即炮口汇聚点；目标旁琥珀色菱形是按当前炮组弹速算的手动提前量，把光标压上去就变绿，再按右键。选中目标不再提供自动提前量/自动汇聚。三盾 ±20% 克制、PULSE 的 16 盾伤/1 船伤、电容净耗电 16/s、8 秒护盾重启、三类导弹与反制等完整数值见 [docs/combat-design.md](docs/combat-design.md)。

### 任务、货物、声望、死亡与存档

- **任务板**：每基地 6 个模板，按 `job_serial` 轮换；同时只能有一个活动任务。`clear` 清剿；`assassinate` 只计指定头目槽位（护航击毁不推进）；`recovery` 击毁目标掉 blackbox，须按 `B` 牵引并回**签发基地**交付。`delivery` 占2格货舱、只认目的基地、HUD显示倒计时；`escort` 占1格货舱、有3机尾随但到目的港即算送到；`patrol` 无敌人，按顺序进3个航点后回签发基地。限时任务到期会显示 **合同失败**：扣签发方0.12声望、清货舱、当前合同失效；飞行员不死，回最近基地也不免费修船。错误基地靠港只开服务，不结算。接受即从碎石带入口起飞；中途回港可整备，离港重开该合同进度。普通任务进行中禁跃迁；主线等 `allow_gate` 合同可带任务过门。
- **原创主线《失重回声》**：在 Kepler-7 酒吧开始（先完成/放弃 intro）→ 第一幕“静默航标”两段（跨域速递到子午线精密所 → 回收黑匣）→ 第二幕“灰烬回执”两段（押运核心跨域到灰烬自由港 → 斩首清账人）→ 第三幕“远星门”两段（自行飞往深渊前哨 → 3航点巡查 → 终局“静默回声”）。共6段，每段发钱/声望；进度 `campaign_stage 0..6` 存档，完成显示主线归档；全程原创角色与文本，不含原版剧情。
- **战利品**：击毁敌机不再直接给信用点，而是掉货舱（商品；任务目标掉紫色黑匣）；按 `B` 把 220 m 内货物由近及远牵引入舱，再到商品商卖。货舱满会拒绝/部分收取并提示；任务黑匣不能当商品卖，交付时消耗。
- **声望**：OFA、Helios、Frontier、Raiders 四条，范围 ±1；完成任务 +签发方、−掠夺者；击毁掠夺者 −Raiders/+OFA/Helios；死亡失败 −0.12 签发方；放弃 −0.06。酒吧可花 500 CR 给当前签发基地 +0.15；声望低于 −0.25 的签发基地任务板关闭。32 基地的签发方是 OFA / HELIOS / FRONTIER 之一（Raiders 仍是敌对声望）。
- **死亡**：显示信号丢失面板；`R`/`Enter` 回到**最近停靠基地**，船体/护盾应急恢复，保留船、已装升级、信用点；**清空货舱、失败并清除当前任务、声望受罚**；已经消耗的护盾电池/纳米机器人/导弹/反制**不会免费补满**。
- **存档**：基地服务/离港/任务完成/死亡处理后自动写 `user://starfall_career.json`（JSON version 1：信用点、货舱、船、升级、消耗品、三类导弹、声望、job_serial、完成次数、最近基地、活动任务、船体）。标题 `ENTER` 有档继续到最近基地。新航程会覆盖旧档；测试用独立 `user://starfall_test_career_*.json`，不碰玩家真实档。运行 `--capture` 截图模式自动禁用实际存档写入。

## 里面有什么

- `scripts/core/flight_model.gd`、`ship_dynamics.gd`、`scripts/camera/flight_camera_rig.gd`：已验收飞控/相机/50 Hz 物理；v2.0 只给非基准船加 `speed_scale/turn_scale`，Kestrel与敌人仍走旧基线。
- `scripts/core/combat_catalog.gd`：三盾、四炮、三导弹、倍率、电容与消耗品数据。
- `scripts/core/universe_catalog.gd`（新）：v2.0起8星域/门图/色板、32基地行；v2.7扩为12星域/48基地行，仍24商品与7市场profile、BFS航线、按星域生成门坐标/航道/巡查哨。
- `scripts/core/career_catalog.gd`：旧接口名代理到 UniverseCatalog；21船（四类）、五升级、六补给、4派系、9任务模板（kepler/helios/frontier 各3）、声望标签与容量计算。
- `scripts/ship/player_ship.gd`：刚体飞控资源 + 当前炮组/电容/盾型/离线重启/消耗品；`max_hull/max_shield/max_weapon_energy` 等实例容量由 ship_id+升级驱动。
- `scripts/ship/raider_ship.gd`、`scripts/game.gd`：敌机配装、任务槽位、掉落/牵引、六任务类型、声望、交易/升级/换船/硬点炮塔、存档、12星域节点加载、跳跃门、星图航线、死亡回港。
- `scripts/world/jump_gate.gd`（新）：程序化门环/通量环/支杆/信标/门灯。
- `scripts/world/trade_lane.gd`（新）：每星域闭环航道的12个程序化光环（框架、通量环、信标）。
- `scripts/ui/base_menu.gd`（新）：全矢量程序化基地五区界面，动态行按钮，鼠标操作。
- `scripts/ui/star_map.gd`（新）：8节点可点星图、选中/当前/航线高亮、基地目录与规划按钮。
- `scripts/ui/hud.gd`、`hud_view.gd`：标题（继续/新航程；12星域/48基地/21舰船 manifest）、基地遮挡、动态任务面板、当前星域基地/门/航线标记、当前船/动态容量读数、结果面板。
- `scripts/ship/engine_trails.gd`、`scripts/world/`、`shaders/`、`scripts/audio/`：尾迹、程序化模型/碎石/基地/门环、天空/行星与合成音频。基地复用同一 RelayStation 程序化模型（按基地表缩放 0.72–1.0）；JumpGate 独立门环节点。

## 验证

```powershell
.\run_tests.ps1
```

- 启动/日志走 [tools/run_godot.ps1](tools/run_godot.ps1)（来自 `godot-game-dev` SKILL）：console exe、落盘日志、超时杀进程树。日志 `tests/logs/` 不入库。
- `tests/run_tests.gd`：**1877 项断言，0 失败**（60 fps process / 50 Hz 物理）。覆盖：
  - 飞控：原版数值 oracle、50 Hz 阻尼、真实 RigidBody 4 秒加速/1 秒滑行、A/D 插值平滑二阶差分最大 0.187 px、相机 look-ahead 屏幕方向。
  - 战斗：手动提前量压 lead 命中 / 偏 200px 脱靶 / 离轴 24° 汇聚命中、三盾 ±20%、PULSE 破盾不溢出/船体1点、电容耗尽/回充/换炮不重置、护盾 8s 重启、F/G 消耗品/满值不浪费、Eraser→Javelin 两段、库存不串、来袭导弹/C 反制。
  - 生涯：商品两地买卖与利润（水 +120/5件、舰船零件 +60/5件）、钱/舱位不足拒绝、五项升级扣款/前置/实际容量、六种补给与上限、维修 160 CR、三船换购/折价/容量、三类任务真实槽位/进度/交付/错误基地、黑匣掉落+牵引、声望奖励/失败/击杀/贿赂门槛、基地服务冻结与离港重开、死亡保留/清空规则、标题继续/新航程、临时存档全字段往返。
  - **星系地基**：12星域/48基地/24商品/21船的数量与分布（v2.7新增Frostveil/Lazarus/Mycelia/Zenith四域16基地、各≥4基地/6商品/6任务/门邻接、Abyss接入口、旧Kepler→Aurora三跳路径不变、Kepler→Zenith≥6系统经过Abyss/Frostveil）；每商品多基地挂牌且 buy>sell、至少一条跨基地正价差；home 旧价保留；8星域4基地与对称门边；每星域BFS可达；21船价格升序/四类/外形与操控倍率；星图12按钮/规划/关闭恢复；active contract 禁跃迁；Kepler→Meridian→Halcyon→Aurora 三次真实门跳并逐跳核对当前星域/4基地/门数/落点/终点基地；远端基地靠港、本地市场购买、`current_system_id` 存档/读档恢复；Swift→Hermes→Clydesdale真实换船后 speed/turn/visual/cargo 与 mass/inertia 基线。
  - **旅行补完**：每星域12环/17路径点/4基地与切线归一化；巡航初始off；112帧后spool>0.95且速度>125（超过普通100的1.35×）；巡航中主炮与导弹都不出弹、不耗能量；受击取消、再按X可重启、关闭控制清状态；贸易航道36子节点（12环×3件），沿切线在走廊60帧lane_boost曾激活且峰值>125m/s，移出走廊后归0。
  - **动态经济**：新航程全基地/本地货stock24、quotes==静态基线、buy>sell；Kepler买5水扣70/stock19/买价14→15，库存不够的买20拒绝；BaseMenu动态扣款/状态“现价/库存18”；Helios卖5水+190/stock29、报价[46,36]；stock70卖5拒绝、卖2到72再卖1拒绝；奢侈品stock3买5拒绝、买3到stock0、0库存报价升、再买1拒绝；advance_markets(1) 0→5、ticks1、报价降；再12tick stock≥21且≤24/ticks13/quote回落；全市场stock0..72、spread>0；存档恢复water7/luxury31/ticks9/精确quote；缺市场字段的v1旧档加载为credits2222/ticks0/stock24；galaxy三次门跳ticks+3。
  - **任务/主线 v2.3**：全48基地6条offers各类型合法（delivery/escort同星域目的地/货物/时限/brief含目的港；patrol3航点110m/180s）；delivery接取占2格sealed_case→目的港交付发1900→第二次时限到0.05失败alive/扣0.12/清货/不修77船体→R回Kepler；escort占1格escort_core+3敌required0→未清敌到目的港仍成功发2700；patrol无敌人3航点依序到点→到点后目标变返航→回Kepler发2200；campaign6段逐段：I-1跨域速递1跳/active+cargo保留/market+1→Meridian Tech stage1；I-2 target2黑匣→stage2；II-1 escort跨多跳/到cinder重刷[0,1,2]→stage3；II-2[3,4]杀3不推进杀4推进→stage4；自由飞Abyss Watch→III-1 patrol3点→stage5；III-2[1,4]终局→stage6/9500/campaign_complete/档案完成；campaign_stage存读档保留。
  - **活世界 v2.4**：纯规则：OFA禁light_arms/counterfeit、HELIOS禁tobacco、FRONTIER只禁alien_artifacts；12星域各1座faction一致320m巡查哨；runtime：Kepler OFA巡查哨带light_arms2+water3→轻武器/仿制软件类违禁没收、水保留、credits1000→850、ofa−0.08、scan_result seized、飞行员存活；cooldown重置后water3清关→cargo/credits/声望不变；自由飞行空合同设timer0.05等4帧→2掠夺者[0,1]生成、target非空、kill_goal0；advance_world(4)→ticks4/快讯周期#4/至少一本地库存偏离24；save→reset→load恢复ticks4、快讯文本、精确post-event stock map。
  - **硬点 v2.5**：纯：全21船hardpoint_count4..12/默认loadout长度/组0..3/Kestrel默认双光双脉冲双粒子双快子分布/4炮价格1200..3600；runtime：新档Kestrel8硬点空库存/组1双炮口；买Tachyon扣3600库存1、未知炮拒绝；装备页渲染；UI买Particle扣2400库存1；卸槽2光子回库存1、空槽再卸拒绝；库存Tachyon装槽2组1、player同步；零库存装槽3拒绝；槽3换组4次回组2/同步；UI卸Pulse回库存/装Particle到槽3组1/状态含火控组1；目标组选择器切1回0；离港后组1混装Photon+Tachyon+Particle=3门；一次开火3发不同family、shots+3、耗电6.8（100→93.2）；切已卸空的组3不发弹不耗能（88不变）；存档→改loadout/inventory→load精准恢复并重载player；旧v1档→7777/默认8炮/空库存；换Peregrine10保留8炮+2空槽/player10；换Swift6溢出2把Tachyon进库存/player6；旧1194断言全部保持。
  - **炮塔 v2.6**：纯：全21船turret_socket_count1..4（Kestrel1/Mule2/Clydesdale3/Aegis4）；runtime：新档Kestrel1空炮塔位无installed；买Particle入库1；非法位/零库存安装拒绝；装Particle槽0→粒子/库存清空/player同步/installed1；装备页卸载→库存粒子1/status已卸下、UI装回→库存空/status自动跟踪已启用；save/clear/load恢复炮塔+player；离Kepler设encounter timer0.05等6帧→2掠夺者[0,1]且target；炮塔自动发particle bolts≥1、shots增、电容<100、炮塔冷却>0；TurretHead0 quaternion离开rest；cruise=true等24帧→shots不再增，释放等10帧→恢复增；卸下回粒子1/空位再卸拒绝；重装→换Peregrine2炮塔位（粒子+空）/player2/installed1；买Tachyon装第2塔→installed2；换回Kestrel→turret_loadout1粒子/installed1/溢出Tachyon回库存1；旧1249断言全部保持。
  - **边疆 v2.7**：纯：12星域/48基地/24商品；四新星域顺序、每域4基地/≥2门、每基地≥6商品/6任务、Abyss→Frostveil唯一入口、Kepler→Zenith≥6系统、旧Kepler→Aurora仍`[kepler,meridian,halcyon,aurora]`；星系地基循环自动覆盖12域/48基地；runtime：新档Kepler→abandon→plan_route_to_system("zenith","zenith_spire")→planned≥6经abyss/frostveil→真实门跳≥5→到zenith/nav zenith_spire→停靠新基地zenith_spire→docked/当前4基地/市场≥6商品/装备店6合同→trade/bar/equipment三页渲染无错；旧1292断言全部保持；总1668（v2.7时）。
  - **终局 v2.8**：纯：endgame_mission类型is_endgame/required10/wave1/wave_count3/slots5/issuer zenith_spire；reward T1=5000/T2=6800/T12=24800且99→clampT12；rep递增/目标文案三波10机/类型label ECHO RIFT；runtime：新档未解锁/无mission；zenith_spire未通关不能调档；设campaign_stage6→unlocked/available/tier1/max1/reward5000；bar渲染；T1边界拒调；UI开始→playing/endgame/T1/wave1/progress0/job_serial不变；wave1[0,1]/hull180/goal10；杀2→progress2延迟文本→等≤130帧→wave2[0,1,2]/progress2；杀3→等→wave3[0,1,2,3,4]/progress5；杀5→progress10/返回天顶塔城/仅zenith可交；dock victory→+5000/result endgame_clear/tier1/first_clear/next2/best1/tier2/clears1；continue→available T2/reward6800；bar降档T1/升档T2/再升拒绝；save→清字段→load恢复campaign6/tier2/best1/clears1；新档T2开始→wave1[0,1] hull216、bolt_damage>4.5、飞行中不能调档；旧1668断言全保持；总1698（v2.8时）。
  - **舰体家族 v2.9**：纯：21船family合法/标签非空；家族数量interceptor4/assault7/freighter8/flagship2；runtime：新档Kestrel无AssaultSpine/CargoDorsal/FlagshipHalo0且有Fuselage/MuzzleL；credits999999→买Peregrine(assault)有AssaultSpine/AssaultTailFinL/AssaultChinCannonR无CargoDorsal；买Clydesdale(freighter)有CargoDorsal/四货柜/CargoRailL无AssaultSpine；买Aegis(flagship)有FlagshipHalo0/2/FlagshipFinL/FlagshipArmorR无CargoDorsal、hardpoints12/turret4/loadout12；换回Kestrel恢复无FlagshipHalo0/有MuzzleL/8硬点1炮塔；旧1698断言全保持；总1729（v2.9时）。
  - **武器Mk v2.10**：纯：Mk I等于旧基线；Mk II光子伤害7.5/3.75、耗电1.296、射程721、弹速673.2；Mk X伤害19.5/9.75、耗电2.064、refire×1.18；升级费用420/720/-1/1260；卖回720/1080/1440/2160、grade Mks；runtime新档全Mk I/active6/1.2；买Photon1200库存1→卖回720清库存；UI买Tachyon库存1/status已购入→UI卖回2160/已卖回；强化Photon扣420→MkII/player同步/active7.5/1.296；未知炮拒绝；UI强化Pulse扣630→MkII/status已强化/player同步；继续强化Photon到MkX/active19.5；MkX再强化拒绝不扣；离港组1 MkX双光子一次2发family photon、每发hull19.5/shield9.75/速度778.8/总耗电4.128（100→95.872）；存档覆盖默认→load恢复Game+PlayerShip精确tiers与MkX19.5/Pulse MkII；旧v1档无weapon_tiers→全MkI/active6.0；旧1729断言全保持；总1765（v2.10时）。
  - **通缉/巡逻 v2.11**：纯`wanted_clear_cost` 550/800/1550/clamp；旧活世界测试先确认查获后OFA wanted1，再清零wanted后clean仍通过；runtime：新档wanted全0/any false；Kepler1艘FactionPatrol/OFA标题、2物理帧移动>0.5；离港显示；带light_arms1/credits1000扫→wanted1/850/rep−.08；空货再扫→last_scan wanted:ofa/credits680/rep−.06/wanted1；进基地credits5000→base_clear_wanted扣550→wanted0/4450/rep+.03，再clear拒绝不扣；set wanted ofa2+credits5000→bar按钮`_on_clear_wanted`扣800→wanted0/4200/status含撤销本地通缉；set wanted ofa2→leave free→timer.05等4帧→2架is_wanted_hunter/display含OFA巡逻艇/callsign OFA-PATROL/hull216；击毁首架→wanted2→3、ofa−.06；save wanted{ofa4,helios1,frontier0}→清0→load恢复精确值；旧1765断言全保持；总1782（v2.11时）。
  - **逐船导弹挂架 v2.12**：纯：21船missile_slot_count全2/3、default长度=槽数/合法型号、2挂架8/3挂架13、Kestrel `[javelin,eraser,stalker]`与Swift `[javelin,eraser]`；runtime：新档Kestrel三槽slot0/Javelin、select1→Eraser/select2→Stalker；进Kepler credits200000→买Swift→loadout `[javelin,eraser]`/len2/slot0/Javelin；离开→select1→Eraser、select2被拒保持；进基地equipment→`_on_cycle_missile_slot(1)`→`[javelin,stalker]`/status导弹挂架02/STALKER；`_on_cycle_missile_slot(0)`→`[eraser,stalker]`/status导弹挂架01；无效槽2/-1拒绝；买Kestrel→`[eraser,stalker,javelin]` len3；Kestrel cycle0 false（3型满装）；再买Swift→`[eraser,stalker]`；cycle slot1→`[eraser,javelin]`；temp save→覆盖loadout→load恢复Swift两挂架/slot0/Eraser；旧v1档→默认Kestrel三槽；旧1782断言全保持，总1877。
- `tests/playthrough.gd`：无头自动驾驶，用真实 W/S 油门、鼠标转向/提前量、1–4 换炮、开火入口清掉 intro 3 机后回 Kepler 靠港。v2.12.0 实测：`state=victory kills=3/3 credits=2900 shots=136 hits=115 accuracy=84.6% time=37.5s wall_frames=1876`（默认Kestrel截击机/空炮塔位/组1双光子Mk I/无通缉/三导弹挂架旧顺序基线不变；只走intro，新任务/主线/遭遇/炮塔/新边疆/终局/船型/Mk/通缉/导弹挂架由断言驱动）。
- `screenshots/`：**30 张**实际 Godot 4.7.2 Forward+ 抓图（1440×900，窗口 `--resolution 1440x900`）——29张旧图重拍 + 新增 **`missiles`**（Swift两导弹挂架装备商界面：挂架01标枪6/6、挂架02抹除者3/3、各“切换型号”按钮启用；炮塔位/硬点/数值同屏）；另含 `wanted`通缉档案/缴罚金、`patrol_ship`机动巡逻艇HUD、`grades`武器Mk商店/卖回、三种舰体外观、终局、12节点星图、炮塔自动锁敌/HUD、装备商硬点、主线+6任务+快讯、巡查哨、禁运红标、限时速递、动态报价、巡航/贸易航道/门环等；逐张检查中文/状态/按钮与滚动。本地导出 exe 也跑过 `--capture-mode=missiles` 导弹挂架界面。
- 复查记录：4.7.2 `--import` 日志无错误；全套断言 0 失败；自动通关 victory；导出 exe 退出 0 并产出 1440×900 截图。exe 不上传 GitHub（见上）。

## 手感校准与渲染平滑

飞控基准保持 v1.0.1：50 Hz、质量100/重力0、Unity 旧版 Drag 2/Angular Drag 5 每步 `1/(1+drag·dt)`；满油/半油/半横移稳态 100/50/50 m/s；满杆 pitch/yaw/roll 2.60/1.77/4.85 rad/s；惯量 `(769.8,1131.3,412.7)`；相机 FOV60、偏移 `(0,6.73,26.42)`、鼠标右移相机右侧绕飞。完整推导与偏差见 [上游手感审计](docs/upstream-flight-analysis.md)。

A/D 横移的“只有自己飞船卡帧”已用物理插值修复：相机/尾迹读 `get_global_transform_interpolated()`，`_process` 驱动的转子/拾取物/爆炸标 OFF，机体微振动移到 `_physics_process`；60 fps / 50 Hz 下横移 42 帧屏幕 x 二阶差分最大 **0.187 px**（修前几十像素）。详见 [docs/port-notes.md](docs/port-notes.md) 与 [docs/upstream-flight-analysis.md](docs/upstream-flight-analysis.md)。

## 范围 / 未做的下一轮

这是能完整循环的 Freelancer 向垂直切片，不是完整《自由枪骑兵》。v2.0 星系地基、v2.1旅行、v2.2动态经济、v2.3任务与主线、v2.4活世界、v2.5武器硬点与逐炮改装、v2.6独立炮塔、v2.7边疆扩容（12星域/48基地）、v2.8终局行动「回声断层」、v2.9舰体架构家族（4种结构剪影）、v2.10武器Mk I–X梯度/卖回、v2.11通缉/机动派系巡逻艇/缴罚金、v2.12逐船导弹挂架、v2.13最终验收都已落地。对照原版的全量差距与行级说明见 [星系地基设计 §5](docs/galaxy-design.md)、[旅行设计](docs/travel-design.md)、[经济设计](docs/economy-design.md)、[任务与主线设计](docs/missions-design.md)、[活世界设计](docs/living-universe-design.md)、[硬点设计](docs/hardpoints-design.md)、[炮塔设计](docs/turrets-design.md)、[边疆扩容设计](docs/frontier-expansion-design.md)、[终局设计](docs/endgame-design.md)、[舰体家族设计](docs/hull-families-design.md)、[武器Mk设计](docs/weapon-grades-design.md)、[通缉与巡逻设计](docs/wanted-patrols-design.md)、[导弹挂架设计](docs/missile-racks-design.md)、[最终验收](docs/final-acceptance.md) 与 [逐轮对齐复盘/优先级](docs/alignment-review.md)。仍未做：

- 星域规模**已由8/32扩到12星域/48基地**（相对v2.6 +50%，仍低于原版约40+/100+，约为系统数30%/基地数45%）；新增4域复用现有24商品/21船/任务与市场profile，没有专属新商品/船/敌人或独立主线；主线终局仍在Abyss；**v2.8已在天顶塔城加入后日谈终局循环「回声断层」T1–T12三波试炼**（可重复/奖励递增/档位缩放/存档/UI），但终局复用现有RaiderShip/掉落，无专属Boss模型/新武器/竞技场环境/随机词缀/排行榜/对白过场。没有贸易航道自动转向/自动入环、点对点自动驾驶、jump hole、到达门动画（到达后瞬间切场景）；自由航行随机遭遇存在但航道自动巡航仍不会遇袭；跃迁普通合同仍要求无active（主线/escort跨域allow_gate除外）。巡航与简化航道光环已做，见上。
- v2.5/v2.6/v2.10已有4–12硬点/逐炮购买库存/卖回60%/安装替换换组/1–4混合火控组实际开火/独立炮塔1–4位/旋转与自动跟踪/自动开火/存档，以及4种炮家族各 Mk I–X共40个家族×档组合（家族统一等级，不是40把独立命名模型；Mk I为旧基线）；v2.12每船2/3个导弹挂架（8艘2挂架/13艘3挂架，Kestrel三槽旧顺序，2挂架Swift默认Javelin+Eraser可装备商切换未装型号）并有`missile_loadout`存档，仍共享按型号弹药库存；无逐挂架独立弹仓/装填、无新导弹型号或发射架硬件买卖；炮塔仍无专属型号或独立Mk；不能卖已装炮（先卸下）；无强化退款/二手市场；无炮塔专属弹药/遮挡射界弧/手动炮塔视角；无推进器改装、engine-kill/惯性漂移、水雷/鱼雷/巡航干扰弹。
- Capture Prisoner / Destroy Loot / Kill Station 等剩余随机任务类型；Campaign没有独立NPC模型/对白轮播/过场/分支/配音，护航没有实体友军船；NPC商船实际运输/护航、持续派系通缉追捕/保释、盟友连带外交仍缺。周期供给事件与静态巡查哨/违禁品扫描已做（v2.4）；每域1艘机动派系巡逻艇/三派系通缉/缴罚金/通缉≥2巡逻艇战斗(v2.11)已做，但非NPC行为驱动的生产消费链。
- 完整剧情战役、NPC 角色对白/配音、基地内部 3D 场景、多人联机。
- 21艘座驾分为 **4种结构家族**（截击机4旧基线、突击机7装甲脊/肩甲/双垂尾/机炮、货船8背脊货舱/四侧货柜/货轨、旗舰2三层光环/高尾翼/装甲肩/撞角），同家族仍共享基础几何，另靠色板/比例/航速·转向倍率/容量/**4–12硬点/1–4炮塔位/2–3导弹挂架**区分；硬点/炮塔/挂架位置各船共用模板，炮塔模型共用TurretHead模板；**不是21艘独立模型**，无专属逐船驾驶舱/炮位/船损/内部场景。原版每船模型/炮位/操控都不同，这里仍是简化。
- 24商品/48基地库存/价格已动态（玩家交易+周期回补+每4周期确定性供给冲击并保存快讯），但没有生产消费链/NPC商船实时搬运；有巡查哨+每域1艘移动派系巡逻艇/违禁没收/罚款、三派系0–5通缉、酒吧缴罚金撤销本地通缉、通缉≥2召来2艘通缉巡逻艇与击毁升级通缉；但没有持续追捕/监狱保释/通缉随时间衰减/跨派系引渡/走私暗舱；4条声望，没有House全派系、动态派系外交或NPC商船护航运输。
- 新数值/商品价格/任务/声望是原创归一化切片数据，只保留原版结构，不是零售版数据表。

## 许可

本项目 MIT。上游 MIT 文本与作者归属见 [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)。上游约定本项目及其衍生品不得发布或出售到 Unity Asset Store。更细的逐文件记录见 [docs/port-notes.md](docs/port-notes.md)、[docs/combat-design.md](docs/combat-design.md)、[docs/career-design.md](docs/career-design.md)。
