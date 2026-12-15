extends Node3D

const Controls = preload("res://src/app/controls.gd")
var controls := Controls.new()
var binding_page := 0
const Academy = preload("res://src/race/academy.gd")
var course: Academy
var lesson := 0
var practice_route := 0
var practice_gate := 0
var practice_speed := 0
var practice_mark := 0.0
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
const SIZES := [Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080), Vector2i(2560, 1440)]
const FPS := [0, 60, 90, 120, 144]
const FLAGS := {
	"垂直同步": "vsync",
	"手柄震动": "rumble",
	"个人幽灵": "ghost",
	"全屏": "fullscreen",
	"静音": "mute",
	"动态阴影": "shadows",
	"加速视野": "fx",
	"自动油门": "auto"
}
const Server = preload("res://src/net/server.gd")
var server: Server
const OnlineType = preload("res://src/net/online.gd")
var online: OnlineType
var profile := Profile.new()
var cfg := profile.data
var tracks := [Circuit.new(0), Circuit.new(1), Circuit.new(2)]
var race: Session
var world: Scenery
var camera: Camera3D
const HudType = preload("res://src/ui/hud.gd")
var hud: HudType
const SoundType = preload("res://src/audio/race_audio.gd")
var sound: SoundType
var page := "home"
var cursor := 0
var rows := []
var tune_return := "home"
var paint := 0
var ghost := PackedVector4Array()
var countdown := 0.0
var start_boost := false
var gas_last := false
var watch := 0
var cam_angle := 0.0
var orbit := 0.0
var flash := ""
var flash_time := 0.0
var notice := ""
var notice_time := 0.0


func _ready():
	var args := OS.get_cmdline_user_args()
	if "--server" in args:
		set_process(false)
		set_process_input(false)
		server = Server.new()
		var bind_ip := "127.0.0.1"
		for arg in args:
			if arg.begins_with("--bind="):
				bind_ip = arg.trim_prefix("--bind=")
		var err := server.listen(bind_ip)
		if err != OK:
			push_error(error_string(err))
			get_tree().quit(1)
		else:
			print("SOLOKART SERVER READY ", bind_ip)
		return
	online = OnlineType.new()
	camera = Camera3D.new()
	hud = HudType.new()
	sound = SoundType.new()
	profile.load_data()
	controls.configure(cfg.bindings)
	paint = cfg.paint
	camera.far = 720
	add_child(camera)
	add_child(sound)
	add_child(hud)
	add_child(online)
	settings()
	open("home")


func settings():
	AudioServer.set_bus_mute(0, cfg.mute or cfg.volume == 0)
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(0.01, cfg.volume / 10.0)))
	get_window().mode = Window.MODE_FULLSCREEN if cfg.fullscreen else Window.MODE_WINDOWED
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_vsync_mode(
			DisplayServer.VSYNC_ENABLED if cfg.vsync else DisplayServer.VSYNC_DISABLED
		)
		if not cfg.fullscreen and get_window().size != SIZES[cfg.resolution]:
			get_window().size = SIZES[cfg.resolution]
			get_window().move_to_center()
	Engine.max_fps = FPS[cfg.fps]
	update_antialiasing()
	get_viewport().scaling_3d_scale = 0.75 if cfg.quality == 0 else 1.0
	if world:
		world.sun.shadow_enabled = cfg.shadows


func update_antialiasing():
	var closeup: bool = cfg.quality == 1 and not race
	get_viewport().msaa_3d = Viewport.MSAA_4X if cfg.quality == 2 or closeup else Viewport.MSAA_DISABLED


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


func open(next: String):
	page = next
	hud.focus_until = 0
	hud.buttons.clear()
	sound.soundtrack(
		race != null and page not in ["home", "school", "practice", "report", "result"], cfg.music
	)
	cursor = 0
	notice_time = 0
	if page in ["home", "school", "practice"]:
		course = null
		race = null
		ghost.clear()
		paint = cfg.paint
		preview()
	if page == "garage":
		paint = cfg.paint
		preview()
	update_antialiasing()
	refresh()


func refresh():
	match page:
		"home":
			rows = ["快速开赛", "联机大厅", "驾驶学院", "赛事设置", "车库与涂装", "驾驶调校", "车手档案", "操作指南", "系统设置", "退出游戏"]
		"school":
			rows = ["开始挑战", "选择课程", "自由训练", "车手生涯", "返回大厅"]
		"practice":
			rows = ["进入训练场", "训练赛道", "起始区段", "初始速度", "返回学院"]
		"report":
			rows = ["重试", "返回学院"]
			if course.grade and lesson + 1 < Academy.LESSONS.size() and lesson + 1 != Academy.CAREER:
				rows.push_front("下一课")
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
			rows = ["赛车", "冠饰", "涂装", "装备涂装" if paint in cfg.owned else "购买并装备", "返回大厅"]
		"buy":
			rows = ["取消", "确认购买"]
		"settings":
			rows = ["画面设置", "操作设置", "音量", "音乐", "静音", "自动油门", "返回大厅"]
		"controls":
			rows = ["键盘改键", "手柄灵敏度", "手柄震动", "还原键位", "返回设置"]
		"bindings":
			rows = (
				Controls.LABELS.slice(binding_page * 5, binding_page * 5 + 5)
				+ ["下一页" if binding_page == 0 else "上一页", "返回操作设置"]
			)
		"video":
			rows = ["全屏", "窗口分辨率", "画质", "动态阴影", "加速视野", "垂直同步", "帧率上限", "返回设置"]
		"profile", "guide":
			rows = ["返回大厅"]
		"pause":
			rows = ["继续比赛", "驾驶调校", "重新开赛", "退出本局"]
			if online.client:
				rows = ["继续比赛", "退出本局"]
			if course:
				rows.erase("驾驶调校")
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
	if row in Controls.LABELS:
		var index := Controls.LABELS.find(row)
		return "请按新键" if index == controls.waiting else OS.get_keycode_string(controls.keys[index])
	if row == "手柄灵敏度":
		return "%d%%" % (cfg.sensitivity * 10)
	if row == "榜单类型":
		return online.board_title()
	if row == "匹配玩法":
		return Session.MODES[online.quick_mode]
	if row == "选择联系人":
		return online.contact() if online.contact() else "暂无联系人"
	if row == "选择车手":
		return online.selected()
	match row:
		"训练赛道":
			return Circuit.NAMES[practice_route]
		"起始区段":
			return "第 %d 段" % (practice_gate + 1)
		"初始速度":
			return "%d km/h" % practice_speed
		"选择课程":
			return Academy.LESSONS[lesson]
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
			return Motor.MODELS[cfg.model].title
		"涂装":
			return Profile.PAINTS[paint]
		"冠饰":
			return ["青玉簪", "鎏金冠"][cfg.helmet]
		"画质":
			return ["流畅", "标准", "精细"][cfg.quality]
		"窗口分辨率":
			return "全屏" if cfg.fullscreen else "%d × %d" % [SIZES[cfg.resolution].x, SIZES[cfg.resolution].y]
		"帧率上限":
			return str(FPS[cfg.fps]) if cfg.fps else "不限"
		"音乐":
			return str(cfg.music * 10) + "%"
		"音量":
			return str(cfg.volume * 10) + "%"
	if FLAGS.has(row):
		return "开" if cfg[FLAGS[row]] else "关"
	if row in Motor.LABELS:
		return "%d%%" % roundi(cfg.tune[Motor.LABELS.find(row)] * 100)
	return ""


func adjust(row: String, dir: int):
	if row in Controls.LABELS:
		controls.waiting = Controls.LABELS.find(row)
		return
	if row == "榜单类型":
		online.change_board(dir)
		return
	if row == "匹配玩法":
		online.quick_mode = posmod(online.quick_mode + dir, 4)
		return
	if row == "选择联系人":
		online.cycle_contact(dir)
		return
	if row == "选择车手":
		online.target += dir
		return
	match row:
		"训练赛道":
			practice_route = posmod(practice_route + dir, tracks.size())
			return
		"起始区段":
			practice_gate = posmod(practice_gate + dir, 4)
			return
		"初始速度":
			practice_speed = posmod(practice_speed + dir * 30, 180)
			return
		"选择课程":
			lesson = posmod(lesson + dir, Academy.CAREER)
			return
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
			cfg.model = posmod(cfg.model + dir, Motor.MODELS.size())
		"冠饰":
			cfg.helmet = 1 - cfg.helmet
		"涂装":
			paint = posmod(paint + dir, 8)
		"手柄灵敏度":
			cfg.sensitivity = clampi(cfg.sensitivity + dir, 5, 15)
		"画质":
			cfg.quality = posmod(cfg.quality + dir, 3)
		"窗口分辨率":
			if cfg.fullscreen:
				return
			cfg.resolution = posmod(cfg.resolution + dir, SIZES.size())
		"帧率上限":
			cfg.fps = posmod(cfg.fps + dir, FPS.size())
		"音乐":
			cfg.music = clampi(cfg.music + dir, 0, 10)
			sound.soundtrack(false, cfg.music)
		"音量":
			cfg.volume = clampi(cfg.volume + dir, 0, 10)
			cfg.mute = false
		_:
			if row in Motor.LABELS:
				invalidate_trial()
				cfg.tune[cursor] = clampf(snappedf(cfg.tune[cursor] + dir * 0.05, 0.05), 0.55, 1.55)
			elif row in FLAGS:
				cfg[FLAGS[row]] = not cfg[FLAGS[row]]
	if page == "garage" and row in ["赛车", "冠饰", "涂装"]:
		refresh()
		preview()
	if row in ["全屏", "音量", "静音", "动态阴影", "画质", "垂直同步", "窗口分辨率", "帧率上限"]:
		settings()
	profile.save()


func start():
	if page == "practice" or (race and race.mode == Session.PRACTICE):
		load_course(practice_route)
		race = Session.new(world.track, Session.PRACTICE, 1, 0, 1, cfg.model, cfg.tune)
		var driver := race.drivers[0]
		driver.gates = floori(practice_mark * 4 / world.track.length_m + 0.000001)
		race.partial_lap = practice_mark > 0
		driver.car.distance = practice_mark
		driver.car.recover(world.track)
		driver.car.speed = practice_speed / 3.6
	elif course or page == "school":
		course = Academy.new(lesson)
		load_course(course.route)
		if lesson >= Academy.CAREER:
			race = Session.new(
				world.track,
				1 if course.route == 1 else 0,
				1 + course.route,
				course.route,
				8,
				cfg.model,
				cfg.tune
			)
		else:
			race = Session.new(world.track, 1 if lesson == 5 else 0, 1, 0, 1, cfg.model, cfg.tune)
		course.prepare(race)
	else:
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
	race.drivers[0].car.automatic = cfg.auto
	race.comparison = profile.cfg.get_value("splits", profile.key(), []) if race.mode == Session.TRIAL else []
	ghost = profile.ghost() if race.mode == Session.TRIAL else PackedVector4Array()
	world.prepare_grid(race, cfg.paint, cfg.helmet, not ghost.is_empty())
	world.sync(race, false, ghost, 0)
	cam_angle = race.drivers[0].car.travel
	countdown = 0.0 if race.mode == Session.PRACTICE else 3.0
	watch = 0
	flash_time = 0
	start_boost = false
	gas_last = false
	open("drive")
	sound.beep(470)


func back():
	match page:
		"practice":
			open("school")
		"bindings":
			open("controls")
		"controls", "video":
			open("settings")
		"network":
			online.back()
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
	sound.beep(810, 0.065)
	var row: String = rows[cursor]
	if page == "network":
		online.activate(row)
		return
	match row:
		"联机大厅":
			online.menu("address")
		"自由训练":
			open("practice")
		"进入训练场":
			practice_mark = practice_gate * tracks[practice_route].length_m / 4
			start()
		"驾驶学院", "返回学院":
			if lesson >= Academy.CAREER:
				lesson = Academy.EXAM + mini(2, cfg.career)
			open("school")
		"车手生涯":
			lesson = Academy.CAREER + mini(2, cfg.career)
			start()
		"开始挑战", "下一课", "重试":
			if row == "下一课":
				lesson += 1
			start()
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
		"操作设置", "返回操作设置":
			open("controls")
		"键盘改键":
			binding_page = 0
			open("bindings")
		"下一页", "上一页":
			binding_page = 1 - binding_page
			open("bindings")
		"还原键位":
			cfg.bindings = Controls.DEFAULTS.duplicate()
			controls.configure(cfg.bindings)
			profile.save()
			notice = "已恢复默认键位"
			notice_time = 2
		"画面设置":
			open("video")
		"系统设置", "返回设置":
			open("settings")
		"继续比赛":
			open("drive")
		"驾驶调校":
			tune_return = page
			open("tune")
		"恢复默认":
			reset_tune()
			profile.save()
		"完成", "取消":
			back()
		"确认退赛":
			if race.mode == Session.PRACTICE:
				open("practice")
				return
			if online.client:
				online.disconnect_game()
				return
			if lesson >= Academy.CAREER:
				lesson = 0
			open("school" if course else "home")
		"返回大厅":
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
	if not server and what == NOTIFICATION_APPLICATION_FOCUS_OUT and page == "drive":
		open("pause")


func _input(e):
	if e is InputEventMouseMotion:
		hud.mouse_mode = true
		hud.pointer = e.position
		return
	if e is InputEventKey and e.pressed:
		controls.pad = false
	elif (
		(e is InputEventJoypadButton and e.pressed)
		or (e is InputEventJoypadMotion and absf(e.axis_value) > 0.3)
	):
		controls.pad = true
	if controls.waiting >= 0:
		if (
			(e is InputEventJoypadButton and e.button_index == JOY_BUTTON_B)
			or (e is InputEventKey and e.keycode == KEY_ESCAPE)
		):
			controls.waiting = -1
		elif e is InputEventKey and e.pressed and not e.echo:
			notice = controls.bind(e.keycode)
			notice_time = 2 if notice else 0
			if not notice:
				cfg.bindings = controls.keys.duplicate()
				profile.save()
		return
	if online.field.has_focus() and e is InputEventKey:
		if e.keycode == KEY_ESCAPE:
			online.field.release_focus()
		return
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		for i in mini(hud.buttons.size(), rows.size()):
			var rect: Rect2 = hud.buttons[i]
			if rect.has_point(e.position):
				cursor = i
				if value(rows[i]) and e.position.x < rect.end.x - 112:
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
	hud.mouse_mode = false
	if key == KEY_ESCAPE:
		back()
	elif key == KEY_M or key == KEY_F11:
		adjust("静音" if key == KEY_M else "全屏", 1)
	elif key == KEY_F1 and not online.client and not course and page in ["drive", "pause", "home", "tune"]:
		if page == "tune":
			back()
		else:
			tune_return = page
			open("tune")
	elif key == KEY_R and not online.client and page in ["drive", "result", "pause", "report"]:
		start()
	elif page == "drive":
		if countdown > 0:
			return
		var me := race.drivers[online.client.slot if online.client else 0]
		if me.finish:
			if key in [KEY_LEFT, KEY_RIGHT]:
				next_camera(1 if key == KEY_RIGHT else -1)
		elif key == KEY_F2 and race.mode == Session.PRACTICE:
			practice_mark = fposmod(me.car.distance, world.track.length_m)
			race.speak("训练起点已记录，R 重跑")
		elif e.is_action_pressed("reset"):
			if online.client:
				online.client.send(1, ["reset", online.client.serial])
				return
			me.recover(world.track)
			cam_angle = me.car.travel
		elif race.items and (e.is_action_pressed("item") or e.is_action_pressed("boost")):
			if online.client:
				online.client.send(1, ["use", online.client.serial])
				return
			var uses := race.uses
			race.use_item(me)
			if race.uses > uses:
				feedback("道具")
		elif e.is_action_pressed("swap"):
			if online.client:
				online.client.send(1, ["swap", online.client.serial])
			else:
				me.inventory.reverse()
	elif rows:
		if key in [KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT]:
			hud.focus_button()
			if page == "home":
				if key in [KEY_LEFT, KEY_RIGHT]:
					if cursor:
						cursor = (
							1 + (cursor - 1) / 3 * 3 + posmod(cursor - 1 + (1 if key == KEY_RIGHT else -1), 3)
						)
				elif key == KEY_UP:
					cursor = 7 if not cursor else maxi(0, cursor - 3)
				else:
					cursor = 1 if not cursor else (0 if cursor >= 7 else cursor + 3)
				sound.beep(680, 0.045)
				return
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
					reset_tune()
					profile.save()


func next_camera(dir: int):
	for i in race.drivers.size():
		watch = posmod(watch + dir, race.drivers.size())
		if not race.drivers[watch].finish:
			break
	cam_angle = race.drivers[watch].car.travel


func feedback(event: String):
	flash = event
	flash_time = 0.45
	sound.driving_event(event)
	if cfg.rumble and controls.pad and event in ["碰撞", "落地", "氮气"]:
		Input.start_joy_vibration(0, 0.35, 0.65 if event == "碰撞" else 0.2, 0.16)


func _exit_tree():
	if server:
		server.close()


func _physics_process(dt):
	if server:
		server.tick(dt)
		return
	if page != "drive":
		return
	var brake := Input.is_action_pressed("brake")
	var pedal := Input.is_action_pressed("gas")
	var me := race.drivers[0]
	if countdown > 0:
		if online.client:
			return
		var before := ceili(countdown)
		if pedal and not gas_last and countdown < 0.32:
			start_boost = true
		gas_last = pedal
		countdown -= dt
		if countdown <= 0:
			sound.beep(940, 0.25)
			if not course:
				cfg.starts += 1
				profile.save()
			if pedal and start_boost:
				me.car.mini = 0.65
		elif ceili(countdown) != before:
			sound.beep(470)
		return
	var turn := controls.steering(cfg.sensitivity)
	var shift := Input.is_action_pressed("drift")
	var nitro := Input.is_action_pressed("boost")
	if online.client:
		race.message_time -= dt
		online.drive(dt, turn, pedal or (cfg.auto and not brake), brake, shift, nitro)
		return
	flash_time -= dt
	var m := me.car
	var wall := m.wall
	var air := m.airborne
	var boost := m.nitro
	var mini_before := m.mini
	var alert := me.alert
	var finished := me.finish
	var gates := me.gates
	var tanks := me.car.tanks
	var inventory := me.inventory.size()
	race.tick(dt, turn, pedal or (cfg.auto and not brake), brake, shift, nitro)
	if me.finish and not finished:
		feedback("冲线")
	elif me.alert > 0 and alert <= 0:
		feedback("来袭")
	elif m.wall and not wall:
		feedback("碰撞")
	elif air and not m.airborne:
		feedback("落地")
	elif m.nitro and not boost:
		feedback("氮气")
	elif m.mini and not mini_before:
		feedback("小喷")
	if me.gates > gates and me.gates % 4 == 0:
		if race.mode != Session.PRACTICE and me.gates == 4 * (race.goal - 1):
			race.speak("最后一圈")
			sound.beep(1350, 0.42)
		else:
			sound.beep(1040, 0.32)
	elif me.car.tanks > tanks or me.inventory.size() > inventory:
		sound.beep(850)
	if course:
		course.update(race, brake)
		if race.done:
			profile.record_course(course, me.finish)
			open("report")
			sound.beep(1280 if course.grade else 330, 0.35)
		elif race.drivers[watch].finish:
			next_camera(1)
		return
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
		var angle := orbit * 0.44 if page == "garage" else 2.28 + sin(orbit * 0.52) * 0.32
		camera.fov = 48
		var center := Vector3(0, 0.46, 9)
		camera.position = center + Vector3(sin(angle) * 6.6, 2.1, cos(angle) * 6.6)
		camera.look_at(center + Vector3(-cos(angle), 0, sin(angle)) * 1.98)
		sound.update(0, false, false)
	else:
		var m := race.drivers[watch].car
		var active := page == "drive" and countdown <= 0
		world.sync(race, active, ghost, dt if active else 0.0)
		if online.client:
			online.smooth()
		var speed_ratio := absf(m.speed) / 45
		cam_angle = lerp_angle(cam_angle, m.travel + m.slip * 0.18, 1 - exp(-dt * 12))
		var ahead := Vector3.FORWARD.rotated(Vector3.UP, -cam_angle)
		if Input.is_action_pressed("rear"):
			ahead = -ahead
		var center: Vector3 = world.karts[watch].position
		var slope: float = world.track.grade(m.distance) * ahead.dot(Vector3(m.forward().x, 0, m.forward().y))
		ahead.y = slope * 0.7
		camera.position = center - ahead * (7.55 + speed_ratio * 0.4) + Vector3.UP * 3.98
		for kart in world.karts:
			if kart.name_tag:
				var distance := camera.position.distance_to(kart.position)
				kart.name_tag.pixel_size = minf(0.011, distance * 0.00081)
				kart.name_tag.visible = distance > 2.6
		camera.look_at(center + ahead * 5.85 + Vector3.UP * 0.50)
		camera.fov = lerpf(
			camera.fov, 58 + speed_ratio * 6 + (6 if cfg.fx and (m.nitro or m.mini) else 0), 1 - exp(-dt * 6)
		)
		sound.update(speed_ratio, m.drift != 0, active)
	hud.queue_redraw()


func invalidate_trial():
	if race and race.mode == Session.TRIAL and not race.done:
		race.ranked = false
		race.comparison = []
		if ghost.size():
			world.karts.back().visible = false
			ghost.clear()


func reset_tune():
	if cfg.tune != Motor.DEFAULTS:
		invalidate_trial()
		cfg.tune.assign(Motor.DEFAULTS)
