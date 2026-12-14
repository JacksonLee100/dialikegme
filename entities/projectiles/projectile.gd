class_name Projectile
extends Node3D
## 远程武器弹丸：每个物理帧沿速度方向做射线步进，命中敌人(Layer 2) 回调，撞到障碍(Layer 5) 消失。

const MASK_ENEMY := 1 << 1
const MASK_OBSTACLE := 1 << 4

var velocity: Vector3 = Vector3.ZERO
var max_distance: float = 15.0
var pierce: int = 0
var color: Color = Color(1.0, 0.6, 0.2)
var on_hit: Callable ## func(enemy: Node3D, projectile: Projectile)

var _traveled: float = 0.0
var _hit: Array[RID] = []


static func spawn(host: Node, origin: Vector3, direction: Vector3, speed: float, p_range: float, p_color: Color, p_pierce: int, p_on_hit: Callable) -> Projectile:
	var p := Projectile.new()
	p.velocity = direction.normalized() * speed
	p.max_distance = p_range
	p.color = p_color
	p.pierce = p_pierce
	p.on_hit = p_on_hit
	var tree := host.get_tree()
	(tree.current_scene if tree.current_scene != null else tree.root).add_child(p)
	p.global_position = origin
	p.look_at(origin + direction, Vector3.UP)
	p.reset_physics_interpolation()
	return p


func _ready() -> void:
	var tracer := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.05, 0.05, 0.7)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(color.r * 3.0, color.g * 3.0, color.b * 3.0)
	box.material = mat
	tracer.mesh = box
	tracer.position.z = 0.35
	tracer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(tracer)
	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = 1.5
	light.omni_range = 2.5
	add_child(light)


func _physics_process(delta: float) -> void:
	var step := velocity * delta
	var from := global_position
	var to := from + step
	var space := get_world_3d().direct_space_state
	var guard := 0
	while guard < 4:
		guard += 1
		var q := PhysicsRayQueryParameters3D.create(from, to, MASK_ENEMY | MASK_OBSTACLE, _hit)
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			break
		var collider: CollisionObject3D = hit.collider
		if collider.collision_layer & MASK_ENEMY and collider.is_in_group("enemies") and collider.is_alive():
			_hit.append(collider.get_rid())
			if on_hit.is_valid():
				on_hit.call(collider, self)
			if pierce <= 0:
				_impact(hit.position)
				return
			pierce -= 1
			from = hit.position
		else:
			_impact(hit.position)
			return
	global_position = to
	_traveled += step.length()
	if _traveled >= max_distance:
		queue_free()


func _impact(pos: Vector3) -> void:
	Vfx.sparks(self, pos, color, 10, 3.5)
	queue_free()
