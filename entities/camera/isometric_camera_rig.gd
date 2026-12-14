class_name IsometricCameraRig
extends Node3D
## 斜 45° 俯视相机：Rig(偏航 45°) → SpringArm3D(俯仰) → Camera3D，平滑跟随 + 滚轮缩放。

@export var target: Node3D
@export var follow_speed: float = 7.0
@export var yaw_degrees: float = 45.0
@export var pitch_degrees: float = -45.0
@export var start_distance: float = 16.0
@export var min_distance: float = 7.0
@export var max_distance: float = 26.0
@export var zoom_step: float = 1.6
@export var zoom_speed: float = 9.0

@onready var spring_arm: SpringArm3D = $SpringArm3D
@onready var camera: Camera3D = $SpringArm3D/Camera3D

var _target_distance: float


func _ready() -> void:
	rotation_degrees = Vector3(0.0, yaw_degrees, 0.0)
	spring_arm.rotation_degrees = Vector3(pitch_degrees, 0.0, 0.0)
	_target_distance = clampf(start_distance, min_distance, max_distance)
	spring_arm.spring_length = _target_distance
	if target != null:
		global_position = target.global_position
	camera.make_current()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("zoom_in"):
		_target_distance = clampf(_target_distance - zoom_step, min_distance, max_distance)
	elif event.is_action_pressed("zoom_out"):
		_target_distance = clampf(_target_distance + zoom_step, min_distance, max_distance)


func _process(delta: float) -> void:
	if target != null and is_instance_valid(target):
		# 使用插值后的变换，在高刷新率下也不会抖动
		var goal := target.get_global_transform_interpolated().origin
		global_position = global_position.lerp(goal, 1.0 - exp(-follow_speed * delta))
	spring_arm.spring_length = lerpf(spring_arm.spring_length, _target_distance, 1.0 - exp(-zoom_speed * delta))
