# Jointed martial artist made from primitives, animated in code. Faces -Z.
extends Node3D

const B := preload("res://scripts/build.gd")
const Scenery := preload("res://scripts/scenery.gd")

var hips: Node3D
var chest: Node3D
var head: Node3D
var arm: Array[Node3D] = []   # shoulders: left, right
var fore: Array[Node3D] = []  # elbows
var leg: Array[Node3D] = []   # hips
var shin: Array[Node3D] = []  # knees
var _phase := 0.0


func _ready() -> void:
	var gi := B.mat(Color("253a63"), 0.8)
	var trim := B.mat(Color("e9e2d0"), 0.8)
	var sash := B.mat(Color("b01d16"), 0.6)
	var skin := B.mat(Color("d8a67c"), 0.7)
	var hair := B.mat(Color("17120f"), 0.6)
	var boot := B.mat(Color("1d1b1b"), 0.9)

	hips = _joint(self, Vector3(0, 0.95, 0))
	B.box(hips, Vector3(0.36, 0.2, 0.24), Vector3.ZERO, gi)
	B.box(hips, Vector3(0.4, 0.1, 0.27), Vector3(0, 0.09, 0), sash)
	var silk := B.shader_mat("res://shaders/cloth.gdshader", {"strength": 0.12})
	for x: float in [-0.08, 0.08]:
		var tail := B.node(hips, Scenery.ribbon(0.7, 0.1), silk, Vector3(x, 0.08, 0.14))
		tail.rotation = Vector3(0, -PI * 0.5, -0.5)

	chest = _joint(hips, Vector3(0, 0.12, 0))
	B.capsule(chest, 0.2, 0.55, Vector3(0, 0.22, 0), gi).scale = Vector3(1.15, 1.0, 0.75)
	for side: float in [-1.0, 1.0]:  # crossed lapels
		var lapel := B.box(chest, Vector3(0.05, 0.42, 0.02), Vector3(side * 0.05, 0.25, -0.155), trim)
		lapel.rotation.z = -side * 0.35

	head = _joint(chest, Vector3(0, 0.55, 0))
	B.sphere(head, 0.14, Vector3(0, 0.1, 0), skin)
	B.sphere(head, 0.148, Vector3(0, 0.14, 0.025), hair)
	B.sphere(head, 0.065, Vector3(0, 0.31, 0.03), hair)
	B.box(head, Vector3(0.3, 0.035, 0.3), Vector3(0, 0.17, 0), sash)
	for x: float in [-0.05, 0.05]:
		B.sphere(head, 0.016, Vector3(x, 0.1, -0.133), hair)

	for side: float in [-1.0, 1.0]:
		var shoulder := _joint(chest, Vector3(side * 0.27, 0.4, 0))
		B.capsule(shoulder, 0.075, 0.34, Vector3(0, -0.14, 0), gi)
		var elbow := _joint(shoulder, Vector3(0, -0.29, 0))
		B.capsule(elbow, 0.062, 0.3, Vector3(0, -0.12, 0), gi)
		B.cyl(elbow, 0.068, 0.09, Vector3(0, -0.2, 0), sash)
		B.sphere(elbow, 0.062, Vector3(0, -0.3, 0), skin)
		arm.append(shoulder)
		fore.append(elbow)

		var thigh := _joint(hips, Vector3(side * 0.12, -0.05, 0))
		B.capsule(thigh, 0.11, 0.48, Vector3(0, -0.21, 0), gi)
		var knee := _joint(thigh, Vector3(0, -0.44, 0))
		B.capsule(knee, 0.085, 0.44, Vector3(0, -0.2, 0), gi)
		B.cyl(knee, 0.092, 0.2, Vector3(0, -0.3, 0), trim)
		B.box(knee, Vector3(0.14, 0.1, 0.27), Vector3(0, -0.41, -0.05), boot)
		leg.append(thigh)
		shin.append(knee)


func _joint(parent: Node3D, pos: Vector3) -> Node3D:
	var j := Node3D.new()
	j.position = pos
	parent.add_child(j)
	return j


# Positive X rotation swings a hanging limb forward (toward -Z).
# state: "idle", "run", "air", "stance", "punch", "kick". t = progress of a strike, 0..1.
func animate(delta: float, state: String, speed: float, t: float, side: int) -> void:
	_phase += delta * (2.0 + speed * 1.5)
	var hip_y := 0.95
	var lean := 0.0
	var twist := 0.0
	var a: Array[Vector3] = [Vector3(0.1, 0, -0.12), Vector3(0.1, 0, 0.12)]
	var e: Array[float] = [0.25, 0.25]
	var l: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
	var k: Array[float] = [0.0, 0.0]

	match state:
		"idle":
			hip_y += sin(_phase) * 0.012
			e = [0.4, 0.4]
		"run":
			var s := sin(_phase)
			lean = -0.22
			hip_y += absf(cos(_phase)) * 0.07
			twist = s * 0.12
			a = [Vector3(-s * 0.9, 0, -0.1), Vector3(s * 0.9, 0, 0.1)]
			e = [1.3, 1.3]
			l = [Vector3(s * 0.85, 0, 0), Vector3(-s * 0.85, 0, 0)]
			k = [-maxf(0.0, -cos(_phase)) * 1.4 - 0.15, -maxf(0.0, cos(_phase)) * 1.4 - 0.15]
		"air":  # crane-like leap: one knee raised, arms spread
			lean = -0.1
			a = [Vector3(0.2, 0, -1.35), Vector3(0.2, 0, 1.35)]
			e = [0.3, 0.3]
			l = [Vector3(1.3, 0, 0), Vector3(-0.35, 0, 0)]
			k = [-1.8, -0.5]
		"stance":  # horse stance
			hip_y = 0.7
			a = [Vector3(1.3, 0, -0.25), Vector3(1.3, 0, 0.25)]
			e = [0.5, 0.5]
			l = [Vector3(0.75, 0, -0.55), Vector3(0.75, 0, 0.55)]
			k = [-1.45, -1.45]
		"punch":
			var hit := sin(clampf(t, 0.0, 1.0) * PI)
			hip_y = 0.85
			twist = (0.5 if side == 0 else -0.5) * hit
			a = [Vector3(0.3, 0, -0.2), Vector3(0.3, 0, 0.2)]
			e = [1.9, 1.9]
			a[side] = Vector3(lerpf(0.3, 1.55, hit), 0, 0)
			e[side] = lerpf(1.9, 0.0, hit)
			l = [Vector3(0.5, 0, -0.2), Vector3(-0.35, 0, 0.2)]
			k = [-0.6, -0.3]
		"kick":
			var hit := sin(clampf(t, 0.0, 1.0) * PI)
			lean = 0.35 * hit
			a = [Vector3(0.6, 0, -0.9), Vector3(-0.3, 0, 0.9)]
			e = [0.8, 0.8]
			l[1] = Vector3(1.75 * hit, 0, 0)
			k[1] = -1.2 * (1.0 - hit)

	var w := 1.0 - exp(-18.0 * delta)
	hips.position.y = lerpf(hips.position.y, hip_y, w)
	chest.rotation = chest.rotation.lerp(Vector3(lean, twist, 0), w)
	head.rotation = head.rotation.lerp(Vector3(-lean * 0.6, -twist, 0), w)
	for i in 2:
		arm[i].rotation = arm[i].rotation.lerp(a[i], w)
		fore[i].rotation.x = lerpf(fore[i].rotation.x, e[i], w)
		leg[i].rotation = leg[i].rotation.lerp(l[i], w)
		shin[i].rotation.x = lerpf(shin[i].rotation.x, k[i], w)
