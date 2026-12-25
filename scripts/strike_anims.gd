# Hand-keyed strikes for the zhou rig (all bone rests are unrotated, facing +Z).
# Angles are degrees. -X swings a limb forward (knees bend with +X), chest +Y turns
# the right shoulder forward. Keys are [fraction of clip, pose]; contact is at 0.5,
# which is when player.gd emits `struck`.
extends RefCounted

const DURATION := {"punch": 0.42, "kick": 0.7}  # player.gd uses these too

const GUARD := {
	"upperarmL": Vector3(-35, 0, 12), "forearmL": Vector3(-85, 0, 0),
	"upperarmR": Vector3(-25, 0, -12), "forearmR": Vector3(-95, 0, 0),
}

# Right palm strike; the left one is its mirror image.
const PUNCH := [
	[0.0, {}],
	[0.24, {  # wind up: coil, pull the palm to the ribs
		"hips": Vector3(0, -14, 0), "chest": Vector3(-4, -22, 0), "head": Vector3(0, 30, 0),
		"upperarmR": Vector3(35, 10, -20), "forearmR": Vector3(-125, 0, 0),
		"upperarmL": Vector3(-70, -10, 15), "forearmL": Vector3(-45, 0, 0),
		"thighL": Vector3(-14, 0, 4), "shinL": Vector3(22, 0, 0),
		"thighR": Vector3(2, 0, -4), "shinR": Vector3(20, 0, 0),
		"root_pos": Vector3(0, -0.05, -0.05)}],
	[0.5, {  # contact: hips lead, lunge, arm locks out
		"hips": Vector3(0, 18, 0), "spine": Vector3(8, 8, 0), "chest": Vector3(8, 18, 0),
		"head": Vector3(-10, -40, 0),
		"upperarmR": Vector3(-102, -40, 0), "forearmR": Vector3(-2, 0, 0), "handR": Vector3(-65, 0, 0),
		"upperarmL": Vector3(38, 0, 22), "forearmL": Vector3(-110, 0, 0),
		"thighL": Vector3(-42, -18, 4), "shinL": Vector3(40, 0, 0),
		"thighR": Vector3(24, -18, -4), "shinR": Vector3(14, 0, 0),
		"root_pos": Vector3(0, -0.11, 0.2)}],
	[0.64, {  # hold the impact, slight overshoot
		"hips": Vector3(0, 20, 0), "spine": Vector3(9, 9, 0), "chest": Vector3(9, 21, 0),
		"head": Vector3(-10, -45, 0),
		"upperarmR": Vector3(-106, -46, 0), "forearmR": Vector3(0, 0, 0), "handR": Vector3(-65, 0, 0),
		"upperarmL": Vector3(42, 0, 24), "forearmL": Vector3(-112, 0, 0),
		"thighL": Vector3(-43, -20, 4), "shinL": Vector3(42, 0, 0),
		"thighR": Vector3(25, -20, -4), "shinR": Vector3(14, 0, 0),
		"root_pos": Vector3(0, -0.115, 0.215)}],
	[0.82, GUARD],
	[1.0, {}],
]

# Right front snap kick.
const KICK := [
	[0.0, {}],
	[0.16, {  # load the standing leg
		"chest": Vector3(8, -14, 0), "root_pos": Vector3(0.04, -0.07, -0.03),
		"thighL": Vector3(-18, 0, 0), "shinL": Vector3(32, 0, 0), "footL": Vector3(-14, 0, 0),
		"thighR": Vector3(14, 0, 0), "shinR": Vector3(28, 0, 0)}],
	[0.34, {  # chamber: knee high, heel tucked
		"chest": Vector3(-6, -6, 0), "root_pos": Vector3(0.06, -0.02, 0.0),
		"thighL": Vector3(-6, 0, -3), "shinL": Vector3(14, 0, 0), "footL": Vector3(-8, 0, 0),
		"thighR": Vector3(-95, 0, 0), "shinR": Vector3(125, 0, 0), "footR": Vector3(20, 0, 0)}],
	[0.5, {  # contact: hip drives through, torso counters
		"hips": Vector3(-10, 8, 0), "spine": Vector3(-10, 0, 0), "chest": Vector3(-10, 10, 0),
		"head": Vector3(22, -14, 0), "root_pos": Vector3(0.06, 0.0, 0.14),
		"thighL": Vector3(10, 0, -4), "shinL": Vector3(8, 0, 0), "footL": Vector3(-8, 0, 0),
		"thighR": Vector3(-100, 0, 0), "shinR": Vector3(4, 0, 0), "footR": Vector3(30, 0, 0),
		"upperarmL": Vector3(-55, 0, 35), "forearmL": Vector3(-70, 0, 0),
		"upperarmR": Vector3(45, 0, -40), "forearmR": Vector3(-30, 0, 0)}],
	[0.62, {  # impact hold
		"hips": Vector3(-12, 9, 0), "spine": Vector3(-11, 0, 0), "chest": Vector3(-11, 11, 0),
		"head": Vector3(24, -15, 0), "root_pos": Vector3(0.06, 0.0, 0.16),
		"thighL": Vector3(12, 0, -4), "shinL": Vector3(8, 0, 0), "footL": Vector3(-8, 0, 0),
		"thighR": Vector3(-103, 0, 0), "shinR": Vector3(2, 0, 0), "footR": Vector3(30, 0, 0),
		"upperarmL": Vector3(-58, 0, 38), "forearmL": Vector3(-68, 0, 0),
		"upperarmR": Vector3(48, 0, -44), "forearmR": Vector3(-28, 0, 0)}],
	[0.77, {  # re-chamber before setting the foot down
		"chest": Vector3(-4, 0, 0), "root_pos": Vector3(0.04, -0.02, 0.06),
		"thighL": Vector3(-6, 0, 0), "shinL": Vector3(14, 0, 0), "footL": Vector3(-8, 0, 0),
		"thighR": Vector3(-70, 0, 0), "shinR": Vector3(100, 0, 0)}],
	[1.0, {}],
]


static func install(player: AnimationPlayer, skeleton: Skeleton3D) -> void:
	var lib := AnimationLibrary.new()
	lib.add_animation("punch_r", _build(skeleton, PUNCH, DURATION.punch, false))
	lib.add_animation("punch_l", _build(skeleton, PUNCH, DURATION.punch, true))
	lib.add_animation("kick", _build(skeleton, KICK, DURATION.kick, false))
	player.add_animation_library("strike", lib)


static func _build(skeleton: Skeleton3D, keys: Array, length: float, mirror: bool) -> Animation:
	var clip := Animation.new()
	clip.length = length
	for i in skeleton.get_bone_count():
		var bone := skeleton.get_bone_name(i)
		var source := bone
		if mirror and bone.ends_with("L"):
			source = bone.trim_suffix("L") + "R"
		elif mirror and bone.ends_with("R"):
			source = bone.trim_suffix("R") + "L"
		var flip := Vector3(1, -1, -1) if mirror else Vector3.ONE
		var path := NodePath("Skeleton3D:" + bone)
		var turn := clip.add_track(Animation.TYPE_ROTATION_3D)
		clip.track_set_path(turn, path)
		for key: Array in keys:
			var deg: Vector3 = key[1].get(source, Vector3.ZERO) * flip
			clip.rotation_track_insert_key(turn, key[0] * length,
					Quaternion.from_euler(deg * (PI / 180.0)))
		if bone == "hips":
			var move := clip.add_track(Animation.TYPE_POSITION_3D)
			clip.track_set_path(move, path)
			for key: Array in keys:
				var offset: Vector3 = key[1].get("root_pos", Vector3.ZERO)
				if mirror:
					offset.x = -offset.x
				clip.position_track_insert_key(move, key[0] * length,
						skeleton.get_bone_rest(i).origin + offset)
	return clip
