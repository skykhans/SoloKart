extends Node3D

const Circuit = preload("res://src/track/circuit.gd")
const Session = preload("res://src/race/session.gd")
const Scenery = preload("res://src/track/world.gd")
const Motor = preload("res://src/kart/motor.gd")
const Profile = preload("res://src/data/profile.gd")
const NAV := {
	JOY_BUTTON_A: KEY_ENTER,
	JOY_BUTTON_B: KEY_ESCAPE,
	JOY_BUTTON_START: KEY_ESCAPE,
	JOY_BUTTON_DPAD_UP: KEY_UP,
	JOY_BUTTON_DPAD_DOWN: KEY_DOWN,
	JOY_BUTTON_DPAD_LEFT: KEY_LEFT,
	JOY_BUTTON_DPAD_RIGHT: KEY_RIGHT,
	JOY_BUTTON_X: KEY_Q,
	JOY_BUTTON_Y: KEY_SPACE,
	JOY_BUTTON_RIGHT_SHOULDER: KEY_E
}
const FLAGS := {
	"个人幽灵": "ghost", "全屏": "fullscreen", "静音": "mute", "动态阴影": "shadows", "加速视野": "fx", "自动油门": "auto"
}
var profile := Profile.new()
var cfg := profile.data
var tracks := [Circuit.new(0), Circuit.new(1), Circuit.new(2)]
var race: Session
var world: Scenery
var camera := Camera3D.new()
var hud := preload("res://src/ui/hud.gd").new()
var sound := preload("res://src/audio/race_audio.gd").new()
var page := "home"
var cursor := 0
var rows := []
var tune_return := "home"
var paint := 0
var ghost := PackedVector3Array()
var countdown := 0.0
var start_boost := false
var gas_last := false
var watch := 0
var cam_angle := 0.0
var orbit := 0.0
var notice := ""
var notice_time := 0.0


func _ready():
	profile.load_data()
	paint = cfg.paint
	camera.far = 720
	add_child(camera)
	add_child(sound)
	add_child(hud)
	settings()
	open("home")


func settings():
	AudioServer.set_bus_mute(0, cfg.mute or cfg.volume == 0)
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(0.01, cfg.volume / 10.0)))
	get_window().mode = Window.MODE_FULLSCREEN if cfg.fullscreen else Window.MODE_WINDOWED
	if world:
		world.sun.shadow_enabled = cfg.shadows


func load_course(index: int):
	if world and world.track.index == index:
		return
	if world:
		world.free()
	world = Scenery.new()
	add_child(world)
	world.build(tracks[index])
	world.sun.shadow_enabled = cfg.shadows


func preview():
	load_course(cfg.route)
	world.clear_grid()
	world.build_car(Session.COLORS[paint], cfg.model, cfg.helmet, "")
	world.karts[0].position.z = 9
	for puff in world.karts[0].smoke:
		puff.emitting = false


func open(next: String):
	page = next
	cursor = 0
	notice_time = 0
	if page == "home":
		race = null
		ghost.clear()
		paint = cfg.paint
		preview()
	if page == "garage":
		paint = cfg.paint
		preview()
	refresh()


func refresh():
	match page:
		"home":
			rows = ["快速开赛", "赛事设置", "车库与涂装", "驾驶调校", "车手档案", "操作指南", "系统设置", "退出游戏"]
		"setup":
			rows = ["开始比赛", "比赛模式"]
			if cfg.mode != Session.CUP:
				rows.append("赛道")
			if cfg.mode != Session.CUP or not cfg.cup:
				rows.append("比赛圈数")
				if cfg.mode != Session.TRIAL:
					rows.append("对手难度")
			if cfg.mode < 4:
				rows.append("参赛车辆")
			if cfg.mode == Session.TRIAL:
				rows.append("个人幽灵")
			rows.append("返回大厅")
		"garage":
			rows = ["赛车", "头盔", "涂装", "装备涂装" if paint in cfg.owned else "购买并装备", "返回大厅"]
		"buy":
			rows = ["取消", "确认购买"]
		"settings":
			rows = ["全屏", "音量", "静音", "动态阴影", "加速视野", "自动油门", "返回大厅"]
		"profile", "guide":
			rows = ["返回大厅"]
		"pause":
			rows = ["继续比赛", "驾驶调校", "重新开赛", "退出本局"]
		"leave":
			rows = ["取消", "确认退赛"]
		"quit":
			rows = ["取消", "确认退出"]
		"tune":
			rows = Motor.LABELS + ["恢复默认", "完成"]
		"result":
			rows = ["再来一局", "赛事设置", "返回大厅"]
			if race.mode == Session.CUP:
				rows = ["下一站" if cfg.cup else "再战巡回杯", "返回大厅"]
		_:
			rows = []


func value(row: String) -> String:
	match row:
		"比赛模式":
			return Session.MODES[cfg.mode]
		"赛道":
			return Circuit.NAMES[cfg.route]
		"比赛圈数":
			return str(cfg.laps)
		"对手难度":
			return Profile.LEVELS[cfg.level]
		"参赛车辆":
			return str(cfg.count)
		"赛车":
			return Profile.MODELS[cfg.model]
		"涂装":
			return Profile.PAINTS[paint]
		"头盔":
			return ["雪白", "流金"][cfg.helmet]
		"音量":
			return str(cfg.volume * 10) + "%"
	if FLAGS.has(row):
		return "开" if cfg[FLAGS[row]] else "关"
	if row in Motor.LABELS:
		return "%d%%" % roundi(cfg.tune[Motor.LABELS.find(row)] * 100)
	return ""


func adjust(row: String, dir: int):
	match row:
		"比赛模式":
			cfg.mode = posmod(cfg.mode + dir, 6)
			if cfg.mode in [2, 3] and cfg.count % 2:
				cfg.count += 1
			refresh()
		"赛道":
			cfg.route = posmod(cfg.route + dir, 3)
			preview()
		"比赛圈数":
			cfg.laps = 1 + posmod(cfg.laps - 1 + dir, 5)
		"对手难度":
			cfg.level = posmod(cfg.level + dir, 3)
		"参赛车辆":
			var step := 2 if cfg.mode in [2, 3] else 1
			cfg.count = 2 + posmod(cfg.count - 2 + step * dir, 6 + step)
		"赛车":
			cfg.model = posmod(cfg.model + dir, 3)
		"头盔":
			cfg.helmet = 1 - cfg.helmet
		"涂装":
			paint = posmod(paint + dir, 8)
		"音量":
			cfg.volume = clampi(cfg.volume + dir, 0, 10)
			cfg.mute = false
		_:
			if row in Motor.LABELS:
				cfg.tune[cursor] = clampf(snappedf(cfg.tune[cursor] + dir * 0.05, 0.05), 0.55, 1.55)
			elif row in FLAGS:
				cfg[FLAGS[row]] = not cfg[FLAGS[row]]
	if page == "garage" and row in ["赛车", "头盔", "涂装"]:
		refresh()
		preview()
	if row in ["全屏", "音量", "静音", "动态阴影"]:
		settings()
	profile.save()


func start():
	if cfg.mode == Session.CUP:
		cfg.route = 0
		if cfg.cup:
			for k in ["route", "model", "level", "laps"]:
				cfg[k] = cfg.cup[k]
	load_course(cfg.route)
	race = Session.new(
		world.track,
		cfg.mode,
		cfg.laps,
		cfg.level,
		8 if cfg.mode == Session.CUP else cfg.count,
		cfg.model,
		cfg.tune
	)
	ghost = profile.ghost() if race.mode == Session.TRIAL else PackedVector3Array()
	world.prepare_grid(race, cfg.paint, cfg.helmet, not ghost.is_empty())
	world.sync(race, false, ghost, 0)
	cam_angle = race.drivers[0].car.travel
	countdown = 3.0
	watch = 0
	start_boost = false
	gas_last = false
	open("drive")
	sound.beep(470)


func back():
	match page:
		"home":
			open("quit")
		"drive":
			open("pause")
		"pause":
			open("drive")
		"tune":
			open(tune_return)
		"leave":
			open("pause")
		"buy":
			page = "garage"
			cursor = 2
			refresh()
		_:
			open("home")


func activate():
	var row: String = rows[cursor]
	match row:
		"快速开赛", "开始比赛", "再来一局", "下一站", "再战巡回杯", "重新开赛":
			start()
		"赛事设置":
			open("setup")
		"车库与涂装":
			open("garage")
		"操作指南":
			open("guide")
		"车手档案":
			open("profile")
		"系统设置":
			open("settings")
		"继续比赛":
			open("drive")
		"驾驶调校":
			tune_return = page
			open("tune")
		"恢复默认":
			cfg.tune.assign(Motor.DEFAULTS)
			profile.save()
		"完成", "取消":
			back()
		"返回大厅", "确认退赛":
			open("home")
		"退出本局":
			open("leave")
		"退出游戏":
			open("quit")
		"确认退出":
			get_tree().quit()
		"购买并装备":
			if cfg.coins >= Profile.PRICES[paint]:
				open("buy")
			else:
				notice = "金币不足，完成对战可获得金币"
				notice_time = 2
		"确认购买", "装备涂装":
			if row == "确认购买":
				cfg.coins -= Profile.PRICES[paint]
				cfg.owned.append(paint)
			cfg.paint = paint
			profile.save()
			open("garage")
			notice = "涂装已装备"
			notice_time = 1.6
		_:
			adjust(row, 1)


func _notification(what):
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and page == "drive":
		open("pause")


func _input(e):
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		for i in mini(hud.buttons.size(), rows.size()):
			var rect: Rect2 = hud.buttons[i]
			if rect.has_point(e.position):
				cursor = i
				if value(rows[i]) and e.position.x < rect.get_center().x + 20:
					adjust(rows[i], -1)
				else:
					activate()
				return
	var key := 0
	if e is InputEventKey and e.pressed and not e.echo:
		key = e.keycode
	elif e is InputEventJoypadButton and e.pressed:
		key = NAV.get(e.button_index, 0)
	else:
		return
	if key == KEY_ESCAPE:
		back()
	elif key == KEY_M or key == KEY_F11:
		adjust("静音" if key == KEY_M else "全屏", 1)
	elif key == KEY_F1 and page in ["drive", "pause", "home", "tune"]:
		if page == "tune":
			back()
		else:
			tune_return = page
			open("tune")
	elif key == KEY_R and page in ["drive", "result", "pause"]:
		start()
	elif page == "drive":
		if countdown > 0:
			return
		var me := race.drivers[0]
		if me.finish:
			if key in [KEY_LEFT, KEY_RIGHT]:
				next_camera(1 if key == KEY_RIGHT else -1)
		elif key == KEY_SPACE:
			me.recover(world.track)
			cam_angle = me.car.travel
		elif key in [KEY_E, KEY_CTRL] and race.items:
			race.use_item(me)
		elif key in [KEY_Q, KEY_TAB]:
			me.inventory.reverse()
	elif rows:
		match key:
			KEY_UP, KEY_DOWN:
				cursor = posmod(cursor + (1 if key == KEY_DOWN else -1), rows.size())
				sound.beep(680, 0.045)
			KEY_LEFT, KEY_RIGHT:
				if value(rows[cursor]):
					adjust(rows[cursor], 1 if key == KEY_RIGHT else -1)
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
				activate()
			KEY_BACKSPACE:
				if page == "tune":
					cfg.tune.assign(Motor.DEFAULTS)
					profile.save()


func next_camera(dir: int):
	for i in race.drivers.size():
		watch = posmod(watch + dir, race.drivers.size())
		if not race.drivers[watch].finish:
			break
	cam_angle = race.drivers[watch].car.travel


func _physics_process(dt):
	if page != "drive":
		return
	var brake := (
		Input.is_key_pressed(KEY_DOWN)
		or Input.is_key_pressed(KEY_S)
		or Input.get_joy_axis(0, JOY_AXIS_TRIGGER_LEFT) > 0.2
	)
	var gas: bool = (
		Input.is_key_pressed(KEY_UP)
		or Input.is_key_pressed(KEY_W)
		or Input.get_joy_axis(0, JOY_AXIS_TRIGGER_RIGHT) > 0.2
		or (cfg.auto and not brake)
	)
	var me := race.drivers[0]
	if countdown > 0:
		var before := ceili(countdown)
		if gas and not gas_last and countdown < 0.32:
			start_boost = true
		gas_last = gas
		countdown -= dt
		if countdown <= 0:
			sound.beep(940, 0.25)
			cfg.starts += 1
			profile.save()
			if gas and start_boost:
				me.car.mini = 0.65
		elif ceili(countdown) != before:
			sound.beep(470)
		return
	var turn := (
		float(Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D))
		- float(Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A))
	)
	var stick := Input.get_joy_axis(0, JOY_AXIS_LEFT_X)
	if absf(stick) > 0.16:
		turn = signf(stick) * (absf(stick) - 0.16) / 0.84
	var shift := Input.is_key_pressed(KEY_SHIFT) or Input.is_joy_button_pressed(0, JOY_BUTTON_A)
	var nitro := Input.is_key_pressed(KEY_CTRL) or Input.is_joy_button_pressed(0, JOY_BUTTON_RIGHT_SHOULDER)
	var gates := me.gates
	var tanks := me.car.tanks
	var inventory := me.inventory.size()
	race.tick(dt, turn, gas, brake, shift, nitro)
	if me.gates > gates and me.gates % 4 == 0:
		sound.beep(1040, 0.32)
	elif me.car.tanks > tanks or me.inventory.size() > inventory:
		sound.beep(850)
	if race.done:
		profile.record(race)
		open("result")
		sound.beep(1280, 0.38)
	elif race.drivers[watch].finish:
		next_camera(1)


func _process(dt):
	notice_time -= dt
	if not race:
		orbit += dt
		var angle := 0.87 + sin(orbit * 0.52) * 0.43
		camera.fov = 40
		var center := Vector3(0, 1, 9)
		camera.position = center + Vector3(sin(angle) * 6, 1.85, cos(angle) * 6)
		camera.look_at(center + Vector3(-cos(angle), 0, sin(angle)) * 1.32)
		for rotor in world.rotors:
			rotor.rotation.z += dt * 0.64
		sound.update(0, false, false)
	else:
		var m := race.drivers[watch].car
		var active := page == "drive" and countdown <= 0
		world.sync(race, active, ghost, dt if active else 0.0)
		var speed_ratio := absf(m.speed) / 45
		cam_angle = lerp_angle(cam_angle, m.travel + m.slip * 0.18, 1 - exp(-dt * 12))
		var ahead := Vector3.FORWARD.rotated(Vector3.UP, -cam_angle)
		if Input.is_key_pressed(KEY_C) or Input.is_joy_button_pressed(0, JOY_BUTTON_LEFT_SHOULDER):
			ahead = -ahead
		var center: Vector3 = world.karts[watch].position
		camera.position = center - ahead * (7.55 + speed_ratio * 0.4) + Vector3.UP * 3.98
		camera.look_at(center + ahead * 5.85 + Vector3.UP * 0.50)
		camera.fov = lerpf(
			camera.fov, 58 + speed_ratio * 6 + (6 if cfg.fx and (m.nitro or m.mini) else 0), 1 - exp(-dt * 6)
		)
		sound.update(speed_ratio, m.drift != 0, active)
	hud.queue_redraw()
