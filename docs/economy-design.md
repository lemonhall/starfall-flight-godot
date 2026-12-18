# v2.2 动态经济：库存、价格弹性、补给周期与存档

状态：2026-12-18，已实现并验收。对应 [alignment-review.md](alignment-review.md) 的 v2.1 复盘最高优先 P0：让商品市场从静态价表变成会随玩家买卖和世界时间变化的系统。

## 对照原作

| 点 | 原版 Freelancer | 我们的 v2.1 | v2.2 本轮 |
| --- | --- | --- | --- |
| 基地库存 | 每个基地/商品有库存量；买光就买不到，卖多了基地不再收或价格压低 | 无库存，随时无限量买卖 | **每基地每商品 `stock` 0..72，目标24**；买入扣库存，卖出加库存；库存不足/收购已满整单拒绝 |
| 价格 | 买卖价随供需/库存变化 | 静态表 `MARKETS` | 动态报价 = 基准买/卖价 × `clamp((24/stock)^0.22, 0.62..1.75)`，买价round、卖价floor且保持正价差；买贵卖便宜随库存连续变化 |
| 补给/恢复 | 经济随时间/基地生产消费恢复 | 无 | **advance_markets ticks**：库存每tick向目标24靠拢18%（至少1单位）；跨星域跃迁每跳1 tick，合同交付1 tick；新航程/读旧档重置；保存 market_ticks |
| 行情信息 | 基地新闻/报价/供需趋势 | 静态价 | 交易行显示“动态报价/库存”，对比基准变色；酒吧加本地最紧俏 headline（含周期号/相对基准百分比/库存） |
| 存档 | 市场状态保存 | v1仅职业字段 | 存档写 `market_state` 与 `market_ticks`（version2）；v1/v2.0/v2.1旧档缺字段时按目标库存24、ticks0初始化 |
| 跨基地价差 | 静态+动态叠加 | 静态 profile 价差 | profile 决定本地挂什么货/基准倍率；买卖冲击再叠加。低买高卖仍可，但大批量会被本地库存限制且推动价格反向变化；不能无限买卖同一基地同一价差 |

**仍是简化：** 没有每基地 NPC 商船实时搬运/生产链/随机供给冲击事件/价格图表；恢复是确定性18%向目标，不是完整原版模拟；非法品扫描/阵营贸易禁运仍没做。

## 数据/公式

- 常量（Game）：`MARKET_TARGET_STOCK=24`, `MARKET_MAX_STOCK=72`, `MARKET_ELASTICITY=0.22`。
- 运行时状态：`market_state: Dictionary`，结构 `{base_id: {item_id: int stock}}`（只为本地 `CareerCatalog.market_items(base_id)` 的货建项）；`market_ticks:int`。
- `_reset_market_state()`：新航程初始化所有基地/本地货库存=24、ticks0；`_ensure_market_state()` 对空/缺键懒补24。
- `market_stock(base,item)`：当前库存（缺省24）。
- `get_market_quote(base,item)`：
  1. `baseline = CareerCatalog.market_price(base,item)`（旧静态基准；home精确价保留，profile生成的基地基准不变）
  2. `factor = clamp(pow(24 / max(stock,1), 0.22), 0.62, 1.75)`
  3. `buy=max(1,round(baseline_buy*factor))`, `sell=max(1,floor(baseline_sell*factor))`；若 sell>=buy 则 sell=max(1,buy-1)。
  - stock=24 → factor=1，报价等于旧基准；stock<24 → 报价升（稀缺）；stock>24 → 报价降（供过于求）；stock=0按max(1,0)取因子上限1.75；stock=72因子约0.82（未触下限）。
  - 由于整数round/floor，5单位水从24→19时买价14→15，卖价保持10（`>=baseline`，不一定也涨1）；库存29时 Helios 水 [48,38]→[46,36]。
- `advance_markets(ticks=1)`：对每个stock做：低于24则 `stock += max(1, ceil((24-stock)*0.18))` 上限24；高于24则 `stock -= max(1, ceil((stock-24)*0.18))` 下限24；每tick `market_ticks+=1`。例：0→5→9→12...逐步回24；72→64→57...回落。
- `base_buy_commodity(item,qty)`：先要求docked/qty>0/本地挂货；`_ensure_market_state`；`stock>=qty`；按当前报价算总价、查credits/cargo；`credits-=total`, `add_cargo`, `stock-=qty`, autosave。
- `base_sell_commodity(item,qty)`：要求持货qty、本地挂货；`stock+qty<=72`；按当前卖价收钱，`remove_cargo`, `stock+=qty`, autosave。超出库存/收购上限/Cargo不足整单拒绝，不产生半单。
- `get_market_headline(base)`：本地挂货中相对基准买价涨幅最大的商品；`行情 // 本周周期 #N · 本地最紧俏：水（买价较基准 +7% · 库存 19）`。
- 事件：`_perform_jump` 到新星域后 `advance_markets(1)`；`_complete_active_mission` 结算 `advance_markets(1)`；新航程reset。穿门/交付时间是本轮经济时钟；没有passive wallclock。
- 保存/加载：`save_career`写`market_state.duplicate(true)`/`market_ticks`；`_load_career`先`_reset_market_state()`再覆盖已保存的本地货数值clamp0..72并恢复ticks；缺字段全部保持默认。测试临时 `user://starfall_test_economy_*.json` 不触碰真实档。

## UI（BaseMenu）

- 商品交易副标题：`本基地 N 种本地货 · 市场周期 #ticks`，说明买卖推动库存/报价、跃迁/交付后回归。
- 列头：商品 | **动态报价/库存** | 持有 | 买1/买5/卖1/卖5。每行显示 `买 15 / 卖 10 · 存19`；买价高于基准琥珀、低于基准绿、基准淡蓝。旧 home 6商品列宽仍可读；远端17/18商品可滚动。
- 交易成功状态消息：`已买入 水 ×1 · 现价 买15/卖10 · 库存18`；失败区分库存不足/信用点不足/货舱满、或收购库存达72。
- 酒吧顶部新增 `get_market_headline` 行情行（读取game.market_ticks/本地库存），其余任务板不受影响。

## 验收

- `run_tests.ps1`：见 README 当前数字（新增动态经济测试）。新增 `_test_dynamic_economy`：
  - 新航程所有基地/挂货 stock=24、ticks=0、动态报价==静态基准、buy>sell。
  - Kepler 买5水：扣70、stock24→19；报价买14→15（卖>=10）；尝试买20（库存不够）拒绝且不扣款/不改库存；`BaseMenu._on_trade` 买1按动态报价扣款、stock18、状态含“现价/库存18”。
  - Helios 卖5水：+190、stock24→29，报价跌到[46,36]；溢满：stock70卖5拒绝，卖2到72按动态卖价付钱，再卖1拒绝；持货保留。
  - 稀缺：Helios 奢侈品设stock3，买5拒绝；买3按3库存报价扣钱、stock0；stock0报价继续升；再买1拒绝且不扣。 `advance_markets(1)` stock0→5、ticks1，报价下跌；再12 tick stock≥21且≤24、ticks13、报价回落接近基准；全市场stock 0..72且buy>sell。
  - 存档：置kepler7水7/Helios奢侈31/ticks9，保存；`_reset_market_state`回24/0；`_load_career`恢复ticks9/stock7/31和精确动态quote；写一份旧v1存档（仅version1/credits2222/kestrel/kepler7），`_load_career`成功、credits2222、ticks0、水stock24（缺市场字段用默认）。
  - 旧回归更新：Kepler买水5→Helios卖5、买船零件5→Kepler卖5仍按基线70/190/250/310；在测试“20单位货舱”前重置Kepler水库存24，以测容量而非库存；`galaxy`三次门跳断言market_ticks+3；旧任务/升级/船/存档/死亡回归全部保留。
- 截图新增 `economy.png`（Kepler买5水后交易界面：买15/卖10/存19橙价）；旧交易/酒吧/星图等重拍确认排版；截图总数见 README。
- 本地导出 `build\STARFALL.exe`（**109,551,560 bytes**）实际运行 `--capture-mode=economy` 退出0，产出1440×900动态交易界面截图（买15/卖10/存19橙价）；**exe不上传GitHub、无v2.2 Release**，只推main+tag v2.2.0。

## 下一优先级（来自 alignment-review）

动态经济完成后，P0剩下 **任务结构/原创三幕主线**：先加真正不同的2–3种合同（例如定时货运/护航/多阶段悬赏），再做原创三幕链（每幕数任务、跨星域、有门槛，不复制原版角色/剧情）；随后派系执法/护航遭遇、武器硬点/炮塔、扩大星域规模。
