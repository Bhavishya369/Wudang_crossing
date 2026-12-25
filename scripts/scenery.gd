# Everything that is looked at rather than walked on.
extends RefCounted

const B := preload("res://scripts/build.gd")
const A := preload("res://scripts/architecture.gd")
const Layout := preload("res://scripts/layout.gd")
const N := preload("res://scripts/nature.gd")
const CHERRY_BLOSSOMS := preload("res://cherry_blossom_trees.glb")
const KARST_SPIRES := preload("res://assets/models/wudang_karst_spires_optimized.glb")
const KARST_BASE_Y := -0.92

# x, z, radius, top height
const PILLARS: Array = [
	[-88, -40, 13, 92], [-72, -112, 9, 84], [-118, -135, 20, 116], [-40, -175, 11, 98],
	[0, -195, 24, 122], [30, -188, 13, 134], [68, -150, 8, 96], [96, -96, 17, 108],
	[86, -22, 12, 88], [-102, 30, 16, 104], [150, 132, 19, 112], [-66, 92, 11, 82],
	[58, 104, 9, 74], [-160, -60, 22, 132], [158, -40, 24, 126], [-140, 110, 18, 100],
	[140, -160, 14, 138], [-78, -200, 10, 126], [62, -215, 16, 150], [-190, -150, 26, 160],
	[76, 8, 5, 46], [-58, -8, 4, 34],
]


# x, gorge side (+1 near bank, -1 far bank), width
const FALLS: Array = [[-34.0, 1.0, 7.0], [-17.0, -1.0, 4.0], [22.0, -1.0, 8.0], [40.0, 1.0, 5.0]]

static var _rush: AudioStreamWAV


static func build(world: Node3D) -> void:
	var n := Layout.make_noise()
	_pillars(world)
	_water(world, n)
	_buildings(world, n)
	N.trees(world, n)
	N.grass(world, n)
	N.flowers(world, n)
	N.boulders(world, n)
	N.cliffs(world, n, FALLS)
	N.flagstones(world, n)
	N.lanterns(world, n)
	N.lookout(world, n)
	N.ridges(world)
	N.petals(world)
	_blossom_groves(world, n)
	_karst_backdrop(world, n)
	_mist(world)
	_banners(world)
	_birds(world)


static func _noise_tex(freq: float, normal := false) -> NoiseTexture2D:
	var t := NoiseTexture2D.new()
	var f := FastNoiseLite.new()
	f.frequency = freq
	t.noise = f
	t.width = 256
	t.height = 256
	t.seamless = true
	t.as_normal_map = normal
	return t


static func pillar_mesh(radius: float, h: float, rng: RandomNumberGenerator) -> ArrayMesh:
	var noise := FastNoiseLite.new()
	noise.seed = rng.randi()
	noise.frequency = 1.0
	noise.fractal_octaves = 4
	var rings: Array = []
	const SIDES := 64
	const RINGS := 56
	for r in RINGS:
		var t := float(r) / (RINGS - 1)
		var taper := 1.18 - 0.38 * t + 0.16 * noise.get_noise_2d(t * 7.0, 3.0)
		if t > 0.9:
			taper *= 1.0 - pow((t - 0.9) * 10.0, 2.0) * 0.65
		var ring := PackedVector3Array()
		for s in SIDES:
			var a := TAU * s / SIDES
			var d := Vector3(cos(a), 0, sin(a))
			var flute := 1.0 - absf(noise.get_noise_3d(d.x * 2.6, t * 1.2, d.z * 2.6)) * 0.9  # deep vertical clefts
			var ledge := noise.get_noise_3d(d.x * 1.2, t * 9.0, d.z * 1.2) * 0.3
			var k := radius * taper * (0.72 + 0.34 * flute + ledge)
			ring.append(d * k + Vector3(0, h * t + noise.get_noise_3d(d.x * 4.0, t * 20.0, d.z * 4.0) * 2.0, 0))
		rings.append(ring)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	B.loft(st, rings, true)
	st.generate_normals()
	return st.commit()


static func _pillars(world: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 88
	var rock := B.stone(Color(0.64, 0.66, 0.58), 0.92, 0.9, 0.07)
	var tuft_mesh := N.shrub(304, Color(0.9, 0.95, 0.8), true)
	var pine_mesh := N.pine(104, Color(0.85, 0.95, 0.8), true)
	for p: Array in PILLARS:
		var tufts: Array = []   # one group per peak, so off-screen peaks cost nothing
		var pines: Array = []
		var x: float = p[0]
		var z: float = p[1]
		var r: float = p[2]
		var top: float = p[3]
		B.node(world, pillar_mesh(r, top + 6.0, rng), rock, Vector3(x, -6.0, z))
		for i in 90:  # shrubs on the crown and clinging to ledges
			var a := rng.randf() * TAU
			var crown := i < 36
			var y := top - rng.randf_range(0.5, 4.0) if crown else rng.randf_range(top * 0.3, top * 0.9)
			var dist := rng.randf() * r * 0.55 if crown else r * (1.08 - 0.3 * y / top)
			var s := r * rng.randf_range(0.12, 0.26) * (1.0 if crown else 0.7)
			tufts.append(Transform3D(Basis(Vector3.UP, a).scaled(Vector3.ONE * s), Vector3(x + cos(a) * dist, y - s * 0.4, z + sin(a) * dist)))
		for i in 7:
			var a := rng.randf() * TAU
			pines.append(Transform3D(Basis(Vector3.UP, a).scaled(Vector3.ONE * rng.randf_range(0.7, 1.4)),
					Vector3(x + cos(a) * r * 0.4, top - 2.0, z + sin(a) * r * 0.4)))
		N.scatter(world, tuft_mesh, tufts, "", false)
		N.scatter(world, pine_mesh, pines, "", false)


static func _fall(world: Node3D, top: Vector3, width: float, drop: float, yaw: float, material: Material) -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(width, drop)
	var mi := B.node(world, quad, material, top - Vector3(0, drop * 0.5, 0))
	mi.rotation.y = yaw
	_spray(world, top - Vector3(0, drop - 1.0, 0), width)


static func _spray(world: Node3D, pos: Vector3, width: float) -> void:
	var puff := CPUParticles3D.new()
	puff.position = pos
	puff.amount = 40
	puff.lifetime = 2.6
	puff.preprocess = 2.6
	puff.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	puff.emission_sphere_radius = width * 0.45
	puff.direction = Vector3.UP
	puff.initial_velocity_min = 0.8
	puff.initial_velocity_max = 2.5
	puff.gravity = Vector3(0, -0.4, 0)
	var grad := Gradient.new()
	grad.set_color(0, Color(0.9, 0.87, 0.82, 0.3))
	grad.set_color(1, Color(0.9, 0.87, 0.82, 0.0))
	puff.color_ramp = grad
	var soft := GradientTexture2D.new()
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(0.5, 0.0)
	soft.gradient = Gradient.new()
	soft.gradient.set_color(0, Color.WHITE)
	soft.gradient.set_color(1, Color(1, 1, 1, 0))
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	m.particles_anim_h_frames = 1
	m.particles_anim_v_frames = 1
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = soft
	var card := QuadMesh.new()
	card.size = Vector2.ONE * maxf(3.0, width * 0.6)
	card.material = m
	puff.mesh = card
	world.add_child(puff)


# A ribbon of water draped over the terrain, so it starts on the lip and stays on the rock.
static func _cliff_fall(world: Node3D, n: FastNoiseLite, x: float, side: float, width: float, material: Material) -> void:
	var points := PackedVector3Array()
	var dist := 36.0
	var lip := Layout.height(x, side * 40.0, n) - 1.2
	while dist > 14.0:
		var y := Layout.height(x, side * dist, n)
		if y > lip and points.size() > 0:
			points.remove_at(points.size() - 1)   # still on the flat: the fall starts at the edge
		points.append(Vector3(x, maxf(y + 0.7, Layout.RIVER_Y), side * (dist - 0.6)))
		if y < Layout.RIVER_Y:
			break
		dist -= 0.5
	var total := 0.0
	for i in points.size() - 1:
		total += points[i].distance_to(points[i + 1])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var run := 0.0
	var half := Vector3(width * 0.4, 0, 0)
	for i in points.size() - 1:
		var p := points[i]
		var q := points[i + 1]
		var v0 := run / total
		run += p.distance_to(q)
		var v1 := run / total
		for corner: Array in [[p - half, 0.0, v0], [p + half, 1.0, v0], [q + half, 1.0, v1],
				[p - half, 0.0, v0], [q + half, 1.0, v1], [q - half, 0.0, v1]]:
			st.set_uv(Vector2(corner[1], corner[2]))
			st.add_vertex(corner[0])
	B.node(world, st.commit(), material)
	var foot := points[points.size() - 1]
	_spray(world, foot + Vector3(0, 1.0, 0), width)
	_falls_sound(world, foot + Vector3(0, 12.0, 0))


static func _falls_sound(world: Node3D, pos: Vector3) -> void:
	if _rush == null:
		var rng := RandomNumberGenerator.new()
		rng.seed = 11
		const RATE := 22050
		var count := RATE * 3
		var fade := RATE / 4
		var raw := PackedFloat32Array()
		raw.resize(count + fade)
		var low := 0.0
		for i in raw.size():
			low += (rng.randf_range(-1.0, 1.0) - low) * 0.22
			raw[i] = low
		var bytes := PackedByteArray()
		bytes.resize(count * 2)
		for i in count:
			var v := raw[i]
			if i < fade:  # cross-fade the tail into the head so the loop has no click
				v = lerpf(raw[count + i], raw[i], float(i) / fade)
			bytes.encode_s16(i * 2, int(clampf(v * 1.4, -1.0, 1.0) * 30000.0))
		_rush = AudioStreamWAV.new()
		_rush.format = AudioStreamWAV.FORMAT_16_BITS
		_rush.mix_rate = RATE
		_rush.data = bytes
		_rush.loop_mode = AudioStreamWAV.LOOP_FORWARD
		_rush.loop_end = count
	var player := AudioStreamPlayer3D.new()
	player.stream = _rush
	player.position = pos
	player.unit_size = 7.0
	player.max_distance = 75.0
	player.volume_db = -9.0
	player.bus = &"Ambience"
	player.autoplay = true
	world.add_child(player)


static func _water(world: Node3D, n: FastNoiseLite) -> void:
	var river := PlaneMesh.new()
	river.size = Vector2(880, 880)  # lakes fill the low valleys and run out to the far ranges
	B.node(world, river, B.shader_mat("res://shaders/water.gdshader", {"ripples": _noise_tex(0.03, true)}), Vector3(0, Layout.RIVER_Y, 0))

	var fall := B.shader_mat("res://shaders/waterfall.gdshader", {"streaks": _noise_tex(0.05)})
	for spec: Array in FALLS:
		_cliff_fall(world, n, spec[0], spec[1], spec[2], fall)
	# Distant falls off the great pillars.
	_fall(world, Vector3(-6, 104, -168), 5.0, 82.0, 0.0, fall)
	_fall(world, Vector3(10, 96, -167), 8.0, 76.0, 0.0, fall)
	_fall(world, Vector3(80, 70, -84), 5.0, 56.0, -0.7, fall)

	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var rock := B.stone(Color(0.75, 0.75, 0.7), 0.3, 0.2, 0.3)
	for i in 40:
		var x := rng.randf_range(-90.0, 90.0)
		var z := rng.randf_range(-20.0, 20.0)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var s := rng.randf_range(0.8, 3.2)
		B.blob(st, Vector3.ZERO, Vector3(s * 1.3, s * 0.8, s), rng, 0.3)
		st.generate_normals()
		B.node(world, st.commit(), rock, Vector3(x, Layout.RIVER_Y, z))


static func _buildings(world: Node3D, n: FastNoiseLite) -> void:
	A.archway(world, Vector3(0, Layout.NEAR_TOP, 33.5), "雲 橋")
	A.archway(world, Vector3(0, Layout.NEAR_TOP, -33.5), "問 道")
	A.grand_temple(world, Vector3(0, Layout.TEMPLE_TOP, -120))
	# x, z, tiers, width, roof
	var spots: Array = [
		[-20.0, 52.0, 2, 8.0, A.ORANGE], [28.0, 66.0, 3, 7.0, A.SLATE],
		[-36.0, -58.0, 3, 9.0, A.ORANGE], [38.0, -74.0, 4, 8.0, A.SLATE],
		[-16.0, -68.0, 1, 4.0, A.SLATE], [42.0, -40.0, 2, 6.0, A.SLATE],
	]
	for s: Array in spots:
		var x: float = s[0]
		var z: float = s[1]
		A.pagoda(world, Vector3(x, Layout.height(x, z, n), z), s[2], s[3], s[4])
	A.pagoda(world, Vector3(-72, 84, -112), 2, 6.0, A.SLATE, false)
	A.pagoda(world, Vector3(68, 96, -150), 3, 6.0, A.ORANGE, false)


static func _blossom_groves(world: Node3D, n: FastNoiseLite) -> void:
	var locations: Array = [
		[-55.0, -10.0, 0.085, 0.25],
		[55.0, -47.0, 0.075, -0.55],
		[-104.0, -125.0, 0.065, 0.9],
	]
	for index in locations.size():
		var entry: Array = locations[index]
		var x: float = entry[0]
		var z: float = entry[1]
		var scale: float = entry[2]
		var grove := Node3D.new()
		grove.name = "CherryBlossomGrove%d" % index
		grove.position = Vector3(x, Layout.height(x, z, n) - 0.2, z)
		grove.rotation.y = entry[3]
		grove.scale = Vector3.ONE * scale
		world.add_child(grove)
		var model := CHERRY_BLOSSOMS.instantiate() as Node3D
		grove.add_child(model)
		_tint_blossom_materials(model)
		_disable_shadows(model)   # off the route; their shadows cost far more than they show


static func _tint_blossom_materials(node: Node) -> void:
	if node is MeshInstance3D:
		var mesh_instance := node as MeshInstance3D
		if mesh_instance.mesh != null:
			for surface in mesh_instance.mesh.get_surface_count():
				var source := mesh_instance.mesh.surface_get_material(surface) as StandardMaterial3D
				if source != null and source.resource_name.to_lower().contains("foliage"):
					var blossom := source.duplicate() as StandardMaterial3D
					blossom.albedo_color = Color(1.12, 0.82, 1.0, 1.0)
					mesh_instance.set_surface_override_material(surface, blossom)
	for child: Node in node.get_children():
		_tint_blossom_materials(child)


static func _disable_shadows(node: Node) -> void:
	if node is GeometryInstance3D:
		(node as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for child: Node in node.get_children():
		_disable_shadows(child)


static func _karst_backdrop(world: Node3D, n: FastNoiseLite) -> void:
	var locations: Array = [
		[-168.0, -205.0, 52.0, 0.2],
		[165.0, -205.0, 42.0, -0.35],
		[211.0, -65.0, 30.0, 0.8],
	]
	for entry: Array in locations:
		var x: float = entry[0]
		var z: float = entry[1]
		var scale: float = entry[2]
		var holder := Node3D.new()
		holder.name = "KarstMountainBackdrop"
		holder.position = Vector3(x, Layout.height(x, z, n) - KARST_BASE_Y * scale, z)
		holder.rotation.y = entry[3]
		holder.scale = Vector3.ONE * scale
		world.add_child(holder)
		var mountain := KARST_SPIRES.instantiate() as Node3D
		holder.add_child(mountain)
		_disable_shadows(mountain)
		for part: MeshInstance3D in mountain.find_children("*", "MeshInstance3D", true, false):
			for surface in part.mesh.get_surface_count():
				var source := part.mesh.surface_get_material(surface) as StandardMaterial3D
				if source != null:  # weathered, warmer stone so it sits with the procedural peaks
					var toned := source.duplicate() as StandardMaterial3D
					toned.albedo_color = Color(0.62, 0.62, 0.5)
					toned.emission_enabled = false   # the export glows with its own texture
					part.set_surface_override_material(surface, toned)


static func _mist(world: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var mist := B.shader_mat("res://shaders/mist.gdshader", {
		"tint": Color(0.90, 0.76, 0.66),
		"density": 0.6,
	})
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	for i in 220:
		var pos := Vector3(rng.randf_range(-170, 55), rng.randf_range(9, 27), rng.randf_range(-30, 30))  # gorge
		if i >= 80:
			pos = Vector3(rng.randf_range(-230, 230), rng.randf_range(10, 52), rng.randf_range(-245, -140))  # among the peaks
		if i >= 130 and i < 170:  # side valleys
			pos = Vector3(-rng.randf_range(75, 200), rng.randf_range(12, 34), rng.randf_range(-140, 150))
			if i % 2 == 0:  # east side only north of the lake, which stays open
				pos = Vector3(rng.randf_range(75, 200), pos.y, rng.randf_range(-170, -55))
		if i >= 210:  # low banks drifting over the eastern lake
			pos = Vector3(rng.randf_range(190, 330), rng.randf_range(7, 12), rng.randf_range(-40, 140))
		elif i >= 170:  # cloud sea wrapping the feet and waists of the great pillars
			var p: Array = PILLARS[i % 20]
			pos = Vector3(p[0] + rng.randf_range(-14, 14), rng.randf_range(18, 50), p[1] + p[2] + rng.randf_range(0, 10))
		var mi := B.node(world, quad, mist, pos)
		var w := rng.randf_range(30, 80)
		mi.scale = Vector3(w, w * 0.34, 1)   # flat, layered banks
		mi.extra_cull_margin = w
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func ribbon(length: float, width: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const SEG := 24
	for i in SEG:
		var u0 := float(i) / SEG
		var u1 := float(i + 1) / SEG
		var w0 := width * (1.0 - u0 * 0.6) * 0.5
		var w1 := width * (1.0 - u1 * 0.6) * 0.5
		var q: Array = [[u0, w0, 0.0], [u1, w1, 0.0], [u1, -w1, 1.0], [u0, w0, 0.0], [u1, -w1, 1.0], [u0, -w0, 1.0]]
		for v: Array in q:
			var u: float = v[0]
			var y: float = v[1]
			st.set_uv(Vector2(u, v[2]))
			st.add_vertex(Vector3(u * length, y, 0))
	st.generate_normals()
	return st.commit()


static func _banners(world: Node3D) -> void:
	var silk := B.shader_mat("res://shaders/cloth.gdshader", {"trim": 1.0, "tint": Color(0.55, 0.05, 0.04)})
	var gilt := B.mat(Color("9a742a"), 0.35, 0.8)
	for p: Vector3 in [Vector3(-7, Layout.NEAR_TOP, 34), Vector3(7, Layout.NEAR_TOP, -36), Vector3(-8, Layout.TEMPLE_TOP, -90)]:
		B.cyl(world, 0.12, 9.0, p + Vector3(0, 4.0, 0), B.mat(A.WOOD))
		B.node(world, ribbon(6.0, 1.15), silk, p + Vector3(0, 8.0, 0))
		B.sphere(world, 0.2, p + Vector3(0, 8.75, 0), gilt)
		B.cyl(world, 0.08, 0.4, p + Vector3(0, 9.05, 0), gilt, 0.0)
		B.cyl(world, 0.3, 0.45, p + Vector3(0, 0.15, 0), B.stone())


static func _birds(world: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var flock := Node3D.new()
	flock.name = "Flock"
	flock.position = Vector3(0, 105, -72)
	world.add_child(flock)
	var black := B.mat(Color("15161a"), 1.0, 0.0, true)
	for i in 24:
		var bird := Node3D.new()
		bird.name = "Bird"
		bird.position = Vector3(rng.randf_range(-18, 18), rng.randf_range(-4, 4), rng.randf_range(-15, 15))
		bird.rotation.y = rng.randf_range(-0.45, 0.45)
		bird.scale = Vector3.ONE * rng.randf_range(1.5, 2.0)
		flock.add_child(bird)
		var body := B.sphere(bird, 0.12, Vector3(0, 0, -0.03), black)
		body.scale = Vector3(0.8, 0.55, 1.7)
		for side: float in [-1.0, 1.0]:
			var pivot := Node3D.new()
			pivot.name = "WingLeft" if side < 0.0 else "WingRight"
			pivot.position.x = side * 0.1
			bird.add_child(pivot)
			var wing := MeshInstance3D.new()
			wing.mesh = _bird_wing_mesh(side)
			wing.material_override = black
			pivot.add_child(wing)
		var flap_time := rng.randf_range(0.18, 0.26)
		var flap := bird.create_tween().set_loops()
		flap.tween_property(bird.get_node("WingLeft"), "rotation:z", -0.58, flap_time).set_trans(Tween.TRANS_SINE)
		flap.parallel().tween_property(bird.get_node("WingRight"), "rotation:z", 0.58, flap_time).set_trans(Tween.TRANS_SINE)
		flap.tween_property(bird.get_node("WingLeft"), "rotation:z", 0.42, flap_time).set_trans(Tween.TRANS_SINE)
		flap.parallel().tween_property(bird.get_node("WingRight"), "rotation:z", -0.42, flap_time).set_trans(Tween.TRANS_SINE)
	var tween := flock.create_tween().set_loops()
	tween.tween_property(flock, "rotation:y", TAU, 60.0).from(0.0)
	var flight := flock.create_tween().set_loops()
	flight.tween_property(flock, "position", Vector3(-25, 110, -95), 32.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	flight.tween_property(flock, "position", Vector3(25, 106, -54), 32.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


static func _bird_wing_mesh(side: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var triangles: Array = [
		[Vector3.ZERO, Vector3(side * 1.0, 0.06, -0.04), Vector3(side * 0.28, -0.03, 0.16)],
		[Vector3(side * 0.22, -0.01, 0.13), Vector3(side * 0.74, -0.12, 0.22), Vector3(side * 0.43, -0.08, -0.02)],
	]
	for triangle: Array in triangles:
		for vertex: Vector3 in triangle:
			st.add_vertex(vertex)
	st.generate_normals()
	return st.commit()
