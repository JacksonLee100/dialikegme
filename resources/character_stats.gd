class_name CharacterStats
extends Resource
## 角色属性资源（玩家 / 怪物通用）。实体在 _ready 中 duplicate() 一份运行时副本。
## 玩家的最终属性由 EquipmentComponent 以“基础属性 + 装备”重新计算。

@export var display_name: String = "未知生物"
@export var level: int = 1

@export_group("核心属性")
@export var strength: int = 10
@export var dexterity: int = 10
@export var vitality: int = 10
@export var energy: int = 10

@export_group("生命与能量")
@export var base_life: float = 40.0
@export var life_per_vitality: float = 2.0
@export var base_energy: float = 20.0
@export var energy_per_point: float = 1.5
@export var life_regen: float = 0.5
@export var energy_regen: float = 2.0

@export_group("防御")
@export var armor: float = 5.0
@export_range(0.0, 75.0) var radiation_resist: float = 0.0

@export_group("战斗")
@export_range(0.0, 1.0) var crit_chance: float = 0.05
@export var min_damage: float = 2.0
@export var max_damage: float = 5.0
@export var attack_speed: float = 1.0 ## 每秒攻击次数
@export var attack_range: float = 1.6
@export var move_speed: float = 4.0
@export var magic_find: float = 0.0
@export var life_steal: float = 0.0 ## 0~1
@export var rad_damage: float = 0.0 ## 每次攻击附加的辐射伤害
@export_range(0.0, 1.0) var radiation_ratio: float = 0.0 ## 怪物攻击中辐射（酸液）伤害所占比例

var max_life: float:
	get:
		return base_life + vitality * life_per_vitality

var max_energy: float:
	get:
		return base_energy + energy * energy_per_point


## 生成一次攻击：力量提供百分比伤害加成，敏捷提供少量额外暴击，附加辐射伤害。
func roll_attack(source: Node3D) -> AttackData:
	var phys := randf_range(min_damage, max_damage) * (1.0 + strength / 100.0)
	var total := phys + rad_damage
	var crit := randf() < get_total_crit_chance()
	if crit:
		total *= 2.0
	var attack := AttackData.new(total, crit, source)
	var rad_share := rad_damage / (phys + rad_damage) if phys + rad_damage > 0.0 else 0.0
	attack.radiation_ratio = clampf(maxf(rad_share, radiation_ratio), 0.0, 1.0)
	attack.damage_type = &"radiation" if attack.radiation_ratio >= 0.5 else &"physical"
	return attack


func get_total_crit_chance() -> float:
	return clampf(crit_chance + dexterity * 0.001, 0.0, 0.95)


func get_damage_reduction() -> float:
	return 1.0 - 100.0 / (100.0 + maxf(armor, 0.0))


## 物理部分吃护甲减伤，辐射部分吃辐射抗性
func mitigate(attack: AttackData) -> float:
	var rad := attack.amount * attack.radiation_ratio
	var phys := attack.amount - rad
	phys *= 100.0 / (100.0 + maxf(armor, 0.0))
	rad *= 1.0 - clampf(radiation_resist, 0.0, 75.0) / 100.0
	return phys + rad


## 根据区域等级放大怪物属性
func apply_level_scaling(new_level: int) -> void:
	var diff := maxi(new_level - level, 0)
	if diff == 0:
		return
	base_life *= 1.0 + 0.28 * diff
	min_damage *= 1.0 + 0.16 * diff
	max_damage *= 1.0 + 0.16 * diff
	armor += 4.0 * diff
	level = new_level
