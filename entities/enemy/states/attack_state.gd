extends EnemyState
## Attack：前摇 → 判定命中 → 后摇；玩家离开射程则回到 Chase。

@export var windup_ratio: float = 0.45
@export var reach_tolerance: float = 0.5

var _windup: float = 0.0
var _recover: float = 0.0
var _has_struck: bool = false


func enter(_msg: Dictionary = {}) -> void:
	enemy.stop_moving()
	_begin_swing()


func _begin_swing() -> void:
	var interval := 1.0 / maxf(enemy.stats.attack_speed, 0.1)
	_windup = interval * windup_ratio
	_recover = interval * (1.0 - windup_ratio)
	_has_struck = false
	enemy.play_attack_windup(_windup)


func physics_update(delta: float) -> void:
	var player := enemy.get_player()
	if not enemy.can_target(player):
		machine.transition_to(&"Idle")
		return
	enemy.stop_moving()
	enemy.face_towards(player.global_position)
	var dist := enemy.flat_distance_to(player.global_position)

	if not _has_struck:
		_windup -= delta
		if _windup <= 0.0:
			_has_struck = true
			if dist <= enemy.attack_reach() + reach_tolerance:
				enemy.deal_melee_attack(player)
		return

	_recover -= delta
	if _recover <= 0.0:
		if dist <= enemy.attack_reach():
			_begin_swing()
		else:
			machine.transition_to(&"Chase")
