class_name EnemyState
extends Node
## 敌人状态基类。状态节点作为 StateMachine 的子节点，由状态机注入 enemy / machine 引用。

var enemy: Enemy
var machine: EnemyStateMachine


func enter(_msg: Dictionary = {}) -> void:
	pass


func exit() -> void:
	pass


func physics_update(_delta: float) -> void:
	pass
