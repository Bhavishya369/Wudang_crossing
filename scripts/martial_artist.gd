# Rigged hanfu swordsman (assets/models/zhou_rigged.glb). Faces -Z.
extends Node3D

const MODEL := preload("res://assets/models/zhou_rigged.glb")
# Ground speeds (m/s) at which the walk and run clips play at normal rate.
const WALK_PACE := 2.2
const RUN_PACE := 5.5
const Strikes := preload("res://scripts/strike_anims.gd")

var anim: AnimationPlayer
var _current := ""


func _ready() -> void:
	var body := MODEL.instantiate() as Node3D
	body.rotation.y = PI  # glTF faces +Z
	add_child(body)
	anim = body.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	for clip: String in ["idle", "walk", "run"]:
		anim.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	Strikes.install(anim, body.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D)
	_play("idle", 0.0)


# Restart the leap, for the second jump in mid-air.
func leap() -> void:
	_current = ""


# state: "idle", "run", "air", "stance", "punch", "kick".
# The model has no stance clip: stance uses idle.
func animate(_delta: float, state: String, speed: float, _t: float, side: int) -> void:
	match state:
		"run":
			if speed < 4.0:
				_play("walk", speed / WALK_PACE)
			else:
				_play("run", speed / RUN_PACE)
		"air":
			_play("jump", 1.0)
		"punch":
			_play("strike/punch_r" if side == 1 else "strike/punch_l", 1.0)
		"kick":
			_play("strike/kick", 1.0)
		_:
			_play("idle", 1.0)


func _play(clip: String, rate: float) -> void:
	anim.speed_scale = rate
	if clip != _current:
		_current = clip
		anim.play(clip, 0.1)
		anim.seek(0.0)
