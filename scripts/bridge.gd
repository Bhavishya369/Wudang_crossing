# Rope-and-plank suspension bridge. Collision is a smooth static ribbon; the
# planks and ropes are what the player sees, and they sway a little in gusts.
extends Node3D

const B := preload("res://scripts/build.gd")
const Layout := preload("res://scripts/layout.gd")

var sway := 0.0            # set by the game while the wind blows
var _planks: Array[MeshInstance3D] = []
var _time := 0.0


static func in_any(z: float, ranges: Array[Vector2]) -> bool:
	for r: Vector2 in ranges:
		if z < r.x and z > r.y:
			return true
	return false


func _ready() -> void:
	_build_deck_collision()
	_build_planks()
	_build_ropes()
	_build_anchors()


func _build_deck_collision() -> void:
	# Cut the deck at each gap, then give every solid stretch one ribbon shape.
	var hw := Layout.BRIDGE_WIDTH * 0.5
	var start := Layout.BRIDGE_END + 1.0
	var ends: Array[Vector2] = []
	for g: Vector2 in Layout.GAPS:
		ends.append(Vector2(start, g.x))
		start = g.y
	ends.append(Vector2(start, -Layout.BRIDGE_END - 1.0))
	for stretch: Vector2 in ends:
		var faces := PackedVector3Array()
		var z := stretch.x
		while z > stretch.y + 0.001:
			var z2 := maxf(z - 1.0, stretch.y)
			var a := Vector3(-hw, Layout.deck_y(z), z)
			var b := Vector3(hw, Layout.deck_y(z), z)
			var c := Vector3(-hw, Layout.deck_y(z2), z2)
			var d := Vector3(hw, Layout.deck_y(z2), z2)
			faces.append_array(PackedVector3Array([a, c, b, b, c, d]))
			z = z2
		var shape := ConcavePolygonShape3D.new()
		shape.backface_collision = true
		shape.set_faces(faces)
		B.solid(self, shape, Vector3.ZERO)


func _build_planks() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var woods: Array[Color] = [Color("6b4a2f"), Color("5a3d27"), Color("7a5837")]
	var z := Layout.BRIDGE_END
	while z > -Layout.BRIDGE_END:
		if not in_any(z, Layout.GAPS):
			var plank := B.box(self, Vector3(Layout.BRIDGE_WIDTH + rng.randf_range(0.0, 0.3), 0.12, 0.42),
					Vector3(0, Layout.deck_y(z) - 0.06, z), B.surface("wood_diff", woods[rng.randi() % woods.size()].lightened(0.4), 0.8, 0.45))
			var slope := Layout.deck_y(z - 0.25) - Layout.deck_y(z + 0.25)
			plank.rotation = Vector3(atan(slope / 0.5), rng.randf_range(-0.04, 0.04), 0)
			plank.set_meta("base_y", plank.position.y)
			_planks.append(plank)
		z -= 0.5


func _build_ropes() -> void:
	var ropes := Node3D.new()   # static, so merged into a single mesh
	add_child(ropes)
	var rope := B.mat(Color("8a7350"), 1.0)
	var hw := Layout.BRIDGE_WIDTH * 0.5 + 0.1
	var z := Layout.BRIDGE_END
	var step := 1.0
	while z > -Layout.BRIDGE_END:
		var z2 := z - step
		var mid := (z + z2) * 0.5
		var open := in_any(mid, Layout.OPEN_RAILS)
		for side: float in [-1.0, 1.0]:
			var x := side * hw
			B.bar(ropes, Vector3(x, Layout.deck_y(z) - 0.18, z), Vector3(x, Layout.deck_y(z2) - 0.18, z2), 0.08, rope)
			if open:
				continue
			B.bar(ropes, Vector3(x, Layout.deck_y(z) + 1.1, z), Vector3(x, Layout.deck_y(z2) + 1.1, z2), 0.06, rope)
			B.bar(ropes, Vector3(x, Layout.deck_y(z) - 0.1, z), Vector3(x, Layout.deck_y(z) + 1.1, z), 0.03, rope)
			# Invisible wall wherever a handrail survives.
			var wall := BoxShape3D.new()
			wall.size = Vector3(0.15, 4.0, step)
			B.solid(self, wall, Vector3(side * (hw + 0.1), Layout.deck_y(mid) + 1.9, mid)).collision_layer = 2
		z = z2
	B.bake(ropes)


func _build_anchors() -> void:
	var posts := Node3D.new()
	add_child(posts)
	var wood := B.surface("wood_diff", Color(0.55, 0.36, 0.26), 0.8, 1.1)
	var rope := B.mat(Color("8a7350"), 1.0)
	var stone := B.stone(Color(0.8, 0.78, 0.68), 0.35, 0.2, 0.8)
	for end: float in [Layout.BRIDGE_END, -Layout.BRIDGE_END]:
		for side: float in [-1.0, 1.0]:
			var post := Vector3(side * 1.75, Layout.NEAR_TOP, end + 0.6 * signf(end))
			B.box(posts, Vector3(0.62, 0.3, 0.62), post + Vector3(0, 0.1, 0), stone)
			B.cyl(posts, 0.21, 2.3, post + Vector3(0, 1.2, 0), wood, 0.17)
			B.cyl(posts, 0.25, 0.14, post + Vector3(0, 2.4, 0), wood)   # carved head
			B.cyl(posts, 0.17, 0.2, post + Vector3(0, 2.57, 0), wood, 0.05)
			for wrap in 5:   # rope lashed round the post
				B.cyl(posts, 0.215, 0.055, post + Vector3(0, 1.72 + wrap * 0.075, 0), rope)
			B.bar(posts, post + Vector3(0, 2.0, 0), post + Vector3(side * 0.8, -0.2, 4.0 * signf(end)), 0.06, rope)
	B.bake(posts)


func _process(delta: float) -> void:
	_time += delta
	for i in _planks.size():
		var p := _planks[i]
		var z := p.position.z
		var belly := 1.0 - pow(z / Layout.BRIDGE_END, 2.0)
		# Visual only, kept small so feet do not visibly leave the collision ribbon.
		p.position.y = float(p.get_meta("base_y")) + sin(_time * 3.1 + z * 0.35) * 0.05 * belly * (0.2 + sway)
		p.rotation.z = sin(_time * 2.3 + z * 0.2) * 0.05 * belly * sway
