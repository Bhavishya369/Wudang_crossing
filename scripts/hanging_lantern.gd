# Red paper lantern on a cord: a real pendulum that answers gusts and strikes.
extends Node3D

const B := preload("res://scripts/build.gd")

static var gust := 0.0   # signed wind strength, set by the game

var cord := 0.7
var body: RigidBody3D
var _time := 0.0


static func create(parent: Node3D, anchor: Vector3, cord_length: float) -> void:
	var lantern: Node3D = load("res://scripts/hanging_lantern.gd").new()
	lantern.position = anchor
	lantern.cord = cord_length
	parent.add_child(lantern)


func _ready() -> void:
	_time = global_position.x * 1.7 + global_position.z
	var hook := StaticBody3D.new()
	hook.collision_layer = 0
	add_child(hook)
	body = RigidBody3D.new()
	body.position = Vector3(0, -cord, 0)
	body.linear_damp = 0.3
	body.angular_damp = 1.2
	body.collision_layer = 8   # own layer: never blocks the player or the camera
	body.collision_mask = 0
	body.add_to_group("swinging")
	var col := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = 0.3
	col.shape = shape
	body.add_child(col)
	add_child(body)

	var paper := StandardMaterial3D.new()
	paper.albedo_color = Color(0.62, 0.05, 0.03)
	paper.emission_enabled = true
	paper.emission = Color(0.9, 0.2, 0.05)
	paper.emission_energy_multiplier = 0.8
	var gold := B.mat(Color("8c6a26"), 0.4, 0.7)
	B.sphere(body, 0.28, Vector3.ZERO, paper).scale = Vector3(1.0, 1.15, 1.0)
	for y: float in [0.31, -0.31]:
		B.cyl(body, 0.13, 0.09, Vector3(0, y, 0), gold)
	B.cyl(body, 0.012, cord - 0.3, Vector3(0, 0.3 + (cord - 0.3) * 0.5, 0), gold)
	B.cyl(body, 0.05, 0.3, Vector3(0, -0.5, 0), B.mat(Color("b07a1e"), 0.8), 0.015)

	var pin := PinJoint3D.new()
	add_child(pin)
	pin.node_a = pin.get_path_to(hook)
	pin.node_b = pin.get_path_to(body)


func _physics_process(delta: float) -> void:
	_time += delta
	body.apply_central_force(Vector3(gust * 6.0 + sin(_time * 1.3) * 0.45, 0, cos(_time * 0.9) * 0.3))
