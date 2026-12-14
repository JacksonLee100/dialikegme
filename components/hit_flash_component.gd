class_name HitFlashComponent
extends Node
## 受击闪烁 / 悬停高亮组件：通过 material_overlay 叠加，不破坏原材质。

@export var target: Node3D
@export var health: HealthComponent
@export var flash_color: Color = Color(1.0, 0.25, 0.2, 0.65)
@export var flash_time: float = 0.12

var base_overlay: Material = null
var _flash_mat: StandardMaterial3D
var _meshes: Array[MeshInstance3D] = []
var _flash_serial: int = 0


func _ready() -> void:
	_flash_mat = StandardMaterial3D.new()
	_flash_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_flash_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_flash_mat.albedo_color = flash_color
	if target != null:
		_collect_meshes(target)
	if health != null:
		health.damaged.connect(func(_attack: AttackData, _amount: float) -> void: flash())


## 模型子节点变化（换装备 / 实例化敌人模型）后重新收集网格
func refresh_meshes() -> void:
	_apply(null)
	_meshes.clear()
	if target != null:
		_collect_meshes(target)
	_apply(base_overlay)


func _collect_meshes(node: Node) -> void:
	for child in node.get_children():
		if child is MeshInstance3D:
			_meshes.append(child)
		_collect_meshes(child)


func set_base_overlay(mat: Material) -> void:
	base_overlay = mat
	_apply(base_overlay)


func flash() -> void:
	_flash_serial += 1
	var serial := _flash_serial
	_apply(_flash_mat)
	await get_tree().create_timer(flash_time).timeout
	if serial == _flash_serial and is_inside_tree():
		_apply(base_overlay)


func _apply(mat: Material) -> void:
	for mesh in _meshes:
		if is_instance_valid(mesh):
			mesh.material_overlay = mat
