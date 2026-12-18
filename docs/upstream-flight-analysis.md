# 上游手感审计：第二轮

对象：`brihernandez/FreelancerFlightExample`，commit `29431d6`，Unity 2017.3.1f1。

目标：Godot `4.7.2.stable.official.ed1daf0bf`。

第一版可玩，但核心飞行不是忠实移植：我把 Unity 的力、阻尼和惯量当成可以随手“调到差不多”的数，结果飞起来既迟滞又转不动，镜头 look-ahead 的 yaw 还写反了。本轮先把 C#、预制体、场景和 `ProjectSettings` 全部逐项核对，再用数值和实测回归锁住。

## 1. 第一版错在哪

| 项目 | Unity 上游 | 第一版 Godot | 直接后果 |
| --- | --- | --- | --- |
| 物理频率 | `TimeManager.asset`: Fixed Timestep **0.02 s（50 Hz）** | 60 Hz | 阻力、输入和镜头阻尼的离散响应不同 |
| 线阻尼 | `Rigidbody.m_Drag=2`，每步 `1/(1+2dt)` | Godot 内建 `linear_damp=0.62` | 加速时间常数从 0.5 s 变成 1.6 s，起步明显“肉” |
| 前进/横移静稳定速度 | `100 / 50 m/s` | `88.7 / 38.7 m/s` | 满油门和横移都偏慢，比例也存在偏差 |
| 角阻尼 | `m_AngularDrag=5` | Godot 内建 `angular_damp=4.2`，并随手重定扭矩 | 扭矩与角速度关系脱离预制体 |
| 惯量 | 由 5 个 BoxCollider + 2 个 CapsuleCollider 自动计算 | `inertia=(1,1,1)`、扭矩手调 | pitch/yaw/roll 只有原版约 **44% / 57% / 47%**，转向和压坡度发木 |
| 相机 look-ahead 水平 | 鼠标右移 → 相机向右绕 | 符号照搬 Unity，yaw 写反 | 手往右，镜头反而往左甩，和操控对抗 |
| 相机参数 | FOV 60；局部偏移 `(0,6.73,-26.42)`；near 1 | FOV 66；`(0,6.73,26.0)`；near 0.15 | 视场和追尾距离偏差 |
| 鼠标取世界点 | `ScreenToWorldPoint(z=1000)`：相机前向**深度** 1000 | 射线**长度** 1000 | 离屏中心时航点视差略偏 |
| 初始油门 | prefab 序列化为 0 | 0.72 | 绕过了原版 W 拉油门的两秒过程 |
| 尾迹 | 双 `TrailRenderer`，2 s、白色、宽 0.517→1 ×2 | 3.4 m 的锥体 | 原版最强的速度/滚转运动参照没了 |
| A/D 轴 | `Input.GetAxis("Horizontal")`，gravity 3、sensitivity 3、snap | 二值 ±1 | 横移起步比原版硬 |

## 2. 原版刚体的离散方程

`ShipPhysics.FixedUpdate()` 每次以 `Force` 模式施加：

```text
全局质量 m = 100，重力关闭
线性输入 = (strafe, 0, throttle)
linearForce = (100, 100, 200)，forceMultiplier = 100
        → Unity 局部力 = (10000·strafe, 0, 20000·throttle)
angularForce = (100, 100, 100)，forceMultiplier = 100
        → 力矩 = (10000·pitch, 10000·yaw, 10000·roll)
```

按 Unity 旧版 `Rigidbody` 的固定步长语义，每个 0.02 s 步：

```text
v[n+1] = (v[n] + F/m · dt) / (1 + 2·dt)
w[n+1] = (w[n] + I⁻¹·T · dt) / (1 + 5·dt)
```

Godot `RigidBody3D` 的内建阻尼是每步乘 `(1-damp·dt)`，和 Unity 不同。现在的 `PlayerShip._physics_process()` 把内建阻尼关掉，在物理步回调里把上一步速度乘 `r=1/(1+D·dt)`，同时给本步将施加的力/力矩也乘 `r`。Godot 随后做 `v += F′/m·dt`，合起来就是上面的 Unity 式。

50 Hz 下 r_linear = 0.96153846，r_angular = 0.90909091。对应稳态势：

- 满油门 100 m/s；半油门 50；满横移 50。
- 满杆 pitch **2.598 rad/s**、yaw **1.768 rad/s**、roll **4.846 rad/s**。这是原版比第一版快约 2 倍的核心来源。

## 3. 复合惯量怎么来的

Unity 的 `Rigidbody` 在 prefab 里没有显式惯量张量，它由同一 GameObject 下的碰撞体自动计算。`PlayerShip.prefab` 有七个碰撞体：

| 子物体 | 碰撞体 | 缩放后体积（相对） | 质量占比 |
| --- | --- | ---: | ---: |
| Cylinder (1) | CapsuleCollider | 20.847 | 21.8% |
| Cube (1) | BoxCollider | 0.924 | 1.0% |
| Cube (3) | BoxCollider（rot X 22.0°） | 2.676 | 2.8% |
| Cylinder | CapsuleCollider | 20.846 | 21.8% |
| Cube | BoxCollider（主长体） | 30.529 | 31.9% |
| Cube (2) | BoxCollider（主翼盒） | 17.301 | 18.1% |
| Cube (4) | BoxCollider（rot X −32.49°） | 2.676 | 2.8% |

总质量 100 按体积分给七个碰撞体；用每个形状在自身缩放/旋转/平移后的二阶矩 + 平行轴定理求和，再平移回总质心，得到体轴惯量（kg·m²）：

```text
Ixx(俯仰) =  769.81
Iyy(偏航) = 1131.27
Izz(滚转) =  412.69
Iyz耦合   ≈   10.95（省略，约 1%）
质心（Unity 坐标、+Z 向前）≈ (0, -0.012, -1.288)
```

Godot 的体轴为 `X=右, Y=上, Z=后`，所以 `ShipDynamics.INERTIA_TENSOR=(769.8, 1131.3, 412.7)`、`CENTER_OF_MASS=(0,-0.012,1.288)`。这是对上表几何的数值积分，不是从 Unity Editor 运行时导出的数值；Unity 未在本机运行。误差预计在 2% 内，足以还原响应量级和不同轴的相对轻重。

## 4. 相机与控制律本轮修正

- **look-ahead yaw 符号**：Unity 的相机挂在局部 `-Z`，Godot 在 `+Z`。同样的物理摆动需要把 Unity 的 `Euler(-vertical, -horizontal, 0)` 在 Godot 中写成 `Euler(+vertical, +horizontal, 0)`。pitch 符号不变、yaw 翻号。
- **相机基准**：FOV 60、near 1、far 10000、局部偏移 `(0,6.73,26.42)`。rig 仍只跟 yaw/pitch，不跟 roll；相机仍看向舰首前方 100 单位，up 取 look-ahead rig 的 up。
- **ScreenToWorldPoint**：`goto = ray_origin + ray_dir * (1000 / dot(ray_dir, -camera.forward))`，是相机深度平面的 1000，不是射线长度。
- **坡度角**：直接用 `SignedAngle(camera.up, ship.up, ship.forward)` 的带符号角，不再先把相机 up 投影到舰体垂面（源码也没有那一步）。控制符号转换为“右坡度为正”，对应 Godot 的 `-Z` 力矩。
- **初始油门**：实际任务从 0 开始；按住 W 过 0.5/s 拉满。试航的提示里写了“W 加油门”。
- **A/D 输入**：在 `ShipDynamics.step_button_axis()` 中实现 InputManager 的 sensitivity 3 / gravity 3 / snap。FlightModel 收到的仍是 `Input.GetAxis("Horizontal")` 等价的平滑值。
- **采样频率**：按 `ShipInput.Update` 与 `ShipPhysics.FixedUpdate` 的分工，鼠标/键盘/滚轮与姿态指令在渲染帧 `_process` 采样，50 Hz 的 `_physics_process` 只消费最新指令、施力并积分。这样高刷新率屏幕的分辨率能直接进飞控，不被 50 Hz 物理步量化。

## 5. 尾迹

`scripts/ship/engine_trails.gd` 是 `TrailRenderer` 的近似：每条引擎一条世界空间 ribbon，保留 2 s，宽度沿寿命从 `0.517×2` 到 `1×2`，alpha 0→0.549→0，视角朝向的带状网格。暂停/菜单不采集新点也不显示残线；重生或复位会清空。

## 6. 回归证据

- `tests/run_tests.gd` 里的 `-- upstream rigid-body reference numbers`：逐项断言力、力矩、50 Hz、稳态角速度与线速度、旧版阻尼因子、A/D 轴平滑。
- 同一套测试的 `measured RigidBody3D response...`：把真实 `PlayerShip` 放到无碰撞空域，满油门 4 s 实测约 `99.4 m/s`（离散理值 99.96），松油门 1 s 实测约 `14.0 m/s`（离散理值 14.06）；并检查鼠标右移时相机实际在飞船右侧、飞船在画面里左移，鼠标上移时飞船在画面里上移。
- 当前全量为 **269 项断言 + 自动通关**（见 `README.md` 的验证节；以最终运行日志为准）。
- 自动通关仍用实际 `PlayerShip`、AI、弹道和靠港。v1.2.0 生涯轮后 `victory, intro 3/3, 2900 CR, shots138/hits115 (83.3%), 37.9s`；v1.1 战斗轮的历史验收为 `victory, 5/5, 8880 CR, shots342/hits250 (73.1%), 35.1s, countermeasures1/batteries1`。v1.2.0 仅增加生涯/基地/任务/存档，未改飞控；战斗规则沿用 v1.1。
- 战斗层不是 Unity 上游内容，独立以 Freelancer 2003 结构重做，详见 `docs/combat-design.md`；此文档只记录飞控/相机的上游依据。
- **A/D 横移抖动回归**：项目启用 `physics/common/physics_interpolation`，相机与尾迹读取 `get_global_transform_interpolated()`；`run_tests.ps1` 用 60 fps process / 50 Hz physics 实测 42 帧，飞船屏幕 x 二阶差分最大 0.187 px。修复前同一测量为交替的 -4.6/-9/-13/-17/-21 px 回头跳，二阶差分达数十 px。详见 `port-notes.md` 的“渲染平滑”。

## 7. 仍然不是“原版运行时”

- Unity 不在本机，无法像运行原 demo 一样做并排逐帧像素/手感对比。本轮比较依据是全部相关 C#、prefab 序列化、场景 override、InputManager、TimeManager 与碰撞体几何。
- 飞船外形、场景、HUD、武器、AI、加力、镜头平滑的调度频率（Godot 渲染帧 vs Unity FixedUpdate）都是本项目新增或改写的，不属于上游原 demo。
- 惯量、质心是几何估算；旋转采用 Godot 的物理积分/四元数，和 Unity 2017 PhysX 不保证逐位一致。
