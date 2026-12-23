# Chinese halls, pagodas and archways with upturned eaves.
extends RefCounted

const B := preload("res://scripts/build.gd")

const RED := Color("8e2b22")
const CREAM := Color("d8c39a")
const SLATE := Color("2c3038")
const ORANGE := Color("a85a24")
const GOLD := Color("c79a3a")
const WOOD := Color("4a3324")
const STONE := Color("8d897f")


static func _rect_ring(hw: float, hd: float, y: float, lift: float) -> PackedVector3Array:
	var corners: Array[Vector2] = [Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1)]
	var ring := PackedVector3Array()
	const SEG := 8
	for c in 4:
		for s in SEG:
			var t := float(s) / SEG
			var p := corners[c].lerp(corners[(c + 1) % 4], t)
			var corner_amount := pow(absf(t * 2.0 - 1.0), 3.0)  # eaves sweep up at corners
			var flare := 1.0 + 0.10 * corner_amount
			ring.append(Vector3(p.x * hw * flare, y + lift * corner_amount, p.y * hd * flare))
	return ring


static func roof(parent: Node3D, width: float, depth: float, rise: float, y: float, color: Color) -> void:
	var hw := width * 0.5
	var hd := depth * 0.5
	var lift := rise * 0.45
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	B.loft(st, [
		_rect_ring(hw, hd, y, lift),
		_rect_ring(hw * 0.82, hd * 0.82, y + rise * 0.22, lift * 0.4),
		_rect_ring(hw * 0.55, hd * 0.55, y + rise * 0.55, 0.0),
		_rect_ring(hw * 0.38, hd * 0.16, y + rise, 0.0),
	], true)
	st.generate_normals()
	B.node(parent, st.commit(), B.mat(color, 0.55, 0.15, true))
	B.box(parent, Vector3(width * 0.42, rise * 0.14, depth * 0.07), Vector3(0, y + rise + rise * 0.05, 0), B.mat(GOLD, 0.4, 0.6))
	var trim := B.mat(color.darkened(0.35))
	B.box(parent, Vector3(width * 0.86, 0.18, depth * 0.86), Vector3(0, y + 0.05, 0), trim)


# One storey: walls, red columns, lattice windows and its roof. Returns the next floor height.
static func storey(parent: Node3D, w: float, d: float, h: float, y: float, color: Color) -> float:
	B.box(parent, Vector3(w, h, d), Vector3(0, y + h * 0.5, 0), B.mat(CREAM))
	var bays := maxi(2, int(w / 3.0))
	for i in bays + 1:
		var x := -w * 0.5 + w * i / bays
		for side: float in [-1.0, 1.0]:
			B.cyl(parent, 0.22, h, Vector3(x, y + h * 0.5, side * (d * 0.5 + 0.2)), B.mat(RED, 0.5))
	for i in bays:
		var x := -w * 0.5 + w * (i + 0.5) / bays
		for side: float in [-1.0, 1.0]:
			B.box(parent, Vector3(w / bays * 0.55, h * 0.55, 0.12), Vector3(x, y + h * 0.45, side * (d * 0.5 + 0.02)), B.mat(WOOD))
	B.box(parent, Vector3(w + 0.6, 0.3, d + 0.6), Vector3(0, y + h - 0.15, 0), B.mat(RED, 0.5))
	var rise := maxf(1.2, h * 0.55)
	roof(parent, w * 1.45, d * 1.55, rise, y + h, color)
	return y + h + rise * 0.55


static func pagoda(parent: Node3D, pos: Vector3, tiers: int, base_w: float, color: Color, collide := true) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	parent.add_child(root)
	B.box(root, Vector3(base_w * 1.35, 6.0, base_w * 1.35), Vector3(0, -2.2, 0), B.mat(STONE))
	var y := 0.8
	var w := base_w
	for i in tiers:
		y = storey(root, w, w * 0.8, maxf(2.0, base_w * 0.34 - i * 0.25), y, color)
		w *= 0.78
	B.cyl(root, 0.12, 2.5, Vector3(0, y + 1.6, 0), B.mat(GOLD, 0.3, 0.8))
	B.sphere(root, 0.35, Vector3(0, y + 1.4, 0), B.mat(GOLD, 0.3, 0.8))
	if collide:
		var shape := BoxShape3D.new()
		shape.size = Vector3(base_w * 1.35, 12.0, base_w * 1.35)
		B.solid(root, shape, Vector3(0, 6.0 - 5.2, 0))
	return root


# The great gate-temple from the second reference image.
static func grand_temple(parent: Node3D, pos: Vector3) -> void:
	var root := Node3D.new()
	root.position = pos
	parent.add_child(root)
	B.box(root, Vector3(34, 6, 18), Vector3(0, -2.0, 0), B.mat(STONE))
	var y := storey(root, 22.0, 11.0, 7.0, 1.0, SLATE)
	y = storey(root, 17.0, 8.5, 4.5, y, SLATE)
	storey(root, 11.0, 6.0, 3.5, y, SLATE)
	B.box(root, Vector3(3.6, 4.4, 0.3), Vector3(0, 3.2, 5.7), B.mat(Color("1c130e")))
	B.box(root, Vector3(4.6, 1.4, 0.35), Vector3(0, 9.0, 6.0), B.mat(SLATE))
	var sign_label := Label3D.new()
	sign_label.text = "雲 橋 寺"
	sign_label.font_size = 140
	sign_label.modulate = GOLD
	sign_label.position = Vector3(0, 9.0, 6.25)
	root.add_child(sign_label)
	for x: float in [-23.0, -16.5, 16.5, 23.0]:
		var h := 13.0 if absf(x) < 20.0 else 9.0
		B.box(root, Vector3(3.6, h + 4.0, 3.6), Vector3(x, h * 0.5 - 2.0, 1.0), B.mat(CREAM))
		B.box(root, Vector3(3.9, 0.4, 3.9), Vector3(x, h * 0.6, 1.0), B.mat(RED))
		var cap := Node3D.new()
		cap.position = Vector3(x, 0, 1.0)
		root.add_child(cap)
		roof(cap, 6.2, 6.2, 2.0, h, SLATE)
	var shape := BoxShape3D.new()
	shape.size = Vector3(52, 30, 12)
	B.solid(root, shape, Vector3(0, 14.0, 0))


# Paifang archway marking each end of the bridge.
static func archway(parent: Node3D, pos: Vector3, text: String) -> void:
	var root := Node3D.new()
	root.position = pos
	parent.add_child(root)
	for x: float in [-2.6, 2.6]:
		B.cyl(root, 0.3, 6.0, Vector3(x, 2.4, 0), B.mat(RED, 0.5))
		B.box(root, Vector3(1.0, 0.7, 1.0), Vector3(x, 0.2, 0), B.mat(STONE))
		var shape := CylinderShape3D.new()
		shape.radius = 0.4
		shape.height = 6.0
		B.solid(root, shape, Vector3(x, 3.0, 0))
	B.box(root, Vector3(6.4, 0.45, 0.45), Vector3(0, 4.3, 0), B.mat(RED, 0.5))
	B.box(root, Vector3(2.6, 0.9, 0.3), Vector3(0, 4.95, 0), B.mat(SLATE))
	roof(root, 7.6, 2.4, 1.3, 5.4, ORANGE)
	for face: float in [1.0, -1.0]:
		var label := Label3D.new()
		label.text = text
		label.font_size = 100
		label.modulate = GOLD
		label.position = Vector3(0, 4.95, 0.17 * face)
		label.rotation.y = 0.0 if face > 0.0 else PI
		root.add_child(label)
