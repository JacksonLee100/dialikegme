class_name LevelBuilder
extends NavigationRegion3D
## 程序化搭建“废墟下水道”关卡（地面 / 立柱 / 断墙 / 酸液沟渠 / 火桶），然后运行时烘焙导航网格。
## 所有带碰撞的障碍放在 Layer 5(Obstacle)，导航网格按 Ground|Obstacle 解析静态碰撞体。

signal level_ready

const LAYER_GROUND := 1 << 0
const LAYER_OBSTACLE := 1 << 4

@export var arena_half_size: float = 26.0
@export var rubble_count: int = 90
@export var random_seed: int = 1337

var _rng := RandomNumberGenerator.new()
var _noise_tex: NoiseTexture2D
var _concrete_mat: Material
var _rust_mat: Material
var _curb_mat: Material


## 由 Main 调用：构建几何 → 烘焙导航 → 发射 level_ready
func build_and_bake() -> void:
	_rng.seed = random_seed
	_create_materials()
	_build_floor()
	_build_border_walls()
	_build_pillars()
	_build_ruined_walls()
	_build_acid_trenches()
	_build_fire_barrels()
	_build_rubble()
	_build_props()
	bake_finished.connect(_on_bake_finished, CONNECT_ONE_SHOT)
	bake_navigation_mesh(false)


func _on_bake_finished() -> void:
	level_ready.emit()


# ------------------------------------------------------------------
# 材质
# ------------------------------------------------------------------

## 材质统一取自 art/materials（由 tools/build_art.gd 依据概念设定集生成）
func _create_materials() -> void:
	_noise_tex = load("res://art/textures/grunge_noise.tres")
	_concrete_mat = load("res://art/materials/concrete_wall.tres")
	_rust_mat = load("res://art/materials/rust_metal.tres")
	_curb_mat = load("res://art/materials/dark_alloy.tres")


# ------------------------------------------------------------------
# 几何体工具
# ------------------------------------------------------------------

func _add_static_box(pos: Vector3, size: Vector3, mat: Material, layer: int, yaw: float = 0.0, visible_mesh: bool = true) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = layer
	body.collision_mask = 0
	body.position = pos
	body.rotation.y = yaw
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	if visible_mesh:
		var mi := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = size
		mi.mesh = mesh
		mi.material_override = mat
		body.add_child(mi)
	add_child(body)
	return body


func _add_mesh(mesh: Mesh, pos: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.rotation = rot
	mi.material_override = mat
	add_child(mi)
	return mi


# ------------------------------------------------------------------
# 关卡构件
# ------------------------------------------------------------------

func _build_floor() -> void:
	var size := arena_half_size * 2.0 + 4.0
	var floor_body := _add_static_box(Vector3(0, -0.5, 0), Vector3(size, 1.0, size), null, LAYER_GROUND)
	var mat: Material = load("res://art/materials/wet_concrete.tres")
	for child in floor_body.get_children():
		if child is MeshInstance3D:
			child.material_override = mat


func _build_border_walls() -> void:
	var h := 3.2
	var s := arena_half_size
	var len := s * 2.0 + 2.0
	_add_static_box(Vector3(0, h * 0.5, -s - 0.5), Vector3(len, h, 1.0), _concrete_mat, LAYER_OBSTACLE)
	_add_static_box(Vector3(0, h * 0.5, s + 0.5), Vector3(len, h, 1.0), _concrete_mat, LAYER_OBSTACLE)
	_add_static_box(Vector3(-s - 0.5, h * 0.5, 0), Vector3(1.0, h, len), _concrete_mat, LAYER_OBSTACLE)
	_add_static_box(Vector3(s + 0.5, h * 0.5, 0), Vector3(1.0, h, len), _concrete_mat, LAYER_OBSTACLE)


func _build_pillars() -> void:
	var spots: Array[Vector2] = [
		Vector2(-6, -5), Vector2(6, -6), Vector2(-7.5, 3), Vector2(9, 6), Vector2(-3, 13),
		Vector2(14, -2), Vector2(-15, -11), Vector2(3, -14), Vector2(-19, 8), Vector2(19, 15),
		Vector2(12, -16), Vector2(-8, -19), Vector2(21, -10), Vector2(-21, -2),
	]
	for spot in spots:
		var h := _rng.randf_range(1.6, 4.8)
		_add_static_box(Vector3(spot.x, h * 0.5, spot.y), Vector3(1.2, h, 1.2), _concrete_mat, LAYER_OBSTACLE, _rng.randf_range(-0.2, 0.2))
		# 断裂的顶部碎块
		if h < 3.0:
			var chunk := BoxMesh.new()
			chunk.size = Vector3(0.7, 0.4, 0.9)
			_add_mesh(chunk, Vector3(spot.x + 0.9, 0.2, spot.y + 0.4), _concrete_mat, Vector3(0.3, _rng.randf() * TAU, 0.2))
		# 外露钢筋
		var rebar := CylinderMesh.new()
		rebar.top_radius = 0.03
		rebar.bottom_radius = 0.03
		rebar.height = 0.9
		_add_mesh(rebar, Vector3(spot.x + 0.3, h + 0.3, spot.y - 0.2), _rust_mat, Vector3(0.4, 0, 0.3))

	# 倒塌的横卧立柱
	var toppled := [[Vector3(-16, 0.55, 1), 0.6], [Vector3(7, 0.55, 16), -0.4], [Vector3(16, 0.55, 5), 1.3]]
	for t in toppled:
		_add_static_box(t[0], Vector3(1.1, 1.1, 4.5), _concrete_mat, LAYER_OBSTACLE, t[1])


func _build_ruined_walls() -> void:
	var walls := [
		[Vector3(-4, 1.1, -9.5), Vector3(8, 2.2, 0.6), 0.0],
		[Vector3(11, 0.9, 1.5), Vector3(0.6, 1.8, 7.0), 0.0],
		[Vector3(-14, 1.3, 15), Vector3(7, 2.6, 0.6), 0.25],
		[Vector3(5, 0.75, 20), Vector3(9, 1.5, 0.6), 0.0],
		[Vector3(-20, 1.0, -16), Vector3(0.6, 2.0, 6.0), 0.0],
		[Vector3(21, 1.2, -21), Vector3(6, 2.4, 0.6), -0.3],
	]
	for w in walls:
		_add_static_box(w[0], w[1], _concrete_mat, LAYER_OBSTACLE, w[2])


## 酸液沟渠：发光液面 + 低矮路沿 + 不可见碰撞体（阻挡移动，并在导航网格上挖洞）
func _build_acid_trenches() -> void:
	var acid_mat: Material = load("res://art/materials/acid_liquid.tres")
	var railing: PackedScene = load("res://art/models/props/railing.tscn")
	# [中心, 尺寸(x, z)]，沟渠之间留出缺口作为通道
	var trenches := [
		[Vector2(-11, -5.5), Vector2(1.8, 7.0)],
		[Vector2(-11, 5.0), Vector2(1.8, 5.0)],
		[Vector2(-0.5, 9.4), Vector2(9.0, 1.8)],
		[Vector2(11.0, 9.4), Vector2(10.0, 1.8)],
		[Vector2(17.0, -13.0), Vector2(1.8, 12.0)],
		[Vector2(-4.0, -24.0), Vector2(14.0, 1.8)],
	]
	for t in trenches:
		var c: Vector2 = t[0]
		var sz: Vector2 = t[1]
		_add_trench_collider(c, sz)
		var plane := PlaneMesh.new()
		plane.size = sz - Vector2(0.2, 0.2)
		_add_mesh(plane, Vector3(c.x, 0.03, c.y), acid_mat)
		# 路沿
		var curb_h := 0.18
		var curbs := [
			[Vector3(c.x, curb_h * 0.5, c.y - sz.y * 0.5), Vector3(sz.x + 0.2, curb_h, 0.2)],
			[Vector3(c.x, curb_h * 0.5, c.y + sz.y * 0.5), Vector3(sz.x + 0.2, curb_h, 0.2)],
			[Vector3(c.x - sz.x * 0.5, curb_h * 0.5, c.y), Vector3(0.2, curb_h, sz.y)],
			[Vector3(c.x + sz.x * 0.5, curb_h * 0.5, c.y), Vector3(0.2, curb_h, sz.y)],
		]
		for cb in curbs:
			var bm := BoxMesh.new()
			bm.size = cb[1]
			_add_mesh(bm, cb[0], _curb_mat)
		# 锈蚀护栏（概念图：排污主干道两侧栏杆），沿长边每 2 米一段
		var along_x := sz.x > sz.y
		var long_len := sz.x if along_x else sz.y
		var segs := maxi(1, int(long_len / 2.0))
		for side in [-1.0, 1.0]:
			for i in segs:
				var f := -long_len * 0.5 + 1.0 + i * 2.0
				var rail := railing.instantiate() as Node3D
				if along_x:
					rail.position = Vector3(c.x + f, 0.0, c.y + side * (sz.y * 0.5 + 0.05))
				else:
					rail.position = Vector3(c.x + side * (sz.x * 0.5 + 0.05), 0.0, c.y + f)
					rail.rotation_degrees.y = 90.0
				add_child(rail)
		# 沿沟渠布置绿色辉光
		var length := maxf(sz.x, sz.y)
		var count := maxi(1, int(length / 5.0))
		for i in count:
			var f := (i + 0.5) / count - 0.5
			var light := OmniLight3D.new()
			light.light_color = Color(0.4, 1.0, 0.25)
			light.light_energy = 1.4
			light.omni_range = 4.0
			light.light_volumetric_fog_energy = 2.0
			light.position = Vector3(c.x + (f * sz.x if sz.x > sz.y else 0.0), 0.5, c.y + (f * sz.y if sz.y >= sz.x else 0.0))
			add_child(light)


## 三棱柱碰撞体：底宽覆盖整条沟渠、顶部是尖脊，导航烘焙时不会在其顶面生成可行走"孤岛"
func _add_trench_collider(center: Vector2, size: Vector2) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = LAYER_OBSTACLE
	body.collision_mask = 0
	body.position = Vector3(center.x, 0.0, center.y)
	var hx := size.x * 0.5
	var hz := size.y * 0.5
	var points := PackedVector3Array()
	if size.y >= size.x: # 沿 Z 方向延伸，尖脊平行于 Z
		points = [Vector3(-hx, -0.1, -hz), Vector3(hx, -0.1, -hz), Vector3(-hx, -0.1, hz), Vector3(hx, -0.1, hz), Vector3(0, 3.0, -hz), Vector3(0, 3.0, hz)]
	else:
		points = [Vector3(-hx, -0.1, -hz), Vector3(-hx, -0.1, hz), Vector3(hx, -0.1, -hz), Vector3(hx, -0.1, hz), Vector3(-hx, 3.0, 0), Vector3(hx, 3.0, 0)]
	var shape := ConvexPolygonShape3D.new()
	shape.points = points
	var cs := CollisionShape3D.new()
	cs.shape = shape
	body.add_child(cs)
	add_child(body)


func _build_fire_barrels() -> void:
	var spots: Array[Vector2] = [Vector2(3.5, 3.0), Vector2(-7, 9), Vector2(15, -8), Vector2(-16, -6), Vector2(8, -20), Vector2(-2, 22), Vector2(22, 22)]
	for spot in spots:
		var body := StaticBody3D.new()
		body.collision_layer = LAYER_OBSTACLE
		body.collision_mask = 0
		body.position = Vector3(spot.x, 0.0, spot.y)
		var shape := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = 0.42
		cyl.height = 1.1
		shape.shape = cyl
		shape.position.y = 0.55
		body.add_child(shape)
		var mesh := CylinderMesh.new()
		mesh.top_radius = 0.4
		mesh.bottom_radius = 0.4
		mesh.height = 1.1
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = _rust_mat
		mi.position.y = 0.55
		body.add_child(mi)
		var light := FlickerLight.new()
		light.light_color = Color(1.0, 0.55, 0.2)
		light.omni_range = 9.0
		light.base_energy = 2.6
		light.shadow_enabled = true
		light.light_volumetric_fog_energy = 1.5
		light.position.y = 1.7
		body.add_child(light)
		body.add_child(_make_fire_particles())
		add_child(body)


func _make_fire_particles() -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = 20
	p.lifetime = 0.9
	p.position.y = 1.15
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3.UP
	pm.spread = 12.0
	pm.initial_velocity_min = 0.6
	pm.initial_velocity_max = 1.4
	pm.gravity = Vector3(0, 1.2, 0)
	pm.scale_min = 0.5
	pm.scale_max = 1.0
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.22
	var grad := Gradient.new()
	grad.set_color(0, Color(1.0, 0.85, 0.4, 1.0))
	grad.set_color(1, Color(0.7, 0.08, 0.0, 0.0))
	var gt := GradientTexture1D.new()
	gt.gradient = grad
	pm.color_ramp = gt
	p.process_material = pm
	var quad := QuadMesh.new()
	quad.size = Vector2(0.3, 0.3)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = Color(1.1, 0.75, 0.45, 0.8)
	quad.material = mat
	p.draw_pass_1 = quad
	return p


## 无碰撞的碎石与水洼，只做氛围（不影响导航）
func _build_rubble() -> void:
	var s := arena_half_size - 1.0
	for i in rubble_count:
		var box := BoxMesh.new()
		var k := _rng.randf_range(0.12, 0.45)
		box.size = Vector3(k * _rng.randf_range(0.8, 1.6), k * 0.6, k)
		var pos := Vector3(_rng.randf_range(-s, s), k * 0.25, _rng.randf_range(-s, s))
		_add_mesh(box, pos, _concrete_mat, Vector3(_rng.randf() * 0.4, _rng.randf() * TAU, _rng.randf() * 0.4))
	var puddle_mat := StandardMaterial3D.new()
	puddle_mat.albedo_color = Color(0.04, 0.05, 0.05)
	puddle_mat.roughness = 0.02
	puddle_mat.metallic = 0.3
	for i in 14:
		var disc := CylinderMesh.new()
		var r := _rng.randf_range(0.8, 2.2)
		disc.top_radius = r
		disc.bottom_radius = r
		disc.height = 0.01
		var mi := _add_mesh(disc, Vector3(_rng.randf_range(-s, s), 0.012, _rng.randf_range(-s, s)), puddle_mat)
		mi.scale = Vector3(1.0, 1.0, _rng.randf_range(0.5, 1.0))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## 概念图道具：墙面管道、柱上提灯、余烬堆、排污口
func _build_props() -> void:
	var lantern: PackedScene = load("res://art/models/props/lantern.tscn")
	var ember: PackedScene = load("res://art/models/props/ember_pile.tscn")
	var outflow: PackedScene = load("res://art/models/props/outflow_pipe.tscn")
	var pipe_mat: Material = load("res://art/materials/heavy_rust.tres")
	var s := arena_half_size

	# 沿四面墙的锈蚀管道（两层）
	for h in [2.2, 2.75]:
		var r := 0.16 if h < 2.5 else 0.1
		for side in [-1.0, 1.0]:
			var pipe := CylinderMesh.new()
			pipe.top_radius = r
			pipe.bottom_radius = r
			pipe.height = s * 2.0
			_add_mesh(pipe, Vector3(0, h, side * (s - 0.25)), pipe_mat, Vector3(0, 0, PI * 0.5))
			_add_mesh(pipe, Vector3(side * (s - 0.25), h, 0), pipe_mat, Vector3(PI * 0.5, 0, 0))
	for i in 8:
		var flange := TorusMesh.new()
		flange.inner_radius = 0.15
		flange.outer_radius = 0.24
		_add_mesh(flange, Vector3(-s + 4.0 + i * 6.5, 2.2, -s + 0.25), pipe_mat, Vector3(0, 0, PI * 0.5))

	# 柱上的暖光提灯（与概念图一致的橘色光源）
	var lantern_spots: Array[Vector2] = [Vector2(-6, -5), Vector2(6, -6), Vector2(9, 6), Vector2(-3, 13), Vector2(-15, -11), Vector2(12, -16), Vector2(-19, 8)]
	for spot in lantern_spots:
		var l := lantern.instantiate() as Node3D
		l.position = Vector3(spot.x, 1.6, spot.y - 0.6)
		add_child(l)
		var light := FlickerLight.new()
		light.light_color = Color("#ff8c24")
		light.base_energy = 1.6
		light.flicker_amount = 0.25
		light.speed = 4.0
		light.omni_range = 6.5
		light.shadow_enabled = true
		light.light_volumetric_fog_energy = 1.2
		light.position = Vector3(spot.x, 1.65, spot.y - 1.05)
		add_child(light)

	# 余烬堆
	for spot in [Vector2(-8, -12), Vector2(13, 13), Vector2(-17, 18), Vector2(4, -8), Vector2(20, -4)]:
		var e := ember.instantiate() as Node3D
		e.position = Vector3(spot.x, 0.0, spot.y)
		e.rotation.y = _rng.randf() * TAU
		add_child(e)
		var fp := _make_fire_particles()
		fp.amount = 8
		fp.position = Vector3(spot.x, 0.05, spot.y)
		add_child(fp)

	# 墙面排污口，荧光绿污水流出
	# 模型管口朝 -Z；北墙口朝 +Z（转 180°），西墙口朝 +X（转 -90°）
	for d in [[Vector3(-4.0, 0.2, -s + 0.6), PI], [Vector3(17.0, 0.2, -s + 0.6), PI], [Vector3(-s + 0.6, 0.2, 5.0), -PI * 0.5]]:
		var o := outflow.instantiate() as Node3D
		o.position = d[0]
		o.rotation.y = d[1]
		add_child(o)
