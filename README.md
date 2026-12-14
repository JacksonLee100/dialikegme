# DiaDemo · 废土刷宝 ARPG 原型（Godot 4.5 / GDScript）

根据 `prompt.txt` 实现的可运行 Demo：阶段一（相机 / 寻路 / 组件 / 状态机）、阶段二（Resource 词缀掉落 / 光柱 / 铭牌），
以及依据 `Wasteland_ARPG_Concept_Art_Pack` 制作的 3D 材质与模型、可穿戴且影响战斗的装备系统（含阶段四的网格背包与对比框）。

## 运行
用 Godot 4.5 打开本目录（`project.godot`），按 F5。物理引擎 Jolt（4.4+ 内置）。

| 操作 | 说明 |
|---|---|
| 左键地面 / 敌人 / 掉落物 | 寻路移动 / 追击攻击（远程武器在射程内原地射击）/ 走过去拾取 |
| Shift + 左键 | 原地朝鼠标方向强制攻击（近战扇形挥砍，远程朝该方向开火） |
| I | 装备 + 背包 + 属性面板：左键穿戴/卸下，右键丢弃，悬停显示与当前装备的对比 |
| 按住 Alt / Z | 显示物品铭牌 / 常驻开关 |
| 滚轮 | 缩放视距 |
| G / B / H | 调试掉落 / 召唤机甲头目 / 隐藏说明 |

开局：主手撬棍 + 军靴，背包里有一把拼装手枪（按 I 点击即可切换为远程）。

## 美术资产（art/）
由 `tools/build_art.gd` 依据概念设定集生成，全部是可在编辑器中继续编辑的普通 `.tscn` / `.tres`：

| 目录 | 内容 |
|---|---|
| `art/shaders` | 锈蚀金属、污损布料、脉动自发光、变异血肉（荧光毒囊）、警示条纹、湿混凝土、放射性酸液 |
| `art/materials` | 30 个材质，遵循视觉规范：荧光绿 `#47d91f` 酸液/毒囊，暖橘 `#ff8c24` 肩灯/铝热/暗金，青蓝 `#00e5ff` 旧世界遗物 |
| `art/models/characters` | 废土机械师：兜帽长风衣、橙色护目镜防毒面具、左肩手电（聚光灯光源）、动力背包线圈/压力表/排气管/扳手、锈蚀护肩 |
| `art/models/weapons` | ① 铝热喷火管钳 ② 改装栓动步枪 ③ 旧世界脉冲枪，以及撬棍、拼装手枪、防暴盾 |
| `art/models/armor` | 普通·缝补防化服 / 稀有·军用防暴外骨骼 / 旧世界圣盾动力甲，三款头盔，手套、军靴、弹药腰带 |
| `art/models/enemies` | 下水道变异爬虫、辐射管道行尸（酸液罐）、精英头目“清道夫-IV型”（液压巨钳 + 毒泥罐） |
| `art/models/props` | 提灯、护栏、余烬堆、排污口（关卡中按概念图布置） |

重新生成：`godot --headless --path . --script res://tools/build_art.gd`，然后 `tools/build_data.gd`。
预览全部模型：运行 `tools/art_preview.tscn`。

## 装备如何影响游戏
- **属性重算**（`EquipmentComponent`）：基础属性 → 固定值加成 → 百分比加成；武器决定伤害、攻速、射程。
- **武器手感**：近战武器挥砍；远程武器（手枪 / 栓动步枪 / 脉冲枪）发射弹丸，射程内原地射击，被墙挡住会走位找射线。
- **基底特性**：铝热灼烧（火焰 DoT）、穿甲弹（贯穿）、重型冲击（强击退）、EMP 连锁（电弧跳 2 个目标）。
- **防御**：护甲减免物理伤害；变异体的酸液攻击含辐射伤害，由辐射抗性减免（防化服 / 防毒面具自带辐射抗性）。
- **暗金特效全部生效**：EMP 新星、暴击流血、电弧放电、辐射光环、拾荒者直觉（额外掉落）。
- **外观**：胸甲 / 头盔 / 盾牌直接穿在角色模型上（替换风衣 / 兜帽），手中武器随装备更换；背包图标由 3D 模型实时渲染（`ItemIcons`）。

## 物理层规划
| Layer | 名称 | 用途 |
|---|---|---|
| 1 | Ground | 地面（点击移动射线） |
| 2 | Enemy | 敌人本体（点击攻击射线、弹丸命中） |
| 3 | Loot | 掉落物 Area3D（点击拾取射线） |
| 4 | Player | 玩家本体 |
| 5 | Obstacle | 立柱 / 断墙 / 酸液沟渠 / 火桶（参与导航烘焙、阻挡弹丸与视线） |
| 6 | Hitbox | 受击组件 Area3D |

## 目录结构
```
art/           shaders · materials · textures · models（见上）
autoload/      EventBus · LootGenerator · ItemIcons · InputBindings
core/          StatTypes · AttackData · InventoryGrid（10x4 纯数据背包）· Vfx（冲击环/电弧/火花）
resources/     CharacterStats · ItemBaseResource · AffixResource · UniqueItemResource · RolledAffix · ItemInstance
components/    Health · Hitbox · HitFlash · Equipment · CombatEffects · DotEffect
entities/      player · enemy（crawler / mutant / mech + 状态机）· camera · loot · projectiles
world/         main.tscn · LevelBuilder · EnemySpawner · LootSpawner · DamageNumbers
ui/            HUD · LootLabelLayer · InventoryPanel · ItemTooltip · ResourceGlobe
data/          由 tools/build_data.gd 生成的 .tres（stats / bases / affixes / uniques）
tools/         build_art · build_data · smoke_test · screenshot · art_preview
```

## 测试
```
godot --headless --path . res://tools/smoke_test.tscn
```
27 项检查：刷怪、导航、追击击杀、掉落与拾取、状态机，以及装备实用性——
脉冲枪远程命中与 EMP 连锁、管钳灼烧、胸甲护甲与穿戴外观、防化服辐射抗性、辐射光环、卸下/丢弃、头目额外掉落。

## 尚未实现
阶段三的技能树 / 快捷栏；背包拖拽摆放（目前为点击穿戴 / 卸下，`InventoryGrid.swap_item` 已就绪）；章节首领“深渊利维坦”。
