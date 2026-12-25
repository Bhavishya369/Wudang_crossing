# Creates the ground: textured mesh chunks plus a matching heightmap collider.
extends RefCounted

const Layout := preload("res://scripts/layout.gd")


static func build(parent: Node3D) -> Node3D:
	var grid := Layout.height_grid()
	_add_collision(parent, grid)
	return _build_mesh(parent, grid)


# Gameplay collision does not depend on the addon or its version.
static func _add_collision(parent: Node3D, grid: PackedFloat32Array) -> void:
	var shape := HeightMapShape3D.new()
	shape.map_width = Layout.HALF * 2 + 1
	shape.map_depth = Layout.HALF * 2 + 1
	shape.map_data = grid
	var body := StaticBody3D.new()
	body.name = "GroundCollision"
	var col := CollisionShape3D.new()
	col.shape = shape
	body.add_child(col)
	parent.add_child(body)


static func _build_mesh(parent: Node3D, grid: PackedFloat32Array) -> Node3D:
	var root := Node3D.new()
	root.name = "Ground"
	parent.add_child(root)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/terrain.gdshader")
	for pair: Array in [["grass_tex", "grass_diff"], ["grass_nor", "grass_nor"], ["rock_tex", "rock_diff"], ["rock_nor", "rock_nor"]]:
		mat.set_shader_parameter(pair[0], load("res://assets/env/%s.jpg" % pair[1]))
	var n := Layout.make_noise()
	var size := Layout.HALF * 2 + 1
	const STEP := 2
	const CHUNK := 64
	var per_row := CHUNK / STEP + 1
	for cz in (Layout.HALF * 2) / CHUNK:
		for cx in (Layout.HALF * 2) / CHUNK:
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			for j in per_row:
				for i in per_row:
					var ix := cx * CHUNK + i * STEP
					var iz := cz * CHUNK + j * STEP
					var x := float(ix - Layout.HALF)
					var z := float(iz - Layout.HALF)
					var patch := n.get_noise_2d(x * 5.0, z * 5.0)
					var path := 0.0
					if (z > 29.0 and z < 62.0) or (z < -29.0 and z > -112.0):
						path = 1.0 - smoothstep(1.8, 4.2, absf(x) + patch * 2.0)
					var bare := smoothstep(0.25, 0.6, n.get_noise_2d(x * 3.0 + 31.0, z * 3.0))
					if grid[iz * size + ix] < 4.0:
						bare = 1.0
					st.set_color(Color(path, bare * (0.6 if grid[iz * size + ix] < 20.0 else 0.3), 0))
					# Smooth normals straight from the height field, seamless across chunks.
					var dx := grid[iz * size + mini(ix + 1, size - 1)] - grid[iz * size + maxi(ix - 1, 0)]
					var dz := grid[mini(iz + 1, size - 1) * size + ix] - grid[maxi(iz - 1, 0) * size + ix]
					st.set_normal(Vector3(-dx, 2.0, -dz).normalized())
					st.set_uv(Vector2(x, z))
					st.add_vertex(Vector3(x, grid[iz * size + ix], z))
			for j in per_row - 1:
				for i in per_row - 1:
					var a := j * per_row + i
					for k: int in [a, a + 1, a + per_row, a + 1, a + per_row + 1, a + per_row]:
						st.add_index(k)
			st.generate_tangents()
			var mi := MeshInstance3D.new()
			mi.mesh = st.commit()
			mi.material_override = mat
			root.add_child(mi)
	return root
