extends Node3D
## 主场景：构建关卡 → 等待导航同步 → 开始刷怪。

@onready var level: LevelBuilder = $NavigationRegion3D
@onready var spawner: EnemySpawner = $EnemySpawner
@onready var moon_light: DirectionalLight3D = $MoonLight
@onready var player: Player = $Player


func _ready() -> void:
	moon_light.rotation_degrees = Vector3(-58.0, 30.0, 0.0)
	level.level_ready.connect(_on_level_ready, CONNECT_ONE_SHOT)
	level.build_and_bake()


func _on_level_ready() -> void:
	# 新烘焙的网格要等 NavigationServer 完成一次地图同步后才可查询
	var map := get_world_3d().navigation_map
	for i in 240:
		await get_tree().physics_frame
		if NavigationServer3D.map_get_iteration_id(map) > 0 and NavigationServer3D.map_get_random_point(map, 1, false) != Vector3.ZERO:
			break
	spawner.start()
	EventBus.hud_message.emit("废墟下水道 —— 小心酸液沟渠", Color(0.55, 1.0, 0.4))


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("debug_loot"):
		EventBus.debug_loot_requested.emit(player.global_position)
		EventBus.hud_message.emit("[调试] 高 MF 掉落一批装备", Color(1.0, 0.8, 0.3))
	elif event.is_action_pressed("debug_boss"):
		spawner.spawn_boss()
