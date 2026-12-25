# Single source of truth for the level's shape. Terrain, collision, bridge and
# props all read from here, so moving a number keeps them in agreement.
extends RefCounted

const HALF := 256               # terrain spans -HALF..HALF metres on X and Z
const NEAR_TOP := 40.0          # start cliff and bridge ends
const TEMPLE_TOP := 56.0        # temple terrace
const RIVER_Y := 6.0
const BRIDGE_END := 30.0        # bridge runs from z = +30 to -30, where the cliff tops begin
const BRIDGE_SAG := 3.0
const BRIDGE_WIDTH := 3.0
const GAPS: Array[Vector2] = [Vector2(12.4, 10.0), Vector2(-11.0, -14.0)]           # (from z, to z)
const OPEN_RAILS: Array[Vector2] = [Vector2(17.0, 4.0), Vector2(-6.0, -20.0)]       # no handrail here
const STAIR_Z0 := -45.0
const STAIR_Z1 := -85.0
const GONG_Z := -92.0


static func deck_y(z: float) -> float:
	var t := clampf(z / BRIDGE_END, -1.0, 1.0)
	return NEAR_TOP - BRIDGE_SAG * (1.0 - t * t)


static func stair_y(z: float) -> float:
	var t := clampf((STAIR_Z0 - z) / (STAIR_Z0 - STAIR_Z1), 0.0, 1.0)
	return lerpf(NEAR_TOP, TEMPLE_TOP, t)


static func make_noise() -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.seed = 1207
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = 0.018
	n.fractal_octaves = 4
	return n


static func height(x: float, z: float, n: FastNoiseLite) -> float:
	var ax := absf(x)
	var rough := n.get_noise_2d(x, z)
	var wobble := n.get_noise_2d(x * 2.3 + 400.0, z * 2.3) * 9.0 * smoothstep(7.0, 22.0, ax)
	var cliff := smoothstep(-6.0, 0.0, absf(z) - 30.0 + wobble)

	var top := NEAR_TOP if z > 0.0 else stair_y(z)
	top += rough * 5.0 * smoothstep(12.0, 30.0, ax)
	# Beyond the two mesas the land falls into forested side valleys.
	var side := smoothstep(52.0, 72.0, ax + rough * 18.0)
	top = lerpf(top, 12.0 + n.get_noise_2d(x * 0.7, z * 0.7 + 90.0) * 22.0, side)

	# Eastern lake basin with islets: the view from the lookout ledge.
	var basin := smoothstep(51.0, 59.0, x + rough * 6.0) * smoothstep(-22.0, 6.0, z) * (1.0 - smoothstep(96.0, 128.0, z))
	top = lerpf(top, 1.0 + n.get_noise_2d(x * 1.3 + 200.0, z * 1.3) * 17.0, basin)

	var floor_y := lerpf(-1.5, 4.0, smoothstep(8.0, 22.0, absf(z + n.get_noise_2d(x, 0.0) * 8.0)))
	floor_y += rough * 1.5
	var h := lerpf(floor_y, top, cliff)

	# Ring of distant mountains closing the horizon.
	var far := smoothstep(150.0, 240.0, Vector2(x, z).length())
	var peak := absf(n.get_noise_2d(x * 0.8 - 300.0, z * 0.8))
	# Leave the eastern horizon open for the lake and the far ranges.
	far *= 1.0 - smoothstep(70.0, 120.0, x) * smoothstep(-70.0, -20.0, z) * (1.0 - smoothstep(120.0, 175.0, z))
	h += far * (5.0 + peak * 34.0) * (smoothstep(12.0, 70.0, absf(z)) * 0.8 + 0.2)

	# Keep the terrain just under the stone stairway.
	if ax <= 5.5 and z < STAIR_Z0 - 0.5 and z > STAIR_Z1 + 0.5:
		h = stair_y(z) - 0.8
	return h


# (2*HALF+1)^2 samples at 1 m spacing, row-major: index = z * size + x.
static func height_grid() -> PackedFloat32Array:
	var n := make_noise()
	var size := HALF * 2 + 1
	var grid := PackedFloat32Array()
	grid.resize(size * size)
	for iz in size:
		for ix in size:
			grid[iz * size + ix] = height(float(ix - HALF), float(iz - HALF), n)
	return grid
