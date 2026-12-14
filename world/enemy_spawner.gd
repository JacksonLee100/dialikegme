class_name EnemySpawner
extends Node3D
## 敌人刷新器：在导航网格上随机点刷怪，维持场上数量；击杀数累积提升区域等级。
## 每 boss_every_kills 次击杀唤醒一台精英头目“清道夫-IV型”。

@export var crawler_scene: PackedScene
@export var mutant_scene: PackedScene
@export var mech_scene: PackedScene
@export var max_alive: int = 11
@export var respawn_interval: float = 4.0
@export var min_distance_from_player: float = 13.0
@export var mutant_chance: float = 0.28
@export var champion_chance: float = 0.12
@export var kills_per_area_level: int = 12
@export var boss_every_kills: int = 15

var area_level: int = 1
var kills: int = 0
var _active: bool = false
var _timer: float = 0.0
var _boss: Node3D = null


func _ready() -> void:
	EventBus.enemy_died.connect(_on_enemy_died)


func start() -> void:
	_active = true
	for i in max_alive:
		_spawn_one(crawler_scene if randf() > mutant_chance else mutant_scene)
	EventBus.area_level_changed.emit(area_level)


func _process(delta: float) -> void:
	if not _active:
		return
	_timer -= delta
	if _timer > 0.0:
		return
	_timer = respawn_interval
	var alive := get_tree().get_nodes_in_group("enemies").filter(func(e: Node) -> bool: return e.is_alive()).size()
	if alive < max_alive:
		_spawn_one(crawler_scene if randf() > mutant_chance else mutant_scene)


func _random_spawn_point() -> Variant:
	var map := get_world_3d().navigation_map
	var player := get_tree().get_first_node_in_group("player") as Node3D
	for attempt in 30:
		var candidate := NavigationServer3D.map_get_random_point(map, 1, true)
		if candidate == Vector3.ZERO or candidate.y > 1.0: # 地图未就绪 / 非地面层
			continue
		if player == null or candidate.distance_to(player.global_position) >= min_distance_from_player:
			return candidate
	return null


func _spawn_one(scene: PackedScene, force_champion: bool = false) -> Enemy:
	var pos: Variant = _random_spawn_point()
	if pos == null:
		return null
	var enemy := scene.instantiate() as Enemy
	enemy.monster_level_override = area_level + (2 if scene == mutant_scene else 0) + (3 if scene == mech_scene else 0)
	if not enemy.is_boss:
		enemy.is_champion = force_champion or randf() < champion_chance
	enemy.position = pos
	add_child(enemy)
	return enemy


func spawn_boss() -> Node3D:
	if is_instance_valid(_boss) and _boss.is_alive():
		return _boss
	_boss = _spawn_one(mech_scene)
	if _boss != null:
		EventBus.boss_spawned.emit(_boss)
		EventBus.hud_message.emit("失控排污机甲“清道夫-IV型”苏醒了！", Color(1.0, 0.55, 0.14))
	return _boss


func _on_enemy_died(_enemy: Node3D, _pos: Vector3, _lvl: int, _champion: bool) -> void:
	kills += 1
	EventBus.kill_count_changed.emit(kills)
	if kills % kills_per_area_level == 0:
		area_level += 1
		EventBus.area_level_changed.emit(area_level)
		EventBus.hud_message.emit("危险等级提升至 %d —— 变异体更强了" % area_level, Color(1.0, 0.45, 0.2))
	if mech_scene != null and kills % boss_every_kills == 0:
		spawn_boss()
