class_name ItemTooltip
extends HBoxContainer
## 暗黑风格悬浮对比框：右侧为悬停物品（含与当前装备的数值差），左侧并排显示当前已穿戴的同部位装备。

const GREEN := "6cff5a"
const RED := "ff5a4a"

var _current_panel: PanelContainer
var _current_text: RichTextLabel
var _item_panel: PanelContainer
var _item_text: RichTextLabel


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 6)
	top_level = true
	z_index = 100
	var pair := _make_panel()
	_current_panel = pair[0]
	_current_text = pair[1]
	pair = _make_panel()
	_item_panel = pair[0]
	_item_text = pair[1]
	visible = false


func _make_panel() -> Array:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.01, 0.01, 0.01, 0.9)
	sb.border_color = Color(0.42, 0.34, 0.2)
	sb.set_border_width_all(1)
	sb.set_content_margin_all(10)
	panel.add_theme_stylebox_override("panel", sb)
	var rtl := RichTextLabel.new()
	rtl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rtl.bbcode_enabled = true
	rtl.fit_content = true
	rtl.scroll_active = false
	rtl.custom_minimum_size = Vector2(290, 0)
	rtl.add_theme_font_size_override("normal_font_size", 14)
	rtl.add_theme_font_size_override("bold_font_size", 16)
	panel.add_child(rtl)
	add_child(panel)
	return [panel, rtl]


## compare_to 为 null 时不显示左侧对比面板；is_equipped 表示悬停的就是身上的装备
func show_item(item: ItemInstance, compare_to: ItemInstance, is_equipped: bool) -> void:
	var text := "[center]" + item.to_bbcode() + "[/center]"
	if is_equipped:
		text += "\n[center][color=#8c8c8c]左键卸下 · 右键丢弃[/color][/center]"
	else:
		text += "\n" + _delta_text(item, compare_to)
		text += "\n[center][color=#8c8c8c]左键装备 · 右键丢弃[/color][/center]"
	_item_text.text = text
	_current_panel.visible = compare_to != null and not is_equipped
	if _current_panel.visible:
		_current_text.text = "[center][color=#c8a060]— 当前装备 —[/color]\n" + compare_to.to_bbcode() + "[/center]"
	visible = true
	reset_size()
	_follow_mouse()


func hide_tooltip() -> void:
	visible = false


func _process(_delta: float) -> void:
	if visible:
		_follow_mouse()


func _follow_mouse() -> void:
	var vp := get_viewport_rect().size
	var m := get_viewport().get_mouse_position()
	var sz := get_combined_minimum_size()
	var pos := m + Vector2(-sz.x - 18, -sz.y * 0.5)
	if pos.x < 8:
		pos.x = m.x + 18
	pos.y = clampf(pos.y, 8, maxf(8, vp.y - sz.y - 8))
	global_position = pos


func _delta_text(item: ItemInstance, current: ItemInstance) -> String:
	var new_sum := item.get_summary()
	var cur_sum: Dictionary = current.get_summary() if current != null else {}
	var keys: Array = new_sum.keys()
	for k in cur_sum:
		if not keys.has(k):
			keys.append(k)
	if keys.is_empty():
		return ""
	var lines: PackedStringArray = ["[center][color=#c8a060]与当前装备对比[/color][/center]"]
	for k in keys:
		var diff: float = float(new_sum.get(k, 0)) - float(cur_sum.get(k, 0))
		if absf(diff) < 0.01:
			continue
		var col := GREEN if diff > 0 else RED
		var num := ("%+.1f" % diff) if absf(diff - roundf(diff)) > 0.01 else ("%+d" % int(roundf(diff)))
		lines.append("[center][color=#%s]%s %s[/color][/center]" % [col, num, k])
	if lines.size() == 1:
		lines.append("[center][color=#8c8c8c]数值相同[/color][/center]")
	return "\n".join(lines)
