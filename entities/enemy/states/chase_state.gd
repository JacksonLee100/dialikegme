extends EnemyState
## Chase：沿导航网格追击玩家；进入攻击距离 → Attack；距离过远 → Idle。

@export var repath_interval: float = 0.25

var _repath_timer: float = 0.0


func enter(_msg: Dictionary = {}) -> void:
	_repath_timer = 0.0


func physics_update(delta: float) -> void:
	var player := enemy.get_player()
	if not enemy.can_target(player):
		machine.transition_to(&"Idle")
		return
	var dist := enemy.flat_distance_to(player.global_position)
	if dist > enemy.lose_interest_radius:
		machine.transition_to(&"Idle")
		return
	if dist <= enemy.attack_reach():
		machine.transition_to(&"Attack")
		return
	_repath_timer -= delta
	if _repath_timer <= 0.0:
		_repath_timer = repath_interval
		enemy.set_nav_target(player.global_position)
	enemy.move_along_path()
