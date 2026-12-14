class_name UniqueItemResource
extends Resource
## 暗金装备预设（.tres）：固定名称、固定高额属性与特殊特效标签。

@export var id: StringName
@export var unique_name: String = "无名暗金"
@export var base: ItemBaseResource
@export var required_level: int = 1
@export var fixed_stats: Array[RolledAffix] = []
@export var special_tags: PackedStringArray = [] ## 例如 ON_HIT_EMP_NOVA
@export_multiline var flavor_text: String = ""
@export var weight: int = 10
