# Headless end-to-end check: an autopilot crosses the bridge, climbs and rings the gong.
#   godot --headless --path . --import
#   godot --headless --path . --script res://tests/test_runner.gd
extends SceneTree

const Layout := preload("res://scripts/layout.gd")
const Game := preload("res://scripts/game.gd")

var failed := 0


func _initialize() -> void:
	await _run()
	print("Results: %d failed" % failed)
	quit(1 if failed > 0 else 0)


func _check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failed += 1


func _run() -> void:
	await process_frame
	var game: Node = load("res://main.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	for i in 30:
		await physics_frame
	_check(game.player != null and game.player.is_on_floor(), "player starts on the ground")
	var environments := game.find_children("*", "WorldEnvironment", true, false)
	_check(environments.size() == 1 and (environments[0] as WorldEnvironment).environment.fog_enabled,
			"mountain atmosphere enables distance fog")
	_check(game.find_child("KarstMountainBackdrop", true, false) != null, "optimized karst asset loads into the skyline")
	var grass := game.find_child("MountainGrass", true, false)
	var clumps := 0
	for tile: MultiMeshInstance3D in grass.get_children():
		clumps += tile.multimesh.instance_count
	_check(clumps >= 20000, "terrain has dense instanced grass cover")
	var lanterns := get_nodes_in_group("swinging")
	_check(lanterns.size() == 8, "paper lanterns hang from the gates and temple")
	var hung := lanterns[0] as RigidBody3D
	var rest := hung.global_position
	hung.apply_central_impulse(Vector3(3, 0, 0))
	for i in 20:
		await physics_frame
	_check(hung.global_position.distance_to(rest) > 0.1 and hung.global_position.distance_to(rest) < 1.7,
			"a struck lantern swings on its cord")
	_check(game.sound.music.playing and (game.sound.music.stream as AudioStreamOggVorbis).loop, "music loops")
	_check(game.find_children("CherryBlossomGrove*", "Node3D", true, false).size() == 3,
			"supplied blossom groves frame the route")
	var flock := game.find_child("Flock", true, false)
	_check(flock != null and flock.get_child_count() == 24, "flying flock contains animated birds")
	var chirp := game.sound.bird_chirp.stream as AudioStreamWAV
	_check(chirp != null and chirp.data.size() > 0, "bird chirp is synthesized without external audio")
	if flock != null and flock.get_child_count() > 0:
		var left_wing := flock.get_child(0).get_node("WingLeft") as Node3D
		var initial_wing_angle := left_wing.rotation.z
		for i in 30:
			await process_frame
		_check(not is_equal_approx(left_wing.rotation.z, initial_wing_angle), "bird wings animate in flight")
	var n := Layout.make_noise()
	_check(absf(Layout.height(0, 31, n) - Layout.deck_y(31)) < 0.05, "near bridge end meets the cliff")
	_check(absf(Layout.height(0, -31, n) - Layout.deck_y(-31)) < 0.05, "far bridge end meets the cliff")

	game.wind_enabled = false
	game.player.autopilot = true
	game.start()
	var jumped: Array[bool] = [false, false]
	for i in 60 * 60:
		await physics_frame
		var p: Vector3 = game.player.global_position
		game.player.auto_move = Vector2(clampf(-p.x, -1.0, 1.0), -1.0)
		for g in Layout.GAPS.size():
			if not jumped[g] and p.z < Layout.GAPS[g].x + 0.6 and game.player.is_on_floor():
				game.player.auto_jump = true
				jumped[g] = true
		if p.z < Layout.GONG_Z + 1.4:
			game.player.auto_move = Vector2.ZERO
			if i % 30 == 0:
				game.player.auto_strike = true
		if game.state == Game.State.WON:
			break
	print("Finished at ", game.player.global_position, " falls=", game.falls)
	_check(game.falls == 0, "crossed without falling")
	_check(game.state == Game.State.WON, "gong struck and game won")
	game.queue_free()
	await process_frame
