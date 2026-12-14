extends Node3D
## 美术预览：把 art/models 下的模型排成展示墙并截图。
## 用法：godot --path . res://tools/art_preview.tscn -- <输出目录>
const ROWS := [
	["characters/tech_priest", "armor/scrap_hazmat", "armor/riot_exo", "armor/relic_exo", "enemies/sewer_crawler", "enemies/sewage_mutant", "enemies/scavenger_mech"],
	["weapons/crowbar", "weapons/thermite_wrench", "weapons/scrap_pistol", "weapons/scrap_rifle", "weapons/pulse_rifle", "weapons/riot_shield"],
	["armor/gas_mask_hood", "armor/riot_helmet", "armor/relic_helm", "armor/gloves", "armor/boots", "armor/ammo_belt", "trinkets/rad_ring", "trinkets/tactical_chip"],
]

func _ready() -> void:
	var out_dir: String = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "user://"
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.16, 0.18, 0.2)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.6, 0.65, 0.7)
	env.ambient_light_energy = 0.6
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.glow_enabled = true
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 35, 0)
	sun.light_energy = 1.6
	add_child(sun)
	# 第一排：全身模型（大尺度）
	var x := 0.0
	for p in ROWS[0]:
		var m: Node3D = load("res://art/models/%s.tscn" % p).instantiate()
		add_child(m)
		m.position = Vector3(x, 0, 0)
		m.rotation_degrees.y = 20
		x += 1.6 if not p.ends_with("mech") else 2.4
	# 第二排：武器（放大 1.8 倍，竖排侧视）
	for i in ROWS[1].size():
		var w: Node3D = load("res://art/models/%s.tscn" % ROWS[1][i]).instantiate()
		add_child(w)
		w.scale = Vector3.ONE * 1.6
		w.position = Vector3(0.6 + i * 1.75, 0.3, -2.6)
		w.rotation_degrees = Vector3(0, -90, 0)
		if ROWS[1][i].ends_with("shield"):
			w.rotation_degrees = Vector3(0, 20, 0)
			w.position.y = 0.9
	# 第三排：头盔与小件
	for i in ROWS[2].size():
		var s: Node3D = load("res://art/models/%s.tscn" % ROWS[2][i]).instantiate()
		add_child(s)
		var is_helmet: bool = ROWS[2][i].contains("helm") or ROWS[2][i].contains("hood")
		s.scale = Vector3.ONE * (1.6 if is_helmet else 2.6)
		s.position = Vector3(i * 1.25 + 0.6, -2.3 if is_helmet else 0.15, -4.4)
		s.rotation_degrees.y = 20
	var cam := Camera3D.new()
	add_child(cam)
	cam.position = Vector3(5.0, 4.6, -10.5)
	cam.look_at(Vector3(5.0, 0.5, -1.5))
	cam.fov = 58
	cam.make_current()
	for i in 20:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out_dir.path_join("art_preview.png"))
	get_tree().quit()
