extends Node
## 输入映射注册（Autoload: InputBindings）
## 在运行时统一注册 InputMap 动作，避免在 project.godot 里手写冗长的序列化事件。

const MOUSE_ACTIONS := {
	&"move_attack": MOUSE_BUTTON_LEFT,
	&"zoom_in": MOUSE_BUTTON_WHEEL_UP,
	&"zoom_out": MOUSE_BUTTON_WHEEL_DOWN,
}

const KEY_ACTIONS := {
	&"force_stand": KEY_SHIFT,        # 按住 Shift：原地强制攻击
	&"show_loot": KEY_ALT,            # 按住 Alt：显示地面物品铭牌
	&"toggle_loot_labels": KEY_Z,     # Z：常驻显示铭牌开关
	&"debug_loot": KEY_G,             # G：调试—在玩家周围掉落一批装备
	&"toggle_help": KEY_H,            # H：显示/隐藏操作说明
	&"toggle_inventory": KEY_I,       # I：装备 / 背包
	&"debug_boss": KEY_B,             # B：调试—召唤“清道夫-IV型”
}


func _ready() -> void:
	for action: StringName in MOUSE_ACTIONS:
		_ensure_action(action)
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_ACTIONS[action]
		InputMap.action_add_event(action, ev)
	for action: StringName in KEY_ACTIONS:
		_ensure_action(action)
		var key_ev := InputEventKey.new()
		key_ev.keycode = KEY_ACTIONS[action]
		InputMap.action_add_event(action, key_ev)


func _ensure_action(action: StringName) -> void:
	if InputMap.has_action(action):
		InputMap.action_erase_events(action)
	else:
		InputMap.add_action(action)
