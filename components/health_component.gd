class_name HealthComponent
extends Node
## 生命组件：只负责数值与信号，不关心是谁持有它。

signal health_changed(current: float, maximum: float)
signal damaged(attack: AttackData, final_amount: float)
signal died

@export var max_health: float = 100.0

var current_health: float = 100.0
var is_dead: bool = false


func _ready() -> void:
	current_health = max_health


func setup(p_max: float) -> void:
	max_health = p_max
	current_health = p_max
	is_dead = false
	health_changed.emit(current_health, max_health)


func take_damage(attack: AttackData, final_amount: float) -> void:
	if is_dead:
		return
	current_health = maxf(current_health - final_amount, 0.0)
	damaged.emit(attack, final_amount)
	health_changed.emit(current_health, max_health)
	if current_health <= 0.0:
		is_dead = true
		died.emit()


func heal(amount: float) -> void:
	if is_dead or amount <= 0.0 or current_health >= max_health:
		return
	current_health = minf(current_health + amount, max_health)
	health_changed.emit(current_health, max_health)


## 最大生命变化时按比例保持当前生命（换装备时调用）
func set_max_health(new_max: float) -> void:
	if is_dead or new_max <= 0.0:
		max_health = maxf(new_max, 1.0)
		return
	var ratio := get_ratio()
	max_health = new_max
	current_health = clampf(ratio * new_max, 1.0, new_max)
	health_changed.emit(current_health, max_health)


func get_ratio() -> float:
	return current_health / max_health if max_health > 0.0 else 0.0
