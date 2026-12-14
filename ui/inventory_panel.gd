class_name InventoryPanel
extends Control
## 人物装备栏 + 10x4 网格背包 + 属性面板（按 I 打开）。
## 数据通过 EventBus.player_gear_ready 绑定；所有操作以请求信号发回玩家，UI 不直接改数据。

const CELL := 42.0
const GOLD := Color(0.78, 0.63, 0.36)

## 装备槽布局（暗黑2 风格）：[槽位, 位置, 尺寸(格)]
const SLOT_LAYOUT := [
	[EquipmentComponent.EquipSlot.HELMET, Vector2(176, 8), Vector2i(2, 2)],
	[EquipmentComponent.EquipSlot.CHIP, Vector2(276, 30), Vector2i(1, 1)],
	[EquipmentComponent.EquipSlot.MAIN_HAND, Vector2(18, 58), Vector2i(2, 4)],
	[EquipmentComponent.EquipSlot.CHEST, Vector2(176, 104), Vector2i(2, 3)],
	[EquipmentComponent.EquipSlot.OFF_HAND, Vector2(334, 58), Vector2i(2, 4)],
	[EquipmentComponent.EquipSlot.RING_1, Vector2(126, 176), Vector2i(1, 1)],
	[EquipmentComponent.EquipSlot.RING_2, Vector2(276, 176), Vector2i(1, 1)],
	[EquipmentComponent.EquipSlot.GLOVES, Vector2(18, 242), Vector2i(2, 2)],
	[EquipmentComponent.EquipSlot.BELT, Vector2(176, 242), Vector2i(2, 1)],
	[EquipmentComponent.EquipSlot.BOOTS, Vector2(334, 242), Vector2i(2, 2)],
]

var inventory: InventoryGrid
var equipment: EquipmentComponent
var tooltip: ItemTooltip

var _slot_views: Array[EquipSlotView] = []
var _grid_view: InventoryGridView
var _stats_label: RichTextLabel


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	_build()
	EventBus.player_gear_ready.connect(_bind)
	ItemIcons.icon_ready.connect(func(_id: StringName) -> void: _redraw_all())


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_inventory"):
		visible = not visible
		if not visible and tooltip != null:
			tooltip.hide_tooltip()
		get_viewport().set_input_as_handled()


func _bind(p_inventory: InventoryGrid, p_equipment: EquipmentComponent) -> void:
	inventory = p_inventory
	equipment = p_equipment
	_grid_view.inventory = inventory
	for v in _slot_views:
		v.equipment = equipment
	inventory.changed.connect(_redraw_all)
	equipment.equipment_changed.connect(func(_s: int, _i: ItemInstance) -> void: _redraw_all())
	equipment.stats_recalculated.connect(func(_st: CharacterStats) -> void: _refresh_stats())
	_redraw_all()
	_refresh_stats()


func _redraw_all() -> void:
	for v in _slot_views:
		v.queue_redraw()
	_grid_view.queue_redraw()


# ------------------------------------------------------------------
# 构建
# ------------------------------------------------------------------

func _panel(min_size: Vector2) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.03, 0.035, 0.94)
	sb.border_color = Color(0.4, 0.31, 0.18)
	sb.set_border_width_all(2)
	sb.set_content_margin_all(12)
	p.add_theme_stylebox_override("panel", sb)
	p.custom_minimum_size = min_size
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	return p


func _title(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 18)
	l.add_theme_color_override("font_color", GOLD)
	return l


func _build() -> void:
	tooltip = ItemTooltip.new()

	# ---- 右侧：装备 + 背包 ----
	var inv_panel := _panel(Vector2(470, 0))
	add_child(inv_panel)
	inv_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT, Control.PRESET_MODE_MINSIZE, 16)
	inv_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	inv_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	inv_panel.add_child(vb)
	vb.add_child(_title("装备"))
	var equip_area := Control.new()
	equip_area.custom_minimum_size = Vector2(440, 336)
	vb.add_child(equip_area)
	for entry in SLOT_LAYOUT:
		var v := EquipSlotView.new()
		v.slot = entry[0]
		v.cell = CELL
		v.position = entry[1]
		v.size = Vector2(entry[2]) * CELL
		v.tooltip_node = tooltip
		equip_area.add_child(v)
		_slot_views.append(v)
	vb.add_child(_title("背包"))
	var grid_holder := CenterContainer.new()
	vb.add_child(grid_holder)
	_grid_view = InventoryGridView.new()
	_grid_view.cell = CELL
	_grid_view.custom_minimum_size = Vector2(10, 4) * CELL
	_grid_view.tooltip_node = tooltip
	_grid_view.equipment_provider = func() -> EquipmentComponent: return equipment
	grid_holder.add_child(_grid_view)
	var hint := Label.new()
	hint.text = "左键：穿戴 / 卸下    右键：丢弃到地面    I：关闭"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 12)
	hint.add_theme_color_override("font_color", Color(0.6, 0.58, 0.52))
	vb.add_child(hint)

	# ---- 左侧：角色属性 ----
	var stats_panel := _panel(Vector2(290, 0))
	add_child(stats_panel)
	stats_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT, Control.PRESET_MODE_MINSIZE, 16)
	stats_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	var svb := VBoxContainer.new()
	stats_panel.add_child(svb)
	svb.add_child(_title("废土机械师"))
	_stats_label = RichTextLabel.new()
	_stats_label.bbcode_enabled = true
	_stats_label.fit_content = true
	_stats_label.scroll_active = false
	_stats_label.custom_minimum_size = Vector2(266, 0)
	_stats_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stats_label.add_theme_font_size_override("normal_font_size", 14)
	svb.add_child(_stats_label)

	add_child(tooltip)


func _refresh_stats() -> void:
	if equipment == null or equipment.stats == null:
		return
	var s := equipment.stats
	var w := equipment.weapon()
	var wname := w.display_name if w != null else "空手"
	var wclass := ItemBaseResource.WEAPON_CLASS_NAMES[w.base.weapon_class] if w != null else "近战"
	var avg := (s.min_damage + s.max_damage) * 0.5 * (1.0 + s.strength / 100.0) + s.rad_damage
	var lines: PackedStringArray = [
		"[color=#c8a060]力量[/color] %d    [color=#c8a060]敏捷[/color] %d" % [s.strength, s.dexterity],
		"[color=#c8a060]体力[/color] %d    [color=#c8a060]能量[/color] %d" % [s.vitality, s.energy],
		"",
		"生命 [color=#ff6a5a]%d[/color]    能量 [color=#6a8aff]%d[/color]" % [roundi(s.max_life), roundi(s.max_energy)],
		"",
		"武器：%s（%s）" % [wname, wclass],
		"伤害 %d - %d（力量加成 +%d%%）" % [roundi(s.min_damage), roundi(s.max_damage), s.strength],
		"附加辐射伤害 %d" % roundi(s.rad_damage) if s.rad_damage > 0 else "",
		"攻速 %.2f 次/秒    射程 %.1f 米" % [s.attack_speed, s.attack_range],
		"[color=#ffd060]预估 DPS  %.1f[/color]" % (avg * s.attack_speed * (1.0 + s.get_total_crit_chance())),
		"暴击 %.1f%%    生命偷取 %.0f%%" % [s.get_total_crit_chance() * 100.0, s.life_steal * 100.0],
		"",
		"护甲 %d（物理减伤 %.0f%%）" % [roundi(s.armor), s.get_damage_reduction() * 100.0],
		"辐射抗性 [color=#7cff5a]%d%%[/color]" % roundi(s.radiation_resist),
		"移动速度 %.1f    MF %+d%%" % [s.move_speed, roundi(s.magic_find)],
	]
	var tags := equipment.get_all_tags()
	if not tags.is_empty():
		lines.append("")
		lines.append("[color=#c8a060]生效特性[/color]")
		for t in tags:
			var desc: String = ItemInstance.TAG_DESCRIPTIONS.get(t, ItemBaseResource.TRAIT_DESCRIPTIONS.get(t, t))
			lines.append("[color=#ffb060]◆[/color] " + desc)
	_stats_label.text = "\n".join(lines)


# ==================================================================
# 子控件
# ==================================================================

## 通用：在矩形内绘制物品（图标或文字占位）
static func draw_item(ci: CanvasItem, item: ItemInstance, rect: Rect2) -> void:
	var color := item.get_color()
	ci.draw_rect(rect.grow(-1), Color(color.r * 0.18, color.g * 0.18, color.b * 0.18, 0.9))
	var tex := ItemIcons.get_icon(item.base)
	if tex != null:
		var ts := tex.get_size()
		var k := minf((rect.size.x - 4) / ts.x, (rect.size.y - 4) / ts.y)
		var draw_size := ts * k
		ci.draw_texture_rect(tex, Rect2(rect.position + (rect.size - draw_size) * 0.5, draw_size), false)
	else:
		var font := ThemeDB.fallback_font
		ci.draw_string(font, rect.position + Vector2(4, 16), item.base.item_name.left(4), HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 6, 12, color)
	ci.draw_rect(rect.grow(-1), color.darkened(0.2), false, 1.0)


class EquipSlotView extends Control:
	var slot: int = 0
	var cell: float = 42.0
	var equipment: EquipmentComponent
	var tooltip_node: ItemTooltip
	var _hover := false

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_entered.connect(_on_enter)
		mouse_exited.connect(_on_exit)

	func _on_enter() -> void:
		_hover = true
		_show_tip()
		queue_redraw()

	func _on_exit() -> void:
		_hover = false
		tooltip_node.hide_tooltip()
		queue_redraw()

	func _item() -> ItemInstance:
		return equipment.get_item(slot) if equipment != null else null

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		draw_rect(r, Color(0.06, 0.055, 0.05, 1.0))
		draw_rect(r, Color(0.45, 0.36, 0.22) if _hover else Color(0.26, 0.21, 0.14), false, 2.0)
		var it := _item()
		if it != null:
			InventoryPanel.draw_item(self, it, r.grow(-2))
		else:
			var font := get_theme_default_font()
			var label := EquipmentComponent.SLOT_NAMES[slot]
			var w := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
			draw_string(font, Vector2((size.x - w) * 0.5, size.y * 0.5 + 5), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.4, 0.36, 0.3))

	func _show_tip() -> void:
		var it := _item()
		if it != null:
			tooltip_node.show_item(it, null, true)

	func _gui_input(event: InputEvent) -> void:
		var mb := event as InputEventMouseButton
		if mb == null or not mb.pressed:
			return
		var it := _item()
		if it == null:
			return
		if mb.button_index == MOUSE_BUTTON_LEFT:
			EventBus.unequip_requested.emit(slot)
		elif mb.button_index == MOUSE_BUTTON_RIGHT:
			EventBus.drop_item_requested.emit(it)
		tooltip_node.hide_tooltip()
		accept_event()


class InventoryGridView extends Control:
	var cell: float = 42.0
	var inventory: InventoryGrid
	var tooltip_node: ItemTooltip
	var equipment_provider: Callable
	var _hover_item: ItemInstance = null

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_exited.connect(_on_exit)

	func _on_exit() -> void:
		_hover_item = null
		tooltip_node.hide_tooltip()
		queue_redraw()

	func _draw() -> void:
		var cols := inventory.cols if inventory != null else 10
		var rows := inventory.rows if inventory != null else 4
		for y in rows:
			for x in cols:
				var r := Rect2(Vector2(x, y) * cell, Vector2(cell, cell))
				draw_rect(r, Color(0.05, 0.05, 0.055))
				draw_rect(r, Color(0.2, 0.17, 0.12), false, 1.0)
		if inventory == null:
			return
		for item: ItemInstance in inventory.get_items():
			var p := inventory.get_position_of(item)
			var r := Rect2(Vector2(p) * cell, Vector2(item.base.grid_size) * cell)
			InventoryPanel.draw_item(self, item, r)
			if item == _hover_item:
				draw_rect(r.grow(-1), Color(1, 1, 1, 0.08))

	func _cell_at(pos: Vector2) -> Vector2i:
		return Vector2i(int(pos.x / cell), int(pos.y / cell))

	func _gui_input(event: InputEvent) -> void:
		if inventory == null:
			return
		if event is InputEventMouseMotion:
			var it := inventory.get_item_at(_cell_at(event.position))
			if it != _hover_item:
				_hover_item = it
				queue_redraw()
				if it == null:
					tooltip_node.hide_tooltip()
				else:
					var eq: EquipmentComponent = equipment_provider.call()
					var current: ItemInstance = eq.get_item(eq.default_slot_for(it)) if eq != null else null
					tooltip_node.show_item(it, current, false)
			return
		var mb := event as InputEventMouseButton
		if mb == null or not mb.pressed:
			return
		var item := inventory.get_item_at(_cell_at(mb.position))
		if item == null:
			return
		if mb.button_index == MOUSE_BUTTON_LEFT:
			EventBus.equip_requested.emit(item, -1)
		elif mb.button_index == MOUSE_BUTTON_RIGHT:
			EventBus.drop_item_requested.emit(item)
		_hover_item = null
		tooltip_node.hide_tooltip()
		accept_event()
