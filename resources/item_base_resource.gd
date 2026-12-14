class_name ItemBaseResource
extends Resource
## 装备基底（.tres）：决定部位、占格尺寸、基础数值区间、武器手感与 3D 模型。

enum Slot { MAIN_HAND, OFF_HAND, HELMET, CHEST, GLOVES, BOOTS, BELT, RING, CHIP }
enum WeaponClass { NONE, MELEE, RANGED }

const SLOT_NAMES: PackedStringArray = ["主手武器", "副手", "头盔", "防化服", "手套", "靴子", "腰带", "指环", "战术芯片"]
const WEAPON_CLASS_NAMES: PackedStringArray = ["", "近战", "远程"]

## 基底自带的武器特性说明
const TRAIT_DESCRIPTIONS := {
	"THERMITE_BURN": "铝热灼烧：命中点燃目标，3 秒内造成 45% 武器伤害的火焰伤害",
	"PIERCE": "穿甲弹：子弹可额外贯穿 1 个敌人",
	"HEAVY_KNOCKBACK": "重型冲击：命中造成强力击退",
	"EMP_CHAIN": "EMP 连锁：命中后电弧跳向附近 2 个敌人，造成 50% 伤害",
}

@export var id: StringName
@export var item_name: String = "未命名基底"
@export var slot: Slot = Slot.MAIN_HAND
@export var grid_size: Vector2i = Vector2i(1, 1) ## 背包占格（列 x 行）
@export var quality_level: int = 1 ## 基底品质等级（决定多高等级的怪物会掉落）
@export var damage_range: Vector2i = Vector2i.ZERO ## 武器：基础 最小-最大 伤害
@export var armor_range: Vector2i = Vector2i.ZERO ## 防具：护甲随机区间
@export var drop_weight: int = 10

@export_group("武器手感")
@export var weapon_class: WeaponClass = WeaponClass.NONE
@export var attack_speed: float = 1.0 ## 每秒攻击次数
@export var attack_range: float = 1.8
@export var projectile_speed: float = 30.0
@export var projectile_color: Color = Color(1.0, 0.6, 0.2)
@export var traits: PackedStringArray = [] ## 基底特性，见 TRAIT_DESCRIPTIONS

@export_group("固有属性")
@export var implicit_stats: Array[RolledAffix] = [] ## 该基底必定带有的属性

@export_group("模型")
@export var model_scene: PackedScene ## 地面 / 手持 / 穿戴共用的 3D 模型
@export var lay_flat_on_ground: bool = false ## 穿戴类模型掉在地上时放倒
@export var wearable_visual: bool = false ## 装备后显示在角色身上（胸甲 / 头盔 / 盾）


func is_weapon() -> bool:
	return slot == Slot.MAIN_HAND


func is_ranged() -> bool:
	return weapon_class == WeaponClass.RANGED


func has_armor() -> bool:
	return armor_range != Vector2i.ZERO


func get_slot_name() -> String:
	return SLOT_NAMES[slot]


static func slot_bit(p_slot: int) -> int:
	return 1 << p_slot
