# Trees, grass, boulders, stone lanterns, far ridges and falling petals.
extends RefCounted

const B := preload("res://scripts/build.gd")
const A := preload("res://scripts/architecture.gd")
const Layout := preload("res://scripts/layout.gd")


static func _foliage(card: String, tint: Color, sway := 0.1) -> ShaderMaterial:
	return B.shader_mat("res://shaders/foliage.gdshader", {"card": load("res://assets/env/%s.png" % card), "tint": tint, "sway": sway})


static func _card(st: SurfaceTool, c: Vector3, right: Vector3, up: Vector3, normal: Vector3, shade: float) -> void:
	var q: Array = [[c - right - up, Vector2(0, 1), 0.3], [c - right + up, Vector2(0, 0), 1.0], [c + right + up, Vector2(1, 0), 1.0],
			[c - right - up, Vector2(0, 1), 0.3], [c + right + up, Vector2(1, 0), 1.0], [c + right - up, Vector2(1, 1), 0.3]]
	for v: Array in q:
		st.set_color(Color(shade, shade, shade, v[2]))
		st.set_uv(v[1])
		st.set_normal(normal)
		st.add_vertex(v[0])


static func _rand_dir(rng: RandomNumberGenerator) -> Vector3:
	return Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)).normalized()


# A cloud of cards filling an ellipsoid; lower cards are darker.
static func _cluster(st: SurfaceTool, c: Vector3, radius: Vector3, count: int, size: float, flat: float, rng: RandomNumberGenerator) -> void:
	for i in count:
		var d := _rand_dir(rng) * sqrt(rng.randf())
		var n := _rand_dir(rng).lerp(Vector3.UP, flat).normalized()
		var right := n.cross(_rand_dir(rng)).normalized()
		var s := size * rng.randf_range(0.75, 1.2)
		_card(st, c + d * radius, right * s, right.cross(n).normalized() * s, (d + Vector3(0, 0.8, 0)).normalized(),
				clampf(0.95 + d.y * 0.4, 0.55, 1.25))


static func _bark() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://assets/env/bark_diff.jpg")
	m.albedo_color = Color(0.50, 0.45, 0.41)
	m.normal_enabled = true
	m.normal_texture = load("res://assets/env/bark_nor.jpg")
	m.roughness = 0.95
	return m


static func _begin() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


# Each plant has a detailed version and a distant one (two or three big cards per
# leaf mass). Structure and cards use separate generators so both share one shape.
static func _pair(seed_id: int) -> Array:
	var shape := RandomNumberGenerator.new()
	shape.seed = seed_id
	var cards := RandomNumberGenerator.new()
	cards.seed = seed_id * 31 + 7
	return [shape, cards]


static func _mass(st: SurfaceTool, c: Vector3, radius: Vector3, count: int, size: float, flat: float, rng: RandomNumberGenerator, far: bool) -> void:
	if not far:
		_cluster(st, c, radius, count, size, flat, rng)
		return
	var yaw := rng.randf() * TAU
	var x := Vector3(cos(yaw), 0, sin(yaw))
	var z := Vector3(-x.z, 0, x.x)
	_card(st, c, x * radius.x * 1.15, z * radius.z * 1.15, Vector3.UP, 1.0)
	for side: Vector3 in [x, z]:
		_card(st, c, side * radius.x * 1.1, Vector3.UP * maxf(radius.y * 1.2, radius.x * 0.4), Vector3.UP, 0.9)


static func _finish(wood: SurfaceTool, leaf: SurfaceTool, foliage: Material) -> ArrayMesh:
	var mesh := wood.commit()
	mesh.surface_set_material(0, _bark())
	leaf.commit(mesh)
	mesh.surface_set_material(1, foliage)
	return mesh


# Huangshan-style pine: leaning trunk with flat, layered needle pads.
static func pine(seed_id: int, tint: Color, far := false) -> ArrayMesh:
	var rngs := _pair(seed_id)
	var rng: RandomNumberGenerator = rngs[0]
	var wood := _begin()
	var leaf := _begin()
	var trunk: Array = []
	var lean := Vector3(rng.randf_range(-1.2, 1.2), 0, rng.randf_range(-1.2, 1.2))
	for i in 8:
		var t := i / 7.0
		trunk.append(lean * t * t + Vector3(sin(t * 5.0) * 0.25, t * 8.0 - 0.4, cos(t * 4.0) * 0.2))
	B.tube(wood, trunk, 0.32, 0.07, 4 if far else 8)
	for i in 7:
		var t := 0.55 + 0.45 * i / 6.0
		var from: Vector3 = trunk[int(t * 7.0)]
		var a := i * 2.4 + rng.randf()
		var reach := lerpf(3.0, 0.3, (t - 0.55) / 0.45)
		var tip := from + Vector3(cos(a) * reach, rng.randf_range(0.1, 0.6), sin(a) * reach)
		if not far:
			B.tube(wood, [from, from.lerp(tip, 0.5) + Vector3(0, 0.3, 0), tip], 0.11, 0.03, 5)
		_mass(leaf, tip + Vector3(0, 0.2, 0), Vector3(1.6, 0.55, 1.6), 24, 0.66, 0.72, rngs[1], far)
	return _finish(wood, leaf, _foliage("pine_card", tint, 0.05))


# Weeping blossom tree, built from the supplied blossom card and bark maps.
static func blossom(seed_id: int, far := false, weep := 1.0) -> ArrayMesh:
	var rngs := _pair(seed_id)
	var rng: RandomNumberGenerator = rngs[0]
	var wood := _begin()
	var leaf := _begin()
	var fork := Vector3(rng.randf_range(-0.4, 0.4), 2.4, rng.randf_range(-0.4, 0.4))
	B.tube(wood, [Vector3(0, -0.4, 0), Vector3(0.25, 1.0, 0.1), fork], 0.36, 0.22, 4 if far else 8)
	for i in 7:
		var a := TAU * i / 7.0 + rng.randf()
		var out := Vector3(cos(a), 0, sin(a))
		var mid := fork + out * rng.randf_range(0.9, 1.6) + Vector3(0, rng.randf_range(1.2, 2.4), 0)
		var tip := mid + out * rng.randf_range(1.0, 1.8) + Vector3(0, rng.randf_range(-0.2, 0.4), 0)
		B.tube(wood, [fork, mid, tip], 0.17, 0.03, 3 if far else 6)
		_mass(leaf, tip, Vector3(1.1, 0.7, 1.1), 12, 0.65, 0.3, rngs[1], far)
		if far:
			continue
		_cluster(leaf, mid + Vector3(0, 0.3, 0), Vector3(1.0, 0.6, 1.0), 6, 0.68, 0.3, rngs[1])
		for k in int(4 * weep * weep):  # hanging sprays
			var p := tip + Vector3(rng.randf_range(-1.1, 1.1), rng.randf_range(-1.0, 0.0) * weep, rng.randf_range(-1.1, 1.1))
			var right := Vector3(cos(k * 1.7), 0, sin(k * 1.7))
			_card(leaf, p, right * 0.35, Vector3(0, -rng.randf_range(0.55, 0.85) * weep, 0), Vector3.UP, rng.randf_range(0.75, 1.1))
	return _finish(wood, leaf, _foliage("blossom_card", Color(0.70, 0.40, 0.43), 0.08))


# Round-crowned broadleaf, after the trees in the supplied meadow previews.
static func broadleaf(seed_id: int, tint: Color, far := false) -> ArrayMesh:
	var rngs := _pair(seed_id)
	var rng: RandomNumberGenerator = rngs[0]
	var wood := _begin()
	var leaf := _begin()
	var fork := Vector3(0, 2.4, 0)
	B.tube(wood, [Vector3(0, -0.4, 0), Vector3(0.15, 1.2, 0), fork], 0.4, 0.24, 4 if far else 8)
	for i in 4:
		var a := TAU * i / 4.0 + rng.randf()
		var tip := fork + Vector3(cos(a) * 1.5, rng.randf_range(1.0, 2.2), sin(a) * 1.5)
		if not far:
			B.tube(wood, [fork, fork.lerp(tip, 0.5) + Vector3(0, 0.3, 0), tip], 0.17, 0.05, 6)
		_mass(leaf, tip, Vector3(1.5, 1.2, 1.5), 17, 0.72, 0.25, rngs[1], far)
	_mass(leaf, Vector3(0, 4.7, 0), Vector3(2.0, 1.6, 2.0), 27, 0.82, 0.25, rngs[1], far)
	return _finish(wood, leaf, _foliage("leaf_card", tint, 0.06))


static func shrub(seed_id: int, tint: Color, far := false) -> ArrayMesh:
	var leaf := _begin()
	_mass(leaf, Vector3(0, 0.45, 0), Vector3(0.9, 0.55, 0.9), 18, 0.48, 0.35, _pair(seed_id)[1], far)
	var mesh := leaf.commit()
	mesh.surface_set_material(0, _foliage("leaf_card", tint, 0.04))
	return mesh


# Tiles of instances: near ones use the detailed mesh and cast shadows, distant
# ones swap to the light mesh. Each tile is culled on its own.
static func tiled(world: Node3D, near_mesh: Mesh, far_mesh: Mesh, xforms: Array, size := 32.0, swap := 85.0) -> void:
	var tiles := {}
	for t: Transform3D in xforms:
		var key := Vector2i(floori(t.origin.x / size), floori(t.origin.z / size))
		if not tiles.has(key):
			tiles[key] = []
		tiles[key].append(t)
	for key: Vector2i in tiles:
		var height := 0.0
		for t: Transform3D in tiles[key]:
			height += t.origin.y
		var centre := Vector3((key.x + 0.5) * size, height / tiles[key].size() + 3.0, (key.y + 0.5) * size)
		var local: Array = []
		for t: Transform3D in tiles[key]:
			local.append(Transform3D(t.basis, t.origin - centre))
		var near := scatter(world, near_mesh, local)
		near.position = centre
		near.visibility_range_end = swap
		near.visibility_range_end_margin = 5.0
		var far := scatter(world, far_mesh, local, "", false)
		far.position = centre
		far.visibility_range_begin = swap
		far.visibility_range_begin_margin = 5.0


static func scatter(world: Node3D, mesh: Mesh, xforms: Array, title := "", shadows := true) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xforms.size()
	for i in xforms.size():
		mm.set_instance_transform(i, xforms[i])
	var node := MultiMeshInstance3D.new()
	if title != "":
		node.name = title
	node.multimesh = mm
	if not shadows:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(node)
	return node


static func _slope(x: float, z: float, h: float, n: FastNoiseLite) -> float:
	return absf(Layout.height(x + 1.5, z, n) - h) + absf(Layout.height(x, z + 1.5, n) - h)


# Areas that must stay walkable or are covered by masonry.
static func _reserved(x: float, z: float, path: float) -> bool:
	if absf(x) < path and z < 62.0 and z > -112.0:
		return true
	if absf(x) < 6.0 and z < -43.0 and z > -87.0:
		return true
	if x > 2.0 and x < 50.0 and absf(z - 46.0 - sin(x * 0.11) * 1.6) < path * 0.12 + 0.9:
		return true
	return absf(x) < 17.0 and z < -106.0 and z > -134.0


static func _xform(rng: RandomNumberGenerator, pos: Vector3, lo: float, hi: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(lo, hi)), pos)


static func trees(world: Node3D, n: FastNoiseLite) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var kinds: Array = []   # [detailed, distant]
	for far: bool in [false, true]:
		var made: Array = [pine(101, Color(1.0, 1.05, 0.9), far), pine(102, Color(0.75, 0.85, 0.75), far), pine(103, Color(1.25, 1.05, 0.7), far),
				blossom(201, far), blossom(202, far), shrub(301, Color(1.0, 1.0, 0.9), far), shrub(302, Color(1.5, 1.15, 0.55), far),
				broadleaf(401, Color(0.85, 0.95, 0.75), far), broadleaf(402, Color(1.35, 1.15, 0.6), far)]
		for i in made.size():
			if not far:
				kinds.append([made[i]])
			else:
				kinds[i].append(made[i])
	var lists: Array = [[], [], [], [], [], [], [], [], []]
	var placed := 0
	var taken := {}
	for attempt in 14000:
		var x := rng.randf_range(-160.0, 160.0)
		var z := rng.randf_range(-165.0, 150.0)
		if _reserved(x, z, 11.0) or (x > 30.0 and x < 130.0 and z > 31.0 and z < 72.0):
			continue
		var h := Layout.height(x, z, n)
		if h < Layout.RIVER_Y + 1.0 or _slope(x, z, h, n) > 2.2:
			continue
		# Trees gather in groves and leave open meadows between them.
		if n.get_noise_2d(x * 2.6 + 70.0, z * 2.6) < (0.1 if absf(x) > 48.0 else -0.05):
			continue
		if absf(x) < 22.0 and z < -90.0 and z > -110.0:
			continue  # open forecourt before the temple
		var cell := Vector2i(floori(x / 6.0), floori(z / 6.0))
		if _crowded(taken, cell, Vector2(x, z), 5.5):
			continue
		if not taken.has(cell):
			taken[cell] = []
		taken[cell].append(Vector2(x, z))
		var near := absf(x) < 34.0 and z > -135.0 and z < 90.0
		var k := rng.randi() % 3
		if near and rng.randf() < 0.12:
			k = 3 + rng.randi() % 2
		elif absf(x) > 46.0 and rng.randf() < 0.45:
			k = 7 + rng.randi() % 2
		lists[k].append(_xform(rng, Vector3(x, h - 0.2, z), 0.7, 1.35))
		placed += 1
		if placed >= 850:
			break
	for attempt in 6000:
		var x := rng.randf_range(-55.0, 55.0)
		var z := rng.randf_range(-135.0, 80.0)
		var h := Layout.height(x, z, n)
		if not _reserved(x, z, 5.0) and h > 25.0 and _slope(x, z, h, n) < 2.5:
			lists[5 + rng.randi() % 2].append(_xform(rng, Vector3(x, h - 0.2, z), 0.45, 1.1))
		if lists[5].size() + lists[6].size() >= 650:
			break
	# Hero blossoms framing the bridge approach and the temple.
	for p: Array in [[11.0, 40.0, 1.35], [-13.0, 36.0, 1.0], [-10.0, -37.0, 1.1], [22.0, -100.0, 1.3], [-22.0, -101.0, 1.2]]:
		lists[3].append(Transform3D(Basis(Vector3.UP, p[0]).scaled(Vector3.ONE * p[2]), Vector3(p[0], Layout.height(p[0], p[1], n) - 0.2, p[1])))
		var shape := CylinderShape3D.new()
		shape.radius = 0.4
		shape.height = 4.0
		B.solid(world, shape, Vector3(p[0], Layout.height(p[0], p[1], n) + 2.0, p[1]))
	for i in kinds.size():
		tiled(world, kinds[i][0], kinds[i][1], lists[i])
	_tree_colliders(world, lists, n)


static func _crowded(taken: Dictionary, cell: Vector2i, at: Vector2, gap: float) -> bool:
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			for other: Vector2 in taken.get(cell + Vector2i(dx, dz), []):
				if at.distance_to(other) < gap:
					return true
	return false


# Drifts of small wild flowers break up the meadow green.
static func flowers(world: Node3D, n: FastNoiseLite) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 57
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.roughness = 0.9
	var meshes: Array = []
	for tint: Color in [Color(0.92, 0.9, 0.82), Color(0.95, 0.72, 0.12), Color(0.85, 0.35, 0.5)]:
		var st := _begin()
		for head in 4:
			var c := Vector3(rng.randf_range(-0.2, 0.2), rng.randf_range(0.16, 0.34), rng.randf_range(-0.2, 0.2))
			for v: Vector3 in [Vector3(-0.006, -c.y, 0), Vector3(0.006, -c.y, 0), Vector3.ZERO]:   # stem
				st.set_color(Color(0.1, 0.2, 0.05))
				st.set_normal(Vector3.UP)
				st.add_vertex(c + v)
			for k in 5:   # petals
				var a := TAU * k / 5.0
				for v: Vector3 in [Vector3.ZERO, Vector3(cos(a - 0.45), 0.25, sin(a - 0.45)) * 0.045, Vector3(cos(a + 0.45), 0.25, sin(a + 0.45)) * 0.045]:
					st.set_color(tint)
					st.set_normal(Vector3.UP)
					st.add_vertex(c + v)
		var mesh := st.commit()
		mesh.surface_set_material(0, material)
		meshes.append(mesh)
	var tiles := {}
	for drift in 700:
		var cx := rng.randf_range(-50.0, 52.0)
		var cz := rng.randf_range(-132.0, 76.0)
		var kind := rng.randi() % 3
		for i in rng.randi_range(3, 9):
			var x := cx + rng.randf_range(-1.4, 1.4)
			var z := cz + rng.randf_range(-1.4, 1.4)
			if _reserved(x, z, 3.3):
				continue
			var h := Layout.height(x, z, n)
			if h < 25.0 or _slope(x, z, h, n) > 1.5:
				continue
			var key := Vector3i(floori(x / 24.0), floori(z / 24.0), kind)
			if not tiles.has(key):
				tiles[key] = []
			tiles[key].append(_xform(rng, Vector3(x, h - 0.02, z), 0.8, 1.3))
	for key: Vector3i in tiles:
		var centre := Vector3((key.x + 0.5) * 24.0, 45.0, (key.y + 0.5) * 24.0)
		var local: Array = []
		for t: Transform3D in tiles[key]:
			local.append(Transform3D(t.basis, t.origin - centre))
		var node := scatter(world, meshes[key.z], local, "", false)
		node.position = centre
		node.visibility_range_end = 75.0


# Trunks the player can reach are solid.
static func _tree_colliders(world: Node3D, lists: Array, _n: FastNoiseLite) -> void:
	var shape := CylinderShape3D.new()
	shape.radius = 0.35
	shape.height = 3.5
	for k: int in [0, 1, 2, 3, 4, 7, 8]:
		for t: Transform3D in lists[k]:
			if absf(t.origin.x) < 40.0 and t.origin.z > -135.0 and t.origin.z < 80.0 and t.origin.y > 30.0:
				B.solid(world, shape, t.origin + Vector3(0, 1.75, 0))


static func _clump(rng: RandomNumberGenerator) -> ArrayMesh:
	var st := _begin()
	for blade in 15:
		var base := Vector3(rng.randf_range(-0.42, 0.42), 0, rng.randf_range(-0.42, 0.42))
		var a := rng.randf() * TAU
		var side := Vector3(cos(a), 0, sin(a)) * rng.randf_range(0.018, 0.034)
		var bend := Vector3(-sin(a), 0, cos(a)) * rng.randf_range(0.08, 0.28)
		var height := rng.randf_range(0.22, 0.55)
		var rows: Array = []
		for t: float in [0.0, 0.55, 1.0]:
			var p := base + bend * t * t + Vector3(0, height * t, 0)
			rows.append([p - side * (1.0 - t * 0.8), p + side * (1.0 - t * 0.8), t])
		for i in 2:
			var lo: Array = rows[i]
			var hi: Array = rows[i + 1]
			for v: Array in [[lo[0], lo[2]], [hi[0], hi[2]], [hi[1], hi[2]], [lo[0], lo[2]], [hi[1], hi[2]], [lo[1], lo[2]]]:
				st.set_uv(Vector2(0, v[1]))
				st.set_normal(Vector3.UP)
				st.add_vertex(v[0])
	var mesh := st.commit()
	mesh.surface_set_material(0, B.shader_mat("res://shaders/grass.gdshader"))
	return mesh


static func grass(world: Node3D, n: FastNoiseLite) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 33
	var mesh := _clump(rng)
	# name, half width, z from, z to, count, scale, tile size, draw distance, lowest ground
	for band: Array in [["MountainGrass", 46.0, -135.0, 78.0, 34000, 1.0, 21.0, 110.0, 20.0],
			["FarGrass", 130.0, -170.0, 150.0, 16000, 1.75, 40.0, 210.0, Layout.RIVER_Y + 1.2]]:
		var tiles := {}
		var total := 0
		for attempt in 140000:
			var x := rng.randf_range(-band[1], band[1])
			var z := rng.randf_range(band[2], band[3])
			if _reserved(x, z, 2.4 + rng.randf() * 0.9):
				continue
			if band[0] == "FarGrass" and absf(x) < 46.0 and z > -135.0 and z < 78.0:
				continue
			var h := Layout.height(x, z, n)
			if h < band[8] or _slope(x, z, h, n) > 1.8:
				continue
			var size: float = band[5] * (0.6 + 0.85 * clampf(n.get_noise_2d(x * 4.0, z * 4.0) + 0.5, 0.0, 1.0))
			var key := Vector2i(floori(x / band[6]), floori(z / band[6]))
			if not tiles.has(key):
				tiles[key] = []
			tiles[key].append(_xform(rng, Vector3(x, h - 0.04, z), size * 0.85, size * 1.15))
			total += 1
			if total >= band[4]:
				break
		var group := Node3D.new()
		group.name = band[0]
		world.add_child(group)
		for key: Vector2i in tiles:
			var centre := Vector3((key.x + 0.5) * band[6], 40.0, (key.y + 0.5) * band[6])
			var local: Array = []
			for t: Transform3D in tiles[key]:
				local.append(Transform3D(t.basis, t.origin - centre))
			var node := scatter(group, mesh, local, "", false)
			node.position = centre
			node.visibility_range_end = band[7]


static func rock_mesh(seed_id: int, detail := 28) -> ArrayMesh:
	var noise := FastNoiseLite.new()
	noise.seed = seed_id
	noise.frequency = 0.85
	noise.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	noise.fractal_octaves = 4
	var sphere := SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	sphere.radial_segments = detail
	sphere.rings = maxi(8, detail * 2 / 3)
	var arrays := sphere.get_mesh_arrays()
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for i in verts.size():
		var v := verts[i]
		v *= 1.0 + noise.get_noise_3dv(v) * 0.46
		# Chisel flat faces so it reads as broken granite.
		for k in 8:
			var d := Vector3(sin(seed_id + k * 2.4), 0.35 * cos(k * 3.7), cos(seed_id * 2.0 + k * 1.3)).normalized()
			v -= d * maxf(0.0, v.dot(d) - 0.7)
		v.y = maxf(v.y, -0.45)
		verts[i] = v
	var st := _begin()
	var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	for i in index:
		st.set_smooth_group(-1)
		st.add_vertex(verts[i])
	st.generate_normals()
	return st.commit()


static func boulders(world: Node3D, n: FastNoiseLite) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 14
	var meshes: Array = []
	for i in 4:
		meshes.append(rock_mesh(i * 7 + 1, 18))
		meshes[i].surface_set_material(0, B.stone(Color(0.76, 0.76, 0.70), 0.48, 0.75, 0.35))
	var lists: Array = [[], [], [], []]
	var spots: Array = []
	for i in 120:  # cliff lips
		var x := rng.randf_range(7.0, 55.0) * (1.0 if rng.randf() < 0.5 else -1.0)
		var z := rng.randf_range(31.0, 37.0) * (1.0 if rng.randf() < 0.5 else -1.0)
		spots.append([x, z, rng.randf_range(0.6, 2.6)])
	for i in 110:
		var x := rng.randf_range(5.5, 45.0) * (1.0 if rng.randf() < 0.5 else -1.0)
		var z := rng.randf_range(-130.0, 75.0)
		spots.append([x, z, rng.randf_range(0.25, 1.5)])
	for i in 160:  # pebbles along the path edges
		var x := rng.randf_range(2.6, 4.6) * (1.0 if rng.randf() < 0.5 else -1.0)
		spots.append([x, rng.randf_range(-44.0, 60.0), rng.randf_range(0.07, 0.22)])
	for s: Array in spots:
		var x: float = s[0]
		var z: float = s[1]
		var r: float = s[2]
		if absf(z) < 30.5 or _reserved(x, z, 2.5 + (r if r > 0.3 else 0.0)) or (r > 0.5 and x > 34.0 and z > 31.0 and z < 62.0):
			continue
		var h := Layout.height(x, z, n)
		if h < 25.0:
			continue
		var basis := Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3(r, r * rng.randf_range(0.6, 1.0), r * rng.randf_range(0.8, 1.3)))
		lists[rng.randi() % 4].append(Transform3D(basis, Vector3(x, h + r * 0.1, z)))
		if r > 0.7:  # physical: climbable and solid
			var shape := SphereShape3D.new()
			shape.radius = r * 0.85
			B.solid(world, shape, Vector3(x, h - r * 0.1, z))
	for i in 4:
		scatter(world, meshes[i], lists[i])


# Ledge over the eastern lake, composed after the key art: lantern, boughs, granite.
static func lookout(world: Node3D, n: FastNoiseLite) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 52
	var stone := B.stone(Color(0.78, 0.74, 0.66), 0.3, 0.85, 0.3)
	# x, z, size (xyz), sink
	for r: Array in [[49.0, 37.5, Vector3(3.4, 3.0, 2.8), 0.7], [52.0, 40.5, Vector3(2.0, 1.5, 2.2), 0.4], [44.5, 35.0, Vector3(1.6, 1.2, 1.4), 0.2],
			[48.5, 55.5, Vector3(3.6, 2.3, 3.0), 0.6], [52.0, 51.5, Vector3(2.4, 1.1, 2.0), 0.3], [43.5, 58.5, Vector3(2.0, 2.0, 2.0), 0.4],
			[53.0, 46.0, Vector3(1.8, 0.45, 3.6), 0.2]]:
		var mesh := rock_mesh(rng.randi() % 500, 20)
		var at := Vector3(r[0], Layout.height(r[0], r[1], n) - r[3], r[1])
		var rock := B.node(world, mesh, stone, at)
		rock.scale = r[2]
		rock.rotation.y = rng.randf() * TAU
		var shape := SphereShape3D.new()
		shape.radius = minf(r[2].x, r[2].z) * 0.8
		if r[2].y > 1.0:
			B.solid(world, shape, at)
	lantern(world, Vector3(50.0, Layout.height(50.0, 43.4, n), 43.4))
	var bough := B.node(world, blossom(203, false, 1.75), null, Vector3(46.0, Layout.height(46.0, 52.5, n) - 0.2, 52.5))
	bough.scale = Vector3.ONE * 1.55
	bough.rotation.y = 2.2
	var trunk := CylinderShape3D.new()
	trunk.radius = 0.55
	trunk.height = 5.0
	B.solid(world, trunk, bough.position + Vector3(0, 2.5, 0))
	# Longer meadow grass around the ledge.
	var tufts: Array = []
	for i in 2600:
		var x := rng.randf_range(30.0, 55.0)
		var z := rng.randf_range(34.0, 60.0)
		var h := Layout.height(x, z, n)
		if h > 36.0 and absf(z - 46.0 - sin(x * 0.11) * 1.6) > 1.4:
			tufts.append(_xform(rng, Vector3(x, h - 0.04, z), 0.8, 1.35))
	scatter(world, _clump(rng), tufts, "LookoutGrass", false)
	# Stepping stones branching off the pilgrim path.
	var root := Node3D.new()
	root.name = "LookoutPath"
	world.add_child(root)
	var slab_stone := B.stone(Color(0.83, 0.80, 0.68), 0.18, 0.15, 0.6)
	var x := 2.6
	while x < 49.0:
		for lane: float in [-0.55, 0.55]:
			if rng.randf() > 0.18:
				var z := 46.0 + sin(x * 0.11) * 1.6 + lane + rng.randf_range(-0.15, 0.15)
				_slab(root, n, rng, Vector3(x, 0, z), Vector2(rng.randf_range(0.65, 1.0), rng.randf_range(0.7, 0.95)), slab_stone)
		x += 1.02
	B.bake(root)


static func lantern(world: Node3D, pos: Vector3, lit := true) -> void:
	var root := Node3D.new()
	root.position = pos
	root.name = "StoneLantern"
	world.add_child(root)
	var stone := B.stone(Color(0.95, 0.93, 0.85), 0.25, 0.1, 0.8)
	B.box(root, Vector3(1.05, 0.22, 1.05), Vector3(0, 0.08, 0), stone)
	B.box(root, Vector3(0.8, 0.18, 0.8), Vector3(0, 0.27, 0), stone)
	B.cyl(root, 0.24, 1.0, Vector3(0, 0.85, 0), stone, 0.18).mesh.radial_segments = 8
	B.box(root, Vector3(0.78, 0.16, 0.78), Vector3(0, 1.42, 0), stone)
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color(1.0, 0.55, 0.18)
	glow.emission_enabled = true
	glow.emission = Color(1.0, 0.48, 0.12)
	glow.emission_energy_multiplier = 2.6
	B.box(root, Vector3(0.38, 0.46, 0.38), Vector3(0, 1.73, 0), glow)
	for x: float in [-0.24, 0.24]:
		for z: float in [-0.24, 0.24]:
			B.box(root, Vector3(0.11, 0.5, 0.11), Vector3(x, 1.75, z), stone)
	B.box(root, Vector3(0.66, 0.1, 0.66), Vector3(0, 2.03, 0), stone)
	A.roof(root, 1.15, 1.15, 0.38, 2.06, stone, false)
	B.sphere(root, 0.1, Vector3(0, 2.52, 0), stone)
	if lit:
		var light := OmniLight3D.new()
		light.position = Vector3(0, 1.75, 0)
		light.light_color = Color(1.0, 0.55, 0.22)
		light.light_energy = 2.2
		light.omni_range = 6.0
		root.add_child(light)
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.9, 2.4, 0.9)
	B.solid(root, shape, Vector3(0, 1.2, 0))
	B.bake(root)


static func lanterns(world: Node3D, n: FastNoiseLite) -> void:
	for p: Vector2 in [Vector2(-4.2, 44), Vector2(4.2, 34.5), Vector2(-4.2, -34.5), Vector2(4.2, -42),
			Vector2(-7.5, -90), Vector2(7.5, -90), Vector2(-9, -102), Vector2(9, -102)]:
		lantern(world, Vector3(p.x, Layout.height(p.x, p.y, n), p.y))


# Layered horizon ranges: each farther ring is paler, like ink-wash painting.
static func ridges(world: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var crag := FastNoiseLite.new()
	crag.seed = 5
	crag.frequency = 1.0
	crag.fractal_octaves = 4
	# radius, summit height, massif count, body colour, haze colour
	var layers: Array = [[430.0, 140.0, 12, Color(0.29, 0.25, 0.19), Color(0.78, 0.55, 0.37)],
			[640.0, 225.0, 11, Color(0.52, 0.37, 0.30), Color(0.91, 0.63, 0.39)],
			[900.0, 320.0, 10, Color(0.67, 0.45, 0.33), Color(0.98, 0.68, 0.40)]]
	for li in layers.size():
		var layer: Array = layers[li]
		var massifs: Array = []
		for m in int(layer[2]):
			var at: float = TAU * (m + rng.randf_range(-0.35, 0.35)) / layer[2]
			var summit: float = layer[1] * rng.randf_range(0.42, 1.0)
			massifs.append([at, rng.randf_range(0.26, 0.5), summit])
			var shoulder := rng.randf_range(0.1, 0.24) * (1.0 if rng.randf() < 0.5 else -1.0)
			massifs.append([at + shoulder, rng.randf_range(0.12, 0.22), summit * rng.randf_range(0.6, 0.85)])
		var st := _begin()
		const SEG := 600
		var prev: Array = []
		for i in SEG + 1:
			var a := TAU * (i % SEG) / SEG
			var dir := Vector3(cos(a), 0, sin(a))
			var top := 18.0
			for m: Array in massifs:
				var d := absf(angle_difference(a, m[0])) / float(m[1])
				if d < 1.0:
					top = maxf(top, float(m[2]) * minf(pow(1.0 - d, 1.1), 0.9))
			top *= 1.0 + 0.16 * crag.get_noise_3dv(dir * 10.0 + Vector3(li * 13, 0, 0)) + 0.03 * crag.get_noise_3dv(dir * 40.0)
			var cur: Array = [dir * layer[0] - Vector3(0, 30, 0), dir * layer[0] + Vector3(0, top, 0)]
			if not prev.is_empty():
				for v: Array in [[prev[0], 0.0], [prev[1], 1.0], [cur[1], 1.0], [prev[0], 0.0], [cur[1], 1.0], [cur[0], 0.0]]:
					st.set_uv(Vector2(0, v[1]))
					st.add_vertex(v[0])
			prev = cur
		var mi := B.node(world, st.commit(), B.shader_mat("res://shaders/ridge.gdshader", {"body": layer[3], "haze": layer[4]}))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func petals(world: Node3D) -> void:
	var st := _begin()
	var rim: Array = [Vector3(0, 0, -0.05), Vector3(0.032, 0, -0.015), Vector3(0.022, 0.008, 0.04),
			Vector3(0, 0.002, 0.028), Vector3(-0.022, 0.008, 0.04), Vector3(-0.032, 0, -0.015)]
	for i in rim.size():
		for v: Vector3 in [Vector3.ZERO, rim[i], rim[(i + 1) % rim.size()]]:
			st.set_normal(Vector3.UP)
			st.add_vertex(v)
	var petal := st.commit()
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.9, 0.42, 0.48)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.backlight_enabled = true
	m.backlight = Color(0.7, 0.3, 0.3)
	m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER
	m.distance_fade_min_distance = 1.2   # never fill the screen right at the lens
	m.distance_fade_max_distance = 4.0
	petal.surface_set_material(0, m)
	for z: float in [42.0, -38.0, -98.0]:
		var p := CPUParticles3D.new()
		p.name = "Petals"
		p.position = Vector3(0, (Layout.stair_y(z) if z < 0.0 else Layout.NEAR_TOP) + 5.0, z)
		p.amount = 150
		p.lifetime = 11.0
		p.preprocess = 11.0
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		p.emission_box_extents = Vector3(16, 2, 15)
		p.direction = Vector3(-1, -0.2, 0.3)
		p.initial_velocity_min = 0.3
		p.initial_velocity_max = 1.1
		p.gravity = Vector3(-0.05, -0.42, 0.02)
		p.particle_flag_rotate_y = true
		p.angle_max = 360.0
		p.angular_velocity_min = -90.0
		p.angular_velocity_max = 90.0
		p.scale_amount_min = 0.8
		p.scale_amount_max = 1.3
		p.mesh = petal
		world.add_child(p)


# Rock buttresses set into the heightmap drop so the gorge walls read as real stone.
static func cliffs(world: Node3D, n: FastNoiseLite, fall_lanes: Array) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	var meshes: Array = []
	for i in 4:
		meshes.append(rock_mesh(i * 11 + 3, 24))
		meshes[i].surface_set_material(0, B.stone(Color(0.72, 0.69, 0.62), 0.55, 0.9, 0.1))
	var lists: Array = [[], [], [], []]
	var tufts: Array = []
	for side: float in [-1.0, 1.0]:
		var x := -66.0
		while x < 66.0:
			x += rng.randf_range(2.0, 3.6)
			if absf(x) < 6.5:
				continue
			var lane_clear := true
			for lane: Array in fall_lanes:
				if lane[1] == side and absf(x - lane[0]) < lane[2] * 0.5 + 2.2:
					lane_clear = false
			if not lane_clear:
				continue
			var top := Layout.height(x, side * 44.0, n)
			if top < 24.0:
				continue
			for level: float in [0.88, 0.62, 0.34]:
				var target := top * level
				var dist := 14.0
				while dist < 44.0 and Layout.height(x, side * dist, n) < target:
					dist += 0.5
				var size := Vector3(rng.randf_range(2.0, 3.6), rng.randf_range(3.5, 8.5), rng.randf_range(1.6, 2.8))
				var y := minf(target, top - 1.45 * size.y - 0.3)
				var basis := Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(size)
				lists[rng.randi() % 4].append(Transform3D(basis, Vector3(x + rng.randf_range(-1, 1), y, side * (dist + rng.randf_range(-0.6, 0.8)))))
				if rng.randf() < 0.65:
					var s := rng.randf_range(0.8, 2.0)
					tufts.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s),
							Vector3(x, y + size.y * 0.95, side * (dist - 1.2))))
	for i in 4:
		scatter(world, meshes[i], lists[i])
	scatter(world, shrub(303, Color(0.95, 1.0, 0.8)), tufts, "", false)


static func _slab(root: Node3D, n: FastNoiseLite, rng: RandomNumberGenerator, at: Vector3, size: Vector2, stone: Material) -> void:
	var slab := B.box(root, Vector3(size.x, 0.1, size.y), Vector3(at.x, Layout.height(at.x, at.z, n) - 0.025 + rng.randf() * 0.03, at.z), stone)
	slab.rotation = Vector3(rng.randf_range(-0.025, 0.025), rng.randf_range(-0.14, 0.14), rng.randf_range(-0.025, 0.025))


# Worn flagstones along the pilgrim path (decorative, flush with the ground).
static func flagstones(world: Node3D, n: FastNoiseLite) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 63
	var root := Node3D.new()
	root.name = "Flagstones"
	world.add_child(root)
	var stone := B.stone(Color(0.83, 0.80, 0.68), 0.18, 0.15, 0.6)
	for span: Vector2 in [Vector2(31.0, 58.0), Vector2(-44.5, -31.0), Vector2(-108.0, -86.0)]:
		var z := span.x
		while z < span.y:
			var x := -1.9 + rng.randf_range(-0.2, 0.2)
			var depth := rng.randf_range(0.7, 1.25)
			while x < 1.8:
				var width := rng.randf_range(0.55, 1.35)
				if rng.randf() > 0.13:   # a few slabs are long gone
					_slab(root, n, rng, Vector3(x + width * 0.5, 0, z + rng.randf_range(-0.18, 0.18)), Vector2(width - 0.09, depth - 0.09), stone)
				x += width
			z += depth
	B.bake(root)
