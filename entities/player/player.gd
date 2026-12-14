class_name Player
extends CharacterBody3D
## 玩家控制器（废土机械师）：
##  · 点击寻路 / 点击敌人追击攻击 / Shift 原地强制攻击 / 点击掉落物拾取进背包
##  · 装备决定属性与手感：近战武器挥砍，远程武器发射弹丸，胸甲/头盔/盾牌直接显示在角色模型上

const LAYER_GROUND := 1 << 0  # Layer 1 地面
const LAYER_ENEMY := 1 << 1   # Layer 2 敌人
const LAYER_LOOT := 1 << 2    # Layer 3 掉落物
const LAYER_PLAYER := 1 << 3  # Layer 4 玩家
const LAYER_OBSTACLE := 1 << 4 # Layer 5 障碍
const CLICK_MASK := LAYER_GROUND | LAYER_ENEMY | LAYER_LOOT
const RAY_LENGTH := 1000.0

enum Command { NONE, MOVE, ATTACK_TARGET, PICKUP, FORCE_ATTACK }

## 开局装备（基底 id）：主手撬棍 + 军靴；背包里放一把拼装手枪，方便体验远程切换
const STARTING_EQUIPPED: Array[StringName] = [&"crowbar", &"combat_boots"]
const STARTING_BAG: Array[StringName] = [&"scrap_pistol"]

@export var base_stats: CharacterStats
@export var rotation_speed: float = 14.0
@export var pickup_range: float = 1.3
@export var hold_repath_interval: float = 0.1
@export var hover_check_interval: float = 0.08
@export var respawn_delay: float = 3.0
@export var force_attack_arc_degrees: float = 110.0

@onready var nav_agent: NavigationAgent3D = $NavigationAgent3D
@onready var health: HealthComponent = $HealthComponent
@onready var hitbox: HitboxComponent = $HitboxComponent
@onready var hit_flash: HitFlashComponent = $HitFlashComponent
@onready var equipment: EquipmentComponent = $EquipmentComponent
@onready var combat_effects: CombatEffects = $CombatEffects
@onready var visual: Node3D = $Visual
@onready var rig: Node3D = $Visual/TechPriest
@onready var move_marker: MeshInstance3D = $MoveMarker

# 角色模型挂点（tech_priest.tscn 中的唯一名称节点）
@onready var weapon_pivot: Node3D = rig.get_node("%WeaponPivot")
@onready var weapon_socket: Node3D = rig.get_node("%WeaponSocket")
@onready var arm_left: Node3D = rig.get_node("%ArmL")
@onready var shield_socket: Node3D = rig.get_node("%ShieldSocket")
@onready var armor_socket: Node3D = rig.get_node("%ArmorSocket")
@onready var helmet_socket: Node3D = rig.get_node("%HelmetSocket")
@onready var coat_group: Node3D = rig.get_node("%Coat")
@onready var hood_group: Node3D = rig.get_node("%Hood")

var stats: CharacterStats
var inventory := InventoryGrid.new(10, 4)
var command: Command = Command.NONE
var attack_target: Node3D = null
var pickup_target: Node3D = null
var force_attack_point: Vector3 = Vector3.ZERO
var face_direction: Vector3 = Vector3.FORWARD
var energy: float = 0.0
var attack_cooldown: float = 0.0
var is_swinging: bool = false
var is_dead: bool = false
var hold_mode: Command = Command.NONE
var hovered_enemy: Node3D = null

var _hold_timer: float = 0.0
var _hover_timer: float = 0.0
var _spawn_position: Vector3
var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _weapon_rest_x: float = -60.0
var _muzzle: Node3D = null


func _ready() -> void:
	_spawn_position = global_position
	equipment.stats_recalculated.connect(_on_stats_recalculated)
	equipment.equipment_changed.connect(func(_slot: int, _item: ItemInstance) -> void: _refresh_gear_visuals())
	equipment.setup(base_stats.duplicate())
	health.setup(stats.max_life)
	energy = stats.max_energy
	health.died.connect(_on_died)

	EventBus.loot_pickup_requested.connect(_on_loot_pickup_requested)
	EventBus.equip_requested.connect(_on_equip_requested)
	EventBus.unequip_requested.connect(_on_unequip_requested)
	EventBus.drop_item_requested.connect(_on_drop_item_requested)
	move_marker.visible = false
	_give_starting_gear.call_deferred()


func _give_starting_gear() -> void:
	for id in STARTING_EQUIPPED:
		var item := LootGenerator.create_item(id)
		if item != null:
			equipment.equip(item)
	for id in STARTING_BAG:
		var bag_item := LootGenerator.create_item(id)
		if bag_item != null:
			inventory.auto_insert(bag_item)
	health.setup(stats.max_life)
	EventBus.player_gear_ready.emit(inventory, equipment)


# ------------------------------------------------------------------
# 装备 → 属性 / 外观
# ------------------------------------------------------------------

func _on_stats_recalculated(new_stats: CharacterStats) -> void:
	stats = new_stats
	hitbox.stats = stats
	if health.max_health > 0.0 and is_inside_tree():
		health.set_max_health(stats.max_life)
	energy = minf(energy, stats.max_energy)


func _clear(node: Node) -> void:
	for c in node.get_children():
		node.remove_child(c)
		c.queue_free()


func _refresh_gear_visuals() -> void:
	# 主手武器
	_clear(weapon_socket)
	_muzzle = null
	var w := equipment.weapon()
	var ranged := w != null and w.base.is_ranged()
	if w != null and w.base.model_scene != null:
		var model := w.base.model_scene.instantiate() as Node3D
		weapon_socket.add_child(model)
		_muzzle = model.get_node_or_null("%Muzzle")
	weapon_socket.rotation_degrees = Vector3.ZERO if ranged else Vector3(90, 0, 0)
	_weapon_rest_x = 0.0 if ranged else -60.0
	weapon_pivot.rotation_degrees = Vector3(_weapon_rest_x, 0, 0)
	arm_left.rotation_degrees = Vector3(-8, -28, 0) if ranged else Vector3(-65, 0, 0)
	# 副手 / 胸甲 / 头盔 —— 直接穿在模型上
	_attach_wearable(shield_socket, equipment.get_item(EquipmentComponent.EquipSlot.OFF_HAND))
	var chest := _attach_wearable(armor_socket, equipment.get_item(EquipmentComponent.EquipSlot.CHEST))
	var helm := _attach_wearable(helmet_socket, equipment.get_item(EquipmentComponent.EquipSlot.HELMET))
	coat_group.visible = not chest
	hood_group.visible = not helm
	hit_flash.refresh_meshes()


func _attach_wearable(socket: Node3D, item: ItemInstance) -> bool:
	_clear(socket)
	if item == null or not item.base.wearable_visual or item.base.model_scene == null:
		return false
	socket.add_child(item.base.model_scene.instantiate())
	return true


# ------------------------------------------------------------------
# 背包 / 装备请求（来自 UI，经 EventBus）
# ------------------------------------------------------------------

func _on_equip_requested(item: ItemInstance, slot: int) -> void:
	if is_dead or not inventory.has_item(item):
		return
	if slot < 0:
		slot = equipment.default_slot_for(item)
	if not equipment.can_equip(item, slot):
		EventBus.hud_message.emit("该物品不能装备在这个部位", Color(0.9, 0.4, 0.3))
		return
	var old_pos := inventory.get_position_of(item)
	inventory.remove_item(item)
	var previous := equipment.equip(item, slot)
	if previous != null:
		if not inventory.place_item(previous, old_pos) and not inventory.auto_insert(previous):
			EventBus.item_dropped.emit(previous, global_position)


func _on_unequip_requested(slot: int) -> void:
	var item := equipment.get_item(slot)
	if is_dead or item == null:
		return
	if not inventory.has_room_for(item):
		EventBus.hud_message.emit("背包空间不足", Color(0.9, 0.4, 0.3))
		return
	equipment.unequip(slot)
	inventory.auto_insert(item)


func _on_drop_item_requested(item: ItemInstance) -> void:
	if is_dead:
		return
	if inventory.has_item(item):
		inventory.remove_item(item)
	else:
		var slot := equipment.find_slot_of(item)
		if slot < 0:
			return
		equipment.unequip(slot)
	EventBus.item_dropped.emit(item, global_position)


func _try_pickup(loot: Node3D) -> void:
	var item: ItemInstance = loot.item
	if equipment.has_free_slot_for(item):
		equipment.equip(item) # 空槽位自动穿戴
	elif not inventory.auto_insert(item):
		EventBus.hud_message.emit("背包空间不足：" + item.display_name, Color(0.9, 0.4, 0.3))
		return
	loot.collect()


# ------------------------------------------------------------------
# 输入
# ------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if is_dead:
		return
	if event.is_action_pressed("move_attack"):
		_handle_primary_click(get_viewport().get_mouse_position())
		get_viewport().set_input_as_handled()
	elif event.is_action_released("move_attack"):
		hold_mode = Command.NONE
		if command == Command.FORCE_ATTACK:
			command = Command.NONE


func _handle_primary_click(screen_pos: Vector2) -> void:
	_hold_timer = hold_repath_interval
	if Input.is_action_pressed("force_stand"):
		var ground := _raycast(screen_pos, LAYER_GROUND)
		if not ground.is_empty():
			_set_force_attack(ground.position)
			hold_mode = Command.FORCE_ATTACK
		return
	var hit := _raycast(screen_pos, CLICK_MASK)
	if hit.is_empty():
		return
	var collider: CollisionObject3D = hit.collider
	var layer := collider.collision_layer
	if (layer & LAYER_ENEMY) and _is_valid_enemy(collider):
		_set_attack_target(collider)
		hold_mode = Command.ATTACK_TARGET
	elif layer & LAYER_LOOT:
		_set_pickup_target(collider)
		hold_mode = Command.NONE
	else:
		_set_move_target(hit.position, true)
		hold_mode = Command.MOVE


## 物理空间射线检测：按碰撞层掩码区分地面 / 敌人 / 掉落物
func _raycast(screen_pos: Vector2, mask: int) -> Dictionary:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return {}
	var from := cam.project_ray_origin(screen_pos)
	var to := from + cam.project_ray_normal(screen_pos) * RAY_LENGTH
	var query := PhysicsRayQueryParameters3D.create(from, to, mask, [get_rid()])
	query.collide_with_areas = (mask & LAYER_LOOT) != 0
	query.collide_with_bodies = true
	return get_world_3d().direct_space_state.intersect_ray(query)


func _process_held_input(delta: float) -> void:
	if hold_mode == Command.NONE or not Input.is_action_pressed("move_attack"):
		return
	_hold_timer -= delta
	if _hold_timer > 0.0:
		return
	_hold_timer = hold_repath_interval
	var mouse := get_viewport().get_mouse_position()
	match hold_mode:
		Command.MOVE, Command.FORCE_ATTACK:
			var ground := _raycast(mouse, LAYER_GROUND)
			if ground.is_empty():
				return
			if Input.is_action_pressed("force_stand"):
				_set_force_attack(ground.position)
				hold_mode = Command.FORCE_ATTACK
			else:
				_set_move_target(ground.position, false)
				hold_mode = Command.MOVE
		_:
			pass


func _update_hover(delta: float) -> void:
	_hover_timer -= delta
	if _hover_timer > 0.0:
		return
	_hover_timer = hover_check_interval
	var new_hover: Node3D = null
	var hit := _raycast(get_viewport().get_mouse_position(), LAYER_ENEMY)
	if not hit.is_empty() and _is_valid_enemy(hit.collider):
		new_hover = hit.collider
	if new_hover != hovered_enemy:
		hovered_enemy = new_hover
		EventBus.hover_target_changed.emit(hovered_enemy)


# ------------------------------------------------------------------
# 指令
# ------------------------------------------------------------------

func _set_move_target(pos: Vector3, show_marker: bool) -> void:
	command = Command.MOVE
	attack_target = null
	pickup_target = null
	nav_agent.target_position = pos
	if show_marker:
		move_marker.global_position = nav_agent.target_position + Vector3.UP * 0.05
		move_marker.visible = true
		move_marker.scale = Vector3.ONE * 1.4
		var tw := create_tween()
		tw.tween_property(move_marker, "scale", Vector3.ONE * 0.6, 0.35)
		tw.tween_callback(func() -> void: move_marker.visible = false)


func _set_attack_target(enemy: Node3D) -> void:
	command = Command.ATTACK_TARGET
	attack_target = enemy
	pickup_target = null


func _set_pickup_target(loot: Node3D) -> void:
	command = Command.PICKUP
	pickup_target = loot
	attack_target = null
	nav_agent.target_position = loot.global_position


func _set_force_attack(point: Vector3) -> void:
	command = Command.FORCE_ATTACK
	attack_target = null
	pickup_target = null
	force_attack_point = point


func _on_loot_pickup_requested(loot: Node3D) -> void:
	if is_dead or not is_instance_valid(loot):
		return
	_set_pickup_target(loot)


# ------------------------------------------------------------------
# 物理帧
# ------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if is_on_floor():
		velocity.y = 0.0
	else:
		velocity.y -= _gravity * delta
	attack_cooldown = maxf(attack_cooldown - delta, 0.0)

	if is_dead:
		_stop_horizontal()
		move_and_slide()
		return

	_regenerate(delta)
	_update_hover(delta)
	_process_held_input(delta)

	match command:
		Command.MOVE:
			if _move_along_path():
				command = Command.NONE
		Command.ATTACK_TARGET:
			_process_attack_target()
		Command.PICKUP:
			_process_pickup()
		Command.FORCE_ATTACK:
			_stop_horizontal()
			_face_point(force_attack_point)
			if attack_cooldown <= 0.0 and not is_swinging:
				_attack(null, force_attack_point)
		_:
			_stop_horizontal()

	var yaw := atan2(-face_direction.x, -face_direction.z)
	visual.rotation.y = lerp_angle(visual.rotation.y, yaw, 1.0 - exp(-rotation_speed * delta))
	move_and_slide()


func _move_along_path() -> bool:
	if nav_agent.is_navigation_finished():
		_stop_horizontal()
		return true
	var next := nav_agent.get_next_path_position()
	var dir := next - global_position
	dir.y = 0.0
	if dir.length_squared() < 0.0001:
		_stop_horizontal()
		return false
	dir = dir.normalized()
	velocity.x = dir.x * stats.move_speed
	velocity.z = dir.z * stats.move_speed
	face_direction = dir
	return false


func is_ranged() -> bool:
	var w := equipment.weapon()
	return w != null and w.base.is_ranged()


func _attack_reach(target: Node3D) -> float:
	var radius: float = target.get("body_radius") if target.get("body_radius") != null else 0.4
	return stats.attack_range + (0.0 if is_ranged() else 0.15) + radius


func _process_attack_target() -> void:
	if not _is_valid_enemy(attack_target):
		attack_target = null
		command = Command.NONE
		_stop_horizontal()
		return
	var in_range := _flat_distance(attack_target.global_position) <= _attack_reach(attack_target)
	if in_range and is_ranged() and not _has_line_of_sight(attack_target):
		in_range = false
	if in_range:
		_stop_horizontal()
		_face_point(attack_target.global_position)
		if attack_cooldown <= 0.0 and not is_swinging:
			_attack(attack_target, attack_target.global_position)
	elif not is_swinging:
		if nav_agent.target_position.distance_to(attack_target.global_position) > 0.3:
			nav_agent.target_position = attack_target.global_position
		_move_along_path()
	else:
		_stop_horizontal()


func _has_line_of_sight(target: Node3D) -> bool:
	var from := global_position + Vector3.UP * 1.3
	var to := target.global_position + Vector3.UP * 0.8
	var q := PhysicsRayQueryParameters3D.create(from, to, LAYER_OBSTACLE)
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _process_pickup() -> void:
	if not is_instance_valid(pickup_target):
		pickup_target = null
		command = Command.NONE
		return
	if _flat_distance(pickup_target.global_position) <= pickup_range:
		_stop_horizontal()
		var loot := pickup_target
		pickup_target = null
		command = Command.NONE
		_try_pickup(loot)
	else:
		_move_along_path()


# ------------------------------------------------------------------
# 战斗：近战挥砍 / 远程射击
# ------------------------------------------------------------------

## target 为 null 时是强制攻击（朝 aim_point 方向）
func _attack(target: Node3D, aim_point: Vector3) -> void:
	is_swinging = true
	attack_cooldown = 1.0 / maxf(stats.attack_speed, 0.1)
	if is_ranged():
		_fire(target, aim_point)
	else:
		_swing(target)


func _swing(target: Node3D) -> void:
	var swing_time := maxf(attack_cooldown * 0.85, 0.25)
	var tw := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tw.tween_property(weapon_pivot, "rotation_degrees:x", 40.0, swing_time * 0.35).set_trans(Tween.TRANS_SINE)
	tw.tween_property(weapon_pivot, "rotation_degrees:x", -110.0, swing_time * 0.2).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	if target != null:
		tw.tween_callback(func() -> void: _on_melee_impact(target))
	else:
		tw.tween_callback(_on_force_melee_impact)
	tw.tween_property(weapon_pivot, "rotation_degrees:x", _weapon_rest_x, swing_time * 0.45).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func() -> void: is_swinging = false)


func _fire(target: Node3D, aim_point: Vector3) -> void:
	var w := equipment.weapon()
	var tw := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tw.tween_interval(0.06)
	tw.tween_callback(func() -> void:
		if is_dead:
			return
		var origin := _muzzle.global_position if is_instance_valid(_muzzle) else global_position + Vector3.UP * 1.4
		var goal := (target.global_position + Vector3.UP * _aim_height(target)) if _is_valid_enemy(target) else aim_point + Vector3.UP * 0.6
		var dir := goal - origin
		dir.y = clampf(dir.y, -0.3 * dir.length(), 0.3 * dir.length())
		var pierce := 1 if w.base.traits.has("PIERCE") else 0
		Projectile.spawn(self, origin, dir, w.base.projectile_speed, stats.attack_range + 3.0, w.base.projectile_color, pierce, _on_projectile_hit)
		Vfx.flash(self, origin, w.base.projectile_color))
	tw.tween_property(weapon_pivot, "rotation_degrees:x", 14.0, 0.05)
	tw.tween_property(weapon_pivot, "rotation_degrees:x", _weapon_rest_x, maxf(attack_cooldown * 0.5, 0.1))
	tw.tween_callback(func() -> void: is_swinging = false)


## 瞄准目标身体中心（爬虫很矮，机甲很高）
func _aim_height(target: Node3D) -> float:
	var h: Variant = target.get("body_height")
	var s: Variant = target.get("visual_scale")
	if h == null:
		return 0.8
	return float(h) * (float(s) if s != null else 1.0) * 0.5


func _on_melee_impact(target: Node3D) -> void:
	if is_dead or not _is_valid_enemy(target):
		return
	if _flat_distance(target.global_position) <= _attack_reach(target) + 0.8:
		_deal_damage_to(target, 2.5)


func _on_force_melee_impact() -> void:
	if is_dead:
		return
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if not _is_valid_enemy(enemy):
			continue
		var to: Vector3 = enemy.global_position - global_position
		to.y = 0.0
		if to.length() > _attack_reach(enemy) + 0.3:
			continue
		if to.length() > 0.05 and rad_to_deg(face_direction.angle_to(to.normalized())) > force_attack_arc_degrees * 0.5:
			continue
		_deal_damage_to(enemy, 2.5)


func _on_projectile_hit(enemy: Node3D, _projectile: Projectile) -> void:
	if is_dead:
		return
	var w := equipment.weapon()
	var push := 7.0 if w != null and w.base.traits.has("HEAVY_KNOCKBACK") else 1.5
	_deal_damage_to(enemy, push)


func _deal_damage_to(enemy: Node3D, push_strength: float) -> void:
	var attack := stats.roll_attack(self)
	var push: Vector3 = enemy.global_position - global_position
	push.y = 0.0
	attack.knockback = push.normalized() * (push_strength * (2.0 if attack.is_crit else 1.0))
	var dealt: float = enemy.hitbox.receive_hit(attack)
	combat_effects.on_hit(enemy, attack, dealt)


func _face_point(point: Vector3) -> void:
	var dir := point - global_position
	dir.y = 0.0
	if dir.length_squared() > 0.0001:
		face_direction = dir.normalized()


func _stop_horizontal() -> void:
	velocity.x = 0.0
	velocity.z = 0.0


func _flat_distance(point: Vector3) -> float:
	return Vector2(point.x - global_position.x, point.z - global_position.z).length()


func _is_valid_enemy(node: Object) -> bool:
	return is_instance_valid(node) and node is Node and (node as Node).is_in_group("enemies") and node.is_alive()


# ------------------------------------------------------------------
# 生命 / 能量 / 死亡
# ------------------------------------------------------------------

func _regenerate(delta: float) -> void:
	health.heal(stats.life_regen * delta)
	energy = minf(energy + stats.energy_regen * delta, stats.max_energy)
	EventBus.player_stats_changed.emit(health.current_health, health.max_health, energy, stats.max_energy)


func _on_died() -> void:
	is_dead = true
	command = Command.NONE
	hold_mode = Command.NONE
	attack_target = null
	pickup_target = null
	collision_layer = 0
	EventBus.player_stats_changed.emit(0.0, health.max_health, energy, stats.max_energy)
	EventBus.player_died.emit()
	EventBus.hud_message.emit("你已阵亡……", Color(0.9, 0.15, 0.1))
	var tw := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tw.tween_property(visual, "rotation:x", deg_to_rad(-88.0), 0.6).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	await get_tree().create_timer(respawn_delay).timeout
	_respawn()


func _respawn() -> void:
	global_position = _spawn_position
	velocity = Vector3.ZERO
	visual.rotation = Vector3.ZERO
	weapon_pivot.rotation_degrees.x = _weapon_rest_x
	is_swinging = false
	collision_layer = LAYER_PLAYER
	health.setup(stats.max_life)
	energy = stats.max_energy
	is_dead = false
	reset_physics_interpolation()
	EventBus.player_respawned.emit()
	EventBus.hud_message.emit("你在营地重生", Color(0.8, 0.8, 0.7))
