<p align="center">
  <img src="assets/logo-rounded.png" alt="Hairpin logo" width="128" />
</p>

<h1 align="center">Hairpin</h1>

<p align="center">
  <a href="https://hairpin.yuler.dev"><img src="https://img.shields.io/badge/Website-hairpin.yuler.dev-000000?style=flat-square&logo=safari&logoColor=white" alt="Website" /></a>
  <img src="https://img.shields.io/badge/SwiftUI_%2F_SpriteKit-F05138?style=flat-square&logo=swift&logoColor=white" alt="SwiftUI / SpriteKit" />
  <a href="https://github.com/yuler/hairpin/actions/workflows/pages.yml"><img src="https://img.shields.io/github/actions/workflow/status/yuler/hairpin/pages.yml?branch=main&style=flat-square&label=Website%20Deploy" alt="Website Deploy" /></a>
</p>

<p align="center">
  <a href="README.md">English</a> | <a href="README.zh.md">简体中文</a>
</p>

**一款以 Apple Watch 为核心的极简 OLED 漂移小游戏：用数码表冠或单手旋腕切过连续发卡弯，用 Taptic Engine 感受轮胎抓地力，抬腕 30 秒来一把纯粹的漂移心流。**

---

## 设计理念

绝大多数手表游戏玩不下去，是因为把手机触控硬塞进 41/45mm 小屏，或者强迫玩家长时间悬空前后翻腕导致手臂酸痛、触发息屏。**Hairpin** 严格遵循三条手表游戏铁律：

1. **30 秒碎片爽感：** 围绕「每日山道（Daily Touge）」构建短平快的节拍式漂移体验，抬腕即玩、不中断挫败感。
2. **榨干硬件原生手感：** 把数码表冠（Digital Crown）做成带自动回正的阻尼方向盘，把单轴旋腕控制在 ±25° 舒适区，把 Taptic Engine 调教成“轮胎抓地力传感器”，彻底回避反人类的前后俯仰（Pitch）操作。
3. **手表独立先行（Watch-First）：** MVP 阶段 100% 聚焦 Apple Watch 单机离线体验，把物理手感、小屏视野与操控可靠性打磨到极致后，再逐步扩展 iPhone 回放与多人联机。

---

## 核心玩法：每日山道（Daily Touge）

放弃在小屏上拥挤混乱的 AI 竞速超车，将玩法浓缩为**“贴线 + 甩尾 + 连续衔接”的 30 秒漂移连击心流**：

* **全局自动油门：** 手表单机模式下自动给油，玩家将 100% 精力集中在「入弯起漂 → 贴近弯心 → 反打锁角 → 衔接下弯」的节拍上；车速通过**侧滑阻力自然控速**（大角度漂移自动降速过急弯、出弯拉直自动提速），表冠模式另支持轻点屏幕拉手刹。
* **每日固定赛道：** 每天按固定随机种子生成一条约 **30 秒**的连续山道（发卡弯 Hairpin + S 弯组合），所有玩家同天跑同一条线，方便背板与刷分。
* **容错不中断：** 撞墙或过度甩尾打转（Spin Out）**不会直接 Game Over**，而是清零当前 Combo 并施加短瞬减速与重震提示，确保每局都能完整跑完 30 秒看到总分与路线评分，降低小屏挫败感。
* **风险收益计分体系：**
  * **贴弯心（Apex Kiss）：** 车头擦过弯道内侧微光虚线，触发清脆震动，胎痕变金，倍率递增（`x2 -> x3 -> x5`）。
  * **擦墙火星（Wall Tap）：** 车尾贴近外侧护栏滑过但不撞毁，迸发火星粒子并叠加高额加分。
  * **钟摆衔接（Chained Drift）：** 左弯出弯不回正，直接反打切入右弯，完整保留 Combo 倍率。

---

## 两种核心操控模式（MVP）

由于右手拧表冠时不可避免地会带动左手表带微晃，同时读取表冠与高敏陀螺仪会导致两路信号互相污染。因此 MVP 阶段提供两种彻底解耦、零网络依赖的手表单机操控模式：

| 模式 | 核心输入 | 转向与回正机制 | 起漂方式 | 辅助触控 | 适用场景 |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **表冠精控模式** *(主力)* | 数码表冠（Digital Crown），关闭陀螺仪 | **速率 / 阻尼自动回正**：拧表冠施加转向，松手不拧时前轮平滑回正（配底部水平转向/甜点区刻度条） | 急拧表冠自动甩尾起漂 | 轻点表盘拉手刹（高阶发卡弯技巧，非刚需） | 坐着摸鱼、追求最高操控精度与刷榜 |
| **纯单手旋腕模式** *(通勤)* | 仅读单轴左右旋腕（`CMDeviceMotion` Roll），砍掉前后俯仰 | **±25° 小角度满舵**：每局起跑瞬间自动校准 `(0, 0)` 零点，防止手腕酸痛与误触息屏 | 快速甩腕超过角速度阈值自动起漂 | **全程零触控**（无需空出另一只手点屏幕） | 地铁扶把手、纯单手碎片时间 |

---

## 物理模型与震动调教

### 带“甜点区辅助”的 2D 侧滑模型
基于 SpriteKit 或 SwiftUI `TimelineView` + `Canvas` 跑满 60fps，只维护 4 个确定性核心变量，确保小屏跟手且未来跨设备回放完全一致：
* `carHeading`（车头朝向）
* `velocityAngle`（实际速度方向）
* `slipAngle`（侧滑角，即两者夹角）
* `grip`（后轮动态抓地力系数）

**甜点区吸附（Sweet-Spot Assist）：** 当 `slipAngle` 落在 **20°–55°** 区间时，系统人为降低转向角加速度并施加轻微回正阻尼，让车能够顺滑“锁”在弯弧上滑行；只有角度超过 **70°** 才判定失控打转（Spin Out）。

### Taptic Engine 触感分层
* 在 watchOS 上必须设置 `.digitalCrownRotation(..., isHapticFeedbackEnabled: false)` 关闭系统默认表冠棘轮咔哒声，避免干扰路感反馈。
* 对自定义震动做 **80–120ms** 节流，防止触发系统震动限流：
  * **直行抓地：** 零震动，保持手腕放松。
  * **起漂瞬间：** 清脆单次 `.start` 脉冲。
  * **持续漂移：** 随 `slipAngle` 变化的轻柔沙砾摩擦感脉冲。
  * **擦过弯心：** 干脆的 `.click` / `.success` 提示 + 胎痕变金。
  * **撞墙 / 打转：** 沉重的 `.failure` 震动 + Combo 归零。

### 极简 OLED 视觉与视野设计
* **纯黑 OLED 背景（`#000000`）：** 彻底隐藏表盘黑边且省电；高对比度白色赛道边界、霓虹车尾灯与渐隐的黑色/金色胎痕。
* **极简街机分栏 HUD（定稿）：** 顶部固定窄栏展示 30s 倒计时、当前分数与 Combo 倍率，中央留给无遮挡纯黑赛道视窗，底部极细水平刻度条直观呈现当前转向 / ±25° 旋腕倾角与 **20°–55°** 金色甜点区，零重叠且开发实现最稳。
* **动态前瞻视角（Camera Look-Ahead）：** 镜头沿前方弯道切线提前偏移约 **25%**，并在入急弯前用路边蓝色箭头提前 0.5 秒预告弯向，解决 41/45mm 小屏看不清前方发卡弯的问题。

---

## 技术可行性与风险分析

在进入编码前，针对 Apple Watch 硬件与 watchOS 系统特性，梳理出 6 项关键可行性风险及对应工程解法：

| 风险点 | 风险等级 | 具体问题 | 可行性结论与缓解方案 |
| :--- | :--- | :--- | :--- |
| **1. 表冠无物理回中点** | 高 | Digital Crown 可无限旋转且没有弹簧回中，连漂两弯后玩家容易迷失车轮方向。 | **可行：** 放弃 1:1 绝对角度映射，采用**速率/阻尼自动回正**；松手即缓慢回正，并配合底部水平刻度条直观显示当前转向与侧滑甜点区。 |
| **2. 单手旋腕触发息屏 / 误操作** | 高 | watchOS 在检测到手腕下垂或大角度翻转（>45°）时会降低帧率或息屏，直接打断 30 秒对局。 | **可行（需真机实测微调）：** 满舵角度严格收束在 **±25°** 舒适区；起跑自动采集当前姿态作为 `(0, 0)` 零点；单局 30 秒内通过前台活跃会话与持续渲染保活，同时开启 `isIdleTimerDisabled`（或 `WKExtendedRuntimeSession` 评估）。 |
| **3. 41/45mm 小屏视野过窄** | 高 | 车速稍快就来不及反应急弯，导致不断撞墙产生挫败感。 | **可行：** 组合三招解决——(1) **动态前瞻镜头**沿前方切线提前偏移 25%；(2) 弯前路肩微光箭头/发卡弯色带提前 0.5s 预告；(3) 撞墙不中断机制，保证 30 秒完赛体验。 |
| **4. 表冠采样率与系统滚动手势冲突** | 中 | SwiftUI 默认焦点管理容易让表冠失去焦点，且系统棘轮震动会覆盖自定义路感。 | **可行：** 全屏单一聚焦视图锁定 `.focusable(true)`，强制 `isHapticFeedbackEnabled: false`，输入层做帧内增量累加（delta accumulator）与低通平滑，避免低频回调产生锯齿。 |
| **5. 60fps 渲染性能与发热（老机型）** | 中 | Series 7 等老机型在连续绘制大量胎痕、火花粒子和弯道几何时可能掉帧。 | **可行：** 优先使用 **SpriteKit**（或预烘焙赛道 + 固定长度环形缓冲区的胎痕顶点数组），严格限制同屏粒子数与胎痕分段数，避免每帧动态分配内存。 |
| **6. Taptic Engine 节流与手感单一** | 低 | watchOS 仅提供 `WKHapticType` 离散震动（无 iPhone 级 `CoreHaptics` 自定义波形），高频触发会被系统静音。 | **可行：** 做好 **80–120ms** 节流与优先级队列（撞墙 > 贴弯心 > 起漂 > 持续摩擦），用节奏稀疏度而非连续震动来模拟抓地力变化。 |

---

## 路线图（Roadmap）

完整开发进度、已完成里程碑与待办事项请查看 [TODO.md](TODO.md)。

---

## 运行环境

* **Apple Watch：** watchOS 10.0+（优先适配并实测 Series 7 及以上机型，不把硬件 Double Tap 作为刚需）
* **iPhone（Phase 2+）：** iOS 17.0+
* **核心框架：** SwiftUI、SpriteKit、CoreMotion、WatchKit（Taptic Engine）；后续扩展 WatchConnectivity、WidgetKit、CoreHaptics、Network

## 作者

由 **yuler**（`github.com/yuler`）开发。
