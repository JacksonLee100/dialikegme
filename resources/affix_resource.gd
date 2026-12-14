class_name AffixResource
extends Resource
## 词缀模板（.tres）：前缀 / 后缀，修改某个属性，数值在 [min_val, max_val] 间随机。

enum AffixType { PREFIX, SUFFIX }

@export var id: StringName
@export var affix_type: AffixType = AffixType.PREFIX
@export var name_text: String = "" ## 名称片段，如 "过载的" / "巨熊之力"
@export var stat_text: String = "" ## 属性描述，如 "+{0}% 物理伤害"；为空则使用 StatTypes 默认格式
@export var stat: StatTypes.Stat = StatTypes.Stat.STRENGTH
@export var min_val: int = 1
@export var max_val: int = 5
@export var required_level: int = 1
@export_flags("主手武器", "副手", "头盔", "防化服", "手套", "靴子", "腰带", "指环", "战术芯片") var allowed_slots: int = 0x1FF
@export var weight: int = 10


func allows_slot(slot: int) -> bool:
	return (allowed_slots & ItemBaseResource.slot_bit(slot)) != 0


func roll_value(rng: RandomNumberGenerator) -> int:
	return rng.randi_range(min_val, max_val)


func format_line(value: int) -> String:
	if stat_text.is_empty():
		return StatTypes.format_stat(stat, value)
	return stat_text.format([value])
