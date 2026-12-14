class_name Enemy
extends CharacterBody3D
## 基础敌人：组件化（Health / Hitbox / HitFlash）+ 节点式有限状态机（Idle / Chase / Attack / Dead）。
## 外观由 model_scene（art/models/enemies/*.tscn）提供，模型中的 %AttackPivot 负责攻击动作。

@export var stats: CharacterStats
@export var model_scene: PackedScene
@export var display_name: String = "下水道变异爬虫"
@export var visual_scale: float = 1.0
@export var body_radius: float = 0.4
@export var body_height: float = 1.7
@export var is_champion: bool = false
@export var is_boss: bool = false
@export var bonus_drop_rolls: int = 0 ## 头目额外掉落次数
@export var monster_level_override: int = 0
@export var detection_radius: float = 10.0
@export var lose_interest_radius: float = 20.0
@export var wander_radius: float = 4.0
@export var rotation_speed: float = 10.0

@onready var nav_agent: NavigationAgent3D = $NavigationAgent3D
@onready var health: HealthComponent = $HealthComponent
@onready var hitbox: HitboxComponent = $HitboxComponent
@onready var hit_flash: HitFlashComponent = $HitFlashComponent
@onready var state_machine: EnemyStateMachine = $StateMachine
@onready var visual: Node3D = $Visual
@onready var body_shape: CollisionShape3D = $CollisionShape3D
@onready var hitbox_shape: CollisionShape3D = $HitboxComponent/CollisionShape3D

var attack_pivot: Node3D = null
var home_position: Vector3
var face_direction: Vector3 = Vector3.FORWARD
var knockback: Vector3 = Vector3.ZERO
var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _hover_mat: StandardMaterial3D
var _idle_overlay: Material = null


func _ready() -> void:
	stats = stats.duplicate()
	if monster_level_override > 0:
		stats.apply_level_scaling(monster_level_override)
	if is_champion and not is_boss:
		stats.base_life *= 2.6
		stats.min_damage *= 1.5
		stats.max_damage *= 1.5
		stats.move_speed *= 1.15
		visual_scale *= 1.15
		display_name = "精英·" + display_name
	home_position = global_position

	if model_scene != null:
		var model := model_scene.instantiate() as Node3D
		visual.add_child(model)
		attack_pivot = model.get_node_or_null("%AttackPivot")
	visual.scale = Vector3.ONE * visual_scale
	_setup_collision()
	hit_flash.refresh_meshes()

	_hover_mat = _overlay(Color(1.0, 0.95, 0.85, 0.16))
	if is_champion and not is_boss:
		_idle_overlay = _overlay(Color(0.25, 0.5, 1.0, 0.22)) # 精英：蓝色辉光（暗黑2 风格）；头目保留原材质
		var aura := OmniLight3D.new()
		aura.light_color = Color(0.3, 0.5, 1.0)
		aura.light_energy = 1.2
		aura.omni_range = 3.0
		aura.position.y = body_height * 0.6
		add_child(aura)
	hit_flash.set_base_overlay(_idle_overlay)

	health.setup(stats.max_life)
	hitbox.stats = stats
	health.died.connect(_on_died)
	health.damaged.connect(_on_damaged)
	EventBus.hover_target_changed.connect(_on_hover_target_changed)
	state_machine.init(self)


func _overlay(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = color
	return m


func _setup_collision() -> void:
	var r := body_radius * visual_scale
	var h := body_height * visual_scale
	var shape := CylinderShape3D.new()
	shape.radius = r
	shape.height = h
	body_shape.shape = shape
	body_shape.position.y = h * 0.5
	var hb := CapsuleShape3D.new()
	hb.radius = r + 0.15
	hb.height = maxf(h + 0.1, hb.radius * 2.0)
	hitbox_shape.shape = hb
	hitbox_shape.position.y = h * 0.5
	nav_agent.radius = r
	nav_agent.height = h
	body_radius = r


func _physics_process(delta: float) -> void:
	if is_on_floor():
		velocity.y = 0.0
	else:
		velocity.y -= _gravity * delta
	state_machine.physics_update(delta)
	var kb_scale := 0.25 if is_boss else 1.0 # 头目很难被击退
	velocity.x += knockback.x * kb_scale
	velocity.z += knockback.z * kb_scale
	knockback = knockback.lerp(Vector3.ZERO, 1.0 - exp(-10.0 * delta))
	var yaw := atan2(-face_direction.x, -face_direction.z)
	visual.rotation.y = lerp_angle(visual.rotation.y, yaw, 1.0 - exp(-rotation_speed * delta))
	move_and_slide()


# ------------------------------------------------------------------
# 供状态节点调用的行为 API（向下调用方法）
# ------------------------------------------------------------------

func is_alive() -> bool:
	return not health.is_dead


func get_player() -> Node3D:
	return get_tree().get_first_node_in_group("player") as Node3D


func can_target(player: Node3D) -> bool:
	return player != null and is_instance_valid(player) and not player.is_dead


func flat_distance_to(point: Vector3) -> float:
	return Vector2(point.x - global_position.x, point.z - global_position.z).length()


func attack_reach() -> float:
	return stats.attack_range + body_radius * 0.5


func set_nav_target(point: Vector3) -> void:
	nav_agent.target_position = point


## 沿路径移动；到达返回 true
func move_along_path(speed_multiplier: float = 1.0) -> bool:
	if nav_agent.is_navigation_finished():
		stop_moving()
		return true
	var next := nav_agent.get_next_path_position()
	var dir := next - global_position
	dir.y = 0.0
	if dir.length_squared() < 0.0001:
		stop_moving()
		return false
	dir = dir.normalized()
	velocity.x = dir.x * stats.move_speed * speed_multiplier
	velocity.z = dir.z * stats.move_speed * speed_multiplier
	face_direction = dir
	return false


func stop_moving() -> void:
	velocity.x = 0.0
	velocity.z = 0.0


func face_towards(point: Vector3) -> void:
	var dir := point - global_position
	dir.y = 0.0
	if dir.length_squared() > 0.0001:
		face_direction = dir.normalized()


func random_wander_point() -> Vector3:
	var offset := Vector3(randf_range(-1.0, 1.0), 0.0, randf_range(-1.0, 1.0)).normalized() * randf_range(1.5, wander_radius)
	return NavigationServer3D.map_get_closest_point(get_world_3d().navigation_map, home_position + offset)


func play_attack_windup(windup_time: float) -> void:
	if attack_pivot == null:
		return
	var tw := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tw.tween_property(attack_pivot, "rotation_degrees:x", 35.0, windup_time * 0.8).set_trans(Tween.TRANS_SINE)
	tw.tween_property(attack_pivot, "rotation_degrees:x", -35.0, windup_time * 0.2).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	tw.tween_property(attack_pivot, "rotation_degrees:x", 0.0, 0.3)


func deal_melee_attack(player: Node3D) -> void:
	var attack := stats.roll_attack(self)
	var push := player.global_position - global_position
	push.y = 0.0
	attack.knockback = push.normalized() * (5.0 if is_boss else 2.0)
	player.hitbox.receive_hit(attack)
	if stats.radiation_ratio >= 0.5:
		Vfx.sparks(self, player.global_position + Vector3.UP, Color("#47d91f"), 10, 2.5)


func play_death() -> void:
	collision_layer = 0
	collision_mask = 1
	hitbox.collision_layer = 0
	hit_flash.set_base_overlay(null)
	var tw := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tw.tween_property(visual, "rotation:z", deg_to_rad(85.0), 0.45).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.tween_interval(1.6)
	tw.tween_property(visual, "position:y", -1.5 * visual_scale, 1.0)
	tw.tween_callback(queue_free)
	if is_boss:
		Vfx.ring(self, global_position, Color("#47d91f"), 6.0, 0.8)


# ------------------------------------------------------------------
# 信号回调
# ------------------------------------------------------------------

func _on_damaged(attack: AttackData, _amount: float) -> void:
	knockback += Vector3(attack.knockback.x, 0.0, attack.knockback.z)
	if state_machine.current_state_name() == &"Idle":
		state_machine.transition_to(&"Chase")


func _on_died() -> void:
	hit_flash.set_base_overlay(null)
	state_machine.transition_to(&"Dead")


func _on_hover_target_changed(target: Node3D) -> void:
	if not is_alive():
		return
	hit_flash.set_base_overlay(_hover_mat if target == self else _idle_overlay)
