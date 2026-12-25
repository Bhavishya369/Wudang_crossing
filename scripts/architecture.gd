# Chinese halls, pagodas and archways with upturned eaves.
extends RefCounted

const B := preload("res://scripts/build.gd")
const H := preload("res://scripts/hanging_lantern.gd")

const RED := Color("8e2b22")
const CREAM := Color("d8c39a")
const SLATE := Color(0.25, 0.245, 0.22)
const ORANGE := Color(0.34, 0.23, 0.15)
const GOLD := Color("c79a3a")
const WOOD := Color("4a3324")
const STONE := Color("8d897f")


# Point on a curved hip roof. u runs along the eave (-1..1), v from eave to ridge.
static func _roof_point(side: int, u: float, v: float, hw: float, hd: float, rl: float, rise: float, y: float) -> Vector3:
	var eave: Vector2
	var top: Vector2
	if side < 2:
		var f := 1.0 if side == 0 else -1.0
		eave = Vector2(u * hw * f, hd * f)
		top = Vector2(u * rl * f, 0)
	else:
		var f := 1.0 if side == 2 else -1.0
		eave = Vector2(hw * f, -u * hd * f)
		top = Vector2(rl * f, 0)
	var corner := pow(absf(u), 4.0) * pow(1.0 - v, 2.0)
	var p := eave.lerp(top, v) * (1.0 + 0.09 * corner)
	return Vector3(p.x, y + rise * pow(v, 1.6) + rise * 0.42 * corner, p.y)


static func roof(parent: Node3D, width: float, depth: float, rise: float, y: float, material: Material, ornate := true) -> void:
	var hw := width * 0.5
	var hd := depth * 0.5
	var rl := maxf(hw - hd * 0.95, hw * 0.1)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var fascia := SurfaceTool.new()
	fascia.begin(Mesh.PRIMITIVE_TRIANGLES)
	const U := 16
	const V := 8
	var drop := Vector3(0, -minf(0.28, rise * 0.14), 0)
	for side in 4:
		var half := hw if side < 2 else hd
		for i in U:
			for j in V:
				var q: Array = []
				for c: Vector2i in [Vector2i(i, j), Vector2i(i, j + 1), Vector2i(i + 1, j + 1), Vector2i(i, j), Vector2i(i + 1, j + 1), Vector2i(i + 1, j)]:
					var u := c.x * 2.0 / U - 1.0
					var v := float(c.y) / V
					st.set_uv(Vector2(u * lerpf(half, rl if side < 2 else 0.0, v), -v * sqrt(rise * rise + hd * hd)))
					st.add_vertex(_roof_point(side, u, v, hw, hd, rl, rise, y))
			var a := _roof_point(side, i * 2.0 / U - 1.0, 0.0, hw, hd, rl, rise, y)
			var b := _roof_point(side, (i + 1) * 2.0 / U - 1.0, 0.0, hw, hd, rl, rise, y)
			for p: Vector3 in [a, b, b + drop, a, b + drop, a + drop]:
				fascia.add_vertex(p)
	st.generate_normals()
	B.node(parent, st.commit(), material)
	fascia.generate_normals()
	B.node(parent, fascia.commit(), B.mat(Color("3a1410"), 0.7, 0.0, true))
	if not ornate:
		return
	var ridge := SurfaceTool.new()
	ridge.begin(Mesh.PRIMITIVE_TRIANGLES)
	var thick := clampf(width * 0.012, 0.07, 0.26)
	var lift := Vector3(0, thick * 0.7, 0)
	B.tube(ridge, [Vector3(-rl, y + rise, 0) + lift, Vector3(rl, y + rise, 0) + lift], thick * 1.5, thick * 1.5)
	for side in 2:
		for u: float in [-1.0, 1.0]:
			var pts: Array = []
			for j in 9:
				pts.append(_roof_point(side, u, 1.0 - j / 8.0, hw, hd, rl, rise, y) + lift)
			var tip: Vector3 = pts[8]
			var out := Vector3(tip.x, 0, tip.z).normalized()
			pts.append(tip + out * thick * 3.0 + Vector3(0, thick * 3.0, 0))
			pts.append(tip + out * thick * 3.6 + Vector3(0, thick * 6.5, 0))
			B.tube(ridge, pts, thick, thick * 0.35, 6)
	for e: float in [-1.0, 1.0]:  # curling ridge-end beasts
		var base := Vector3(e * rl, y + rise, 0) + lift
		var h := thick * 6.0
		B.tube(ridge, [base, base + Vector3(e * h * 0.3, h * 0.6, 0), base + Vector3(e * h * 0.15, h, 0), base + Vector3(-e * h * 0.3, h * 1.05, 0)],
				thick * 1.7, thick * 0.4, 7)
	ridge.generate_tangents()
	var ridge_stone := B.stone(Color(0.42, 0.43, 0.4), 0.3, 0.1, 0.8)
	B.node(parent, ridge.commit(), ridge_stone)
	if width < 6.0:
		return
	for side in 2:  # little roof guardians marching down each hip
		for u: float in [-1.0, 1.0]:
			for k in 3:
				var p := _roof_point(side, u, 0.12 + k * 0.11, hw, hd, rl, rise, y) + lift
				B.cyl(parent, thick * 0.75, thick * (3.0 - k * 0.45), p + Vector3(0, thick * 1.6, 0), ridge_stone, 0.0)
				B.sphere(parent, thick * 0.55, p + Vector3(0, thick * 1.1, 0), ridge_stone)
	var crown := Vector3(0, y + rise + thick * 2.6, 0)
	B.cyl(parent, thick * 1.7, thick * 2.4, crown, ridge_stone, thick * 0.7)
	B.sphere(parent, thick * 1.15, crown + Vector3(0, thick * 1.9, 0), B.mat(GOLD, 0.4, 0.7))


# Lattice window or door panel facing +Z (face = 1) or -Z.
static func lattice(parent: Node3D, c: Vector3, w: float, h: float, face: float) -> void:
	var dark := B.mat(Color("150d0a"), 0.9)
	var wood := B.surface("wood_diff", Color(0.75, 0.38, 0.28), 0.7, 0.8)
	B.box(parent, Vector3(w, h, 0.06), c, dark)
	var bars := maxi(3, int(w / 0.28))
	for i in bars + 1:
		B.box(parent, Vector3(0.06, h, 0.08), c + Vector3(-w * 0.5 + w * i / bars, 0, 0.05 * face), wood)
	for t: float in [-0.5, -0.12, 0.18, 0.34, 0.5]:
		B.box(parent, Vector3(w, 0.09, 0.1), c + Vector3(0, h * t, 0.05 * face), wood)
	B.box(parent, Vector3(w, h * 0.3, 0.09), c + Vector3(0, -h * 0.35, 0.05 * face), wood)


# One storey: weathered plaster, red columns, lattice and its roof. Returns the next floor height.
static func storey(parent: Node3D, w: float, d: float, h: float, y: float, color: Color) -> float:
	var plaster := B.stone(Color(1.25, 1.2, 1.08), 0.05, 0.3, 0.2)
	var red := B.surface("wood_diff", Color(0.55, 0.22, 0.18), 0.75, 0.6)
	B.box(parent, Vector3(w, h, d), Vector3(0, y + h * 0.5, 0), plaster)
	var bays := maxi(2, int(w / 2.8))
	for i in bays + 1:
		var x := -w * 0.5 + w * i / bays
		for side: float in [-1.0, 1.0]:
			B.cyl(parent, clampf(h * 0.045, 0.12, 0.3), h, Vector3(x, y + h * 0.5, side * (d * 0.5 + 0.2)), red)
	for i in bays:
		var x := -w * 0.5 + w * (i + 0.5) / bays
		for side: float in [-1.0, 1.0]:
			lattice(parent, Vector3(x, y + h * 0.46, side * (d * 0.5 + 0.03)), w / bays * 0.7, h * 0.66, side)
	B.box(parent, Vector3(w + 0.6, h * 0.1, d + 0.6), Vector3(0, y + h * 0.95, 0), red)
	B.box(parent, Vector3(w + 0.9, h * 0.06, d + 0.9), Vector3(0, y + h * 0.84, 0), B.mat(Color("1f3b36"), 0.6))
	var rise := maxf(1.0, h * 0.55)
	roof(parent, w * 1.45, d * 1.6, rise, y + h, B.tiles(color))
	return y + h + rise * 0.55


static func pagoda(parent: Node3D, pos: Vector3, tiers: int, base_w: float, color: Color, collide := true) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	parent.add_child(root)
	B.box(root, Vector3(base_w * 1.35, 6.0, base_w * 1.35), Vector3(0, -2.2, 0), B.stone())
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
	B.bake(root)
	return root


# Weathered two-tier hall modelled on the supplied temple photographs.
static func grand_temple(parent: Node3D, pos: Vector3) -> void:
	var root := Node3D.new()
	root.name = "GrandTemple"
	root.position = pos
	parent.add_child(root)
	var paving := B.stone(Color(0.70, 0.76, 0.50), 0.55, 0.1, 0.45)
	var red := B.surface("wood_diff", Color(0.52, 0.2, 0.17), 0.75, 0.6)
	var plaster := B.stone(Color(1.25, 1.2, 1.08), 0.05, 0.3, 0.2)
	var dark := B.mat(Color("140c09"))
	var tread := B.stone(Color(1.05, 1.0, 0.82), 0.12, 0.2, 0.7)
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	B.box(root, Vector3(29, 4.0, 18), Vector3(0, -1.2, 0), B.stone(Color(0.62, 0.64, 0.52), 0.55, 0.5, 0.25))
	for ix in 19:  # cracked, uneven slabs on the platform
		for iz in 12:
			if rng.randf() < 0.04:
				continue
			var slab := B.box(root, Vector3(rng.randf_range(1.2, 1.5), 0.16, rng.randf_range(1.2, 1.48)),
					Vector3(-13.7 + ix * 1.52, 0.8 + rng.randf() * 0.08, -8.2 + iz * 1.5), paving)
			slab.rotation = Vector3(rng.randf_range(-0.015, 0.015), rng.randf_range(-0.04, 0.04), rng.randf_range(-0.015, 0.015))
	for i in 4:  # broad front steps, each course split into worn blocks
		for k in 6:
			B.box(root, Vector3(1.5 - rng.randf() * 0.1, 0.22, 0.62), Vector3(-3.8 + k * 1.52, 0.76 - i * 0.22 + rng.randf() * 0.03, 9.2 + i * 0.55), tread)
	for i in 110:  # fallen masonry around the base
		var x := rng.randf_range(-16.5, 16.5)
		var z := rng.randf_range(9.3, 13.0) if i % 2 == 0 else rng.randf_range(-10.0, 10.0)
		if i % 2 == 1:
			x = (14.8 + rng.randf() * 2.4) * signf(x)
		if absf(x) < 5.0 and z > 8.0:
			continue
		var rubble := B.box(root, Vector3(rng.randf_range(0.4, 1.6), rng.randf_range(0.1, 0.4), rng.randf_range(0.4, 1.3)), Vector3(x, 0.1, z), paving)
		rubble.rotation = Vector3(rng.randf_range(-0.2, 0.2), rng.randf() * TAU, rng.randf_range(-0.2, 0.2))
	# Lower storey: whitewashed sides, timber front with open, curtained doorways.
	B.box(root, Vector3(20, 5.2, 9.4), Vector3(0, 3.5, -0.9), plaster)
	B.box(root, Vector3(19.6, 5.0, 0.2), Vector3(0, 3.4, 3.85), dark)
	for i in 8:
		var x := -10.0 + i * 20.0 / 7.0
		for z: float in [5.2, -5.7]:
			B.cyl(root, 0.27, 5.6, Vector3(x, 3.6, z), red)
			B.cyl(root, 0.42, 0.35, Vector3(x, 1.05, z), paving)
			B.box(root, Vector3(0.9, 0.3, 0.9), Vector3(x, 6.3, z), red)
			B.box(root, Vector3(0.55, 0.22, 1.5), Vector3(x, 6.05, z), red)   # bracket arm
	var silk := B.shader_mat("res://shaders/cloth.gdshader", {"tint": Color(0.60, 0.20, 0.06), "strength": 0.06})
	for i in 7:
		var x := -10.0 + (i + 0.5) * 20.0 / 7.0
		if i == 0 or i == 6:  # plastered end bays with a small window
			B.box(root, Vector3(2.4, 1.9, 0.25), Vector3(x, 1.85, 4.05), plaster)
			lattice(root, Vector3(x, 4.0, 4.1), 1.9, 2.2, 1.0)
		elif i == 1 or i == 5:
			lattice(root, Vector3(x, 3.2, 4.05), 2.2, 4.3, 1.0)
		else:  # open doorway: tied-back drapes
			for edge: float in ([-1.0, 1.0] if i == 3 else [signf(float(3 - i))]):
				for k in 9:
					var t := k / 8.0
					var fold := B.box(root, Vector3(0.2, 0.75 + sin(t * PI * 0.8) * 0.7, 0.1),
							Vector3(x + edge * (1.3 - t * 1.25), 4.9 - sin(t * PI * 0.5) * 0.35 - (1.0 - t) * 0.5, 4.5 + 0.05 * (k % 2)), silk)
					fold.rotation.z = edge * t * 0.5
				B.box(root, Vector3(0.28, 2.6, 0.12), Vector3(x + edge * 1.25, 2.6, 4.5), silk)
	for x: float in [-2.86, 0.0, 2.86]:  # altar glimpsed inside
		B.box(root, Vector3(1.4, 0.9, 0.3), Vector3(x, 1.4, 4.05), B.mat(Color("4a150d"), 0.6))
		B.cyl(root, 0.07, 0.35, Vector3(x - 0.45, 2.0, 4.1), B.mat(GOLD, 0.35, 0.8))
		B.cyl(root, 0.07, 0.35, Vector3(x + 0.45, 2.0, 4.1), B.mat(GOLD, 0.35, 0.8))
	var candle := OmniLight3D.new()
	candle.position = Vector3(0, 2.6, 4.7)
	candle.light_color = Color(1.0, 0.55, 0.2)
	candle.light_energy = 1.6
	candle.omni_range = 5.5
	root.add_child(candle)
	# Bronze incense burner before the steps.
	var bronze := B.mat(Color("4d4326"), 0.45, 0.8)
	B.cyl(root, 0.55, 0.9, Vector3(0, 1.55, 7.6), bronze, 0.8)
	B.cyl(root, 0.85, 0.14, Vector3(0, 2.05, 7.6), bronze)
	for x: float in [-0.35, 0.35]:
		B.cyl(root, 0.1, 0.45, Vector3(x, 1.0, 7.6), bronze)
	for side: float in [-1.0, 1.0]:
		for z: float in [-4.0, -0.9, 2.2]:
			B.box(root, Vector3(0.25, 5.2, 0.25), Vector3(side * 10.05, 3.5, z), red)
		B.box(root, Vector3(0.2, 0.3, 9.4), Vector3(side * 10.05, 2.6, -0.9), red)
	for z: float in [5.2, -5.7]:
		B.box(root, Vector3(20.8, 0.55, 0.4), Vector3(0, 5.75, z), red)
		B.box(root, Vector3(20.8, 0.2, 0.45), Vector3(0, 5.3, z), B.mat(Color("1f3b36"), 0.6))
	roof(root, 27.0, 17.0, 3.2, 6.4, B.tiles())
	for i in 46:  # rafter ends under the front eaves
		B.box(root, Vector3(0.16, 0.18, 2.2), Vector3(-11.5 + i * 0.5, 6.28, 6.6), red)
	# Upper storey and crowning roof.
	B.box(root, Vector3(15.4, 0.14, 0.14), Vector3(0, 9.05, 3.6), red)
	for i in 32:  # balcony balusters
		B.box(root, Vector3(0.08, 0.75, 0.08), Vector3(-7.6 + i * 0.49, 8.65, 3.6), red)
	B.box(root, Vector3(14.5, 3.4, 6.6), Vector3(0, 9.6, -0.3), B.mat(Color("2a120d")))
	for i in 10:
		var x := -6.525 + i * 1.45
		for side: float in [-1.0, 1.0]:
			lattice(root, Vector3(x, 9.9, -0.3 + side * 3.34), 1.2, 1.7, side)
	for i in 7:
		for side: float in [-1.0, 1.0]:
			B.cyl(root, 0.18, 3.0, Vector3(-7.25 + i * 14.5 / 6.0, 9.8, -0.3 + side * 3.5), red)
	B.box(root, Vector3(15.6, 0.4, 7.7), Vector3(0, 11.15, -0.3), red)
	roof(root, 20.0, 12.0, 4.2, 11.35, B.tiles())
	B.box(root, Vector3(4.6, 1.35, 0.2), Vector3(0, 9.4, 3.55), B.mat(Color("161b1d")))
	var sign_label := Label3D.new()
	sign_label.text = "雲 橋 寺"
	sign_label.font_size = 140
	sign_label.pixel_size = 0.0065
	sign_label.modulate = GOLD
	sign_label.position = Vector3(0, 9.4, 3.68)
	root.add_child(sign_label)
	var shape := BoxShape3D.new()
	shape.size = Vector3(29, 18, 16.5)
	B.solid(root, shape, Vector3(0, 9.0, -0.8))
	for x: float in [-7.14, -4.29, 4.29, 7.14]:
		H.create(root, Vector3(x, 6.3, 7.0), 0.9)
	B.bake(root)


# Paifang archway marking each end of the bridge.
static func archway(parent: Node3D, pos: Vector3, text: String) -> void:
	var root := Node3D.new()
	root.position = pos
	parent.add_child(root)
	for x: float in [-2.6, 2.6]:
		B.cyl(root, 0.3, 6.0, Vector3(x, 2.4, 0), B.surface("wood_diff", Color(0.55, 0.22, 0.18), 0.75, 0.6))
		B.box(root, Vector3(1.0, 0.7, 1.0), Vector3(x, 0.2, 0), B.stone())
		var shape := CylinderShape3D.new()
		shape.radius = 0.4
		shape.height = 6.0
		B.solid(root, shape, Vector3(x, 3.0, 0))
	B.box(root, Vector3(6.4, 0.45, 0.45), Vector3(0, 4.3, 0), B.surface("wood_diff", Color(0.55, 0.22, 0.18), 0.75, 0.6))
	B.box(root, Vector3(2.6, 0.9, 0.3), Vector3(0, 4.95, 0), B.mat(SLATE))
	roof(root, 7.6, 2.8, 1.3, 5.4, B.tiles())
	for face: float in [1.0, -1.0]:
		var label := Label3D.new()
		label.text = text
		label.font_size = 100
		label.modulate = GOLD
		label.position = Vector3(0, 4.95, 0.17 * face)
		label.rotation.y = 0.0 if face > 0.0 else PI
		root.add_child(label)
	for x: float in [-1.75, 1.75]:
		H.create(root, Vector3(x, 4.07, 0), 0.8)
	B.bake(root)
