# Creates the ground. Uses Terrain3D when the addon is installed, otherwise a
# plain ArrayMesh from the same heights so the game still runs.
# Terrain3D is reached through ClassDB so this file parses without the addon.
extends RefCounted

const Layout := preload("res://scripts/layout.gd")

# Texture slots
const GRASS := 0
const ROCK := 1
const PATH := 2
const GRAVEL := 3


static func build(parent: Node3D) -> Node3D:
	var grid := Layout.height_grid()
	_add_collision(parent, grid)
	if ClassDB.class_exists("Terrain3D"):
		return _build_terrain3d(parent, grid)
	push_warning("Terrain3D addon not found: using the fallback mesh. See README.md.")
	return _build_fallback(parent, grid)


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


# Returns [base texture id, overlay id, blend 0..1, tint].
static func _paint(grid: PackedFloat32Array, ix: int, iz: int, n: FastNoiseLite) -> Array:
	var size := Layout.HALF * 2 + 1
	var x := float(ix - Layout.HALF)
	var z := float(iz - Layout.HALF)
	var h := grid[iz * size + ix]
	var dx := (grid[iz * size + mini(ix + 1, size - 1)] - grid[iz * size + maxi(ix - 1, 0)]) * 0.5
	var dz := (grid[mini(iz + 1, size - 1) * size + ix] - grid[maxi(iz - 1, 0) * size + ix]) * 0.5
	var slope := Vector2(dx, dz).length()
	var patch := n.get_noise_2d(x * 5.0, z * 5.0)
	var tint := Color(1, 1, 1).lerp(Color(0.72, 0.86, 0.76), clampf(patch * 2.0 + 0.5, 0.0, 1.0))

	var on_route := absf(x) < 3.2 + patch and ((z > 30.0 and z < 56.0) or (z < -30.0 and z > -112.0))
	if on_route:
		return [PATH, GRASS, clampf(absf(x) - 2.0, 0.0, 1.0) * 0.6, Color.WHITE]
	if h < 4.0:
		return [GRAVEL, ROCK, clampf(patch + 0.3, 0.0, 1.0), Color(0.8, 0.86, 0.88)]
	var rockiness := smoothstep(0.55, 1.3, slope)
	if rockiness > 0.5:
		return [ROCK, GRASS, clampf((1.0 - rockiness) + patch * 0.5, 0.0, 1.0), Color.WHITE]
	return [GRASS, ROCK, clampf(rockiness + maxf(patch, 0.0) * 0.5, 0.0, 1.0), tint]


static func _build_terrain3d(parent: Node3D, grid: PackedFloat32Array) -> Node3D:
	var terrain: Node3D = ClassDB.instantiate("Terrain3D")
	terrain.name = "Terrain3D"
	parent.add_child(terrain)

	var assets: Resource = ClassDB.instantiate("Terrain3DAssets")
	var colors: Array[Color] = [Color("3f5a33"), Color("77705f"), Color("9b968a"), Color("6f6a5e")]
	var names: Array[String] = ["Moss", "Rock", "Flagstone", "Gravel"]
	for id in colors.size():
		var tex: Resource = ClassDB.instantiate("Terrain3DTextureAsset")
		tex.set("name", names[id])
		tex.set("albedo_texture", _albedo(colors[id], id))
		tex.set("normal_texture", _normal(id))
		assets.call("set_texture", id, tex)
	terrain.set("assets", assets)

	var material: Object = terrain.get("material")
	material.set("world_background", 0)  # none: the mountain ring is real height data

	# Terrain3D images: height in metres, packed control bits, colour tint.
	var side := Layout.HALF * 2
	var size := side + 1
	var height_img := Image.create_empty(side, side, false, Image.FORMAT_RF)
	var color_img := Image.create_empty(side, side, false, Image.FORMAT_RGBA8)
	var control := PackedByteArray()
	control.resize(side * side * 4)
	var n := Layout.make_noise()
	for iz in side:
		for ix in side:
			height_img.set_pixel(ix, iz, Color(grid[iz * size + ix], 0.0, 0.0))
			var p := _paint(grid, ix, iz, n)
			var base: int = p[0]
			var over: int = p[1]
			var blend := int(float(p[2]) * 255.0)
			var tint: Color = p[3]
			# Bit layout from the Terrain3D control map format; bit 0 (autoshader) stays off.
			control.encode_u32((iz * side + ix) * 4, (base << 27) | (over << 22) | (blend << 14))
			color_img.set_pixel(ix, iz, Color(tint.r, tint.g, tint.b, 0.5))
	var control_img := Image.create_from_data(side, side, false, Image.FORMAT_RF, control)

	var data: Object = terrain.get("data")
	var images: Array[Image] = [height_img, control_img, color_img]
	data.call("import_images", images, Vector3(-Layout.HALF, 0, -Layout.HALF), 0.0, 1.0)
	return terrain


static func _albedo(base: Color, seed_id: int) -> ImageTexture:
	var n := FastNoiseLite.new()
	n.seed = 30 + seed_id
	n.frequency = 0.035
	n.fractal_octaves = 5
	var src := n.get_seamless_image(256, 256)
	var img := Image.create_empty(256, 256, false, Image.FORMAT_RGBA8)
	for y in 256:
		for x in 256:
			var v := src.get_pixel(x, y).r
			var c := base.darkened(0.35).lerp(base.lightened(0.22), v)
			if seed_id == PATH and (y % 64 < 3 or (x + (y / 64) * 40) % 85 < 3):
				c = c.darkened(0.4)  # flagstone joints
			c.a = v  # alpha = height, used for texture blending
			img.set_pixel(x, y, c)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


static func _normal(seed_id: int) -> ImageTexture:
	var n := FastNoiseLite.new()
	n.seed = 30 + seed_id
	n.frequency = 0.035
	n.fractal_octaves = 5
	var src := n.get_seamless_image(256, 256)
	var img := Image.create_empty(256, 256, false, Image.FORMAT_RGBA8)
	for y in 256:
		for x in 256:
			var dx := src.get_pixel((x + 1) % 256, y).r - src.get_pixel((x + 255) % 256, y).r
			var dy := src.get_pixel(x, (y + 1) % 256).r - src.get_pixel(x, (y + 255) % 256).r
			var v := Vector3(-dx * 3.0, dy * 3.0, 1.0).normalized()  # OpenGL (+Y up) normals
			img.set_pixel(x, y, Color(v.x * 0.5 + 0.5, v.y * 0.5 + 0.5, v.z * 0.5 + 0.5, 0.88))
	img.generate_mipmaps(true)
	return ImageTexture.create_from_image(img)


static func _build_fallback(parent: Node3D, grid: PackedFloat32Array) -> Node3D:
	var root := Node3D.new()
	root.name = "FallbackTerrain"
	parent.add_child(root)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/terrain.gdshader")
	var colors: Array[Color] = [Color("3f5a33"), Color("77705f"), Color("9b968a"), Color("6f6a5e")]
	var n := Layout.make_noise()
	var size := Layout.HALF * 2 + 1
	const STEP := 2
	const CHUNK := 64
	var chunks := (Layout.HALF * 2) / CHUNK
	for cz in chunks:
		for cx in chunks:
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			var per_row := CHUNK / STEP + 1
			for j in per_row:
				for i in per_row:
					var ix := cx * CHUNK + i * STEP
					var iz := cz * CHUNK + j * STEP
					var p := _paint(grid, ix, iz, n)
					var base: int = p[0]
					var over: int = p[1]
					var tint: Color = p[3]
					st.set_color(colors[base].lerp(colors[over], float(p[2])) * tint)
					st.add_vertex(Vector3(ix - Layout.HALF, grid[iz * size + ix], iz - Layout.HALF))
			for j in per_row - 1:
				for i in per_row - 1:
					var a := j * per_row + i
					var b := a + 1
					var c := a + per_row
					var d := c + 1
					for k: int in [a, b, c, b, d, c]:
						st.add_index(k)
			st.generate_normals()
			var mi := MeshInstance3D.new()
			mi.mesh = st.commit()
			mi.material_override = mat
			root.add_child(mi)
	return root
