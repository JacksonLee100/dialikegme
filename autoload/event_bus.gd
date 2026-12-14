extends Node
## 全局事件总线（Autoload: EventBus）
## 跨系统通信一律经由此处中转：战斗逻辑 → UI / 掉落 / 特效，互不持有引用。

# ---- 战斗 ----
signal enemy_died(enemy: Node3D, world_position: Vector3, monster_level: int, is_champion: bool)
signal damage_dealt(world_position: Vector3, amount: int, is_crit: bool, on_player: bool, damage_type: StringName)
signal hover_target_changed(target: Node3D)

# ---- 玩家状态 ----
signal player_stats_changed(life: float, max_life: float, energy: float, max_energy: float)
signal player_died
signal player_respawned

# ---- 掉落 / 拾取 ----
signal loot_spawned(loot: Node3D)
signal loot_pickup_requested(loot: Node3D)
signal item_picked_up(item: ItemInstance)
signal debug_loot_requested(world_position: Vector3)
signal item_dropped(item: ItemInstance, world_position: Vector3)

# ---- 背包 / 装备（UI → 玩家请求；玩家 → UI 数据绑定）----
signal player_gear_ready(inventory: InventoryGrid, equipment: EquipmentComponent)
signal equip_requested(item: ItemInstance, slot: int)
signal unequip_requested(slot: int)
signal drop_item_requested(item: ItemInstance)
signal boss_spawned(boss: Node3D)

# ---- 世界 / UI ----
signal area_level_changed(level: int)
signal kill_count_changed(kills: int)
signal hud_message(text: String, color: Color)
