class_name DamageNumbers
extends Node3D
## 飘字：监听 EventBus.damage_dealt，按伤害类型着色，生成 Label3D 上浮淡出。

const FONT := preload("res://data/ui/ui_font.tres")
const TYPE_COLORS := {
	&"fire": Color(1.0, 0.55, 0.14),
	&"emp": Color(0.3, 0.92, 1.0),
	&"radiation": Color(0.45, 1.0, 0.25),
	&"bleed": Color(0.9, 0.15, 0.12),
}


func _ready() -> void:
	EventBus.damage_dealt.connect(_on_damage_dealt)


func _on_damage_dealt(world_position: Vector3, amount: int, is_crit: bool, on_player: bool, damage_type: StringName) -> void:
	var label := Label3D.new()
	label.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	label.font = FONT
	label.text = str(amount) + ("!" if is_crit else "")
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.fixed_size = true
	label.pixel_size = 0.0011
	label.font_size = 42 if is_crit else (24 if TYPE_COLORS.has(damage_type) else 30)
	label.outline_size = 8
	label.outline_modulate = Color(0, 0, 0, 0.9)
	if on_player:
		label.modulate = Color(1.0, 0.25, 0.2) if damage_type != &"radiation" else Color(0.55, 1.0, 0.3)
	elif TYPE_COLORS.has(damage_type):
		label.modulate = TYPE_COLORS[damage_type]
	elif is_crit:
		label.modulate = Color(1.0, 0.85, 0.2)
	else:
		label.modulate = Color(0.95, 0.95, 0.9)
	add_child(label)
	label.global_position = world_position + Vector3(randf_range(-0.35, 0.35), 0.0, randf_range(-0.35, 0.35))
	var tw := label.create_tween().set_parallel(true)
	tw.tween_property(label, "global_position:y", world_position.y + 1.2, 0.8).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(label, "modulate:a", 0.0, 0.4).set_delay(0.45)
	tw.chain().tween_callback(label.queue_free)
