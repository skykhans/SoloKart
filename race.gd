extends Node3D

const Motor = preload("res://motor.gd")
var track = preload("res://circuit.gd").new()
var world = preload("res://scenery.gd").new()
var hud = preload("res://hud.gd").new()
var motor = Motor.new()
var camera := Camera3D.new()
var cam_angle := 0.0
var elapsed := 0.0
var laps := []
var best := 0.0
var running := false
var paused := false
var selected := 0
var settings := ConfigFile.new()
var audio := AudioStreamPlayer.new()
var skid := AudioStreamPlayer.new()
var muted := false

func _ready():
	settings.load("user://practice.cfg")
	best = settings.get_value("record","best",0.0)
	motor.tune = settings.get_value("drive","tune",motor.tune)
	muted = settings.get_value("drive","mute",false)
	add_child(world)
	world.build(track)
	add_child(camera)
	camera.far = 720
	add_child(hud)
	engine_loop(audio,false)
	engine_loop(skid,true)
	reset()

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
		var t := TAU*i/22050.0
		last = lerpf(last,randf_range(-1,1),0.48)
		var value := last+0.18*sin(930*t+sin(45*t)*2) if noise else 0.46*sin(80*t)+0.24*sin(160*t+0.55*sin(40*t))+0.12*sin(240*t)+0.07*sin(400*t)+last*0.07
		bytes.encode_s16(i*2,int(value*22000))
	stream.data = bytes
	player.stream = stream
	player.volume_db = -80
	add_child(player)
	player.play()

func save():
	settings.set_value("record","best",best)
	settings.set_value("drive","tune",motor.tune)
	settings.set_value("drive","mute",muted)
	settings.save("user://practice.cfg")

func reset():
	var tune = motor.tune
	motor = Motor.new()
	motor.tune = tune
	motor.distance = -13
	motor.recover(track)
	elapsed = 0
	laps.clear()
	cam_angle = motor.travel
	running = false
	paused = false

func _notification(what):
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and running and laps.size() < 3: paused = true

func _input(e):
	if not e is InputEventKey or not e.pressed or e.echo: return
	match e.keycode:
		KEY_R: reset()
		KEY_M:
			muted = not muted
			save()
		KEY_F11:
			var win := get_window()
			win.mode = Window.MODE_WINDOWED if win.mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
		KEY_ESCAPE, KEY_F1:
			if laps.size() < 3: paused = not paused
		KEY_SPACE:
			if not paused and laps.size() < 3:
				motor.recover(track)
				cam_angle = motor.travel
		KEY_UP, KEY_DOWN:
			if paused: selected = posmod(selected+(1 if e.keycode == KEY_DOWN else -1),motor.tune.size())
		KEY_LEFT, KEY_RIGHT:
			if paused:
				motor.tune[selected] = clampf(snappedf(motor.tune[selected]+(0.05 if e.keycode == KEY_RIGHT else -0.05),0.05),0.55,1.55)
				save()
		KEY_BACKSPACE:
			if paused:
				motor.tune = Motor.DEFAULTS.duplicate()
				save()

func _physics_process(dt):
	if paused or laps.size() == 3: return
	var gas := Input.is_key_pressed(KEY_UP) or Input.is_key_pressed(KEY_W)
	if not running and not gas: return
	running = true
	var turn := int(Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A))
	var brake := Input.is_key_pressed(KEY_DOWN) or Input.is_key_pressed(KEY_S)
	motor.tick(dt,track,turn,gas,brake,Input.is_key_pressed(KEY_SHIFT),Input.is_key_pressed(KEY_CTRL))
	elapsed += dt
	if motor.distance >= (laps.size()+1)*track.length_m:
		laps.append(elapsed)
		if laps.size() == 3 and (best == 0 or elapsed < best):
			best = elapsed
			save()

func _process(dt):
	var m = motor
	var active := running and not paused and laps.size() < 3
	var boost: bool = m.nitro > 0 or m.mini > 0
	world.car.position = Vector3(m.pos.x,0,m.pos.y)
	world.car.rotation = Vector3(0,-m.travel-m.slip,m.steer*0.04*m.speed/45)
	world.flames.visible = boost and active
	for puff in world.smoke: puff.emitting = active and m.drift != 0
	for rotor in world.rotors: rotor.rotation.z += dt*0.64
	var speed_ratio: float = absf(m.speed)/45
	cam_angle = lerp_angle(cam_angle,m.travel+m.slip*0.18,1-exp(-dt*12))
	var ahead := Vector3.FORWARD.rotated(Vector3.UP,-cam_angle)
	camera.position = world.car.position-ahead*(7.55+speed_ratio*0.4)+Vector3.UP*3.98
	camera.look_at(world.car.position+ahead*5.85+Vector3.UP*0.50)
	camera.fov = lerpf(camera.fov,58+speed_ratio*6+(6 if boost else 0),1-exp(-dt*6))
	audio.pitch_scale = 0.72+speed_ratio*1.72
	audio.volume_db = -80 if muted or not active else -20+speed_ratio*3
	skid.volume_db = -80 if muted or not active or not m.drift else -20
	hud.queue_redraw()
