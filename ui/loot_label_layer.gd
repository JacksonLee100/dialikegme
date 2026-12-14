class_name LootLabelLayer
extends Control
## 3D 掉落物 → 2D 铭牌：每帧用 camera.unproject_position 同步位置。
## 按住 Alt（或 Z 切换常驻）显示；简单的自下而上防重叠；点击铭牌让玩家走过去拾取。

const LABEL_GAP := 2.0

var always_show: bool = false
var _labels: Dictionary = {} # WorldLoot -> Button


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	EventBus.loot_spawned.connect(_on_loot_spawned)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_loot_labels"):
		always_show = not always_show
		EventBus.hud_message.emit("物品铭牌常驻显示: %s" % ("开" if always_show else "关"), Color(0.8, 0.8, 0.8))


func _on_loot_spawned(loot: Node3D) -> void:
	var item: ItemInstance = loot.item
	var color := item.get_color()
	var btn := Button.new()
	btn.text = item.display_name
	btn.focus_mode = Control.FOCUS_NONE
	btn.visible = false
	btn.tooltip_text = item.to_plain_text()
	btn.add_theme_font_size_override("font_size", 14)
	btn.add_theme_color_override("font_color", color)
	btn.add_theme_color_override("font_hover_color", color.lightened(0.3))
	btn.add_theme_color_override("font_pressed_color", color)
	btn.add_theme_stylebox_override("normal", _make_style(Color(0.0, 0.0, 0.0, 0.78), color.darkened(0.25)))
	btn.add_theme_stylebox_override("hover", _make_style(Color(0.12, 0.12, 0.16, 0.92), color))
	btn.add_theme_stylebox_override("pressed", _make_style(Color(0.2, 0.2, 0.25, 0.95), color))
	btn.pressed.connect(func() -> void: EventBus.loot_pickup_requested.emit(loot))
	add_child(btn)
	_labels[loot] = btn
	loot.tree_exiting.connect(_on_loot_removed.bind(loot))


func _make_style(bg: Color, border: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(1)
	sb.content_margin_left = 7
	sb.content_margin_right = 7
	sb.content_margin_top = 2
	sb.content_margin_bottom = 2
	return sb


func _on_loot_removed(loot: Node3D) -> void:
	if _labels.has(loot):
		var btn: Button = _labels[loot]
		_labels.erase(loot)
		btn.queue_free()


func _process(_delta: float) -> void:
	var show_labels := always_show or Input.is_action_pressed("show_loot")
	var camera := get_viewport().get_camera_3d()
	var entries: Array = []
	for loot: Node3D in _labels:
		var btn: Button = _labels[loot]
		if not show_labels or camera == null or not is_instance_valid(loot) or not loot.is_landed:
			btn.visible = false
			continue
		var anchor: Vector3 = loot.get_label_anchor()
		if camera.is_position_behind(anchor):
			btn.visible = false
			continue
		var screen := camera.unproject_position(anchor)
		var sz := btn.get_combined_minimum_size()
		btn.size = sz
		var rect := Rect2(screen - Vector2(sz.x * 0.5, sz.y), sz)
		if not get_viewport_rect().grow(50.0).intersects(rect):
			btn.visible = false
			continue
		btn.visible = true
		entries.append([rect, btn])

	# 防重叠：离屏幕底部（离镜头）近的先放，后来者遇到重叠就向上推
	entries.sort_custom(func(a: Array, b: Array) -> bool: return a[0].position.y > b[0].position.y)
	var placed: Array[Rect2] = []
	for e in entries:
		var rect: Rect2 = e[0]
		var moved := true
		var guard := 0
		while moved and guard < 40:
			moved = false
			guard += 1
			for p in placed:
				if rect.intersects(p):
					rect.position.y = p.position.y - rect.size.y - LABEL_GAP
					moved = true
		placed.append(rect)
		(e[1] as Button).position = rect.position
