class_name HUD
extends CanvasLayer
## HUD：生命/能量球、悬停目标血条、拾取记录、区域信息、操作说明、中央提示。
## 只通过 EventBus 接收数据，不引用任何游戏实体的路径。

const MAX_LOG_ENTRIES := 4

var _life_globe: ResourceGlobe
var _energy_globe: ResourceGlobe
var _target_panel: PanelContainer
var _target_name: Label
var _target_bar: ProgressBar
var _target: Node3D = null
var _log_box: VBoxContainer
var _info_label: Label
var _help_label: Label
var _message_label: Label
var _message_tween: Tween

var _area_level: int = 1
var _kills: int = 0
var _picked: int = 0


func _ready() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	move_child(root, 0) # 位于 LootLabelLayer 之下
	_build_globes(root)
	_build_target_bar(root)
	_build_log(root)
	_build_info(root)
	_build_message(root)
	add_child(InventoryPanel.new()) # 最上层：装备 / 背包 / 属性面板

	EventBus.player_stats_changed.connect(_on_player_stats_changed)
	EventBus.hover_target_changed.connect(func(t: Node3D) -> void: _target = t)
	EventBus.item_picked_up.connect(_on_item_picked_up)
	EventBus.hud_message.connect(show_message)
	EventBus.area_level_changed.connect(_on_area_level_changed)
	EventBus.kill_count_changed.connect(_on_kill_count_changed)
	_refresh_info()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_help"):
		_help_label.visible = not _help_label.visible


# ------------------------------------------------------------------
# 构建
# ------------------------------------------------------------------

func _build_globes(root: Control) -> void:
	_life_globe = ResourceGlobe.new()
	_life_globe.title = "生命"
	_life_globe.fill_color = Color(0.78, 0.07, 0.05)
	_life_globe.size = Vector2(150, 150)
	root.add_child(_life_globe)
	_life_globe.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_KEEP_SIZE, 24)

	_energy_globe = ResourceGlobe.new()
	_energy_globe.title = "能量"
	_energy_globe.fill_color = Color(0.12, 0.3, 0.95)
	_energy_globe.empty_color = Color(0.02, 0.02, 0.06)
	_energy_globe.size = Vector2(150, 150)
	root.add_child(_energy_globe)
	_energy_globe.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_KEEP_SIZE, 24)


func _panel_style(border: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.02, 0.02, 0.02, 0.82)
	sb.border_color = border
	sb.set_border_width_all(1)
	sb.set_content_margin_all(8)
	return sb


func _build_target_bar(root: Control) -> void:
	_target_panel = PanelContainer.new()
	_target_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_target_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.45, 0.35, 0.2)))
	_target_panel.custom_minimum_size = Vector2(340, 0)
	var vb := VBoxContainer.new()
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_target_panel.add_child(vb)
	_target_name = Label.new()
	_target_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_target_name.add_theme_font_size_override("font_size", 17)
	vb.add_child(_target_name)
	_target_bar = ProgressBar.new()
	_target_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_target_bar.show_percentage = false
	_target_bar.custom_minimum_size = Vector2(0, 10)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.7, 0.06, 0.04)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.12, 0.02, 0.02)
	_target_bar.add_theme_stylebox_override("fill", fill)
	_target_bar.add_theme_stylebox_override("background", bg)
	vb.add_child(_target_bar)
	root.add_child(_target_panel)
	_target_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 14)
	_target_panel.visible = false


func _build_log(root: Control) -> void:
	_log_box = VBoxContainer.new()
	_log_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_log_box.custom_minimum_size = Vector2(320, 0)
	_log_box.add_theme_constant_override("separation", 6)
	root.add_child(_log_box)
	_log_box.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 14)
	_log_box.grow_horizontal = Control.GROW_DIRECTION_BEGIN


func _build_info(root: Control) -> void:
	var vb := VBoxContainer.new()
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(vb)
	vb.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT, Control.PRESET_MODE_MINSIZE, 14)
	_info_label = Label.new()
	_info_label.add_theme_font_size_override("font_size", 16)
	_info_label.add_theme_color_override("font_color", Color(0.9, 0.78, 0.5))
	_info_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_info_label.add_theme_constant_override("outline_size", 4)
	vb.add_child(_info_label)
	_help_label = Label.new()
	_help_label.add_theme_font_size_override("font_size", 13)
	_help_label.add_theme_color_override("font_color", Color(0.75, 0.75, 0.7))
	_help_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_help_label.add_theme_constant_override("outline_size", 4)
	_help_label.text = "\n".join([
		"左键地面 —— 寻路移动（按住持续跟随鼠标）",
		"左键敌人 —— 自动走入射程并攻击",
		"Shift + 左键 —— 原地朝鼠标方向强制攻击",
		"左键掉落物 / 铭牌 —— 走过去拾取",
		"按住 Alt —— 显示物品铭牌    Z —— 常驻显示",
		"I —— 装备 / 背包（左键穿戴，右键丢弃，悬停对比）",
		"滚轮 —— 缩放视距    G —— 调试掉落    B —— 召唤机甲头目    H —— 隐藏说明",
	])
	vb.add_child(_help_label)


func _build_message(root: Control) -> void:
	_message_label = Label.new()
	_message_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message_label.add_theme_font_size_override("font_size", 26)
	_message_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_message_label.add_theme_constant_override("outline_size", 6)
	root.add_child(_message_label)
	_message_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_message_label.offset_top = 110
	_message_label.offset_left = -500
	_message_label.offset_right = 500
	_message_label.modulate.a = 0.0


# ------------------------------------------------------------------
# 回调
# ------------------------------------------------------------------

func _process(_delta: float) -> void:
	if _target != null and is_instance_valid(_target) and _target.is_alive():
		_target_panel.visible = true
		_target_name.text = "%s  (Lv %d)" % [_target.display_name, _target.stats.level]
		_target_name.add_theme_color_override("font_color", Color(0.45, 0.6, 1.0) if _target.is_champion else Color(0.95, 0.9, 0.82))
		_target_bar.value = _target.health.get_ratio() * 100.0
	else:
		_target_panel.visible = false


func _on_player_stats_changed(life: float, max_life: float, energy: float, max_energy: float) -> void:
	_life_globe.set_values(life, max_life)
	_energy_globe.set_values(energy, max_energy)


func _on_item_picked_up(item: ItemInstance) -> void:
	_picked += 1
	_refresh_info()
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", _panel_style(item.get_color().darkened(0.3)))
	var rtl := RichTextLabel.new()
	rtl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rtl.bbcode_enabled = true
	rtl.fit_content = true
	rtl.scroll_active = false
	rtl.custom_minimum_size = Vector2(320, 0)
	rtl.add_theme_font_size_override("normal_font_size", 14)
	rtl.add_theme_font_size_override("bold_font_size", 16)
	rtl.text = "[center]" + item.to_bbcode() + "[/center]"
	panel.add_child(rtl)
	_log_box.add_child(panel)
	_log_box.move_child(panel, 0)
	while _log_box.get_child_count() > MAX_LOG_ENTRIES:
		var old := _log_box.get_child(_log_box.get_child_count() - 1)
		_log_box.remove_child(old)
		old.queue_free()
	var tw := panel.create_tween()
	tw.tween_interval(14.0)
	tw.tween_property(panel, "modulate:a", 0.0, 1.5)
	tw.tween_callback(panel.queue_free)
	show_message("拾取: " + item.display_name, item.get_color())


func show_message(text: String, color: Color) -> void:
	_message_label.text = text
	_message_label.add_theme_color_override("font_color", color)
	if _message_tween != null:
		_message_tween.kill()
	_message_label.modulate.a = 1.0
	_message_tween = create_tween()
	_message_tween.tween_interval(2.2)
	_message_tween.tween_property(_message_label, "modulate:a", 0.0, 0.8)


func _on_area_level_changed(level: int) -> void:
	_area_level = level
	_refresh_info()


func _on_kill_count_changed(kills: int) -> void:
	_kills = kills
	_refresh_info()


func _refresh_info() -> void:
	_info_label.text = "废墟下水道   危险等级 %d   击杀 %d   拾取 %d" % [_area_level, _kills, _picked]
