class_name RolledAffix
extends Resource
## 已经掷出具体数值的一条属性（来自随机词缀或暗金固定属性）。

@export var affix: AffixResource ## 随机词缀来源；暗金固定属性为 null
@export var stat: StatTypes.Stat = StatTypes.Stat.STRENGTH
@export var value: int = 0


static func create(p_affix: AffixResource, p_stat: int, p_value: int) -> RolledAffix:
	var r := RolledAffix.new()
	r.affix = p_affix
	r.stat = p_stat
	r.value = p_value
	return r


func get_text() -> String:
	if affix != null:
		return affix.format_line(value)
	return StatTypes.format_stat(stat, value)
