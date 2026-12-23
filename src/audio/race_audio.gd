extends Node
var audio := AudioStreamPlayer.new()
var skid := AudioStreamPlayer.new()
const Score = preload("res://src/audio/score.gd")
var music := AudioStreamPlayer.new()
var songs := []
enum Surface { STONE, WOOD, ICE }
const SHIFT_SPEED := [14.0, 25.0, 37.0, 50.0, 68.0]
var gear := 0
var rpm := 1200.0
var tires := []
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
	songs = [Score.track(false), Score.track(true), Score.track(true, true)]
	for surface in Surface.size():
		tires.append(rolling_loop(surface))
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


func rolling_loop(surface: Surface) -> AudioStreamWAV:
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = Score.RATE
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = Score.RATE
	var bytes := PackedByteArray()
	bytes.resize(Score.RATE * 2)
	var low := 0.0
	for i in Score.RATE:
		var noise := randf_range(-1, 1)
		low = lerpf(low, noise, 0.22)
		var t := float(i) / Score.RATE
		var sample := low * (0.7 + exp(-fmod(t * 18, 1) * 9))
		if surface == Surface.WOOD:
			var join := fmod(t * 12, 1)
			sample = low * 0.36 + sin(11 * TAU * join) * exp(-join * 7) * 0.5
		elif surface == Surface.ICE:
			sample = (noise - low) * 0.26 + 0.06 * sin(TAU * 1240 * t + 4 * sin(TAU * 3 * t))
		bytes.encode_s16(i * 2, int(sample * 18000))
	stream.data = bytes
	return stream


func surface_at(track, m) -> Surface:
	if track.index in [2, 5]:
		return Surface.ICE
	if track.index == 1 and m.pos.distance_to(track.sample_at(m.distance)) < 7.95:
		return Surface.WOOD
	return Surface.STONE


func silence():
	road.volume_db = -80
	audio.volume_db = -80
	skid.volume_db = -80
	gear = 0
	rpm = 1200


func update(dt: float, track, m):
	var speed := absf(m.speed)
	while gear < SHIFT_SPEED.size() - 1 and speed > SHIFT_SPEED[gear]:
		gear += 1
	while gear > 0 and speed < SHIFT_SPEED[gear - 1] - 3:
		gear -= 1
	var target: float = 1200 + 6300 * speed / SHIFT_SPEED[gear]
	if m.throttle_last:
		target += 540 + absf(m.slip) * 900
	if m.nitro or m.mini:
		target += 620
	rpm = lerpf(rpm, minf(8900, target), 1 - exp(-dt * 12))
	audio.pitch_scale = rpm / 3000.0
	audio.volume_db = -24 + rpm / 1600.0 + (2 if m.throttle_last else 0)
	var sliding: bool = m.drift != 0 and not m.airborne
	if sliding:
		var load := smoothstep(0.02, 0.58, absf(m.slip))
		skid.pitch_scale = 0.78 + 0.32 * load + 0.25 * m.drift_quality() + 0.2 * minf(1, speed / 55)
		skid.volume_db = -28 + 10 * load + 3 * m.drift_quality()
	else:
		skid.volume_db = move_toward(skid.volume_db, -80, 420 * dt)
	if tires.is_empty():
		return
	var surface := surface_at(track, m)
	if road.stream != tires[surface]:
		road.stream = tires[surface]
		road.play()
	road.pitch_scale = clampf(speed / 32.0, 0.32, 2.0)
	road.volume_db = -80 if m.airborne or speed < 1 else -40 + minf(speed / 3.0, 19)


func soundtrack(racing: bool, volume: int, final_lap := false):
	if songs.is_empty():
		return
	var song: AudioStreamWAV = songs[2 if final_lap else int(racing)]
	music.volume_db = linear_to_db(volume * 0.026)
	if music.stream != song:
		music.stream = song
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
		"双喷", "连喷", "拖漂喷":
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
