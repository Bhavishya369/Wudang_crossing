extends CharacterBody3D

signal struck(strike_position: Vector3)

const Model := preload("res://scripts/martial_artist.gd")

const RUN_SPEED := 6.0
const WALK_SPEED := 2.8
const JUMP_VELOCITY := 8.0     # apex 1.45 m, flat reach about 4.3 m at a run
const AIR_JUMP_VELOCITY := 6.5
const GRAVITY := 22.0

var active := false
var camera_yaw := 0.0
var wind_push := 0.0           # sideways acceleration from gusts
var autopilot := false         # used by tests/test_runner.gd
var auto_move := Vector2.ZERO
var auto_jump := false
var auto_strike := false

var bracing := false
var model: Model
var _state_time := 0.0
var _strike := ""
var _side := 0
var _air_jumps := 1
var _coyote := 0.0
var _drift := 0.0


func _ready() -> void:
	var shape := CapsuleShape3D.new()
	shape.radius = 0.3
	shape.height = 1.7
	var col := CollisionShape3D.new()
	col.shape = shape
	col.position.y = 0.85
	add_child(col)
	model = Model.new()
	add_child(model)
	collision_mask = 3  # ground (1) and handrails (2)
	floor_snap_length = 0.4
	floor_max_angle = deg_to_rad(50.0)


func respawn(pos: Vector3) -> void:
	global_position = pos
	velocity = Vector3.ZERO
	_drift = 0.0
	model.rotation.y = 0.0


func _physics_process(delta: float) -> void:
	var move := Vector2.ZERO
	var jump := false
	var punch := false
	var kick := false
	bracing = false
	if autopilot:
		move = auto_move
		jump = auto_jump
		punch = auto_strike
		auto_jump = false
		auto_strike = false
	elif active:
		move = Input.get_vector("left", "right", "forward", "back")
		jump = Input.is_action_just_pressed("jump")
		punch = Input.is_action_just_pressed("punch")
		kick = Input.is_action_just_pressed("kick")
		bracing = Input.is_action_pressed("stance") and is_on_floor()

	if is_on_floor():
		_coyote = 0.12
		_air_jumps = 1
	else:
		_coyote -= delta
		velocity.y -= GRAVITY * delta

	if jump and not bracing:
		if _coyote > 0.0:
			velocity.y = JUMP_VELOCITY
			_coyote = 0.0
		elif _air_jumps > 0:  # "light-body" second leap
			velocity.y = AIR_JUMP_VELOCITY
			_air_jumps -= 1
			model.leap()

	if (punch or kick) and _strike == "":
		_strike = "punch" if punch else "kick"
		_state_time = 0.0
		_side = 1 - _side
	if _strike != "":
		var before := _state_time
		_state_time += delta / float(Model.Strikes.DURATION[_strike])
		if before < 0.5 and _state_time >= 0.5:
			struck.emit(global_position - model.global_basis.z * 1.0 + Vector3.UP)
		if _state_time >= 1.0:
			_strike = ""

	var speed := WALK_SPEED if Input.is_action_pressed("walk") else RUN_SPEED
	if bracing or (_strike != "" and is_on_floor()):
		speed = 0.0
	var dir := Vector3(move.x, 0, move.y).rotated(Vector3.UP, camera_yaw)
	var accel := 40.0 if is_on_floor() else 14.0
	var horizontal := Vector2(velocity.x - _drift, velocity.z).move_toward(Vector2(dir.x, dir.z) * speed, accel * delta)
	# Wind builds a sideways drift; a horse stance roots you against it.
	var target_drift := 0.0 if bracing else wind_push * (1.0 if is_on_floor() else 1.3)
	_drift = move_toward(_drift, target_drift, (30.0 if bracing else 9.0) * delta)
	velocity.x = horizontal.x + _drift
	velocity.z = horizontal.y
	move_and_slide()

	if dir.length() > 0.1 and speed > 0.0:
		model.rotation.y = lerp_angle(model.rotation.y, atan2(-dir.x, -dir.z), 1.0 - exp(-14.0 * delta))

	var state := _strike
	if state == "":
		if not is_on_floor():
			state = "air"
		elif bracing:
			state = "stance"
		elif horizontal.length() > 0.5:
			state = "run"
		else:
			state = "idle"
	model.animate(delta, state, horizontal.length(), _state_time, _side)
