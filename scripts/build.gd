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
