extends SceneTree
## 美术资产生成工具 —— 依据 Wasteland_ARPG_Concept_Art_Pack 生成：
##   art/textures/   噪声纹理
##   art/materials/  材质库（锈蚀金属 / 污损布料 / 能量自发光 / 变异血肉 / 警示条纹 / 湿混凝土 / 酸液 …）
##   art/models/     由基础体组装的 3D 模型场景（武器 / 防具 / 饰品 / 玩家 / 敌人 / 道具）
## 用法：godot --headless --path . --script res://tools/build_art.gd
## 生成的 .tscn 是普通场景，可在编辑器中继续手调。

const ACID := Color("#47d91f")
const WARM := Color("#ff8c24")
const CYAN := Color("#00e5ff")

var M := {} # 材质名 -> Material
var _unique_nodes: Array[Node] = []


func _init() -> void:
	_build_textures()
	_build_materials()
	_build_weapons()
	_build_armor()
	_build_trinkets()
	_build_tech_priest()
	_build_enemies()
	_build_props()
	print("[build_art] done")
	quit()


# ==================================================================
# 纹理与材质
# ==================================================================

var _noise: NoiseTexture2D

func _build_textures() -> void:
	var n := FastNoiseLite.new()
	n.seed = 7
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = 0.015
	n.fractal_octaves = 5
	_noise = NoiseTexture2D.new()
	_noise.width = 512
	_noise.height = 512
	_noise.seamless = true
	_noise.generate_mipmaps = true
	_noise.noise = n
	_save(_noise, "res://art/textures/grunge_noise.tres")
	_noise = load("res://art/textures/grunge_noise.tres")


func _shader_mat(name: String, shader_file: String, params: Dictionary) -> void:
	var m := ShaderMaterial.new()
	m.shader = load("res://art/shaders/%s.gdshader" % shader_file)
	for k in params:
		m.set_shader_parameter(k, params[k])
	if shader_file != "emissive_pulse":
		m.set_shader_parameter("noise_tex", _noise)
	_save(m, "res://art/materials/%s.tres" % name)
	M[name] = load("res://art/materials/%s.tres" % name)


func _std_mat(name: String, setup: Callable) -> void:
	var m := StandardMaterial3D.new()
	setup.call(m)
	_save(m, "res://art/materials/%s.tres" % name)
	M[name] = load("res://art/materials/%s.tres" % name)


func _v3(c: Color) -> Vector3:
	return Vector3(c.r, c.g, c.b)


func _build_materials() -> void:
	# ---- 金属 ----
	_shader_mat("rust_metal", "rust_metal", {"rust_amount": 0.55, "noise_scale": 0.8})
	_shader_mat("heavy_rust", "rust_metal", {"rust_amount": 0.85, "noise_scale": 1.0, "metal_color": Vector3(0.4, 0.38, 0.36)})
	_shader_mat("worn_steel", "rust_metal", {"rust_amount": 0.18, "metal_color": Vector3(0.62, 0.63, 0.65), "noise_scale": 1.0})
	_shader_mat("dark_alloy", "rust_metal", {"rust_amount": 0.22, "metal_color": Vector3(0.13, 0.14, 0.16), "metallic_value": 0.7, "noise_scale": 1.2})
	_std_mat("copper", func(m: StandardMaterial3D) -> void:
		m.albedo_color = Color(0.72, 0.38, 0.18)
		m.metallic = 0.9
		m.roughness = 0.38)
	_std_mat("brass", func(m: StandardMaterial3D) -> void:
		m.albedo_color = Color(0.7, 0.55, 0.25)
		m.metallic = 0.85
		m.roughness = 0.42)
	_std_mat("rubber_black", func(m: StandardMaterial3D) -> void:
		m.albedo_color = Color(0.05, 0.05, 0.05)
		m.roughness = 0.75)
	_std_mat("bone", func(m: StandardMaterial3D) -> void:
		m.albedo_color = Color(0.82, 0.78, 0.62)
		m.roughness = 0.5)
	_std_mat("wood_stock", func(m: StandardMaterial3D) -> void:
		m.albedo_color = Color(0.55, 0.32, 0.16)
		m.albedo_texture = _noise
		m.uv1_scale = Vector3(0.3, 4.0, 1.0)
		m.roughness = 0.78)
	_std_mat("toxic_glass", func(m: StandardMaterial3D) -> void:
		m.albedo_color = Color(ACID.r, ACID.g, ACID.b, 0.7)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.emission_enabled = true
		m.emission = ACID
		m.emission_energy_multiplier = 1.6
		m.roughness = 0.05
		m.metallic = 0.2)
	_std_mat("dark_glass", func(m: StandardMaterial3D) -> void:
		m.albedo_color = Color(0.04, 0.05, 0.06)
		m.roughness = 0.05
		m.metallic = 0.6)
	_shader_mat("hazard_stripes", "hazard_stripes", {})

	# ---- 布料 ----
	_shader_mat("coat_canvas", "cloth_grime", {"cloth_color": Vector3(0.33, 0.27, 0.18), "grime_amount": 0.55})
	_shader_mat("hood_olive", "cloth_grime", {"cloth_color": Vector3(0.29, 0.28, 0.19), "grime_amount": 0.4})
	_shader_mat("leather_brown", "cloth_grime", {"cloth_color": Vector3(0.34, 0.21, 0.12), "grime_amount": 0.3, "noise_scale": 1.0})
	_shader_mat("hazmat_yellow", "cloth_grime", {"cloth_color": Vector3(0.85, 0.66, 0.14), "grime_color": Vector3(0.3, 0.22, 0.07), "grime_amount": 0.3})
	_shader_mat("webbing_olive", "cloth_grime", {"cloth_color": Vector3(0.32, 0.33, 0.2), "grime_amount": 0.3, "noise_scale": 1.2})
	_shader_mat("suit_olive", "cloth_grime", {"cloth_color": Vector3(0.27, 0.31, 0.2), "grime_color": Vector3(0.12, 0.16, 0.05), "grime_amount": 0.6})
	_shader_mat("duct_tape", "cloth_grime", {"cloth_color": Vector3(0.5, 0.5, 0.48), "grime_amount": 0.25, "noise_scale": 2.0})

	# ---- 自发光（视觉规范三色）----
	_shader_mat("goggle_glow", "emissive_pulse", {"glow_color": _v3(WARM), "energy": 4.0, "pulse_amount": 0.15, "pulse_speed": 1.5})
	_shader_mat("lamp_warm", "emissive_pulse", {"glow_color": _v3(WARM), "energy": 7.0, "pulse_amount": 0.05})
	_shader_mat("thermite_glow", "emissive_pulse", {"glow_color": Vector3(1.0, 0.45, 0.08), "energy": 9.0, "pulse_amount": 0.4, "pulse_speed": 9.0, "flicker": 0.35})
	_shader_mat("energy_cyan", "emissive_pulse", {"glow_color": _v3(CYAN), "energy": 6.0, "pulse_amount": 0.35, "pulse_speed": 3.0})
	_shader_mat("acid_glow", "emissive_pulse", {"glow_color": _v3(ACID), "energy": 4.0, "pulse_amount": 0.3, "pulse_speed": 2.2})
	_shader_mat("sensor_red", "emissive_pulse", {"glow_color": Vector3(1.0, 0.12, 0.05), "energy": 6.0, "pulse_amount": 0.5, "pulse_speed": 5.0})

	# ---- 有机体 ----
	_shader_mat("flesh_mutant", "toxic_flesh", {"spot_amount": 0.22})
	_shader_mat("fur_crawler", "toxic_flesh", {"flesh_color": Vector3(0.36, 0.32, 0.25), "flesh_dark": Vector3(0.12, 0.11, 0.09), "spot_amount": 0.09, "noise_scale": 2.5})

	# ---- 环境 ----
	_shader_mat("wet_concrete", "wet_concrete", {})
	_shader_mat("acid_liquid", "acid_liquid", {})
	_std_mat("concrete_wall", func(m: StandardMaterial3D) -> void:
		m.albedo_color = Color(0.5, 0.54, 0.56)
		m.albedo_texture = _noise
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
		m.uv1_scale = Vector3(0.15, 0.15, 0.15)
		m.roughness = 0.9)


# ==================================================================
# 体素拼装工具
# ==================================================================

func _node(parent: Node, name: String, pos := Vector3.ZERO, rot := Vector3.ZERO, unique := false) -> Node3D:
	var n := Node3D.new()
	n.name = name
	n.position = pos
	n.rotation_degrees = rot
	parent.add_child(n)
	if unique:
		_unique_nodes.append(n)
	return n


func _mi(parent: Node, name: String, mesh: Mesh, mat: String, pos: Vector3, rot: Vector3, scl: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = name
	mi.mesh = mesh
	mi.position = pos
	mi.rotation_degrees = rot
	mi.scale = scl
	if mat != "":
		mi.material_override = M[mat]
	parent.add_child(mi)
	return mi


func box(parent: Node, name: String, size: Vector3, mat: String, pos := Vector3.ZERO, rot := Vector3.ZERO, scl := Vector3.ONE) -> MeshInstance3D:
	var m := BoxMesh.new()
	m.size = size
	return _mi(parent, name, m, mat, pos, rot, scl)


func cyl(parent: Node, name: String, r_top: float, r_bot: float, h: float, mat: String, pos := Vector3.ZERO, rot := Vector3.ZERO, scl := Vector3.ONE, segs := 14) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.top_radius = r_top
	m.bottom_radius = r_bot
	m.height = h
	m.radial_segments = segs
	m.rings = 1
	return _mi(parent, name, m, mat, pos, rot, scl)


func sph(parent: Node, name: String, r: float, mat: String, pos := Vector3.ZERO, scl := Vector3.ONE, rot := Vector3.ZERO) -> MeshInstance3D:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.radial_segments = 16
	m.rings = 8
	return _mi(parent, name, m, mat, pos, rot, scl)


func cap(parent: Node, name: String, r: float, h: float, mat: String, pos := Vector3.ZERO, rot := Vector3.ZERO, scl := Vector3.ONE) -> MeshInstance3D:
	var m := CapsuleMesh.new()
	m.radius = r
	m.height = maxf(h, r * 2.0)
	m.radial_segments = 14
	m.rings = 4
	return _mi(parent, name, m, mat, pos, rot, scl)


func tor(parent: Node, name: String, inner: float, outer: float, mat: String, pos := Vector3.ZERO, rot := Vector3.ZERO, scl := Vector3.ONE) -> MeshInstance3D:
	var m := TorusMesh.new()
	m.inner_radius = inner
	m.outer_radius = outer
	m.rings = 16
	m.ring_segments = 8
	return _mi(parent, name, m, mat, pos, rot, scl)


func omni(parent: Node, name: String, color: Color, energy: float, range_m: float, pos: Vector3) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.name = name
	l.light_color = color
	l.light_energy = energy
	l.omni_range = range_m
	l.position = pos
	l.light_volumetric_fog_energy = 0.5
	parent.add_child(l)
	return l


func marker(parent: Node, name: String, pos: Vector3) -> Marker3D:
	var mk := Marker3D.new()
	mk.name = name
	mk.position = pos
	parent.add_child(mk)
	_unique_nodes.append(mk)
	return mk


func _save_scene(root: Node3D, path: String) -> void:
	_set_owner(root, root)
	for n in _unique_nodes:
		if n.is_inside_tree() or n.owner == root:
			n.unique_name_in_owner = true
	_unique_nodes.clear()
	var ps := PackedScene.new()
	var err := ps.pack(root)
	if err != OK:
		push_error("pack failed %s" % path)
	_save(ps, path)
	root.free()


func _set_owner(node: Node, owner_node: Node) -> void:
	for c in node.get_children():
		c.owner = owner_node
		_set_owner(c, owner_node)


func _save(res: Resource, path: String) -> void:
	var err := ResourceSaver.save(res, path)
	if err != OK:
		push_error("保存失败 %s (%d)" % [path, err])
	else:
		print("  saved ", path)


# ==================================================================
# 武器（握把在原点，枪口/尖端朝 -Z）
# ==================================================================

func _build_weapons() -> void:
	# ---- 撬棍 ----
	var r := Node3D.new()
	r.name = "Crowbar"
	cyl(r, "Shaft", 0.022, 0.022, 0.95, "heavy_rust", Vector3(0, 0, -0.42), Vector3(90, 0, 0))
	box(r, "Hook", Vector3(0.04, 0.04, 0.2), "heavy_rust", Vector3(0, 0.07, -0.92), Vector3(-50, 0, 0))
	box(r, "Tip", Vector3(0.05, 0.02, 0.1), "worn_steel", Vector3(0, 0.15, -0.99), Vector3(-80, 0, 0))
	cyl(r, "Grip", 0.032, 0.032, 0.22, "duct_tape", Vector3(0, 0, 0.0), Vector3(90, 0, 0))
	box(r, "Claw", Vector3(0.05, 0.02, 0.08), "worn_steel", Vector3(0, -0.02, 0.1), Vector3(25, 0, 0))
	_save_scene(r, "res://art/models/weapons/crowbar.tscn")

	# ---- ① 铝热喷火管钳 ----
	r = Node3D.new()
	r.name = "ThermiteWrench"
	box(r, "Handle", Vector3(0.07, 0.035, 0.85), "rust_metal", Vector3(0, 0, -0.32))
	tor(r, "HandleEye", 0.025, 0.05, "rust_metal", Vector3(0, 0, 0.14), Vector3(0, 0, 90))
	box(r, "TapeA", Vector3(0.085, 0.05, 0.07), "duct_tape", Vector3(0, 0, -0.05))
	box(r, "TapeB", Vector3(0.085, 0.05, 0.06), "duct_tape", Vector3(0, 0, -0.42))
	box(r, "Head", Vector3(0.12, 0.1, 0.24), "rust_metal", Vector3(0, 0.02, -0.8))
	box(r, "HookJaw", Vector3(0.1, 0.07, 0.22), "worn_steel", Vector3(0, 0.12, -0.95), Vector3(18, 0, 0))
	for i in 4:
		box(r, "JawTooth%d" % i, Vector3(0.1, 0.02, 0.015), "worn_steel", Vector3(0, 0.075, -0.88 - i * 0.035))
	box(r, "LowerJaw", Vector3(0.1, 0.05, 0.17), "worn_steel", Vector3(0, -0.04, -0.97))
	cyl(r, "KnurlNut", 0.045, 0.045, 0.085, "worn_steel", Vector3(0, 0.1, -0.74), Vector3(0, 0, 90))
	cyl(r, "FuelCanister", 0.045, 0.045, 0.19, "copper", Vector3(0, -0.1, -0.52), Vector3(90, 0, 0))
	sph(r, "CanisterCap", 0.03, "brass", Vector3(0, -0.1, -0.41))
	box(r, "Clamp", Vector3(0.1, 0.11, 0.025), "rust_metal", Vector3(0, -0.06, -0.52))
	cyl(r, "FuelLine", 0.008, 0.008, 0.36, "copper", Vector3(0, -0.075, -0.79), Vector3(90, 0, 0))
	cyl(r, "TorchNozzle", 0.014, 0.026, 0.1, "dark_alloy", Vector3(0, -0.075, -1.0), Vector3(-90, 0, 0))
	sph(r, "TorchFlame", 0.035, "thermite_glow", Vector3(0, -0.075, -1.07), Vector3(0.8, 0.8, 1.6))
	omni(r, "FlameLight", WARM, 0.8, 1.6, Vector3(0, -0.07, -1.1))
	_save_scene(r, "res://art/models/weapons/thermite_wrench.tscn")

	# ---- 战术手枪（拼装）----
	r = Node3D.new()
	r.name = "ScrapPistol"
	box(r, "Grip", Vector3(0.045, 0.13, 0.055), "wood_stock", Vector3(0, -0.06, 0.03), Vector3(-15, 0, 0))
	box(r, "Frame", Vector3(0.05, 0.065, 0.23), "rust_metal", Vector3(0, 0.02, -0.06))
	cyl(r, "Barrel", 0.016, 0.016, 0.2, "dark_alloy", Vector3(0, 0.035, -0.26), Vector3(90, 0, 0))
	tor(r, "TriggerGuard", 0.022, 0.03, "rust_metal", Vector3(0, -0.025, -0.03), Vector3(0, 0, 90))
	cyl(r, "Capacitor", 0.014, 0.014, 0.07, "copper", Vector3(0.03, 0.03, -0.05), Vector3(90, 0, 0))
	marker(r, "Muzzle", Vector3(0, 0.035, -0.37))
	_save_scene(r, "res://art/models/weapons/scrap_pistol.tscn")

	# ---- ② 改装栓动步枪（木托 + 压力表 + 电线电容）----
	r = Node3D.new()
	r.name = "ScrapRifle"
	box(r, "Stock", Vector3(0.05, 0.12, 0.34), "wood_stock", Vector3(0, -0.035, 0.24), Vector3(-8, 0, 0))
	box(r, "ButtPad", Vector3(0.056, 0.16, 0.04), "rubber_black", Vector3(0, -0.055, 0.42), Vector3(-8, 0, 0))
	box(r, "StrapA", Vector3(0.062, 0.135, 0.025), "worn_steel", Vector3(0, -0.03, 0.15), Vector3(-8, 0, 0))
	box(r, "StrapB", Vector3(0.062, 0.14, 0.025), "worn_steel", Vector3(0, -0.04, 0.32), Vector3(-8, 0, 0))
	tor(r, "Lever", 0.03, 0.04, "rust_metal", Vector3(0, -0.08, 0.04), Vector3(0, 0, 90), Vector3(1, 1, 1.6))
	box(r, "Receiver", Vector3(0.07, 0.095, 0.32), "rust_metal", Vector3(0, 0.02, -0.12))
	box(r, "Magazine", Vector3(0.04, 0.12, 0.07), "dark_alloy", Vector3(0, -0.08, -0.13))
	cyl(r, "Barrel", 0.018, 0.018, 0.62, "worn_steel", Vector3(0, 0.045, -0.57), Vector3(90, 0, 0))
	cyl(r, "Shroud", 0.032, 0.032, 0.26, "rust_metal", Vector3(0, 0.045, -0.4), Vector3(90, 0, 0))
	box(r, "FrontSight", Vector3(0.01, 0.04, 0.02), "dark_alloy", Vector3(0, 0.075, -0.84))
	cyl(r, "BoltHandle", 0.01, 0.01, 0.08, "worn_steel", Vector3(0.05, 0.05, -0.02), Vector3(0, 0, 90))
	sph(r, "BoltKnob", 0.016, "worn_steel", Vector3(0.09, 0.05, -0.02))
	cyl(r, "Gauge", 0.04, 0.04, 0.025, "brass", Vector3(0.045, 0.07, -0.06), Vector3(0, 0, 90))
	cyl(r, "GaugeFace", 0.032, 0.032, 0.005, "goggle_glow", Vector3(0.059, 0.07, -0.06), Vector3(0, 0, 90))
	cyl(r, "Capacitor", 0.022, 0.022, 0.09, "copper", Vector3(0.05, -0.005, -0.21), Vector3(90, 0, 0))
	tor(r, "WireA", 0.045, 0.051, "copper", Vector3(0, 0.02, -0.17), Vector3(90, 0, 0), Vector3(1, 1, 1.3))
	tor(r, "WireB", 0.045, 0.051, "copper", Vector3(0, 0.02, -0.25), Vector3(90, 20, 0), Vector3(1, 1, 1.3))
	marker(r, "Muzzle", Vector3(0, 0.045, -0.9))
	_save_scene(r, "res://art/models/weapons/scrap_rifle.tscn")

	# ---- ③ 旧世界脉冲枪（暗合金 + 青蓝能量线圈 + EMP 发射器）----
	r = Node3D.new()
	r.name = "PulseRifle"
	box(r, "Stock", Vector3(0.05, 0.12, 0.26), "dark_alloy", Vector3(0, -0.02, 0.25))
	box(r, "StockCell", Vector3(0.055, 0.03, 0.16), "energy_cyan", Vector3(0, 0.0, 0.25))
	box(r, "Body", Vector3(0.09, 0.13, 0.46), "dark_alloy", Vector3(0, 0.02, -0.1))
	box(r, "TopRail", Vector3(0.04, 0.03, 0.34), "worn_steel", Vector3(0, 0.1, -0.1))
	box(r, "CoreWindow", Vector3(0.096, 0.05, 0.13), "energy_cyan", Vector3(0, 0.03, -0.12))
	for i in 3:
		tor(r, "Coil%d" % i, 0.038, 0.058, "energy_cyan", Vector3(0, 0.03, -0.38 - i * 0.07), Vector3(90, 0, 0))
	cyl(r, "Barrel", 0.033, 0.033, 0.42, "dark_alloy", Vector3(0, 0.03, -0.47), Vector3(90, 0, 0))
	cyl(r, "Emitter", 0.055, 0.036, 0.09, "worn_steel", Vector3(0, 0.03, -0.71), Vector3(90, 0, 0))
	sph(r, "EmitterCore", 0.03, "energy_cyan", Vector3(0, 0.03, -0.76))
	cyl(r, "CellA", 0.02, 0.02, 0.13, "energy_cyan", Vector3(0.03, -0.07, -0.12), Vector3(90, 0, 0))
	cyl(r, "CellB", 0.02, 0.02, 0.13, "energy_cyan", Vector3(-0.03, -0.07, -0.12), Vector3(90, 0, 0))
	box(r, "CellHousing", Vector3(0.1, 0.03, 0.16), "dark_alloy", Vector3(0, -0.095, -0.12))
	box(r, "Grip", Vector3(0.04, 0.12, 0.05), "rubber_black", Vector3(0, -0.08, 0.06), Vector3(-15, 0, 0))
	omni(r, "CoreLight", CYAN, 0.6, 1.5, Vector3(0, 0.05, -0.3))
	marker(r, "Muzzle", Vector3(0, 0.03, -0.8))
	_save_scene(r, "res://art/models/weapons/pulse_rifle.tscn")

	# ---- 防暴盾（副手）----
	r = Node3D.new()
	r.name = "RiotShield"
	box(r, "Plate", Vector3(0.5, 0.78, 0.045), "worn_steel", Vector3(0, 0, 0))
	box(r, "Window", Vector3(0.3, 0.12, 0.05), "dark_glass", Vector3(0, 0.22, -0.002))
	box(r, "RimTop", Vector3(0.52, 0.04, 0.06), "rust_metal", Vector3(0, 0.39, 0))
	box(r, "RimBottom", Vector3(0.52, 0.04, 0.06), "rust_metal", Vector3(0, -0.39, 0))
	box(r, "Stripe", Vector3(0.5, 0.08, 0.05), "hazard_stripes", Vector3(0, -0.25, -0.003))
	box(r, "Handle", Vector3(0.04, 0.16, 0.06), "rubber_black", Vector3(0, 0, 0.05))
	_save_scene(r, "res://art/models/weapons/riot_shield.tscn")


# ==================================================================
# 防具（玩家空间：脚底为原点，面向 -Z，身高约 1.85）
# ==================================================================

func _build_armor() -> void:
	# ---- 普通：缝补防化服 ----
	var r := Node3D.new()
	r.name = "ScrapHazmat"
	cyl(r, "Torso", 0.36, 0.32, 0.72, "hazmat_yellow", Vector3(0, 1.08, 0), Vector3.ZERO, Vector3(1, 1, 0.8))
	cyl(r, "Hips", 0.32, 0.3, 0.4, "hazmat_yellow", Vector3(0, 0.62, 0), Vector3.ZERO, Vector3(1, 1, 0.8))
	cyl(r, "LegL", 0.12, 0.11, 0.55, "hazmat_yellow", Vector3(-0.13, 0.32, 0))
	cyl(r, "LegR", 0.12, 0.11, 0.55, "hazmat_yellow", Vector3(0.13, 0.32, 0))
	box(r, "KneePatchL", Vector3(0.14, 0.12, 0.02), "rubber_black", Vector3(-0.13, 0.36, -0.115))
	box(r, "StrapA", Vector3(0.06, 0.8, 0.02), "webbing_olive", Vector3(0, 1.05, -0.3), Vector3(0, 0, 28))
	box(r, "StrapB", Vector3(0.06, 0.8, 0.02), "webbing_olive", Vector3(0, 1.05, -0.3), Vector3(0, 0, -28))
	box(r, "ScrapPlateR", Vector3(0.24, 0.06, 0.28), "rust_metal", Vector3(0.38, 1.43, 0), Vector3(0, 0, -22))
	box(r, "ScrapPlateR2", Vector3(0.18, 0.05, 0.22), "heavy_rust", Vector3(0.43, 1.36, 0), Vector3(0, 0, -45))
	box(r, "ScrapPlateL", Vector3(0.16, 0.05, 0.2), "rust_metal", Vector3(-0.36, 1.42, 0), Vector3(0, 0, 18))
	box(r, "TapeA", Vector3(0.13, 0.07, 0.01), "duct_tape", Vector3(0.12, 1.22, -0.29), Vector3(0, 0, 12))
	box(r, "TapeB", Vector3(0.1, 0.06, 0.01), "duct_tape", Vector3(-0.15, 0.9, -0.28), Vector3(0, 0, -8))
	box(r, "PouchL", Vector3(0.12, 0.12, 0.07), "leather_brown", Vector3(-0.18, 0.76, -0.27))
	box(r, "PouchR", Vector3(0.12, 0.12, 0.07), "leather_brown", Vector3(0.18, 0.76, -0.27))
	cyl(r, "Belt", 0.33, 0.33, 0.06, "webbing_olive", Vector3(0, 0.82, 0), Vector3.ZERO, Vector3(1, 1, 0.8))
	_save_scene(r, "res://art/models/armor/scrap_hazmat.tscn")

	# ---- 稀有：军用防暴外骨骼 ----
	r = Node3D.new()
	r.name = "RiotExoPlate"
	box(r, "ChestCore", Vector3(0.6, 0.52, 0.42), "worn_steel", Vector3(0, 1.17, 0))
	box(r, "ChestPlate", Vector3(0.5, 0.3, 0.06), "worn_steel", Vector3(0, 1.22, -0.23), Vector3(-10, 0, 0))
	box(r, "Grate", Vector3(0.22, 0.08, 0.02), "dark_alloy", Vector3(0, 1.05, -0.215))
	box(r, "AbsA", Vector3(0.46, 0.12, 0.38), "rust_metal", Vector3(0, 0.86, 0))
	box(r, "AbsB", Vector3(0.42, 0.12, 0.36), "rust_metal", Vector3(0, 0.73, 0))
	for s in [-1, 1]:
		sph(r, "Pauldron%d" % s, 0.18, "worn_steel", Vector3(0.38 * s, 1.44, 0), Vector3(1.25, 0.8, 1.15))
		box(r, "PauldronRim%d" % s, Vector3(0.34, 0.04, 0.4), "rust_metal", Vector3(0.39 * s, 1.37, 0), Vector3(0, 0, -20 * s))
		sph(r, "Knee%d" % s, 0.085, "worn_steel", Vector3(0.13 * s, 0.45, -0.1), Vector3(1, 1.1, 0.8))
		cyl(r, "Strut%d" % s, 0.02, 0.02, 0.55, "dark_alloy", Vector3(0.2 * s, 0.4, 0.02))
		cyl(r, "ShinGuard%d" % s, 0.09, 0.1, 0.3, "worn_steel", Vector3(0.13 * s, 0.22, -0.02))
	cyl(r, "Webbing", 0.31, 0.31, 0.08, "webbing_olive", Vector3(0, 0.63, 0), Vector3.ZERO, Vector3(1, 1, 0.85))
	for i in 4:
		box(r, "Pouch%d" % i, Vector3(0.1, 0.1, 0.06), "webbing_olive", Vector3(-0.22 + i * 0.145, 0.62, -0.27))
	box(r, "Bandolier", Vector3(0.05, 0.75, 0.02), "leather_brown", Vector3(0, 1.05, -0.26), Vector3(0, 0, 32))
	_save_scene(r, "res://art/models/armor/riot_exo.tscn")

	# ---- 暗金级：旧世界圣盾动力甲（暗合金 + 青蓝导管 + 护盾发生器）----
	r = Node3D.new()
	r.name = "RelicExoskeleton"
	box(r, "Chest", Vector3(0.62, 0.56, 0.44), "dark_alloy", Vector3(0, 1.16, 0))
	box(r, "ChestFront", Vector3(0.5, 0.36, 0.05), "dark_alloy", Vector3(0, 1.2, -0.24), Vector3(-8, 0, 0))
	cyl(r, "ArcCore", 0.065, 0.065, 0.02, "energy_cyan", Vector3(0, 1.22, -0.27), Vector3(90, 0, 0))
	for s in [-1, 1]:
		box(r, "ConduitV%d" % s, Vector3(0.035, 0.42, 0.012), "energy_cyan", Vector3(0.13 * s, 1.1, -0.255))
		box(r, "ConduitH%d" % s, Vector3(0.16, 0.03, 0.012), "energy_cyan", Vector3(0.11 * s, 1.33, -0.262))
		cyl(r, "ShieldGen%d" % s, 0.16, 0.19, 0.2, "dark_alloy", Vector3(0.41 * s, 1.43, 0), Vector3(0, 0, 90 * s))
		tor(r, "ShieldRing%d" % s, 0.15, 0.18, "energy_cyan", Vector3(0.52 * s, 1.43, 0), Vector3(0, 0, 90))
		cyl(r, "Thigh%d" % s, 0.11, 0.1, 0.35, "dark_alloy", Vector3(0.13 * s, 0.55, 0))
		box(r, "ThighLine%d" % s, Vector3(0.02, 0.28, 0.01), "energy_cyan", Vector3(0.13 * s, 0.55, -0.11))
		cyl(r, "Shin%d" % s, 0.1, 0.11, 0.38, "dark_alloy", Vector3(0.13 * s, 0.2, -0.01))
		box(r, "ShinLine%d" % s, Vector3(0.02, 0.28, 0.01), "energy_cyan", Vector3(0.13 * s, 0.22, -0.115))
		sph(r, "Knee%d" % s, 0.08, "worn_steel", Vector3(0.13 * s, 0.38, -0.08))
	for i in 3:
		box(r, "AbsPlate%d" % i, Vector3(0.44 - i * 0.03, 0.1, 0.38), "dark_alloy", Vector3(0, 0.86 - i * 0.11, 0))
		box(r, "AbsSeam%d" % i, Vector3(0.3, 0.012, 0.01), "energy_cyan", Vector3(0, 0.81 - i * 0.11, -0.19))
	box(r, "BackUnit", Vector3(0.36, 0.4, 0.14), "dark_alloy", Vector3(0, 1.2, 0.28))
	omni(r, "CoreLight", CYAN, 0.9, 2.5, Vector3(0, 1.2, -0.45))
	_save_scene(r, "res://art/models/armor/relic_exo.tscn")

	# ---- 头盔（头部中心约 y=1.66）----
	r = Node3D.new()
	r.name = "GasMaskHood"
	sph(r, "Hood", 0.25, "hood_olive", Vector3(0, 1.69, 0.03), Vector3(1.0, 1.1, 1.05))
	box(r, "Mask", Vector3(0.2, 0.14, 0.08), "rubber_black", Vector3(0, 1.59, -0.2))
	for s in [-1, 1]:
		cyl(r, "Filter%d" % s, 0.04, 0.045, 0.07, "rubber_black", Vector3(0.09 * s, 1.54, -0.24), Vector3(60, 0, 25 * s))
		cyl(r, "Goggle%d" % s, 0.045, 0.045, 0.03, "goggle_glow", Vector3(0.075 * s, 1.69, -0.215), Vector3(90, 0, 0))
	_save_scene(r, "res://art/models/armor/gas_mask_hood.tscn")

	r = Node3D.new()
	r.name = "RiotHelmet"
	sph(r, "Shell", 0.245, "worn_steel", Vector3(0, 1.72, 0.0), Vector3(1.0, 0.92, 1.08))
	box(r, "Visor", Vector3(0.27, 0.09, 0.04), "dark_glass", Vector3(0, 1.67, -0.235))
	box(r, "Grille", Vector3(0.15, 0.08, 0.05), "dark_alloy", Vector3(0, 1.57, -0.21))
	box(r, "TopPlate", Vector3(0.08, 0.04, 0.3), "rust_metal", Vector3(0, 1.94, 0))
	box(r, "NeckGuard", Vector3(0.36, 0.08, 0.14), "rust_metal", Vector3(0, 1.58, 0.14))
	_save_scene(r, "res://art/models/armor/riot_helmet.tscn")

	r = Node3D.new()
	r.name = "RelicHelm"
	sph(r, "Shell", 0.245, "dark_alloy", Vector3(0, 1.7, 0.0), Vector3(1.0, 1.05, 1.12))
	box(r, "VisorH", Vector3(0.2, 0.035, 0.02), "energy_cyan", Vector3(0, 1.7, -0.27))
	box(r, "VisorV", Vector3(0.035, 0.1, 0.02), "energy_cyan", Vector3(0, 1.63, -0.268))
	box(r, "Crest", Vector3(0.05, 0.06, 0.32), "worn_steel", Vector3(0, 1.94, 0))
	box(r, "Jaw", Vector3(0.24, 0.08, 0.1), "dark_alloy", Vector3(0, 1.55, -0.18))
	_save_scene(r, "res://art/models/armor/relic_helm.tscn")

	# ---- 小件防具（仅地面模型，自身原点）----
	r = Node3D.new()
	r.name = "TacticalGloves"
	for s in [-1, 1]:
		box(r, "Palm%d" % s, Vector3(0.1, 0.04, 0.12), "leather_brown", Vector3(0.09 * s, 0.02, 0))
		box(r, "Fingers%d" % s, Vector3(0.09, 0.03, 0.08), "leather_brown", Vector3(0.09 * s, 0.02, -0.1))
		box(r, "Knuckle%d" % s, Vector3(0.09, 0.02, 0.03), "worn_steel", Vector3(0.09 * s, 0.045, -0.05))
		cyl(r, "Cuff%d" % s, 0.05, 0.05, 0.06, "webbing_olive", Vector3(0.09 * s, 0.03, 0.09), Vector3(90, 0, 0))
	_save_scene(r, "res://art/models/armor/gloves.tscn")

	r = Node3D.new()
	r.name = "CombatBoots"
	for s in [-1, 1]:
		box(r, "Foot%d" % s, Vector3(0.12, 0.1, 0.26), "leather_brown", Vector3(0.09 * s, 0.05, -0.04))
		box(r, "Sole%d" % s, Vector3(0.13, 0.03, 0.28), "rubber_black", Vector3(0.09 * s, 0.015, -0.04))
		cyl(r, "Shaft%d" % s, 0.065, 0.07, 0.22, "leather_brown", Vector3(0.09 * s, 0.18, 0.04))
		box(r, "Toecap%d" % s, Vector3(0.125, 0.05, 0.06), "rust_metal", Vector3(0.09 * s, 0.06, -0.16))
	_save_scene(r, "res://art/models/armor/boots.tscn")

	r = Node3D.new()
	r.name = "AmmoBelt"
	tor(r, "Belt", 0.16, 0.2, "leather_brown", Vector3(0, 0.03, 0), Vector3.ZERO, Vector3(1, 0.4, 0.75))
	for i in 9:
		var a := deg_to_rad(-60 + i * 15)
		cyl(r, "Round%d" % i, 0.012, 0.012, 0.07, "brass", Vector3(sin(a) * 0.19, 0.05, -cos(a) * 0.14))
	box(r, "Buckle", Vector3(0.06, 0.04, 0.02), "worn_steel", Vector3(0, 0.03, 0.15))
	_save_scene(r, "res://art/models/armor/ammo_belt.tscn")


func _build_trinkets() -> void:
	var r := Node3D.new()
	r.name = "RadRing"
	tor(r, "Band", 0.08, 0.11, "brass", Vector3(0, 0.02, 0))
	sph(r, "Gem", 0.04, "acid_glow", Vector3(0, 0.04, -0.1))
	box(r, "Setting", Vector3(0.06, 0.02, 0.06), "dark_alloy", Vector3(0, 0.02, -0.1))
	_save_scene(r, "res://art/models/trinkets/rad_ring.tscn")

	r = Node3D.new()
	r.name = "TacticalChip"
	box(r, "Board", Vector3(0.2, 0.02, 0.14), "dark_alloy", Vector3(0, 0.01, 0))
	box(r, "Die", Vector3(0.07, 0.025, 0.07), "rubber_black", Vector3(0, 0.03, 0))
	box(r, "TraceA", Vector3(0.16, 0.004, 0.008), "energy_cyan", Vector3(0, 0.022, 0.05))
	box(r, "TraceB", Vector3(0.008, 0.004, 0.1), "energy_cyan", Vector3(0.07, 0.022, 0))
	box(r, "TraceC", Vector3(0.008, 0.004, 0.1), "energy_cyan", Vector3(-0.07, 0.022, 0))
	for i in 6:
		box(r, "Pin%d" % i, Vector3(0.01, 0.01, 0.025), "brass", Vector3(-0.075 + i * 0.03, 0.01, -0.08))
	_save_scene(r, "res://art/models/trinkets/tactical_chip.tscn")


# ==================================================================
# 玩家：废土机械师（兜帽长风衣 / 防毒面具橙色护目镜 / 左肩手电 / 动力背包线圈 / 右肩锈蚀护肩）
# ==================================================================

func _build_tech_priest() -> void:
	var r := Node3D.new()
	r.name = "TechPriest"
	# 腿与靴
	for s in [-1, 1]:
		cyl(r, "Leg%d" % s, 0.08, 0.07, 0.62, "leather_brown", Vector3(0.12 * s, 0.44, 0))
		box(r, "Boot%d" % s, Vector3(0.14, 0.17, 0.27), "leather_brown", Vector3(0.12 * s, 0.085, -0.03))
		box(r, "BootStrap%d" % s, Vector3(0.15, 0.03, 0.15), "rust_metal", Vector3(0.12 * s, 0.17, 0.0))
	# 头部底座（兜帽/头盔都覆盖它）
	sph(r, "HeadBase", 0.19, "rubber_black", Vector3(0, 1.65, 0))

	# 长风衣组（装备胸甲时隐藏）
	var coat := _node(r, "Coat", Vector3.ZERO, Vector3.ZERO, true)
	cyl(coat, "CoatSkirt", 0.29, 0.4, 0.9, "coat_canvas", Vector3(0, 0.78, 0.02), Vector3.ZERO, Vector3(1, 1, 0.82))
	cyl(coat, "CoatTorso", 0.34, 0.3, 0.48, "coat_canvas", Vector3(0, 1.3, 0), Vector3.ZERO, Vector3(1, 1, 0.8))
	for i in 7:
		var a := deg_to_rad(-70 + i * 23.0)
		box(coat, "Tatter%d" % i, Vector3(0.09, 0.26, 0.015), "coat_canvas", Vector3(sin(a) * 0.38, 0.27, -cos(a) * 0.32), Vector3(8, rad_to_deg(-a), (i % 3 - 1) * 9.0))
	box(coat, "Collar", Vector3(0.42, 0.1, 0.32), "coat_canvas", Vector3(0, 1.53, 0.02))
	sph(coat, "Pauldron", 0.2, "rust_metal", Vector3(0.38, 1.48, 0), Vector3(1.1, 0.75, 1.15))
	for i in 3:
		sph(coat, "Rivet%d" % i, 0.018, "worn_steel", Vector3(0.38 + (i - 1) * 0.08, 1.62, -0.12))
	box(coat, "Stitch", Vector3(0.012, 0.3, 0.012), "duct_tape", Vector3(0.38, 1.5, -0.2), Vector3(-30, 0, 0))
	cyl(coat, "Belt", 0.31, 0.31, 0.06, "leather_brown", Vector3(0, 0.84, 0), Vector3.ZERO, Vector3(1, 1, 0.82))
	box(coat, "PouchL", Vector3(0.13, 0.13, 0.08), "leather_brown", Vector3(-0.16, 0.78, -0.27))
	box(coat, "PouchR", Vector3(0.13, 0.13, 0.08), "leather_brown", Vector3(0.16, 0.78, -0.27))
	box(coat, "DogTag", Vector3(0.03, 0.045, 0.005), "worn_steel", Vector3(0.02, 1.35, -0.25))

	# 兜帽 + 防毒面具组（装备头盔时隐藏）
	var hood := _node(r, "Hood", Vector3.ZERO, Vector3.ZERO, true)
	sph(hood, "HoodShell", 0.25, "hood_olive", Vector3(0, 1.69, 0.03), Vector3(1.0, 1.1, 1.05))
	box(hood, "HoodDrape", Vector3(0.36, 0.22, 0.12), "hood_olive", Vector3(0, 1.5, 0.15))
	box(hood, "Mask", Vector3(0.19, 0.13, 0.08), "rubber_black", Vector3(0, 1.59, -0.2))
	for s in [-1, 1]:
		cyl(hood, "Goggle%d" % s, 0.046, 0.046, 0.035, "goggle_glow", Vector3(0.075 * s, 1.69, -0.215), Vector3(90, 0, 0))
		tor(hood, "GoggleRim%d" % s, 0.04, 0.055, "worn_steel", Vector3(0.075 * s, 1.69, -0.205), Vector3(90, 0, 0))
	cyl(hood, "Filter", 0.045, 0.05, 0.08, "rubber_black", Vector3(0, 1.53, -0.26), Vector3(55, 0, 0))
	tor(hood, "Hose", 0.05, 0.075, "rubber_black", Vector3(0.08, 1.45, -0.2), Vector3(0, 0, 80), Vector3(1, 1.6, 1))

	# 左肩手电（光源挂点）
	var lamp := _node(r, "ShoulderLamp", Vector3(-0.31, 1.56, -0.12), Vector3.ZERO, true)
	cyl(lamp, "LampBody", 0.04, 0.045, 0.16, "dark_alloy", Vector3.ZERO, Vector3(90, 0, 0))
	cyl(lamp, "Lens", 0.04, 0.04, 0.01, "lamp_warm", Vector3(0, 0, -0.085), Vector3(90, 0, 0))
	box(lamp, "Mount", Vector3(0.05, 0.06, 0.08), "rust_metal", Vector3(0, -0.05, 0.03))
	var spot := SpotLight3D.new()
	spot.name = "Flashlight"
	spot.position = Vector3(0, 0, -0.1)
	spot.rotation_degrees = Vector3(-16, 4, 0)
	spot.light_color = Color(1.0, 0.82, 0.6)
	spot.light_energy = 6.0
	spot.light_volumetric_fog_energy = 1.6
	spot.shadow_enabled = true
	spot.spot_range = 16.0
	spot.spot_attenuation = 0.8
	spot.spot_angle = 30.0
	spot.spot_angle_attenuation = 1.6
	lamp.add_child(spot)
	_unique_nodes.append(spot)

	# 动力背包：线圈塔 / 压力表 / 排气管 / 挂着的扳手
	var pack := _node(r, "PowerPack", Vector3(0, 0, 0))
	box(pack, "Pack", Vector3(0.44, 0.52, 0.24), "rust_metal", Vector3(0, 1.22, 0.31))
	box(pack, "PackFrame", Vector3(0.48, 0.06, 0.28), "dark_alloy", Vector3(0, 0.95, 0.31))
	cyl(pack, "CoilRod", 0.02, 0.02, 0.42, "worn_steel", Vector3(-0.1, 1.62, 0.32))
	for i in 5:
		tor(pack, "Coil%d" % i, 0.035, 0.06, "copper", Vector3(-0.1, 1.52 + i * 0.045, 0.32))
	sph(pack, "CoilTop", 0.025, "lamp_warm", Vector3(-0.1, 1.84, 0.32))
	cyl(pack, "Capacitor", 0.05, 0.05, 0.22, "copper", Vector3(0.06, 1.56, 0.32))
	cyl(pack, "Exhaust", 0.045, 0.045, 0.38, "heavy_rust", Vector3(0.18, 1.62, 0.36), Vector3(0, 0, -8))
	cyl(pack, "Gauge", 0.06, 0.06, 0.03, "brass", Vector3(0.12, 1.25, 0.44), Vector3(90, 0, 0))
	cyl(pack, "GaugeFace", 0.05, 0.05, 0.005, "goggle_glow", Vector3(0.12, 1.25, 0.457), Vector3(90, 0, 0))
	box(pack, "VentLight", Vector3(0.12, 0.03, 0.01), "lamp_warm", Vector3(-0.08, 1.08, 0.435))
	for i in 3:
		box(pack, "Wrench%d" % i, Vector3(0.025, 0.24, 0.01), "worn_steel", Vector3(0.12 + i * 0.05, 0.86, 0.44), Vector3(0, 0, (i - 1) * 8.0))
	tor(pack, "CableA", 0.08, 0.1, "rubber_black", Vector3(-0.2, 1.4, 0.2), Vector3(0, 0, 90))

	# 右臂 + 武器挂点（WeaponPivot 位于右肩，手臂朝 -Z）
	var pivot := _node(r, "WeaponPivot", Vector3(0.36, 1.38, -0.02), Vector3.ZERO, true)
	cap(pivot, "UpperArm", 0.075, 0.5, "coat_canvas", Vector3(0, 0, -0.2), Vector3(90, 0, 0))
	sph(pivot, "Hand", 0.06, "leather_brown", Vector3(0, -0.01, -0.45))
	_node(pivot, "WeaponSocket", Vector3(0, -0.01, -0.46), Vector3.ZERO, true)
	# 左臂 + 盾牌挂点
	var arm_l := _node(r, "ArmL", Vector3(-0.36, 1.38, -0.02), Vector3(-65, 0, 0), true)
	cap(arm_l, "UpperArm", 0.075, 0.5, "coat_canvas", Vector3(0, 0, -0.2), Vector3(90, 0, 0))
	sph(arm_l, "Hand", 0.06, "leather_brown", Vector3(0, -0.01, -0.45))
	_node(arm_l, "ShieldSocket", Vector3(-0.08, 0.0, -0.3), Vector3(0, 90, 0), true)

	# 装备挂点
	_node(r, "ArmorSocket", Vector3.ZERO, Vector3.ZERO, true)
	_node(r, "HelmetSocket", Vector3.ZERO, Vector3.ZERO, true)
	_save_scene(r, "res://art/models/characters/tech_priest.tscn")


# ==================================================================
# 敌人（面向 -Z；AttackPivot 为攻击动画旋转点）
# ==================================================================

func _build_enemies() -> void:
	# ---- 下水道变异爬虫 ----
	var r := Node3D.new()
	r.name = "SewerCrawler"
	cap(r, "Body", 0.22, 0.95, "fur_crawler", Vector3(0, 0.48, 0.05), Vector3(90, 0, 0), Vector3(1, 1, 0.9))
	sph(r, "Haunch", 0.25, "fur_crawler", Vector3(0, 0.5, 0.36), Vector3(1, 0.9, 1))
	for i in 3:
		box(r, "Rib%d" % i, Vector3(0.015, 0.16, 0.025), "bone", Vector3(0.21, 0.47, -0.1 + i * 0.07), Vector3(0, 0, 10))
	var pustules := [[0.0, 0.7, -0.05, 0.09], [0.1, 0.66, 0.12, 0.06], [-0.09, 0.68, 0.2, 0.07], [0.05, 0.69, 0.32, 0.05],
		[-0.12, 0.62, -0.1, 0.05], [0.13, 0.62, -0.18, 0.045], [-0.04, 0.7, 0.42, 0.06], [0.08, 0.72, 0.05, 0.04]]
	for i in pustules.size():
		var p: Array = pustules[i]
		sph(r, "Pustule%d" % i, p[3], "acid_glow", Vector3(p[0], p[1], p[2]))
	omni(r, "ToxicGlow", ACID, 0.6, 1.8, Vector3(0, 0.9, 0.1))
	var head := _node(r, "AttackPivot", Vector3(0, 0.52, -0.38), Vector3.ZERO, true)
	sph(head, "Skull", 0.15, "fur_crawler", Vector3(0, 0, -0.1), Vector3(0.9, 0.85, 1.25))
	cyl(head, "Snout", 0.05, 0.09, 0.2, "flesh_mutant", Vector3(0, -0.03, -0.3), Vector3(-90, 0, 0))
	box(head, "Jaw", Vector3(0.12, 0.04, 0.16), "flesh_mutant", Vector3(0, -0.1, -0.26), Vector3(18, 0, 0))
	for s in [-1, 1]:
		box(head, "Ear%d" % s, Vector3(0.08, 0.11, 0.02), "flesh_mutant", Vector3(0.09 * s, 0.13, -0.03), Vector3(-10, 0, 25 * s))
		sph(head, "Eye%d" % s, 0.022, "acid_glow", Vector3(0.07 * s, 0.05, -0.2))
		box(head, "Fang%d" % s, Vector3(0.015, 0.06, 0.015), "bone", Vector3(0.03 * s, -0.08, -0.37))
	for leg in [[-0.16, -0.25], [0.16, -0.25], [-0.17, 0.33], [0.17, 0.33]]:
		var lx: float = leg[0]
		var lz: float = leg[1]
		cap(r, "Leg_%d_%d" % [int(lx * 100), int(lz * 100)], 0.045, 0.46, "fur_crawler", Vector3(lx, 0.22, lz), Vector3(15 if lz < 0 else -15, 0, 12 * signf(lx)))
		box(r, "Claw_%d_%d" % [int(lx * 100), int(lz * 100)], Vector3(0.07, 0.02, 0.08), "bone", Vector3(lx * 1.25, 0.01, lz - 0.05))
	var tail := _node(r, "Tail", Vector3(0, 0.5, 0.6), Vector3(-15, 0, 0))
	var seg_parent: Node3D = tail
	for i in 6:
		var rr := 0.05 - i * 0.007
		cyl(seg_parent, "TailSeg%d" % i, rr * 0.85, rr, 0.18, "flesh_mutant", Vector3(0, 0, 0.09), Vector3(90, 0, 0))
		seg_parent = _node(seg_parent, "TailJoint%d" % i, Vector3(0, 0, 0.17), Vector3(-14, 0, 0))
	_save_scene(r, "res://art/models/enemies/sewer_crawler.tscn")

	# ---- 辐射管道行尸（Sewage Mutant）----
	r = Node3D.new()
	r.name = "SewageMutant"
	for s in [-1, 1]:
		cyl(r, "Leg%d" % s, 0.13, 0.11, 0.85, "suit_olive", Vector3(0.19 * s, 0.47, 0))
		box(r, "Boot%d" % s, Vector3(0.19, 0.2, 0.32), "leather_brown", Vector3(0.19 * s, 0.1, -0.04))
	cyl(r, "Torso", 0.44, 0.36, 0.82, "suit_olive", Vector3(0, 1.28, 0), Vector3.ZERO, Vector3(1, 1, 0.82))
	sph(r, "Belly", 0.27, "flesh_mutant", Vector3(0, 1.05, -0.2), Vector3(1.1, 1, 0.8))
	box(r, "Apron", Vector3(0.5, 0.5, 0.03), "suit_olive", Vector3(0, 0.88, -0.3), Vector3(-6, 0, 0))
	sph(r, "Head", 0.2, "rubber_black", Vector3(0, 1.86, -0.12))
	for s in [-1, 1]:
		cyl(r, "Lens%d" % s, 0.055, 0.055, 0.03, "acid_glow", Vector3(0.08 * s, 1.9, -0.3), Vector3(90, 0, 0))
		cyl(r, "Tank%d" % s, 0.17, 0.17, 0.68, "heavy_rust", Vector3(0.17 * s, 1.55, 0.36))
		sph(r, "TankCap%d" % s, 0.16, "heavy_rust", Vector3(0.17 * s, 1.89, 0.36), Vector3(1, 0.6, 1))
		sph(r, "Leak%d" % s, 0.05, "acid_glow", Vector3(0.17 * s + 0.1 * s, 1.75, 0.42))
		box(r, "Drip%d" % s, Vector3(0.025, 0.3, 0.025), "acid_glow", Vector3(0.17 * s + 0.12 * s, 1.55, 0.44))
		tor(r, "Hose%d" % s, 0.1, 0.13, "copper", Vector3(0.22 * s, 1.75, 0.05), Vector3(90, 0, 90), Vector3(1, 1, 1.4))
	cyl(r, "Filter", 0.06, 0.07, 0.12, "rust_metal", Vector3(0, 1.78, -0.32), Vector3(70, 0, 0))
	omni(r, "AcidGlow", ACID, 0.7, 2.5, Vector3(0, 1.7, 0.6))
	var arms := _node(r, "AttackPivot", Vector3(0, 1.55, -0.05), Vector3.ZERO, true)
	cap(arms, "ArmR", 0.15, 0.85, "flesh_mutant", Vector3(0.45, -0.25, -0.25), Vector3(55, 0, -12))
	sph(arms, "FistR", 0.13, "flesh_mutant", Vector3(0.5, -0.5, -0.55))
	cyl(arms, "PipeArm", 0.1, 0.11, 0.65, "rust_metal", Vector3(-0.45, -0.25, -0.3), Vector3(60, 0, 10))
	cyl(arms, "PipeMouth", 0.12, 0.1, 0.08, "heavy_rust", Vector3(-0.48, -0.42, -0.6), Vector3(60, 0, 10))
	sph(arms, "PipeAcid", 0.06, "acid_glow", Vector3(-0.5, -0.47, -0.66))
	_save_scene(r, "res://art/models/enemies/sewage_mutant.tscn")

	# ---- 精英头目：失控排污重型机甲“清道夫-IV型” ----
	r = Node3D.new()
	r.name = "ScavengerMech"
	for s in [-1, 1]:
		box(r, "Thigh%d" % s, Vector3(0.3, 0.6, 0.34), "dark_alloy", Vector3(0.36 * s, 0.9, 0))
		box(r, "Shin%d" % s, Vector3(0.34, 0.6, 0.42), "rust_metal", Vector3(0.38 * s, 0.38, -0.05))
		box(r, "Foot%d" % s, Vector3(0.42, 0.14, 0.62), "heavy_rust", Vector3(0.38 * s, 0.07, -0.1))
		sph(r, "KneeJoint%d" % s, 0.14, "worn_steel", Vector3(0.37 * s, 0.66, -0.12))
	box(r, "Hull", Vector3(1.0, 0.92, 0.82), "rust_metal", Vector3(0, 1.66, 0))
	box(r, "Pelvis", Vector3(0.75, 0.3, 0.6), "dark_alloy", Vector3(0, 1.15, 0))
	box(r, "CockpitFrame", Vector3(0.46, 0.44, 0.06), "dark_alloy", Vector3(0, 1.7, -0.42))
	sph(r, "Faceplate", 0.17, "worn_steel", Vector3(0, 1.7, -0.42), Vector3(1, 1.1, 0.5))
	for s in [-1, 1]:
		sph(r, "Sensor%d" % s, 0.035, "sensor_red", Vector3(0.07 * s, 1.75, -0.5))
	box(r, "Vent", Vector3(0.3, 0.12, 0.04), "dark_alloy", Vector3(0, 1.38, -0.42))
	box(r, "VentGlow", Vector3(0.22, 0.04, 0.01), "lamp_warm", Vector3(0, 1.38, -0.445))
	box(r, "HazardPad", Vector3(0.5, 0.2, 0.6), "hazard_stripes", Vector3(0.6, 2.15, 0), Vector3(0, 0, -18))
	cyl(r, "Beacon", 0.06, 0.06, 0.08, "lamp_warm", Vector3(0.45, 2.33, 0.05))
	omni(r, "BeaconLight", WARM, 1.5, 4.0, Vector3(0.45, 2.45, 0.05))
	cyl(r, "SludgeTank", 0.34, 0.34, 0.9, "toxic_glass", Vector3(0, 2.18, 0.42), Vector3(0, 0, 90))
	for i in 3:
		tor(r, "TankBand%d" % i, 0.33, 0.37, "heavy_rust", Vector3(-0.35 + i * 0.35, 2.18, 0.42), Vector3(0, 0, 90))
	box(r, "SludgeDrip", Vector3(0.04, 0.5, 0.04), "acid_glow", Vector3(-0.2, 1.75, 0.52))
	omni(r, "SludgeGlow", ACID, 1.2, 3.0, Vector3(0, 2.2, 0.9))
	for s in [-1, 1]:
		cyl(r, "Stack%d" % s, 0.05, 0.05, 0.4, "heavy_rust", Vector3(-0.32 + s * 0.08, 2.35, 0.1))
	var claw_arm := _node(r, "AttackPivot", Vector3(0.62, 1.9, -0.05), Vector3.ZERO, true)
	cyl(claw_arm, "UpperArm", 0.14, 0.14, 0.7, "dark_alloy", Vector3(0.12, -0.3, -0.2), Vector3(50, 0, -10))
	cyl(claw_arm, "Piston", 0.05, 0.05, 0.6, "worn_steel", Vector3(0.28, -0.25, -0.25), Vector3(45, 0, -10))
	box(claw_arm, "Forearm", Vector3(0.3, 0.3, 0.5), "rust_metal", Vector3(0.2, -0.58, -0.62), Vector3(30, 0, 0))
	box(claw_arm, "JawUpper", Vector3(0.28, 0.08, 0.5), "heavy_rust", Vector3(0.2, -0.6, -1.02), Vector3(15, 0, 0))
	box(claw_arm, "JawLower", Vector3(0.28, 0.08, 0.45), "heavy_rust", Vector3(0.2, -0.85, -0.98), Vector3(-25, 0, 0))
	for i in 4:
		box(claw_arm, "Tooth%d" % i, Vector3(0.04, 0.08, 0.04), "worn_steel", Vector3(0.1 + i * 0.065, -0.68, -1.2), Vector3(15, 0, 0))
	cyl(r, "LeftArm", 0.1, 0.1, 0.8, "dark_alloy", Vector3(-0.65, 1.55, -0.15), Vector3(20, 0, 15))
	for i in 3:
		box(r, "LeftClaw%d" % i, Vector3(0.05, 0.25, 0.05), "rust_metal", Vector3(-0.78 + i * 0.06, 1.1, -0.28), Vector3(-15, 0, (i - 1) * 15.0))
	_save_scene(r, "res://art/models/enemies/scavenger_mech.tscn")


# ==================================================================
# 环境道具
# ==================================================================

func _build_props() -> void:
	var r := Node3D.new()
	r.name = "Lantern"
	box(r, "Bracket", Vector3(0.04, 0.04, 0.45), "rust_metal", Vector3(0, 0.3, -0.22))
	box(r, "Hook", Vector3(0.02, 0.12, 0.02), "rust_metal", Vector3(0, 0.24, -0.43))
	box(r, "Cage", Vector3(0.14, 0.22, 0.14), "rust_metal", Vector3(0, 0.08, -0.43))
	box(r, "Glass", Vector3(0.1, 0.16, 0.1), "lamp_warm", Vector3(0, 0.08, -0.43))
	cyl(r, "Roof", 0.02, 0.1, 0.06, "rust_metal", Vector3(0, 0.22, -0.43))
	_save_scene(r, "res://art/models/props/lantern.tscn")

	r = Node3D.new()
	r.name = "Railing"
	for i in 3:
		cyl(r, "Post%d" % i, 0.025, 0.025, 0.9, "rust_metal", Vector3(-1.0 + i * 1.0, 0.45, 0))
	cyl(r, "RailTop", 0.022, 0.022, 2.0, "rust_metal", Vector3(0, 0.88, 0), Vector3(0, 0, 90))
	cyl(r, "RailMid", 0.018, 0.018, 2.0, "heavy_rust", Vector3(0, 0.48, 0), Vector3(0, 0, 90))
	_save_scene(r, "res://art/models/props/railing.tscn")

	r = Node3D.new()
	r.name = "EmberPile"
	for i in 5:
		var a := i * 1.3
		box(r, "Ember%d" % i, Vector3(0.12, 0.05, 0.09), "thermite_glow", Vector3(cos(a) * 0.12, 0.03, sin(a) * 0.1), Vector3(0, rad_to_deg(a), 8))
	box(r, "Ash", Vector3(0.4, 0.03, 0.35), "rubber_black", Vector3(0, 0.01, 0))
	omni(r, "EmberLight", WARM, 1.4, 3.5, Vector3(0, 0.4, 0))
	_save_scene(r, "res://art/models/props/ember_pile.tscn")

	r = Node3D.new()
	r.name = "OutflowPipe"
	cyl(r, "Pipe", 0.35, 0.35, 1.0, "heavy_rust", Vector3(0, 0.6, 0), Vector3(90, 0, 0))
	tor(r, "Flange", 0.33, 0.42, "rust_metal", Vector3(0, 0.6, -0.5), Vector3(90, 0, 0))
	cyl(r, "Sludge", 0.3, 0.3, 0.02, "acid_glow", Vector3(0, 0.6, -0.49), Vector3(90, 0, 0))
	box(r, "Stream", Vector3(0.25, 0.6, 0.05), "acid_glow", Vector3(0, 0.3, -0.56))
	_save_scene(r, "res://art/models/props/outflow_pipe.tscn")
