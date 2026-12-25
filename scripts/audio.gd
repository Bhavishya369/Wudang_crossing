# Wind and gong synthesised at start-up, so the project needs no audio files.
extends Node

const RATE := 22050

var music: AudioStreamPlayer
var wind: AudioStreamPlayer
var gong: AudioStreamPlayer
var bird_chirp: AudioStreamPlayer
var _bird_timer: Timer
var _bird_rng := RandomNumberGenerator.new()


# Music, ambience and effects each get a bus so they can be mixed and muted apart.
static func ensure_buses() -> void:
	for bus: String in ["Music", "Ambience", "SFX"]:
		if AudioServer.get_bus_index(bus) >= 0:
			continue
		AudioServer.add_bus()
		var index := AudioServer.bus_count - 1
		AudioServer.set_bus_name(index, bus)
		if bus == "SFX":  # valley echo for the gong and bird calls
			var echo := AudioEffectReverb.new()
			echo.room_size = 0.85
			echo.wet = 0.22
			echo.dry = 0.95
			AudioServer.add_bus_effect(index, echo)


func _ready() -> void:
	var song: AudioStreamOggVorbis = load("res://assets/audio/wudang_mist.ogg")
	song.loop = true
	music = _player(song, -9.0)
	music.bus = &"Music"
	music.play()
	wind = _player(_wind_stream(), -18.0)
	gong = _player(_gong_stream(), -4.0)
	bird_chirp = _player(_bird_chirp_stream(), -14.0)
	wind.bus = &"Ambience"
	gong.bus = &"SFX"
	bird_chirp.bus = &"SFX"
	wind.play()
	_bird_rng.randomize()
	_bird_timer = Timer.new()
	_bird_timer.one_shot = true
	_bird_timer.timeout.connect(_play_bird_chirp)
	add_child(_bird_timer)
	_bird_timer.start(_bird_rng.randf_range(3.0, 7.0))


func _play_bird_chirp() -> void:
	bird_chirp.pitch_scale = _bird_rng.randf_range(0.9, 1.12)
	bird_chirp.play()
	_bird_timer.start(_bird_rng.randf_range(5.0, 11.0))


func _player(stream: AudioStream, db: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.volume_db = db
	add_child(p)
	return p


func _wav(samples: PackedFloat32Array, loop: bool) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in samples.size():
		bytes.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32000.0))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = RATE
	s.data = bytes
	if loop:
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_end = samples.size()
	return s


func _wind_stream() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	var out := PackedFloat32Array()
	out.resize(RATE * 4)
	var low := 0.0
	for i in out.size():
		low += (rng.randf_range(-1.0, 1.0) - low) * 0.04
		out[i] = low * 2.5 * (0.7 + 0.3 * sin(TAU * i / out.size()))
	return _wav(out, true)


func _gong_stream() -> AudioStreamWAV:
	var out := PackedFloat32Array()
	out.resize(RATE * 4)
	for i in out.size():
		var t := float(i) / RATE
		var v := 0.0
		for partial: Vector2 in [Vector2(98, 0.5), Vector2(147.5, 0.25), Vector2(211, 0.18), Vector2(303, 0.1)]:
			v += sin(TAU * partial.x * t) * partial.y * exp(-t * (0.7 + partial.x * 0.004))
		out[i] = v
	return _wav(out, false)


func _bird_chirp_stream() -> AudioStreamWAV:
	var out := PackedFloat32Array()
	out.resize(int(RATE * 0.42))
	for i in out.size():
		var t := float(i) / RATE
		var pulse_time := fposmod(t, 0.19)
		var pulse := 1.0 - smoothstep(0.075, 0.13, pulse_time)
		pulse *= smoothstep(0.0, 0.012, pulse_time)
		var note_index := floori(t / 0.19)
		var frequency: float = 1850.0 + float(note_index) * 260.0 + 900.0 * t
		var phase := TAU * frequency * t
		out[i] = (sin(phase) + 0.22 * sin(phase * 2.03)) * pulse * 0.18
	return _wav(out, false)
