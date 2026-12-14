class_name LootSpawner
extends Node3D
## 掉落生成：监听 EventBus.enemy_died → LootGenerator 掷骰 → 实例化 WorldLoot 并抛出。
## 同时处理玩家从背包 / 装备栏丢弃到地面的物品。

@export var world_loot_scene: PackedScene
@export var debug_drop_count: int = 8
@export var debug_magic_find: float = 400.0


func _ready() -> void:
	EventBus.enemy_died.connect(_on_enemy_died)
	EventBus.debug_loot_requested.connect(_on_debug_loot_requested)
	EventBus.item_dropped.connect(_on_item_dropped)


func _player() -> Node:
	return get_tree().get_first_node_in_group("player")


func _on_enemy_died(enemy: Node3D, world_position: Vector3, monster_level: int, is_champion: bool) -> void:
	var player := _player()
	var mf: float = player.stats.magic_find if player != null else 0.0
	var items := LootGenerator.roll_monster_drops(monster_level, mf, is_champion)
	# 头目额外掉落，且至少一件稀有以上
	var bonus: int = enemy.get("bonus_drop_rolls") if enemy != null and enemy.get("bonus_drop_rolls") != null else 0
	for i in bonus:
		var forced := ItemInstance.Rarity.RARE if i == 0 else -1
		var it := LootGenerator.generate_item(monster_level + 2, mf + 150.0, forced)
		if it != null:
			items.append(it)
	# 暗金特效：拾荒者直觉
	if player != null and player.equipment.has_tag("SCAVENGER_SENSE") and randf() < 0.10:
		var extra := LootGenerator.generate_item(monster_level, mf)
		if extra != null:
			items.append(extra)
	for item in items:
		spawn_loot(item, world_position)


func _on_debug_loot_requested(world_position: Vector3) -> void:
	for i in debug_drop_count:
		var item := LootGenerator.generate_item(8, debug_magic_find)
		if item != null:
			spawn_loot(item, world_position)


func _on_item_dropped(item: ItemInstance, world_position: Vector3) -> void:
	spawn_loot(item, world_position)


func spawn_loot(item: ItemInstance, origin: Vector3) -> void:
	var loot := world_loot_scene.instantiate() as WorldLoot
	loot.setup(item)
	add_child(loot)
	var angle := randf() * TAU
	var dist := randf_range(0.8, 2.2)
	var land := origin + Vector3(cos(angle), 0.0, sin(angle)) * dist
	# 吸附到导航网格，保证掉落物总能被走到
	var snapped := NavigationServer3D.map_get_closest_point(get_world_3d().navigation_map, land)
	land = snapped if snapped.y < 1.0 else Vector3(origin.x, 0.0, origin.z)
	land.y = 0.0
	loot.drop_from(origin + Vector3.UP * 1.0, land)
