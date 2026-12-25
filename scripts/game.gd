extends Node3D

const B := preload("res://scripts/build.gd")
const Layout := preload("res://scripts/layout.gd")
const TerrainBuilder := preload("res://scripts/terrain_builder.gd")
const Scenery := preload("res://scripts/scenery.gd")
const Bridge := preload("res://scripts/bridge.gd")
const Player := preload("res://scripts/player.gd")
const CameraRig := preload("res://scripts/camera_rig.gd")
const Hud := preload("res://scripts/hud.gd")
const Sound := preload("res://scripts/audio.gd")
const Lantern := preload("res://scripts/hanging_lantern.gd")

enum State { TITLE, PLAYING, PAUSED, WON }

const INTRO := "CLOUD BRIDGE CROSSING\n\nCross the hanging bridge, climb to the temple\nand strike the gong.\n\nWASD move    Mouse look    Space jump (twice to leap further)\nHold C or right mouse: horse stance against the wind\nF / left click: punch    G: kick    Shift: walk    Esc: pause    M: music\n\nPress Enter or click to begin"

var state := State.TITLE
var wind_enabled := true
var player: Player
var rig: CameraRig
var hud: Hud
var sound: Sound
var bridge: Bridge
var falls := 0
var elapsed := 0.0
var checkpoint := Vector3(0, Layout.NEAR_TOP + 0.1, 44)
var gong: Node3D
var _wind_clock := 0.0
var _wind_dir := 1.0


func _ready() -> void:
	_setup_input()
	Sound.ensure_buses()
	_environment()
	rig = CameraRig.new()
	add_child(rig)
	TerrainBuilder.build(self)
	Scenery.build(self)
	bridge = Bridge.new()
	add_child(bridge)
	_stairs()
	_gong()
	player = Player.new()
	add_child(player)
	player.struck.connect(_on_struck)
	rig.target = player
	player.respawn(checkpoint)
	rig.snap()
	hud = Hud.new()
	add_child(hud)
	sound = Sound.new()
	add_child(sound)
	hud.panel(INTRO)


func _setup_input() -> void:
	var keys := {
		"forward": [KEY_W, KEY_UP], "back": [KEY_S, KEY_DOWN], "left": [KEY_A, KEY_LEFT],
		"right": [KEY_D, KEY_RIGHT], "jump": [KEY_SPACE], "walk": [KEY_SHIFT], "stance": [KEY_C],
		"punch": [KEY_F], "kick": [KEY_G], "start": [KEY_ENTER], "pause": [KEY_ESCAPE],
		"restart": [KEY_R], "look_left": [], "look_right": [], "look_up": [], "look_down": [],
	}
	for action: String in keys:
		if not InputMap.has_action(action):
			InputMap.add_action(action, 0.2)
		for code: Key in keys[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = code
			InputMap.action_add_event(action, ev)
	for pair: Array in [["punch", MOUSE_BUTTON_LEFT], ["stance", MOUSE_BUTTON_RIGHT]]:
		var click := InputEventMouseButton.new()
		click.button_index = pair[1]
		InputMap.action_add_event(pair[0], click)
	for pair: Array in [["jump", JOY_BUTTON_A], ["punch", JOY_BUTTON_X], ["kick", JOY_BUTTON_Y],
			["stance", JOY_BUTTON_LEFT_SHOULDER], ["start", JOY_BUTTON_START], ["pause", JOY_BUTTON_BACK]]:
		var button := InputEventJoypadButton.new()
		button.button_index = pair[1]
		InputMap.action_add_event(pair[0], button)
	for pair: Array in [["left", JOY_AXIS_LEFT_X, -1.0], ["right", JOY_AXIS_LEFT_X, 1.0],
			["forward", JOY_AXIS_LEFT_Y, -1.0], ["back", JOY_AXIS_LEFT_Y, 1.0],
			["look_left", JOY_AXIS_RIGHT_X, -1.0], ["look_right", JOY_AXIS_RIGHT_X, 1.0],
			["look_up", JOY_AXIS_RIGHT_Y, -1.0], ["look_down", JOY_AXIS_RIGHT_Y, 1.0]]:
		var motion := InputEventJoypadMotion.new()
		motion.axis = pair[1]
		motion.axis_value = pair[2]
		InputMap.action_add_event(pair[0], motion)


func _environment() -> void:
	var sun := DirectionalLight3D.new()
	sun.name = "EveningSun"
	sun.rotation_degrees = Vector3(-17, 118, 0)
	sun.light_color = Color(1.0, 0.70, 0.42)
	sun.light_energy = 2.2
	sun.shadow_enabled = true
	sun.shadow_blur = 1.4
	sun.directional_shadow_max_distance = 150.0
	add_child(sun)
	var fill := DirectionalLight3D.new()  # cool bounce so shaded faces stay readable
	fill.rotation_degrees = Vector3(-30, -50, 0)
	fill.light_color = Color(0.55, 0.65, 0.9)
	fill.light_energy = 0.35
	fill.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	add_child(fill)

	var sky := Sky.new()
	sky.sky_material = B.shader_mat("res://shaders/sky.gdshader")
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.9
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 1.3
	env.tonemap_exposure = 0.92
	env.fog_enabled = true
	env.fog_light_color = Color(0.77, 0.58, 0.44)
	env.fog_sun_scatter = 0.25
	env.fog_density = 0.00095
	env.fog_sky_affect = 0.1
	env.fog_height = 9.0
	env.fog_height_density = 0.018
	env.glow_enabled = true
	env.glow_intensity = 0.5
	env.glow_bloom = 0.05
	env.ssao_enabled = true
	env.ssao_radius = 1.6
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.14
	env.adjustment_saturation = 1.12
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)


func _stairs() -> void:
	var flight := Node3D.new()
	flight.name = "Stairs"
	add_child(flight)
	var stone := B.stone(Color(0.85, 0.83, 0.73), 0.35, 0.1, 0.4)
	var edge := B.stone(Color(0.62, 0.6, 0.53), 0.3, 0.1, 0.6)
	const STEPS := 40
	var run := (Layout.STAIR_Z0 - Layout.STAIR_Z1) / STEPS
	for i in STEPS:
		var z := Layout.STAIR_Z0 - run * (i + 0.5)
		var top := Layout.stair_y(z)
		B.box(flight, Vector3(11.0, 2.0, run), Vector3(0, top - 1.0, z), stone)
		B.box(flight, Vector3(11.0, 0.06, 0.12), Vector3(0, top, z + run * 0.5), edge)
		if i % 4 == 0:
			for x: float in [-5.3, 5.3]:   # carved stone posts with lotus-bud caps
				B.box(flight, Vector3(0.56, 0.3, 0.56), Vector3(x, top + 0.12, z), edge)
				B.box(flight, Vector3(0.34, 1.05, 0.34), Vector3(x, top + 0.75, z), stone)
				B.box(flight, Vector3(0.5, 0.14, 0.5), Vector3(x, top + 1.33, z), edge)
				B.sphere(flight, 0.17, Vector3(x, top + 1.56, z), stone).scale = Vector3(1.0, 1.25, 1.0)
	for x: float in [-5.45, 5.45]:   # sloping kerb down both flanks
		var low := Vector3(x, Layout.NEAR_TOP + 0.05, Layout.STAIR_Z0)
		var high := Vector3(x, Layout.TEMPLE_TOP + 0.05, Layout.STAIR_Z1)
		var kerb := B.box(flight, Vector3(0.44, 0.34, low.distance_to(high)), (low + high) * 0.5, edge)
		kerb.quaternion = Quaternion(Vector3.BACK, (high - low).normalized())
	B.bake(flight)
	# Smooth ramp under the feet, so the character does not snag on each step.
	var hw := 5.5
	var a := Vector3(-hw, Layout.NEAR_TOP, Layout.STAIR_Z0 + 0.2)
	var b := Vector3(hw, Layout.NEAR_TOP, Layout.STAIR_Z0 + 0.2)
	var c := Vector3(-hw, Layout.TEMPLE_TOP + 0.02, Layout.STAIR_Z1 - 0.2)
	var d := Vector3(hw, Layout.TEMPLE_TOP + 0.02, Layout.STAIR_Z1 - 0.2)
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(PackedVector3Array([a, c, b, b, c, d]))
	B.solid(self, shape, Vector3.ZERO)


func _gong() -> void:
	gong = Node3D.new()
	gong.position = Vector3(0, Layout.TEMPLE_TOP, Layout.GONG_Z)
	add_child(gong)
	var red := B.mat(Color("8e2b22"), 0.5)
	for x: float in [-1.6, 1.6]:
		B.cyl(gong, 0.16, 3.6, Vector3(x, 1.8, 0), red)
	B.box(gong, Vector3(3.8, 0.25, 0.3), Vector3(0, 3.5, 0), red)
	var disc := B.cyl(gong, 1.05, 0.18, Vector3(0, 1.7, 0), B.mat(Color("b8862f"), 0.35, 0.85))
	disc.name = "Disc"
	disc.rotation.x = PI * 0.5
	var boss := B.sphere(disc, 0.3, Vector3(0, 0.08, 0), B.mat(Color("8c6320"), 0.3, 0.9))
	boss.scale.y = 0.5
	var shape := BoxShape3D.new()
	shape.size = Vector3(3.6, 3.6, 0.5)
	B.solid(gong, shape, Vector3(0, 1.8, 0))


func _on_struck(where: Vector3) -> void:
	for node: Node in get_tree().get_nodes_in_group("swinging"):
		var hanging := node as RigidBody3D
		if hanging.global_position.distance_to(where) < 1.8:
			hanging.apply_central_impulse((hanging.global_position - player.global_position).normalized() * 3.5)
	if where.distance_to(gong.global_position + Vector3(0, 1.4, 0)) > 2.2:
		return
	sound.gong.play()
	var disc: Node3D = gong.get_node("Disc")
	var tween := create_tween()
	for angle: float in [-0.25, 0.18, -0.1, 0.05, 0.0]:
		tween.tween_property(disc, "rotation:x", PI * 0.5 + angle, 0.18)
	if state == State.PLAYING:
		state = State.WON
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		hud.message("")
		hud.panel("THE GONG SOUNDS\n\nYou have crossed the Cloud Bridge.\nTime %s    Falls %d\n\nPress R to cross again" % [_clock(), falls])


func start() -> void:
	state = State.PLAYING
	player.active = true
	hud.panel("")
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_M:
		sound.music.stream_paused = not sound.music.stream_paused
	var clicked: bool = event is InputEventMouseButton and event.pressed
	if (state == State.TITLE or state == State.PAUSED) and (event.is_action_pressed("start") or clicked):
		start()
	elif state == State.PLAYING and event.is_action_pressed("pause"):
		state = State.PAUSED
		player.active = false
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		hud.panel("PAUSED\n\nClick or press Enter to continue\nPress R to restart")
	elif state != State.TITLE and event.is_action_pressed("restart"):
		get_tree().reload_current_scene()


func _clock() -> String:
	return "%d:%02d" % [int(elapsed) / 60, int(elapsed) % 60]


func _physics_process(delta: float) -> void:
	player.camera_yaw = 0.0 if player.autopilot else rig.yaw
	var p := player.global_position
	_update_wind(delta, p)
	RenderingServer.global_shader_parameter_set("player_pos", p)
	RenderingServer.global_shader_parameter_set("wind_gust", bridge.sway)
	Lantern.gust = bridge.sway * _wind_dir
	if p.y < Layout.NEAR_TOP - 16.0:
		falls += 1
		player.respawn(checkpoint)
		rig.snap()
	# Checkpoints: middle of the bridge, far bank, temple terrace.
	if player.is_on_floor():
		if p.z < -1.0 and p.z > -5.0 and checkpoint.z > 0.0:
			checkpoint = Vector3(0, Layout.deck_y(-3.0) + 0.1, -3.0)
		elif p.z < -34.0 and checkpoint.z > -37.0:
			checkpoint = Vector3(0, Layout.NEAR_TOP + 0.1, -37.0)
		elif p.z < -86.0 and checkpoint.z > -87.0:
			checkpoint = Vector3(0, Layout.TEMPLE_TOP + 0.1, -87.0)
	if state == State.PLAYING:
		elapsed += delta
		var goal := gong.global_position
		hud.status("Temple gong: %d m\nTime %s    Falls %d" % [int(Vector2(p.x - goal.x, p.z - goal.z).length()), _clock(), falls])
		if p.distance_to(goal) < 5.0:
			hud.message("Strike the gong  (F or click)")


# Cycle: calm, a one second warning, then a gust while the player is on the bridge.
func _update_wind(delta: float, p: Vector3) -> void:
	var on_bridge := absf(p.z) < Layout.BRIDGE_END and state == State.PLAYING
	player.wind_push = 0.0
	bridge.sway = move_toward(bridge.sway, 0.0, delta)
	sound.wind.volume_db = move_toward(sound.wind.volume_db, -18.0, delta * 20.0)
	if not on_bridge or not wind_enabled:
		_wind_clock = 0.0
		if state == State.PLAYING:
			hud.message("")
		return
	_wind_clock += delta
	if _wind_clock < 2.5:
		hud.message("")
	elif _wind_clock < 3.7:
		hud.message("The wind is rising...  hold C to take a stance")
	elif _wind_clock < 5.4:
		hud.message("GUST  <<<" if _wind_dir < 0.0 else "GUST  >>>")
		player.wind_push = 2.8 * _wind_dir
		bridge.sway = move_toward(bridge.sway, 1.0, delta * 4.0)
		sound.wind.volume_db = -6.0
	else:
		_wind_clock = 0.0
		_wind_dir = -_wind_dir
