class_name WorldLoot
extends Area3D
## 地面掉落物（Physics Layer 3: Loot）：抛物线弹跳落地 + 稀有度光柱 + 点光源。
## 屏幕铭牌由 UI 层 LootLabelLayer 通过 camera.unproject_position 同步。

const BEAM_HEIGHTS: Array[float] = [0.0, 3.5, 6.0, 10.0]
const BEAM_RADII: Array[float] = [0.0, 0.07, 0.09, 0.14]
const LIGHT_ENERGY: Array[float] = [0.35, 1.2, 1.8, 3.0]

@export var drop_height: float = 1.8
@export var flight_time: float = 0.55

@onready var model_root: Node3D = $ModelRoot
@onready var beam: MeshInstance3D = $Beam
@onready var glow_light: OmniLight3D = $GlowLight

var item: ItemInstance
var is_landed: bool = false
var _beam_mat: StandardMaterial3D
var _time: float = 0.0


func setup(p_item: ItemInstance) -> void:
	item = p_item


func _ready() -> void:
	add_to_group("loot")
	var color := item.get_color()
	_spawn_model(color)
	_setup_beam(color)
	glow_light.light_color = color
	glow_light.light_energy = 0.0
	EventBus.loot_spawned.emit(self)


const MAX_GROUND_SIZE := 1.3

## 使用概念图生成的真实模型与材质；穿戴类（胸甲 / 头盔 / 盾）放倒平躺，再按包围盒贴地居中
func _spawn_model(_color: Color) -> void:
	model_root.rotation.y = randf() * TAU
	if item.base.model_scene == null:
		return
	var model := item.base.model_scene.instantiate() as Node3D
	model_root.add_child(model)
	if item.base.lay_flat_on_ground:
		model.rotation_degrees.x = 90.0 # 正面朝上
	var aabb := _local_aabb(model_root, model)
	var longest := maxf(aabb.size.x, maxf(aabb.size.y, aabb.size.z))
	var s := minf(1.0, MAX_GROUND_SIZE / longest) if longest > 0.0 else 1.0
	model.scale = Vector3.ONE * s
	model.position = -Vector3(aabb.get_center().x, aabb.position.y, aabb.get_center().z) * s


func _local_aabb(space: Node3D, node: Node) -> AABB:
	var result := AABB()
	var first := true
	var inv := space.global_transform.affine_inverse()
	var stack: Array[Node] = [node]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
			var box: AABB = (inv * (n as MeshInstance3D).global_transform) * (n as MeshInstance3D).get_aabb()
			result = box if first else result.merge(box)
			first = false
		stack.append_array(n.get_children())
	return result


func _setup_beam(color: Color) -> void:
	var h: float = BEAM_HEIGHTS[item.rarity]
	if h <= 0.0:
		beam.visible = false
		return
	var mesh := CylinderMesh.new()
	mesh.top_radius = BEAM_RADII[item.rarity] * 0.4
	mesh.bottom_radius = BEAM_RADII[item.rarity]
	mesh.height = h
	mesh.radial_segments = 12
	mesh.cap_top = false
	mesh.cap_bottom = false
	_beam_mat = StandardMaterial3D.new()
	_beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_beam_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_beam_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_beam_mat.albedo_color = Color(color.r * 1.6, color.g * 1.6, color.b * 1.6, 0.0)
	mesh.material = _beam_mat
	beam.mesh = mesh
	beam.position.y = h * 0.5
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## 由 LootSpawner 在 add_child 之后调用
func drop_from(start: Vector3, land: Vector3) -> void:
	global_position = start
	is_landed = false
	var tw := create_tween()
	tw.tween_method(_arc.bind(start, land, drop_height), 0.0, 1.0, flight_time)
	tw.tween_method(_arc.bind(land, land, 0.3), 0.0, 1.0, 0.2)
	tw.tween_method(_arc.bind(land, land, 0.08), 0.0, 1.0, 0.1)
	tw.tween_callback(_on_landed)
	var spin := create_tween()
	spin.tween_property(model_root, "rotation:x", model_root.rotation.x + TAU * 2.0, flight_time).set_ease(Tween.EASE_OUT)


func _arc(t: float, from: Vector3, to: Vector3, height: float) -> void:
	var p := from.lerp(to, t)
	p.y += sin(t * PI) * height
	global_position = p


func _on_landed() -> void:
	is_landed = true
	model_root.rotation.x = 0.0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(glow_light, "light_energy", LIGHT_ENERGY[item.rarity], 0.4)
	if _beam_mat != null:
		tw.tween_property(_beam_mat, "albedo_color:a", 0.45, 0.5)


func _process(delta: float) -> void:
	if not is_landed or _beam_mat == null:
		return
	_time += delta
	_beam_mat.albedo_color.a = 0.35 + 0.12 * sin(_time * 3.0)


func get_label_anchor() -> Vector3:
	return global_position + Vector3.UP


## 由玩家拾取时调用
func collect() -> ItemInstance:
	EventBus.item_picked_up.emit(item)
	queue_free()
	return item
