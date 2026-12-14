extends EnemyState
## Dead：终态。关闭碰撞，发射死亡信号（掉落系统经 EventBus 响应），播放倒地动画后销毁。


func enter(_msg: Dictionary = {}) -> void:
	enemy.stop_moving()
	EventBus.enemy_died.emit(enemy, enemy.global_position, enemy.stats.level, enemy.is_champion)
	enemy.play_death()


func physics_update(_delta: float) -> void:
	enemy.stop_moving()
