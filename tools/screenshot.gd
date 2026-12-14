extends Node
## 渲染截图工具：godot --path . res://tools/screenshot.tscn -- <输出目录>
## 生成 3 张图：战斗场景 / 掉落铭牌 / 装备背包界面
func _ready() -> void:
	var out_dir := "user://"
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	var main = load("res://world/main.tscn").instantiate()
	add_child(main)
	var player: Player = main.get_node("Player")
	for i in 40:
		await get_tree().process_frame
	# 穿上概念图中的装备：圣盾动力甲 + 防暴头盔 + 脉冲枪
	for spec in [[&"relic_exo", 3], [&"riot_helmet", 2], [&"pulse_rifle", 2], [&"riot_shield", 1], [&"rad_ring", 1]]:
		var it := LootGenerator.create_item(spec[0], spec[1], 8)
		player.inventory.auto_insert(it)
		EventBus.equip_requested.emit(it, -1)
	for spec in [[&"thermite_wrench", 3], [&"scrap_rifle", 2], [&"scrap_hazmat", 1], [&"gas_mask_hood", 0], [&"tactical_chip", 3]]:
		player.inventory.auto_insert(LootGenerator.create_item(spec[0], spec[1], 8))
	player.health.setup(player.stats.max_life * 20.0)
	var spawner: EnemySpawner = main.get_node("EnemySpawner")
	spawner.min_distance_from_player = 0.0
	var boss: Enemy = spawner.spawn_boss()
	if boss:
		boss.global_position = player.global_position + Vector3(-4.5, 0, 2.0)
		boss.reset_physics_interpolation()
	var n := 0
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.is_alive() and not e.is_boss and n < 3:
			e.global_position = player.global_position + Vector3(3.0 + n * 1.2, 0, -1.5 + n * 1.5)
			e.reset_physics_interpolation()
			n += 1
	EventBus.debug_loot_requested.emit(player.global_position + Vector3(1.5, 0, 3.5))
	if boss:
		player._set_attack_target(boss)
	for i in 70:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out_dir.path_join("shot_plain.png"))
	main.get_node("HUD/LootLabelLayer").always_show = true
	for i in 10:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out_dir.path_join("shot_labels.png"))
	main.get_node("HUD/LootLabelLayer").always_show = false
	var inv: InventoryPanel = null
	for c in main.get_node("HUD").get_children():
		if c is InventoryPanel:
			inv = c
	inv.visible = true
	# 悬停背包中的步枪，触发对比框
	for i in 60:
		await get_tree().process_frame
	var rifle: ItemInstance = null
	for it in player.inventory.get_items():
		if it.base.id == &"scrap_rifle":
			rifle = it
	if rifle:
		inv.tooltip.show_item(rifle, player.equipment.weapon(), false)
		inv.tooltip.global_position = Vector2(330, 160)
		inv.tooltip.set_process(false)
	for i in 5:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out_dir.path_join("shot_inventory.png"))
	get_tree().quit()
