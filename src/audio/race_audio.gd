extends Node
var audio := AudioStreamPlayer.new()
var skid := AudioStreamPlayer.new()
var cue := AudioStreamPlayer.new()


func _ready():
	add_child(audio)
	add_child(skid)
	add_child(cue)
	if DisplayServer.get_name() == "headless":
		return
	engine_loop(audio, false)
	engine_loop(skid, true)


func update(speed: float, drifting: bool, active: bool):
	audio.pitch_scale = 0.72 + speed * 1.72
	audio.volume_db = -80 if not active else -20 + speed * 3
	skid.volume_db = -80 if not active or not drifting else -20


func beep(freq: float, duration := 0.12):
	if DisplayServer.get_name() == "headless":
		return
	var clip := AudioStreamWAV.new()
	clip.format = AudioStreamWAV.FORMAT_16_BITS
	clip.mix_rate = 22050
	var frames := int(duration * 22050)
	var bytes := PackedByteArray()
	bytes.resize(frames * 2)
	for i in frames:
		bytes.encode_s16(i * 2, int(5500 * sin(TAU * freq * i / 22050) * sin(PI * i / frames)))
	clip.data = bytes
	cue.stream = clip
	cue.play()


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
