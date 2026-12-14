这是一套专门为 **Godot 4.x（C# 或 GDScript 2.0）** 深度定制的完整分步提示词。

与 Three.js 不同，Godot 拥有原生的 **场景树（Scene Tree）**、**信号系统（Signals）**、**自定义资源（`Resource`）** 以及内置的 **`NavigationServer3D`（导航网格寻路）**。如果直接套用通用提示词，AI 容易写出反模式的硬编码或忽略 Godot 的节点解耦特性。

这套提示词专门利用了 Godot 4 的原生优势（用 `Resource` 做暗黑词缀数据库、用 `NavigationAgent3D` 做废墟寻路、用 `SubViewport` 或 3D-to-2D `unproject_position` 做掉落物铭牌）。你可以按阶段依次投喂给 AI 编程助手（在括号内选定 **C#** 或 **GDScript** 即可）：

---

### 阶段一：Godot 4 场景架构、斜45度相机与 NavigationAgent3D 寻路（第一步发送）

```markdown
# 角色设定
你是一位精通 Godot 4.x 引擎架构、节点组合模式（Composition）、信号解耦（Signals）以及《暗黑破坏神2》核心循环的资深独立游戏开发工程师。

# 项目概述
我想使用 **Godot 4.x**（编程语言：**[C# / GDScript 2.0]**）开发一款类似于《暗黑破坏神2》的 3D 俯视角/第三人称刷宝动作 RPG（ARPG）。
- **美术与氛围**：废土末世风格（潮湿混凝土下水道/废墟都市、WorldEnvironment 体积雾与辉光 Glow、SpotLight3D/OmniLight3D 动态手电筒阴影）。
- **核心架构原则**：充分利用 Godot 的自定义 `Resource` 实现数据驱动，通过 `Signal`（或全局 EventBus Autoload）解耦战斗逻辑与 UI；所有实体使用组件化节点设计（如独立的 `HealthComponent`、`HitboxComponent`）。

# 第一阶段任务：搭建项目目录、节点树与核心战斗原型
请先输出清晰的 Godot 项目目录结构，然后提供以下核心模块的完整可运行代码及场景节点挂载说明（严禁使用省略号或 TODO 占位）：

1. **斜45度俯视角相机（IsometricCameraRig）**：
   - 使用 `Node3D` 挂载 `SpringArm3D` + `Camera3D`（或固定俯仰角 `-45°`、偏航角 `45°` 的跟随节点），平滑插值（`lerp`）跟随玩家坐标。
   - 支持鼠标滚轮平滑缩放视距（限制最小/最大距离）。
2. **玩家控制器与寻路（Player.tscn & Script）**：
   - 继承 `CharacterBody3D`，挂载 `NavigationAgent3D` 实现点击地面自动绕开废墟立柱和酸液沟渠移动。
   - 在 `_unhandled_input` 中使用物理空间射线检测（`PhysicsRayQueryParameters3D`）区分碰撞层（Layer 1 地面、Layer 2 敌人、Layer 3 掉落物）。
   - 左键点击地面移动；点击敌人自动走入武器射程并触发攻击；按住 `Shift` 键强制原地朝鼠标射线交点方向攻击。
3. **组件化属性与基础敌人 AI（Enemy.tscn & StateMachine）**：
   - 创建继承自 `Resource` 的 `CharacterStats`（包含力量、敏捷、体力、能量及最大生命/能量、护甲、辐射抗性、暴击率）。
   - 敌人（`CharacterBody3D` + `NavigationAgent3D`）实现有限状态机（`Idle`、`Chase`、`Attack`、`Dead`），死亡时发射信号触发掉落逻辑。

请先列出推荐的 Physics Layer（物理层）命名规划与项目文件夹树，再逐一输出完整脚本与场景节点配置步骤。

```

---

### 阶段二：暗黑2灵魂——基于 Godot `Resource` 的词缀与掉落光柱（跑通阶段一后发送）

```markdown
# 第二阶段任务：Godot Resource 数据驱动装备系统与 3D 掉落铭牌
基础移动、NavigationRegion3D 寻路与战斗状态机已跑通。现在请基于 Godot 的自定义 `Resource` 系统，实现《暗黑破坏神2》经典的随机词缀装备生成与地面掉落交互：

1. **数据驱动资源定义（自定义 `Resource` 类）**：
   - `ItemBaseResource`（装备基底 `.tres`）：装备名称、部位枚举（主手武器、防化服、头盔、战术芯片等）、网格尺寸 `Vector2i`（如 `2x3`）、基础伤害/护甲区间、装备模型场景路径 `PackedScene`。
   - `AffixResource`（词缀模板 `.tres`）：前缀/后缀标识、词缀显示文本（如 `"过载的"`、`"+{0}% 物理伤害"`）、修改的属性枚举、随机数值区间 `[min_val, max_val]`、允许出现的部位掩码。
   - `ItemInstance`（运行时装备实例类）：持有基底引用、稀有度（普通白、精良蓝、稀有黄、暗金橙）、随机生成的具体词缀列表及最终计算数值。
2. **战利品生成工厂（LootGenerator Autoload）**：
   - 根据怪物等级和掉宝率（MF值）生成 `ItemInstance`：蓝装生成 1~2 条词缀；黄装生成 3~6 条不重复词缀并拼接末世复合名称；暗金装加载预设的固定高额属性与特殊特效标签（如 `ON_HIT_EMP_NOVA`）。
3. **3D 掉落物实体与屏幕 2D 标签（WorldLoot.tscn）**：
   - 敌人死亡时实例化 `WorldLoot`（`Area3D`），落地时使用 `Tween` 播放抛物线弹跳动画，并显示对应稀有度颜色的垂直半透明光柱（`MeshInstance3D` + 无光照发光材质 `StandardMaterial3D`）与 `OmniLight3D`。
   - **关键细节**：利用 `camera.unproject_position(global_position + Vector3.UP)` 将 3D 掉落物坐标实时映射到 2D `Control` 节点层，按住 `Alt` 键时高亮显示带稀有度边框的物品铭牌（含简单防重叠垂直偏移），点击铭牌控制玩家走过去拾取。

请提供完整的 `Resource` 脚本、词缀随机生成逻辑，以及 `WorldLoot` 场景与 3D-2D 铭牌同步代码。

```

---

### 阶段三：末世职业技能树、对象池与召唤物 AI（跑通阶段二后发送）

```markdown
# 第三阶段任务：末世职业“废土机械师”技能树与实战技能实现
现在请设计一个可扩展的技能框架，并实现末世职业**“废土机械师（Wasteland Tech-Priest）”**的三系技能树与实战投射物：

1. **技能系统与树状依赖（SkillResource & SkillManager）**：
   - 使用自定义 `SkillResource` 定义技能 ID、图标、能量消耗、冷却时间（CD）、最大等级（20级）、每级伤害/范围成长曲线、前置技能引用及所需角色等级。
   - 支持装备词缀带来的“+X 所有机械系技能”动态等级加成。
2. **三个核心实战技能实现（完整场景节点与脚本）**：
   - **《超载霰弹》（主动扇形投射物）**：瞬发多枚高速动能弹丸（使用 `Area3D` 或射线检测），击中时产生火花粒子（`GPUParticles3D`）并附带击退向量（Knockback）。
   - **《铝热燃烧弹》（抛物线 AOE 持续伤害）**：向鼠标目标点抛物线投掷手雷，落地后生成持续 5 秒的燃烧区域（`Area3D` + 地面发光 Shader 圆环），利用 `Timer` 每 0.5 秒对范围内敌人造成热能伤害（DoT）。
   - **《部署自动机枪塔》（召唤物 AI）**：在目标点生成一个独立的友方炮台实体（`Node3D`），继承玩家部分智力/伤害加成，使用 `Area3D` 自动索敌、平滑旋转炮管（`look_at`）并定期开火。
3. **底部快捷栏 UI（Hotbar）**：
   - 绑定 `Q / W / E / R` 及鼠标左右键，使用 `TextureProgressBar` 实现暗黑风格的顺时针冷却遮罩与能量不足变暗提示。

请提供技能资源基类、技能树解锁校验逻辑，以及《铝热燃烧弹》和《自动机枪塔》的完整脚本与节点树结构。

```

---

### 阶段四：暗黑2经典网格背包与装备对比面板（跑通阶段三后发送）

```markdown
# 第四阶段任务：10x4 俄罗斯方块网格背包（Control UI）与属性重算
请利用 Godot 强大的 `Control` 节点系统（`GridContainer` / 自定义绘制 `_draw`），实现暗黑2经典的网格背包与人物装备界面：

1. **纯数据层网格背包（InventoryGrid）**：
   - `10列 x 4行` 二维数组管理，支持不同占格尺寸（`1x1` 辐射芯片、`1x2` 战术手枪、`2x4` 重型步枪、`2x3` 防化服）。
   - 实现 `can_place_item(item, grid_pos)` 越界与重叠检测、自动寻找空位 `auto_insert(item)` 以及抓取/交换物品逻辑。
2. **人物装备栏（EquipmentPanel）与实时属性刷新**：
   - 包含主手、副手、头盔、胸甲、手套、靴子、腰带、双指环、核心芯片共 10 个专属槽位（校验装备部位是否匹配）。
   - 穿戴或卸下装备时发射信号，自动汇总基础属性与所有装备词缀（先算固定值加成 `+Flat`，再算百分比加成 `*(1 + %Bonus)`）。
3. **暗黑风格悬浮对比框（ItemTooltip）**：
   - 鼠标悬停在背包或装备栏物品上时，弹出暗黑2经典的半透明黑底细边框 `PanelContainer`，按稀有度颜色列出物品名、基底数值、前后缀词条，并在左侧并排显示当前已穿戴同部位装备进行数值对比（绿色/红色差值标注）。

请提供与 UI 完全解耦的 `InventoryGrid` 数据管理脚本，以及对应的 Godot UI 拖拽与悬停对比实现代码。

```

---

### 💡 给 Godot AI 编程助手的专属防踩坑附加约束

在发送每个阶段的提示词时，建议在末尾加上这三条针对 Godot 4 的规范，可以避免 AI 写出过时的 Godot 3 语法或产生路径报错：

> **Godot 4 编码规范：**
> 1. 严格使用 **Godot 4.x** 语法（例如使用 `@export`、`@onready`、`Tween`、`NavigationAgent3D`，严禁使用 Godot 3 废弃的 `yield`、`KinematicBody` 或 `Spatial`）。
> 2. 节点间通信优先向下调用方法、向上发射信号（`Signal`），跨系统交互通过 `Autoload` 全局事件总线中转，严禁写硬编码的 `get_node("../../../../...")` 脆弱路径。
> 3. 严禁使用 `// TODO` 或 `# 省略` 跳过任何核心逻辑，所有函数必须给出完整可编译实现。
> 
>