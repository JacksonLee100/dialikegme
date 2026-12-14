class_name EnemyStateMachine
extends Node
## 节点式有限状态机：子节点即状态，按节点名切换。

signal state_changed(state_name: StringName)

@export var initial_state: EnemyState

var current_state: EnemyState
var _states: Dictionary = {}


func init(p_enemy: Enemy) -> void:
	for child in get_children():
		if child is EnemyState:
			_states[child.name] = child
			child.enemy = p_enemy
			child.machine = self
	current_state = initial_state
	if current_state != null:
		current_state.enter()


func physics_update(delta: float) -> void:
	if current_state != null:
		current_state.physics_update(delta)


func transition_to(state_name: StringName, msg: Dictionary = {}) -> void:
	if not _states.has(state_name):
		push_warning("未知状态: %s" % state_name)
		return
	if current_state != null and current_state.name == &"Dead":
		return # 死亡是终态
	if current_state != null:
		current_state.exit()
	current_state = _states[state_name]
	current_state.enter(msg)
	state_changed.emit(state_name)


func current_state_name() -> StringName:
	return current_state.name if current_state != null else &""
