# Third-person orbit camera with wall push-in.
extends Node3D

var target: Node3D
var yaw := 0.0
var pitch := -0.2
var camera: Camera3D
var _arm: SpringArm3D


func _ready() -> void:
	_arm = SpringArm3D.new()
	_arm.spring_length = 6.5
	_arm.margin = 0.3
	_arm.collision_mask = 1
	var probe := SphereShape3D.new()
	probe.radius = 0.25
	_arm.shape = probe
	add_child(_arm)
	camera = Camera3D.new()
	camera.fov = 68.0
	camera.far = 900.0
	_arm.add_child(camera)
	camera.make_current()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var motion := event as InputEventMouseMotion
		yaw -= motion.screen_relative.x * 0.003
		pitch = clampf(pitch - motion.screen_relative.y * 0.0025, -1.2, 0.5)


func _physics_process(delta: float) -> void:
	if target == null:
		return
	var stick := Input.get_vector("look_left", "look_right", "look_up", "look_down")
	yaw -= stick.x * 2.5 * delta
	pitch = clampf(pitch - stick.y * 1.8 * delta, -1.2, 0.5)
	if target is CollisionObject3D:
		_arm.add_excluded_object((target as CollisionObject3D).get_rid())
	var goal := target.global_position + Vector3(0, 1.7, 0)
	global_position = global_position.lerp(goal, 1.0 - exp(-14.0 * delta))
	rotation = Vector3(pitch, yaw, 0)


func snap() -> void:
	global_position = target.global_position + Vector3(0, 1.7, 0)
	yaw = 0.0
	pitch = -0.2
