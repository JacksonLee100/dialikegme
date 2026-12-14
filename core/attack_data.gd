class_name AttackData
extends RefCounted
## 一次攻击的载荷：由攻击方生成，交给受击方的 HitboxComponent 结算。

var amount: float = 0.0
var is_crit: bool = false
var source: Node3D = null
var knockback: Vector3 = Vector3.ZERO
var radiation_ratio: float = 0.0 ## 0~1，辐射伤害占比（吃辐射抗性而非护甲）
var damage_type: StringName = &"physical" ## physical / radiation / fire / emp / bleed —— 决定飘字颜色
var is_secondary: bool = false ## 由特效派生的伤害（DoT / 连锁），不再触发命中特效


func _init(p_amount: float = 0.0, p_is_crit: bool = false, p_source: Node3D = null) -> void:
	amount = p_amount
	is_crit = p_is_crit
	source = p_source


static func secondary(p_amount: float, p_type: StringName, p_source: Node3D) -> AttackData:
	var a := AttackData.new(p_amount, false, p_source)
	a.damage_type = p_type
	a.is_secondary = true
	a.radiation_ratio = 1.0 if p_type == &"radiation" else 0.0
	return a
