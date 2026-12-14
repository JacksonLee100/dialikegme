class_name Vfx
extends RefCounted
## 轻量一次性特效：冲击环、电弧、火花、枪口闪光。全部自动销毁，不需要预制场景。

static func _host(from: Node) -> Node:
	var tree := from.get_tree()
	return tree.current_scene if tree.current_scene != null else tree.root


static func _unshaded(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = color
	return m


## 地面扩散冲击环（EMP 新星 / 辐射光环）
static func ring(from: Node, pos: Vector3, color: Color, radius: float, duration: float = 0.45) -> void:
	var mi := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.85
	torus.outer_radius = 1.0
	torus.rings = 32
	torus.ring_segments = 6
	var mat := _unshaded(Color(color.r * 2.0, color.g * 2.0, color.b * 2.0, 0.9))
	torus.material = mat
	mi.mesh = torus
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_host(from).add_child(mi)
	mi.global_position = pos + Vector3.UP * 0.15
	mi.scale = Vector3(0.2, 0.3, 0.2)
	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = 3.0
	light.omni_range = radius * 1.5
	mi.add_child(light)
	var tw := mi.create_tween().set_parallel(true)
	tw.tween_property(mi, "scale", Vector3(radius, 0.3, radius), duration).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(mat, "albedo_color:a", 0.0, duration)
	tw.tween_property(light, "light_energy", 0.0, duration)
	tw.chain().tween_callback(mi.queue_free)


## 折线电弧（EMP 连锁 / 电弧放电）
static func arc(from: Node, a: Vector3, b: Vector3, color: Color, duration: float = 0.18) -> void:
	var im := ImmediateMesh.new()
	var mat := _unshaded(Color(color.r * 3.0, color.g * 3.0, color.b * 3.0, 1.0))
	im.surface_begin(Mesh.PRIMITIVE_LINES, mat)
	var segs := 7
	var prev := a
	for i in range(1, segs + 1):
		var t := float(i) / segs
		var p := a.lerp(b, t)
		if i < segs:
			p += Vector3(randf_range(-0.25, 0.25), randf_range(-0.2, 0.25), randf_range(-0.25, 0.25))
		im.surface_add_vertex(prev)
		im.surface_add_vertex(p)
		prev = p
	im.surface_end()
	var mi := MeshInstance3D.new()
	mi.mesh = im
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_host(from).add_child(mi)
	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = 2.5
	light.omni_range = 3.0
	mi.add_child(light)
	light.global_position = b
	var tw := mi.create_tween().set_parallel(true)
	tw.tween_property(mat, "albedo_color:a", 0.0, duration)
	tw.tween_property(light, "light_energy", 0.0, duration)
	tw.chain().tween_callback(mi.queue_free)


## 一次性火花粒子
static func sparks(from: Node, pos: Vector3, color: Color, amount: int = 14, speed: float = 4.0) -> void:
	var p := GPUParticles3D.new()
	p.one_shot = true
	p.emitting = false
	p.amount = amount
	p.lifetime = 0.45
	p.explosiveness = 0.95
	p.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3.UP
	pm.spread = 75.0
	pm.initial_velocity_min = speed * 0.5
	pm.initial_velocity_max = speed
	pm.gravity = Vector3(0, -9.0, 0)
	pm.scale_min = 0.4
	pm.scale_max = 1.0
	p.process_material = pm
	var quad := QuadMesh.new()
	quad.size = Vector2(0.06, 0.06)
	var mat := _unshaded(Color(color.r * 3.0, color.g * 3.0, color.b * 3.0, 1.0))
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	quad.material = mat
	p.draw_pass_1 = quad
	_host(from).add_child(p)
	p.global_position = pos
	p.emitting = true
	p.get_tree().create_timer(1.0).timeout.connect(p.queue_free)


## 枪口闪光：瞬间点光源
static func flash(from: Node, pos: Vector3, color: Color, energy: float = 3.0) -> void:
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = energy
	l.omni_range = 4.0
	l.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_host(from).add_child(l)
	l.global_position = pos
	var tw := l.create_tween()
	tw.tween_property(l, "light_energy", 0.0, 0.08)
	tw.tween_callback(l.queue_free)
