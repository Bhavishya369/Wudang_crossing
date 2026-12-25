# Small mesh helpers shared by scenery, bridge and character.
extends RefCounted

static var _mats: Dictionary = {}


static func mat(color: Color, rough := 0.85, metal := 0.0, two_sided := false) -> StandardMaterial3D:
	var key := "%s|%s|%s|%s" % [color.to_html(), rough, metal, two_sided]
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.roughness = rough
		m.metallic = metal
		if two_sided:
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_mats[key] = m
	return _mats[key]


static func shader_mat(path: String, params: Dictionary = {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(path)
	for k: String in params:
		m.set_shader_parameter(k, params[k])
	return m


static func node(parent: Node3D, mesh: Mesh, material: Material, pos := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = material
	mi.position = pos
	parent.add_child(mi)
	return mi


static func box(parent: Node3D, size: Vector3, pos: Vector3, material: Material) -> MeshInstance3D:
	var m := BoxMesh.new()
	m.size = size
	return node(parent, m, material, pos)


static func cyl(parent: Node3D, radius: float, h: float, pos: Vector3, material: Material, top := -1.0) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.bottom_radius = radius
	m.top_radius = radius if top < 0.0 else top
	m.height = h
	m.radial_segments = 12
	return node(parent, m, material, pos)


static func sphere(parent: Node3D, radius: float, pos: Vector3, material: Material) -> MeshInstance3D:
	var m := SphereMesh.new()
	m.radius = radius
	m.height = radius * 2.0
	m.radial_segments = 16
	m.rings = 8
	return node(parent, m, material, pos)


static func capsule(parent: Node3D, radius: float, h: float, pos: Vector3, material: Material) -> MeshInstance3D:
	var m := CapsuleMesh.new()
	m.radius = radius
	m.height = h
	m.radial_segments = 12
	m.rings = 4
	return node(parent, m, material, pos)


# Straight round bar between two points (ropes, beams, rails).
static func bar(parent: Node3D, a: Vector3, b: Vector3, radius: float, material: Material) -> MeshInstance3D:
	var mi := cyl(parent, radius, a.distance_to(b), (a + b) * 0.5, material)
	mi.quaternion = Quaternion(Vector3.UP, (b - a).normalized())
	return mi


static func solid(parent: Node3D, shape: Shape3D, pos: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	var col := CollisionShape3D.new()
	col.shape = shape
	body.add_child(col)
	body.position = pos
	parent.add_child(body)
	return body


# Skins a stack of closed rings (bottom to top, points in increasing atan2(z, x)
# order) so faces point outward. Optionally caps the last ring.
static func loft(st: SurfaceTool, rings: Array, cap_top: bool) -> void:
	for r in rings.size() - 1:
		var lo: PackedVector3Array = rings[r]
		var hi: PackedVector3Array = rings[r + 1]
		for i in lo.size():
			var j := (i + 1) % lo.size()
			for v: Vector3 in [lo[j], hi[j], hi[i], lo[j], hi[i], lo[i]]:
				st.add_vertex(v)
	if cap_top:
		var top: PackedVector3Array = rings[rings.size() - 1]
		var centre := Vector3.ZERO
		for p: Vector3 in top:
			centre += p
		centre /= float(top.size())
		for i in top.size():
			st.add_vertex(centre)
			st.add_vertex(top[i])
			st.add_vertex(top[(i + 1) % top.size()])


static func blob(st: SurfaceTool, centre: Vector3, radius: Vector3, rng: RandomNumberGenerator, jitter := 0.25) -> void:
	var rings: Array = []
	for r in 6:
		var lat := lerpf(-1.35, 1.35, r / 5.0)
		var ring := PackedVector3Array()
		for s in 9:
			var a := TAU * s / 9.0
			var k := 1.0 + rng.randf_range(-jitter, jitter)
			ring.append(centre + Vector3(cos(a) * cos(lat) * radius.x, sin(lat) * radius.y, sin(a) * cos(lat) * radius.z) * k)
		rings.append(ring)
	loft(st, rings, true)


# Textured materials shared by monuments and nature.
static func stone(tint := Color(0.86, 0.84, 0.76), moss := 0.45, strata := 0.25, scale := 0.3) -> ShaderMaterial:
	var key := "stone|%s|%s|%s|%s" % [tint.to_html(), moss, strata, scale]
	if not _mats.has(key):
		_mats[key] = shader_mat("res://shaders/rock.gdshader", {"rock_tex": load("res://assets/env/rock_diff.jpg"),
				"rock_nor": load("res://assets/env/rock_nor.jpg"), "tint": tint, "moss_amount": moss, "strata": strata, "scale": scale})
	return _mats[key]


static func surface(tex: String, color: Color, rough := 0.7, scale := 0.5) -> StandardMaterial3D:
	var key := "surf|%s|%s|%s" % [tex, color.to_html(), scale]
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_texture = load("res://assets/env/%s.jpg" % tex)
		m.albedo_color = color
		m.roughness = rough
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
		m.uv1_scale = Vector3.ONE * scale
		_mats[key] = m
	return _mats[key]


static func tiles(tint := Color(0.25, 0.245, 0.22)) -> ShaderMaterial:
	var key := "tiles|" + tint.to_html()
	if not _mats.has(key):
		_mats[key] = shader_mat("res://shaders/tiles.gdshader", {"tint": tint})
	return _mats[key]


# Tapering tube along a polyline, with bark-friendly UVs.
static func tube(st: SurfaceTool, pts: Array, r0: float, r1: float, sides := 8) -> void:
	var rings: Array = []
	var run := 0.0
	for i in pts.size():
		var p: Vector3 = pts[i]
		var dir: Vector3 = (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var a := dir.cross(Vector3.FORWARD if absf(dir.z) < 0.9 else Vector3.RIGHT).normalized()
		var b := dir.cross(a)
		if i > 0:
			run += p.distance_to(pts[i - 1])
		var r := lerpf(r0, r1, float(i) / (pts.size() - 1))
		var ring: Array = []
		for s in sides + 1:
			var ang := TAU * s / sides
			var n := a * cos(ang) + b * sin(ang)
			ring.append([p + n * r, n, Vector2(float(s) / sides * 2.0, run * 0.5)])
		rings.append(ring)
	for i in rings.size() - 1:
		for s in sides:
			for v: Array in [rings[i][s], rings[i + 1][s], rings[i + 1][s + 1], rings[i][s], rings[i + 1][s + 1], rings[i][s + 1]]:
				st.set_normal(v[1])
				st.set_uv(v[2])
				st.add_vertex(v[0])


# Merge a structure's many small static meshes into one mesh per material (far fewer draw calls).
static func bake(root: Node3D) -> void:
	var parts: Array = []
	_collect(root, Transform3D.IDENTITY, parts)
	var groups := {}
	for part: Array in parts:
		var mi: MeshInstance3D = part[0]
		var xf: Transform3D = part[1]
		var material: Material = mi.material_override
		for s in mi.mesh.get_surface_count():
			var used: Material = material if material != null else mi.mesh.surface_get_material(s)
			if not groups.has(used):
				var st := SurfaceTool.new()
				st.begin(Mesh.PRIMITIVE_TRIANGLES)
				groups[used] = [st, 0]
			var arrays := mi.mesh.surface_get_arrays(s)
			var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
			var uvs: Variant = arrays[Mesh.ARRAY_TEX_UV]
			var indices: Variant = arrays[Mesh.ARRAY_INDEX]
			var normal_basis := xf.basis.inverse().transposed()
			var tool: SurfaceTool = groups[used][0]
			var first: int = groups[used][1]
			for i in verts.size():
				tool.set_normal((normal_basis * normals[i]).normalized())
				tool.set_uv(uvs[i] if uvs != null and uvs.size() > i else Vector2.ZERO)
				tool.add_vertex(xf * verts[i])
			if indices != null and indices.size() > 0:
				for i: int in indices:
					tool.add_index(first + i)
			else:
				for i in verts.size():
					tool.add_index(first + i)
			groups[used][1] = first + verts.size()
		mi.get_parent().remove_child(mi)
		mi.free()
	for material: Material in groups:
		var tool: SurfaceTool = groups[material][0]
		tool.generate_tangents()
		node(root, tool.commit(), material)


static func _collect(at: Node, xf: Transform3D, out: Array) -> void:
	for child: Node in at.get_children():
		if not child is Node3D or child.has_meta("keep") or child.get_script() != null:
			continue
		var child_xf: Transform3D = xf * (child as Node3D).transform
		_collect(child, child_xf, out)
		if child is MeshInstance3D and child.get_child_count() == 0:
			out.append([child, child_xf])
