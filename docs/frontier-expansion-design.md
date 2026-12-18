# v2.7 边疆扩容：8→12 星域 / 32→48 基地

状态：2026-12-18，已实现并验收。对应总目标后半“剩余星域规模与终局”的规模部分，以及 [alignment-review.md](alignment-review.md) v2.6 复盘后仍列的结构差距：原版约40+星域/100+基地，本项目自v2.0起停在8/32；v1.2–v2.6一直补旅行/经济/任务/活世界/硬点/炮塔但没有扩大物理星图。本轮把银河扩成 **12星域/48基地**（1.5×系统数、1.5×基地数），全部原创名称/文本，新增4星域位于深渊之后的远端边疆群。

## 对照原作

| 点 | 原版 Freelancer 2003 | v2.6 我们 | v2.7 本轮 |
| --- | --- | --- | --- |
| 星域/基地规模 | 约40+星域、100+基地（不同资料统计口径略有差异） | **8星域/32基地**；星图8节点 | **12星域/48基地**；星图12节点；新增4星域各4基地=16个新基地。相对v2.6规模+50%，相对原版仍不足（约30%系统数/45%基地数），但明显靠近 |
| 新区域可达性 | 世界通过跳跃门网络连通，各区域有特色产业/控制势力 | 8节点图；最远Abyss | 原8星域/32基地/既有最短路径完全保留；新边疆只从 **Abyss→Frostveil** 接出，在4个新星域内部成环（Frostveil↔Lazarus/Mycelia/Zenith），不产生旧星域之间更短的新捷径。Kepler→Aurora原3跳不变；Kepler→Zenith需≥5跳，绕行Abyss→Frostveil；适合作为后段自由边疆 |
| 新星域身份 | 各区域有特有视觉/经济/势力差异 | 8套原创配色/经济描述 | 4套新原创天空/星云/行星/太阳配色 + 新描述/控制势力：**霜幕星域 Frostveil Drift**（HELIOS，氦冰/低温科研/自由港）、**拉撒路深井 Lazarus Deep**（FRONTIER，深井采矿/黑市回收）、**菌穹星域 Mycelia Vault**（HELIOS，菌圃/生物药研/仿生计算）、**天顶星域 Zenith Crown**（OFA，新边疆科研/财富/高端工业）。非原作地名/角色/资产 |
| 每星域基地数/服务 | 多基地、船厂/装备/酒吧/贸易等 | 每星域4基地=32 | 每新星域4基地=16；全部复用现有五区服务（酒吧、动态交易、装备、船商、发射坪）、每基地6类任务板、动态库存、所在势力巡查哨、贸易航道12环/17点环线、星图BFS/门网络、导航/存档；无需新代码分支逐基地硬编码 |
| 新商品/座驾 | 大量商品/舰船 | 24商品/21船 | 仍24/21（本轮专注空间规模，不稀释交易/船池）；16新基地按现有6个market profile/4个job profile生成6–19种本地货；新基地主要是新组合与新势力分布 |
| 星图UI | 完整银河导航 | 8节点、850×560画布、142×54节点按钮；标题8/32 | 12节点全部落在原850×560画布，不重叠；页脚动态`%02d SYSTEMS`（12）；原有选中Aurora/详情面板/3跳路线UI不变；新节点 Frostveil/Lazarus/Mycelia/Zenith 可见并可点选/规划航线 |
| 存档/旧档 | 区域发现/位置持久 | 8系统id | 新系统/基地纯数据追加，旧档无需迁移；旧存档仍可用；所有新基地动态市场按目标24初始化（v2.2规则） |

**未做/仍简化：** 未做到原版40+/100+；新增4星域复用现有24商品/21舰船/经济与任务模板，没有各自独有的商品/敌人/舰船/主线；天空只是新配色/描述，没有新物理行星模型/新音乐；主线《失重回声》仍以Abyss终局，新星域是自由边疆（无终局活动）；未做深空势力/legacy结局。下一轮应补 **终局/后日谈活动** 与更多独立船模/10级武器等。

## 新星域数据

| id | 标题 / code | 势力 | 邻居（有门） | 星图坐标 | 特色（原创文本） |
| --- | --- | --- | --- | --- | --- |
| `frostveil` | 霜幕星域 / FROSTVEIL DRIFT | helios | abyss, lazarus, zenith | (0.91,0.78) | 深渊后的低温边疆：氦冰、稀土、远洋观测站；燃料/矿产便宜，药品/口粮/精密器材贵 |
| `lazarus` | 拉撒路深井 / LAZARUS DEEP | frontier | frostveil, mycelia | (0.14,0.82) | 被废弃又重启的深井采矿；金属/铀/碳氢丰富，黑市活跃，医疗/高端工业靠外运 |
| `mycelia` | 菌穹星域 / MYCELIA VAULT | helios | lazarus, zenith | (0.12,0.25) | 封闭式菌圃+生物算力温室群；口粮/药品/仿生计算稳定，重工业品依赖输入 |
| `zenith` | 天顶星域 / ZENITH CROWN | ofa | mycelia, frostveil | (0.66,0.94) | 新边疆尽头科研与财富汇聚地；超导/光电/异星遗物/奢侈品需求旺，日用品/轻工业品贵 |

- `SYSTEM_ORDER` 末尾追加 `["frostveil","lazarus","mycelia","zenith"]`；`SYSTEMS` 新增4套完整 dict（title/code/description/faction/map_pos/neighbors/sky_deep/sky_zenith/nebula_teal/nebula_violet/planet_low/planet_high/planet_atmo/sun_color）。`abyss.neighbors`追加`frostveil`；内部边：frostveil→lazarus/zenith；lazarus→mycelia；mycelia→zenith；只通过Abyss与旧世界相连，既有BFS路由不变。
- `_BASE_ROWS` 追加16行（id/中文名/code/system/issuer/job_profile/market_profile/kind），`_build_all`自动生成位置/朝向/市场：基地位置由现有index/sys_index公式确定性计算，保证每星域4基、不重合在入口（沿用v2.0验证逻辑）。

## 16个新基地

| 星域 | id | 中文名 / code | issuer/job profile | market profile / kind |
| --- | --- | --- | --- | --- |
| frostveil | frostveil_anchor | 霜幕锚地 / FROSTVEIL ANCHOR | helios/helios | mining / 氦冰站 |
| frostveil | whiteout_lab | 白蚀低温所 / WHITEOUT CRYOLAB | helios/helios | hi_tech / 研究所 |
| frostveil | glass_harbor | 冰镜港 / GLASS HARBOR | frontier/frontier | frontier / 自由港 |
| frostveil | riven_dock | 裂冰船坞 / RIVEN DOCK | ofa/kepler7 | industrial / 船坞 |
| lazarus | lazarus_pit | 拉撒路一号井 / LAZARUS SHAFT ONE | frontier/frontier | mining / 采矿城 |
| lazarus | gravewind | 墓风补给站 / GRAVEWIND POST | frontier/frontier | frontier / 补给站 |
| lazarus | pale_harvest | 苍白回收厂 / PALE HARVEST WORKS | helios/helios | industrial / 精炼厂 |
| lazarus | echo_quay | 回声交易坞 / ECHO QUAY | frontier/frontier | frontier / 交易所 |
| mycelia | mycelia_core | 菌穹母港 / MYCELIA CORE | helios/helios | hi_tech / 轨道城 |
| mycelia | spore_bloom | 孢华农场 / SPORE BLOOM | helios/helios | agri / 农业环 |
| mycelia | lichen_lab | 地衣药理所 / LICHEN PHARMALAB | helios/helios | hi_tech / 药研所 |
| mycelia | amber_vault | 琥珀金库 / AMBER VAULT | frontier/frontier | luxury / 商贸港 |
| zenith | zenith_spire | 天顶塔城 / ZENITH SPIRE | ofa/kepler7 | hi_tech / 轨道城 |
| zenith | crown_yard | 冠冕星坞 / CROWN YARD | ofa/kepler7 | industrial / 船坞 |
| zenith | halo_exchange | 光环交易所 / HALO EXCHANGE | frontier/frontier | luxury / 交易所 |
| zenith | aurora_archive | 极昼档案馆 / AURORA ARCHIVE | ofa/kepler7 | research / 研究站 |

## 代码改动

- `scripts/core/universe_catalog.gd`：顶部注释12/48；SYSTEM_ORDER+4；SYSTEMS+4新套；abyss neighbors+ frostveil；_BASE_ROWS+16；其余生成器/市场/gates/trade lanes/patrol posts/BFS 全自动覆盖新数据（无逐基地特殊分支）。旧8星域数据/Home市场未改。
- `scripts/ui/star_map.gd`：页脚 `%02d SYSTEMS` 动态由 `UniverseCatalog.SYSTEM_ORDER.size()` 生成（不再硬编码08）。其余地图布局采用新增4个map_pos并避免142×54节点重叠。
- `tests/run_tests.gd`：纯 galaxy 大小改12/48；新增新4系统/4基地/市场/任务板/门/路线断言（旧Kepler→Aurora3跳保持不变、Kepler→Zenith≥6系统、必须经过abyss+frostveil）；星图按钮8→12；新增 `_test_frontier_expansion` runtime：新档Kepler→abandon→plan_route_to_system("zenith","zenith_spire")→路线≥6系统经abyss/frostveil→`_follow_planned_route`真实门跳≥5→到zenith/nav zenith_spire→dock新基地→docked zenith_spire→当前4基地/市场≥6货/6任务→trade tab渲染无错→bar渲染→equipment渲染包含补给/升级/硬点/炮塔位。
- 旧测试循环全自动覆盖新系统（每系统≥4基地、每基地≥6商品/任务有效、每星域1巡查哨、每星域贸易航道12环17点/4基、market动态等），因此断言从1292涨到 **1668**。

## 验收

- 全量 `run_tests.ps1`：**1668 passed, 0 failed**；自动通关 bot 仍 `victory kills=3/3 credits=2900 shots=136 hits=115 accuracy=84.6% time=37.5s wall_frames=1876`（intro只走原8星域，未变）。
- 截图：21张1440x900窗口模式重拍（本轮无需新增图，`starmap.png`展示12节点/48基地/24商品/21船+新边疆四节点；节点文字/路线/详情无溢出；`title.png`清单同步12/48；其他旧图重拍）；本地导出 `build\STARFALL.exe`（**109,610,680 bytes**）运行 `--resolution 1440x900 -- --capture-mode=starmap` 退出0并产出1440×900十二星域星图；**不上传exe、无v2.7 Release**，只推main+tag v2.7.0。
- 全量1668断言全部通过（原1292 + 扩容后旧循环自动覆盖新域/基地的断言 + 新增纯/runtime断言）。

## 复盘 / 下一步

规模从8/32到12/48确实是结构进展（仍低于原版40+/100+），但新4星域是“新空间+新势力组合+新色板/文本”，不是新商品/船/终局活动；主线终局仍停在Abyss，新增天顶星域没有专属后日谈/终局玩法。下一轮首选 **v2.8 终局循环**（后日谈/深空危机合约或可重复终局挑战，给新边疆天顶/最深星域实际玩法目标），随后再补独立船模/10级武器/炮塔专属型号/移动派系巡逻舰与通缉；最后第12轮做总复盘与收束。
