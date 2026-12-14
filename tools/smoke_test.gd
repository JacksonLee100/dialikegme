extends Node
## 自动化冒烟测试：加载主场景 → 让玩家击杀敌人 → 验证掉落 → 拾取 → 打印掉落统计。
## 用法：godot --headless --path . res://tools/smoke_test.tscn

var main: Node
var kills := 0
var drops := 0
var picked: Array[ItemInstance] = []
var dmg_types := {}


func _ready() -> void:
	EventBus.enemy_died.connect(func(_e, _p, _l, _c) -> void: kills += 1)
	EventBus.loot_spawned.connect(func(_l) -> void: drops += 1)
	EventBus.item_picked_up.connect(func(i: ItemInstance) -> void: picked.append(i))
	EventBus.damage_dealt.connect(func(_p, _a, _c, on_player, t) -> void:
		if not on_player:
			dmg_types[t] = dmg_types.get(t, 0) + 1)
	_print_rarity_distribution()
	main = load("res://world/main.tscn").instantiate()
	add_child(main)
	get_tree().create_timer(60.0).timeout.connect(func() -> void: print("[FAIL] watchdog timeout"); get_tree().quit(1))
	var player: Player = main.get_node("Player")
	var enemies: Array[Node] = []
	for i in 300:
		await get_tree().physics_frame
		enemies = get_tree().get_nodes_in_group("enemies")
		if not enemies.is_empty():
			print("  enemies appeared after %d physics frames" % i)
			break
	if enemies.is_empty():
		print("[FAIL] no enemies spawned")
		get_tree().quit(1)
		return
	await _wait_frames(10)
	print("  player y after spawn = %.3f" % player.global_position.y)
	_check(enemies.size() > 0, "enemies spawned: %d" % enemies.size())
	var nav_path := NavigationServer3D.map_get_path(player.get_world_3d().navigation_map, Vector3.ZERO, Vector3(20, 0, 20), true)
	_check(nav_path.size() > 1, "navmesh path found (%d points)" % nav_path.size())

	# 1) 让一个敌人站在附近并命令玩家攻击（走入射程 → 挥砍）
	var target: Enemy = enemies[0]
	target.global_position = player.global_position + Vector3(4, 0, 0)
	target.reset_physics_interpolation()
	player._set_attack_target(target)
	for i in 600:
		await get_tree().physics_frame
		if i % 40 == 0:
			print("  t=%d cmd=%d pos=%s tpos=%s dist=%.2f thp=%.0f php=%.0f swing=%s cd=%.2f navfin=%s vel=%s" % [i, player.command, player.global_position, target.global_position if is_instance_valid(target) else Vector3.ZERO, player._flat_distance(target.global_position) if is_instance_valid(target) else -1.0, target.health.current_health if is_instance_valid(target) else -1.0, player.health.current_health, player.is_swinging, player.attack_cooldown, player.nav_agent.is_navigation_finished(), player.velocity])
		if kills > 0:
			break
	_check(kills > 0, "player killed an enemy (kills=%d, player hp=%.0f)" % [kills, player.health.current_health])

	# 2) 调试掉落 + 点击铭牌拾取
	EventBus.debug_loot_requested.emit(player.global_position)
	await _wait_frames(60)
	var loots := get_tree().get_nodes_in_group("loot")
	_check(loots.size() > 0, "loot on ground: %d (spawned total %d)" % [loots.size(), drops])
	var first: WorldLoot = loots[0]
	_check(first.is_landed, "loot landed with tween")
	EventBus.loot_pickup_requested.emit(first)
	for i in 400:
		await get_tree().physics_frame
		if not picked.is_empty():
			break
	_check(not picked.is_empty(), "picked up via label request")
	for item in picked:
		print("  picked: ", item.to_plain_text().replace("\n", " | "))

	# 3) 铭牌层是否为掉落物创建了按钮
	var label_layer: LootLabelLayer = main.get_node("HUD/LootLabelLayer")
	_check(label_layer._labels.size() == get_tree().get_nodes_in_group("loot").size(), "label count matches loot (%d)" % label_layer._labels.size())

	# 4) 状态机：拉开距离后应进入 Chase
	var e2: Enemy = null
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.is_alive():
			e2 = e
			break
	if e2:
		e2.global_position = player.global_position + Vector3(6, 0, 6)
		e2.reset_physics_interpolation()
		await _wait_frames(20)
		_check(e2.state_machine.current_state_name() in [&"Chase", &"Attack"], "enemy FSM state: %s" % e2.state_machine.current_state_name())

	await _gear_tests(player)
	print("SMOKE TEST DONE")
	get_tree().quit()


func _print_rarity_distribution() -> void:
	var counts := [0, 0, 0, 0]
	for i in 2000:
		var it := LootGenerator.generate_item(5, 100.0)
		counts[it.rarity] += 1
		if it.rarity == ItemInstance.Rarity.RARE and it.affixes.size() < 3:
			push_error("rare with <3 affixes: %s" % it.display_name)
	print("rarity distribution (ilvl5, MF100, n=2000): normal=%d magic=%d rare=%d unique=%d" % counts)
	for r in [1, 2, 3]:
		print("  sample: ", LootGenerator.generate_item(6, 0.0, r).to_plain_text().replace("\n", " | "))


func _wait_frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _check(ok: bool, msg: String) -> void:
	print(("[PASS] " if ok else "[FAIL] ") + msg)


# ------------------------------------------------------------------
# 装备实用性测试
# ------------------------------------------------------------------

var _used: Array = []

func _fresh_enemy(player: Player, offset: Vector3) -> Enemy:
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.is_alive() and not e.is_boss and not _used.has(e):
			_used.append(e)
			e.global_position = player.global_position + offset
			e.reset_physics_interpolation()
			e.knockback = Vector3.ZERO
			e.health.setup(400.0) # 足够耐打，便于观察多次命中
			return e
	return null


func _give(player: Player, base_id: StringName, rarity: int = 0) -> ItemInstance:
	var it := LootGenerator.create_item(base_id, rarity, 8)
	player.inventory.auto_insert(it)
	EventBus.equip_requested.emit(it, -1)
	await _wait_frames(2)
	return it


func _keep_player_alive(player: Player) -> void:
	player.health.setup(player.stats.max_life * 50.0)


func _gear_tests(player: Player) -> void:
	print("--- gear tests ---")
	var eq := player.equipment
	_check(eq.weapon() != null and eq.weapon().base.id == &"crowbar", "starting weapon = crowbar")
	var melee_range := eq.stats.attack_range

	# 1) 脉冲枪：远程 + EMP 连锁
	await _give(player, &"pulse_rifle", ItemInstance.Rarity.RARE)
	_check(player.is_ranged() and eq.stats.attack_range > melee_range + 5.0, "pulse rifle equipped -> ranged, range %.1f (was %.1f)" % [eq.stats.attack_range, melee_range])
	_check(player._muzzle != null, "rifle model has muzzle socket in hand")
	var old_weapon_in_bag := player.inventory.get_items().any(func(i: ItemInstance) -> bool: return i.base.id == &"crowbar")
	_check(old_weapon_in_bag, "swapped crowbar went back to inventory")
	_keep_player_alive(player)
	var a := _fresh_enemy(player, Vector3(7, 0, 0))
	_fresh_enemy(player, Vector3(8.5, 0, 1.2))
	dmg_types.clear()
	var start_pos := player.global_position
	player._set_attack_target(a)
	await _wait_frames(240)
	_check(dmg_types.get(&"physical", 0) + dmg_types.get(&"radiation", 0) > 0, "ranged projectiles hit (%s)" % str(dmg_types))
	_check(dmg_types.get(&"emp", 0) > 0, "EMP_CHAIN arcs to nearby enemy")
	_check(player.global_position.distance_to(start_pos) < 1.0, "fired from range without walking up (player moved %.2f m)" % player.global_position.distance_to(start_pos))

	# 2) 铝热喷火管钳：灼烧
	await _give(player, &"thermite_wrench")
	_keep_player_alive(player)
	var b := _fresh_enemy(player, Vector3(1.6, 0, 0))
	dmg_types.clear()
	player._set_attack_target(b)
	await _wait_frames(150)
	_check(not player.is_ranged(), "wrench equipped -> melee")
	_check(dmg_types.get(&"fire", 0) > 0, "THERMITE_BURN fire DoT ticks (%s)" % str(dmg_types))

	# 3) 胸甲：护甲 + 外观
	var armor_before := eq.stats.armor
	var mitig_before := eq.stats.get_damage_reduction()
	await _give(player, &"relic_exo", ItemInstance.Rarity.MAGIC)
	_check(eq.stats.armor > armor_before + 30, "relic exoskeleton armor %d -> %d (reduction %.0f%% -> %.0f%%)" % [armor_before, eq.stats.armor, mitig_before * 100, eq.stats.get_damage_reduction() * 100])
	_check(player.armor_socket.get_child_count() == 1 and not player.coat_group.visible, "chest armor model worn, coat hidden")
	await _give(player, &"riot_helmet")
	_check(player.helmet_socket.get_child_count() == 1 and not player.hood_group.visible, "helmet model worn, hood hidden")
	var test_attack := AttackData.new(100.0, false, null)
	test_attack.radiation_ratio = 0.6
	var resist_before := eq.stats.mitigate(test_attack)
	await _give(player, &"scrap_hazmat") # 固有 +15% 辐射抗性（替换圣盾甲）
	_check(eq.stats.radiation_resist >= 15.0, "hazmat implicit radiation resist = %d%%" % eq.stats.radiation_resist)

	# 4) 暗金：灰烬圣徒防化服 辐射光环
	var ash := LootGenerator.generate_item(5, 0.0, ItemInstance.Rarity.UNIQUE)
	for i in 50:
		if ash.unique_ref != null and ash.unique_ref.id == &"u_ash_saint_suit":
			break
		ash = LootGenerator.generate_item(5, 0.0, ItemInstance.Rarity.UNIQUE)
	player.inventory.auto_insert(ash)
	EventBus.equip_requested.emit(ash, -1)
	await _wait_frames(2)
	_check(eq.has_tag("RADIATION_AURA"), "unique tag active: RADIATION_AURA")
	_keep_player_alive(player)
	player.command = Player.Command.NONE
	_fresh_enemy(player, Vector3(2.0, 0, 0))
	dmg_types.clear()
	await _wait_frames(150)
	_check(dmg_types.get(&"radiation", 0) > 0, "radiation aura burns nearby enemies (%s)" % str(dmg_types))

	# 5) 卸下 / 丢弃
	var helm := eq.get_item(EquipmentComponent.EquipSlot.HELMET)
	EventBus.unequip_requested.emit(EquipmentComponent.EquipSlot.HELMET)
	await _wait_frames(1)
	_check(player.inventory.has_item(helm) and player.hood_group.visible, "unequip helmet -> inventory, hood visible again")
	var loot_before := get_tree().get_nodes_in_group("loot").size()
	EventBus.drop_item_requested.emit(helm)
	await _wait_frames(5)
	_check(get_tree().get_nodes_in_group("loot").size() == loot_before + 1 and not player.inventory.has_item(helm), "drop from inventory -> world loot")

	# 6) 精英头目
	var spawner: EnemySpawner = main.get_node("EnemySpawner")
	spawner.min_distance_from_player = 0.0
	var boss: Enemy = spawner.spawn_boss()
	_check(boss != null and boss.is_boss, "boss spawned: %s, life %d" % [boss.display_name if boss else "-", boss.health.max_health if boss else 0])
	await _wait_frames(5)
	var drops_before := drops
	boss.hitbox.receive_hit(AttackData.new(99999.0, false, player))
	await _wait_frames(30)
	_check(drops - drops_before >= 4, "boss dropped %d items" % (drops - drops_before))
