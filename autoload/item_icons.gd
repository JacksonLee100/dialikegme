extends Node
## 物品图标渲染器（Autoload: ItemIcons）
## 用离屏 SubViewport 把每种装备基底的 3D 模型渲染成背包图标并缓存（每个基底只渲染一次）。

signal icon_ready(base_id: StringName)

const ICON_PX := 160

var _cache: Dictionary = {}   # base_id -> Texture2D
var _queue: Array[ItemBaseResource] = []
var _busy := false
var _enabled := true


func _ready() -> void:
	_enabled = DisplayServer.get_name() != "headless"


func get_icon(base: ItemBaseResource) -> Texture2D:
	if base == null:
		return null
	if _cache.has(base.id):
		return _cache[base.id]
	if _enabled and not _queue.has(base):
		_queue.append(base)
		if not _busy:
			_process_queue()
	return null


func _process_queue() -> void:
	_busy = true
	while not _queue.is_empty():
		var base: ItemBaseResource = _queue.pop_front()
		if _cache.has(base.id):
			continue
		var tex := await _render(base)
		if tex != null:
			_cache[base.id] = tex
			icon_ready.emit(base.id)
	_busy = false


func _render(base: ItemBaseResource) -> Texture2D:
	if base.model_scene == null:
		return null
	var aspect := float(base.grid_size.x) / float(base.grid_size.y)
	var vp := SubViewport.new()
	vp.size = Vector2i(int(ICON_PX * minf(aspect, 1.0)), int(ICON_PX / maxf(aspect, 1.0)))
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)

	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.7, 0.72, 0.75)
	env.ambient_light_energy = 0.9
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.glow_enabled = true
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-35, 40, 0)
	key.light_energy = 1.8
	vp.add_child(key)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-20, -150, 0)
	rim.light_energy = 0.8
	rim.light_color = Color(0.7, 0.85, 1.0)
	vp.add_child(rim)

	var holder := Node3D.new()
	vp.add_child(holder)
	var model := base.model_scene.instantiate() as Node3D
	holder.add_child(model)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	vp.add_child(cam)

	if base.is_weapon():
		model.rotation_degrees = Vector3(90, 0, 0)  # 枪管 / 尖端朝上，竖着放进格子
		cam.position = Vector3(3, 0, 0)
		cam.look_at(Vector3.ZERO)
		holder.rotation_degrees = Vector3(0, 0, -12)
	elif base.wearable_visual:
		cam.position = Vector3(1.2, 0.4, -3)        # 穿戴件：正面略侧
		cam.look_at(Vector3.ZERO)
	else:
		cam.position = Vector3(0.8, 2.2, -1.6)      # 小件：俯视
		cam.look_at(Vector3.ZERO)

	await get_tree().process_frame
	# 居中并按视口比例取景
	var aabb := _aabb_in(holder, model)
	model.position -= aabb.get_center() * Vector3.ONE
	var cam_basis := cam.global_transform.basis
	var corners: Array[Vector3] = []
	for i in 8:
		corners.append(cam_basis.inverse() * (aabb.get_endpoint(i) - aabb.get_center()))
	var half_w := 0.0
	var half_h := 0.0
	for c in corners:
		half_w = maxf(half_w, absf(c.x))
		half_h = maxf(half_h, absf(c.y))
	var vp_aspect := float(vp.size.x) / float(vp.size.y)
	cam.size = maxf(half_h * 2.0, half_w * 2.0 / vp_aspect) * 1.12
	cam.near = 0.01
	cam.far = 20.0

	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	vp.queue_free()
	if img == null or img.is_empty():
		return null
	return ImageTexture.create_from_image(img)


func _aabb_in(space: Node3D, node: Node) -> AABB:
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
