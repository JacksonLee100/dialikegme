class_name DotEffect
extends Node3D
## 持续伤害（铝热灼烧 / 流血）：挂在目标身上，每 0.5 秒结算一次，附带发光与火花。

const TICK := 0.5

var damage_type: StringName = &"fire"
var color: Color = Color(1.0, 0.5, 0.1)
var damage_per_tick: float = 0.0
var ticks_left: int = 0
var source: Node3D = null

var _timer: float = 0.0
var _light: OmniLight3D


## 在目标身上施加 / 刷新同类 DoT（同类只保留伤害更高的那份，并刷新持续时间）
static func apply(target: Node3D, p_type: StringName, total_damage: float, duration: float, p_color: Color, p_source: Node3D) -> void:
	if not is_instance_valid(target) or not target.has_method("is_alive") or not target.is_alive():
		return
	var ticks := maxi(int(duration / TICK), 1)
	var per_tick := total_damage / ticks
	for child in target.get_children():
		if child is DotEffect and child.damage_type == p_type:
			child.damage_per_tick = maxf(child.damage_per_tick, per_tick)
			child.ticks_left = ticks
			return
	var dot := DotEffect.new()
	dot.damage_type = p_type
	dot.color = p_color
	dot.damage_per_tick = per_tick
	dot.ticks_left = ticks
	dot.source = p_source
	target.add_child(dot)


func _ready() -> void:
	position = Vector3.UP * 1.0
	_light = OmniLight3D.new()
	_light.light_color = color
	_light.light_energy = 1.4
	_light.omni_range = 2.2
	add_child(_light)


func _physics_process(delta: float) -> void:
	var target := get_parent() as Node3D
	if target == null or not target.is_alive():
		queue_free()
		return
	_light.light_energy = 1.1 + 0.5 * sin(Time.get_ticks_msec() * 0.03)
	_timer += delta
	if _timer < TICK:
		return
	_timer -= TICK
	ticks_left -= 1
	target.hitbox.receive_hit(AttackData.secondary(damage_per_tick, damage_type, source))
	Vfx.sparks(self, global_position, color, 6, 2.0)
	if ticks_left <= 0:
		queue_free()
