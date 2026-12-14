class_name CombatEffects
extends Node
## 命中特效结算：生命偷取 + 武器基底特性 + 暗金特效标签 + 辐射光环。
## 只处理玩家“主动命中”（AttackData.is_secondary == false）以避免连锁递归。

const CYAN := Color("#00e5ff")
const WARM := Color("#ff8c24")
const ACID := Color("#47d91f")
const BLOOD := Color(0.85, 0.08, 0.05)

@export var equipment: EquipmentComponent
@export var health: HealthComponent
@export var aura_radius: float = 4.0
@export var aura_interval: float = 1.0

var _aura_timer: float = 0.0


func _owner3d() -> Node3D:
	return get_parent() as Node3D


func _stats() -> CharacterStats:
	return equipment.stats


func _avg_weapon_damage() -> float:
	var s := _stats()
	return (s.min_damage + s.max_damage) * 0.5 * (1.0 + s.strength / 100.0)


## 由玩家在每次主动命中后调用
func on_hit(target: Node3D, attack: AttackData, dealt: float) -> void:
	if attack.is_secondary:
		return
	var s := _stats()
	if s.life_steal > 0.0 and dealt > 0.0:
		health.heal(dealt * s.life_steal)
	var tags := equipment.get_all_tags()

	# ---- 武器基底特性 ----
	if tags.has("THERMITE_BURN") and is_instance_valid(target):
		DotEffect.apply(target, &"fire", _avg_weapon_damage() * 0.45, 3.0, WARM, _owner3d())
		Vfx.sparks(target, target.global_position + Vector3.UP, WARM, 18, 5.0)
	if tags.has("EMP_CHAIN") and is_instance_valid(target):
		_chain(target, 2, dealt * 0.5, &"emp", CYAN)

	# ---- 暗金特效 ----
	if tags.has("ON_HIT_EMP_NOVA") and randf() < 0.15:
		_nova(_owner3d().global_position, aura_radius, _avg_weapon_damage() * 0.6, &"emp", CYAN)
	if attack.is_crit and tags.has("BLEED_ON_CRIT") and is_instance_valid(target):
		DotEffect.apply(target, &"bleed", dealt * 0.6, 3.0, BLOOD, _owner3d())
	if attack.is_crit and tags.has("ON_CRIT_ARC_DISCHARGE") and is_instance_valid(target):
		_chain(target, 3, dealt * 0.7, &"emp", CYAN)


## 辐射光环：持续灼烧周围敌人
func _physics_process(delta: float) -> void:
	if equipment == null or health == null or health.is_dead:
		return
	if not equipment.has_tag("RADIATION_AURA"):
		return
	_aura_timer -= delta
	if _aura_timer > 0.0:
		return
	_aura_timer = aura_interval
	var dmg := 6.0 + _stats().level * 2.0 + _stats().vitality * 0.15
	_nova(_owner3d().global_position, aura_radius, dmg, &"radiation", ACID, false)


func _enemies_near(center: Vector3, radius: float, exclude: Array = []) -> Array:
	var out := []
	for e in get_tree().get_nodes_in_group("enemies"):
		if e in exclude or not e.is_alive():
			continue
		if e.global_position.distance_to(center) <= radius:
			out.append(e)
	return out


func _nova(center: Vector3, radius: float, amount: float, type: StringName, color: Color, show_ring: bool = true) -> void:
	if show_ring:
		Vfx.ring(self, center, color, radius)
	else:
		Vfx.ring(self, center, color, radius, 0.7)
	for e in _enemies_near(center, radius):
		e.hitbox.receive_hit(AttackData.secondary(amount, type, _owner3d()))


## 电弧跳跃：从 origin 依次跳向最近的未命中敌人
func _chain(origin: Node3D, jumps: int, amount: float, type: StringName, color: Color) -> void:
	var visited: Array = [origin]
	var current := origin
	for i in jumps:
		var best: Node3D = null
		var best_d := 6.0
		for e in _enemies_near(current.global_position, 6.0, visited):
			var d: float = e.global_position.distance_to(current.global_position)
			if d < best_d:
				best_d = d
				best = e
		if best == null:
			return
		Vfx.arc(self, current.global_position + Vector3.UP, best.global_position + Vector3.UP, color)
		best.hitbox.receive_hit(AttackData.secondary(amount, type, _owner3d()))
		visited.append(best)
		current = best
