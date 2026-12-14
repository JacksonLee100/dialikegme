class_name HitboxComponent
extends Area3D
## 受击组件（Physics Layer 6: Hitbox）：接收 AttackData，按护甲 / 辐射抗性结算后转交 HealthComponent。

signal hit_received(attack: AttackData, final_amount: float)

@export var health: HealthComponent
@export var is_player_side: bool = false

## 由持有者在 _ready / 属性重算时注入运行时属性
var stats: CharacterStats


func receive_hit(attack: AttackData) -> float:
	if health == null or health.is_dead:
		return 0.0
	var final_amount := attack.amount
	if stats != null:
		final_amount = stats.mitigate(attack)
	final_amount = maxf(1.0, roundf(final_amount))
	health.take_damage(attack, final_amount)
	hit_received.emit(attack, final_amount)
	EventBus.damage_dealt.emit(global_position + Vector3.UP * 2.0, int(final_amount), attack.is_crit, is_player_side, attack.damage_type)
	return final_amount
