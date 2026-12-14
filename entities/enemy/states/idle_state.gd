extends EnemyState
## Idle：在出生点附近游荡，发现玩家进入侦测半径即转入 Chase。

var _wander_timer: float = 0.0
var _wandering: bool = false


func enter(_msg: Dictionary = {}) -> void:
	enemy.stop_moving()
	_wandering = false
	_wander_timer = randf_range(1.0, 3.5)


func physics_update(delta: float) -> void:
	var player := enemy.get_player()
	if enemy.can_target(player) and enemy.flat_distance_to(player.global_position) <= enemy.detection_radius:
		machine.transition_to(&"Chase")
		return

	if _wandering:
		if enemy.move_along_path(0.45):
			_wandering = false
			_wander_timer = randf_range(2.0, 4.5)
		return

	enemy.stop_moving()
	_wander_timer -= delta
	if _wander_timer <= 0.0:
		enemy.set_nav_target(enemy.random_wander_point())
		_wandering = true
