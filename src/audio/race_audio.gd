extends Node
var audio := AudioStreamPlayer.new()
var skid := AudioStreamPlayer.new()
const Score = preload("res://src/audio/score.gd")
var music := AudioStreamPlayer.new()
var songs := []
var road := AudioStreamPlayer.new()
var effects := AudioStreamPlayer.new()
var clips := {}
var cue := AudioStreamPlayer.new()


func _ready():
	add_child(music)
	add_child(road)
	add_child(effects)
	add_child(audio)
	add_child(skid)
	add_child(cue)
	if DisplayServer.get_name() == "headless":
		return
	songs = [Score.track(false), Score.track(true)]
	engine_loop(road, true)
	road.pitch_scale = 0.28
	engine_loop(audio, false)
	engine_loop(skid, true)
	for key in [
		Vector4(160, 0.19, -115, 2.2),
		Vector4(100, 0.14, -50, 1.3),
		Vector4(120, 0.55, 530, 1.7),
		Vector4(180, 0.22, 360, 1.1),
		Vector4(1150, 0.26, -640, 0),
		Vector4(430, 0.23, 480, 0),
		Vector4(530, 0.42, 530, 0)
	]:
		clips[key] = synthesize(key)


func update(speed: float, drifting: bool, active: bool):
	road.volume_db = -80 if not active else -48 + minf(speed, 1.4) * 16
	audio.pitch_scale = 0.72 + speed * 1.72
	audio.volume_db = -80 if not active else -20 + speed * 3
	skid.volume_db = -80 if not active or not drifting else -20


func soundtrack(racing: bool, volume: int):
	if songs.is_empty():
		return
	music.volume_db = linear_to_db(volume * 0.026)
	if music.stream != songs[int(racing)]:
		music.stream = songs[int(racing)]
		music.play()


func beep(freq: float, duration := 0.12):
	play_tone(cue, freq, duration, 0, 0)


func play_tone(player: AudioStreamPlayer, freq: float, duration: float, sweep: float, noise: float):
	if DisplayServer.get_name() == "headless":
		return
	var key := Vector4(freq, duration, sweep, noise)
	if not clips.has(key):
		clips[key] = synthesize(key)
	player.stream = clips[key]
	player.play()


func synthesize(key: Vector4) -> AudioStreamWAV:
	var clip := AudioStreamWAV.new()
	clip.format = AudioStreamWAV.FORMAT_16_BITS
	clip.mix_rate = Score.RATE
	var frames := int(key.y * Score.RATE)
	var bytes := PackedByteArray()
	bytes.resize(frames * 2)
	var low := 0.0
	for i in frames:
		var u := float(i) / frames
		low = lerpf(low, randf_range(-1, 1), 0.42)
		var tone := sin(TAU * (key.x + key.z * u * 0.5) * i / Score.RATE)
		bytes.encode_s16(i * 2, int(7400 * (tone + low * key.w) * sin(PI * u)))
	clip.data = bytes
	return clip


func driving_event(event: String):
	match event:
		"碰撞":
			play_tone(effects, 160, 0.19, -115, 2.2)
		"落地":
			play_tone(effects, 100, 0.14, -50, 1.3)
		"氮气":
			play_tone(effects, 120, 0.55, 530, 1.7)
		"小喷", "断位喷", "空喷", "落地喷":
			play_tone(effects, 180, 0.22, 360, 1.1)
		"双喷", "连喷":
			play_tone(effects, 280, 0.28, 510, 1.1)
		"来袭":
			play_tone(effects, 1150, 0.26, -640, 0)
		"道具":
			play_tone(effects, 430, 0.23, 480, 0)
		"冲线":
			play_tone(effects, 530, 0.42, 530, 0)


func engine_loop(player: AudioStreamPlayer, noise: bool):
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = 22050
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = 4410
	var bytes := PackedByteArray()
	bytes.resize(8820)
	var last := 0.0
	for i in 4410:
		var t := TAU * i / 22050.0
		last = lerpf(last, randf_range(-1, 1), 0.48)
		var value := (
			last + 0.18 * sin(930 * t + sin(45 * t) * 2)
			if noise
			else (
				0.46 * sin(80 * t)
				+ 0.24 * sin(160 * t + 0.55 * sin(40 * t))
				+ 0.12 * sin(240 * t)
				+ 0.07 * sin(400 * t)
				+ last * 0.07
			)
		)
		bytes.encode_s16(i * 2, int(value * 22000))
	stream.data = bytes
	player.stream = stream
	player.volume_db = -80
	player.play()
