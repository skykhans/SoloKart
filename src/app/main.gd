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
var drill := Academy.Drill.FREE
var drill_hits := 0
var air_sprayed := false
const Circuit = preload("res://src/track/circuit.gd")
const Session = preload("res://src/race/session.gd")
const Scenery = preload("res://src/track/world.gd")
const DriverRig = Scenery.KartView.DriverRig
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
const QUALITY := ["流畅", "标准", "精细"]
const AUTO_QUALITY := 3
var quality := 1
var sample_time := 0.0
var sample_frames := 0
var stable_windows := 0
const FLAGS := {
	"垂直同步": "vsync",
	"手柄震动": "rumble",
	"个人幽灵": "ghost",
	"全屏": "fullscreen",
	"静音": "mute",
	"动态阴影": "shadows",
	"加速视野": "fx",
	"自动油门": "auto",
	"反向赛道": "reverse",
	"色觉辅助": "colorblind",
	"漂移角度": "angle_hud",
	"连续喷射": "streak_hud",
	"镜头抖动": "cam_shake"
}
const Server = preload("res://src/net/server.gd")
var server: Server
const OnlineType = preload("res://src/net/online.gd")
var online: OnlineType
const Account = preload("res://src/net/account.gd")
var account: Account
var profile := Profile.new()
var recordings := preload("res://src/data/recordings.gd").new()
var cfg := profile.data
var tracks := {}
var pending_courses: Array[Vector2i] = []
var instance_lock: PacketPeerUDP
var preview_key := ""
var preview_distance := 0.0
const INTRO_END := 0.9
var race: Session
var world: Scenery
var camera: Camera3D
var showroom := preload("res://src/visual/showroom.gd").new()
var fill_light: OmniLight3D
const HudType = preload("res://src/ui/hud.gd")
var hud: HudType
var nick_field: LineEdit
const SoundType = preload("res://src/audio/race_audio.gd")
var sound: SoundType
var page := "home"
var background := false
var cursor := 0
var rows := []
var tune_return := "home"
const PARENT := {
	"setup": "home", "garage": "home", "guide": "home", "settings": "home", "school": "home",
	"profile": "home", "quit": "home", "network": "home", "practice": "school", "report": "school",
	"video": "settings", "audio": "settings", "controls": "settings", "display": "settings",
	"bindings": "controls", "nickname": "profile", "library": "profile", "account": "profile",
	"erase_recording": "library", "leave": "pause"
}
var menu_focus := {}
var model_sel := 0
var flame_sel := 0
var paint := 0
var driver_sel := 0
var helmet_sel := 0
var ghost := PackedVector4Array()
const Ceremony = preload("res://src/race/ceremony.gd")
var ceremony: Ceremony
var intro := false
var countdown := 0.0
var watch := 0
var cam_angle := 0.0
var bend_look := 0.0
var boost_kick := 0.0
var replay_offset := 0.0
var orbit := 0.0
var menu_fade: Tween
var flash := ""
var flash_time := 0.0
var notice := ""
var notice_time := 0.0
var waiting_to_quit := false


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
			print("SOLOKART SERVER READY ENet ", bind_ip, ":", Server.PORT)
		return
	get_tree().auto_accept_quit = false
	online = OnlineType.new()
	camera = Camera3D.new()
	hud = HudType.new()
	sound = SoundType.new()
	configure_instance(args)
	controls.configure(cfg.bindings, cfg.pad_bindings)
	paint = cfg.paint
	camera.far = 720
	add_child(camera)
	add_child(showroom)
	fill_light = OmniLight3D.new()
	fill_light.light_color = Color("fff0dc")
	fill_light.light_energy = 0.52
	fill_light.omni_range = 8.0
	fill_light.omni_attenuation = 0.7
	fill_light.position = Vector3(1.2, 0.6, -2.2)
	camera.add_child(fill_light)
	add_child(sound)
	add_child(hud)
	add_child(online)
	account = Account.new()
	add_child(account)
	nick_field = LineEdit.new()
	nick_field.max_length = 16
	nick_field.placeholder_text = "输入车手昵称"
	hud.style_input(nick_field, 18)
	nick_field.visible = false
	nick_field.text_submitted.connect(func(_text): nick_field.release_focus())
	hud.add_child(nick_field)
	settings()
	open("account")
	if DisplayServer.get_name() != "headless":
		DriverRig.warm_models()
	if "--offline" in args:
		account.activate("单机试玩")


func apply_volume():
	AudioServer.set_bus_mute(0, cfg.mute or cfg.volume == 0)
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(0.01, cfg.volume / 10.0)))


func settings():
	apply_volume()
	if DisplayServer.get_name() != "headless":
		var mode := Window.MODE_FULLSCREEN if cfg.fullscreen else Window.MODE_WINDOWED
		if get_window().mode != mode:
			get_window().mode = mode
		var vsync := DisplayServer.VSYNC_ENABLED if cfg.vsync else DisplayServer.VSYNC_DISABLED
		if DisplayServer.window_get_vsync_mode() != vsync:
			DisplayServer.window_set_vsync_mode(vsync)
		if not cfg.fullscreen and get_window().size != SIZES[cfg.resolution]:
			get_window().size = SIZES[cfg.resolution]
			get_window().move_to_center()
	update_frame_limit()
	if cfg.quality != AUTO_QUALITY:
		quality = cfg.quality
	apply_quality()


func apply_quality():
	get_viewport().msaa_3d = Viewport.MSAA_4X if quality == 2 else Viewport.MSAA_DISABLED
	get_viewport().scaling_3d_scale = 0.75 if quality == 0 else 1.0
	if world:
		world.set_shadows(quality if cfg.shadows else -1)


func sample_quality(dt: float):
	sample_time += dt
	sample_frames += 1
	if sample_time < 3.0:
		return
	var fps := sample_frames / sample_time
	sample_time = 0
	sample_frames = 0
	stable_windows = stable_windows + 1 if fps >= 58 else 0
	if fps < 48 and quality > 0:
		quality -= 1
	elif stable_windows >= 4 and quality < 2:
		quality += 1
		stable_windows = 0
	else:
		return
	apply_quality()


func update_frame_limit():
	sample_time = 0
	sample_frames = 0
	stable_windows = 0
	var limit: int = FPS[cfg.fps] if page in ["drive", "replay"] else 60
	Engine.max_fps = 15 if background else limit


func configure_instance(args: PackedStringArray):
	for arg in args:
		if arg.begins_with("--instance="):
			var tag := arg.trim_prefix("--instance=").validate_filename()
			if not tag.is_empty():
				profile.path = "user://practice_%s.cfg" % tag
			return
	if DisplayServer.get_name() == "headless":
		return
	instance_lock = PacketPeerUDP.new()
	for slot in 16:
		if instance_lock.bind(29500 + slot, "127.0.0.1") == OK:
			if slot > 0:
				profile.path = "user://practice_%d.cfg" % slot
			return


func get_track(index: int, rev := false):
	var slot := Vector2i(index, int(rev))
	if not tracks.has(slot):
		tracks[slot] = Circuit.new(index, rev)
	return tracks[slot]


func warm_courses():
	var key := pending_courses[0]
	if not tracks.has(key):
		get_track(key.x, bool(key.y))
	elif world.prepare_road(tracks[key], true).surface:
		pending_courses.pop_front()


func load_course(index: int, rev := false):
	if world and world.track.index == index and world.track.reversed == rev:
		return
	preview_key = ""
	if world:
		world.free()
	world = Scenery.new()
	add_child(world)
	world.build(get_track(index, rev))
	world.set_shadows(quality if cfg.shadows else -1)
	# Prioritize both neighboring tracks, then the reverse layout of this one.
	pending_courses.clear()
	for offset in [1, -1, 0, 2, -2, 3]:
		var key := Vector2i(posmod(index + offset, Circuit.NAMES.size()), int(not rev if offset == 0 else rev))
		if not Scenery.roads.has(key) or not Scenery.roads[key].surface:
			pending_courses.append(key)


func garage_cost() -> int:
	var cost: int = 0 if paint in cfg.owned else Profile.PRICES[paint]
	if driver_sel not in cfg.owned_drivers:
		cost += Profile.DRIVER_PRICES[driver_sel]
	if helmet_sel not in cfg.owned_helmets:
		cost += Profile.HELMET_PRICES[helmet_sel]
	return cost


func preview():
	if page in ["setup", "practice"]:
		var cup: bool = cfg.mode == Session.CUP
		if page == "practice":
			load_course(training_route())
			preview_distance = training_start()
		else:
			var route: int = cfg.cup.route if cfg.cup else 0
			load_course(route if cup else cfg.route, cfg.reverse and not cup)
			preview_distance = world.track.bends[0].x - 65.0
		world.clear_grid()
		preview_key = ""
		return
	var rev: bool = cfg.reverse and cfg.mode != Session.CUP
	load_course(cfg.route, rev)
	var d_idx: int = driver_sel if page == "garage" else cfg.driver
	var h_idx: int = helmet_sel if page == "garage" else cfg.helmet
	var model: int = model_sel if page == "garage" else cfg.model
	var key := "%d_%d_%d_%d_%d_%d" % [cfg.route, int(rev), paint, model, h_idx, d_idx]
	key += "_seated" if page == "garage" else "_standing"
	if key == preview_key and world.karts.size() == 1:
		return
	preview_key = key
	world.clear_grid()
	world.build_car(Session.COLORS[paint], model, h_idx, "", false, d_idx)
	world.karts[0].position = showroom.CENTER
	showroom.pulse = 0.0 if cfg.fx else 1.0
	world.karts[0].set_flame(flame_sel if page == "garage" else cfg.flame)


func open(next: String):
	if next != "account" and not account.can_play():
		return
	if page == "account" and next != page:
		account.hide_fields()
	if ceremony:
		end_ceremony()
	if menu_fade and menu_fade.is_valid():
		menu_fade.kill()
	hud.modulate.a = 1.0
	if page != next and next not in ["drive", "pause", "leave", "replay"]:
		menu_fade = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		menu_fade.tween_property(hud, "modulate:a", 1.0, 0.18).from(0.28)
	var previous := page
	if rows and (PARENT.get(next) == page or next == "tune"):
		menu_focus[page] = rows[cursor]
	page = next
	if page == "drive":
		bend_look = 0
		boost_kick = 0
	if page == "replay":
		replay_offset = 0
	update_frame_limit()
	hud.focus_until = 0
	nick_field.visible = page in ["onboard", "nickname"]
	if nick_field.visible:
		nick_field.text = cfg.nickname
	else:
		nick_field.release_focus()
	if page != "network" and online.field.visible:
		online.field.visible = false
		online.field.release_focus()
	hud.buttons.clear()
	if page != "drive":
		sound.silence()
	if page not in ["drive", "pause", "leave"]:
		sound.soundtrack(page == "replay", cfg.music)
	cursor = 0
	notice_time = 0
	hud.reward_time = 0
	if world and world.precipitation and page not in ["drive", "replay", "pause"]:
		world.precipitation.hide()
	if page in ["home", "school", "practice", "setup", "onboard", "library"]:
		course = null
		race = null
		ghost.clear()
		paint = cfg.paint
		driver_sel = cfg.driver
		helmet_sel = cfg.helmet
		preview()
		world.weather(0, quality)
	if page == "school" and lesson >= Academy.CAREER:
		lesson = Academy.EXAM + mini(2, cfg.career)
	if page == "garage" and previous != "buy":
		orbit = 5.7
		model_sel = cfg.model
		flame_sel = cfg.flame
		paint = cfg.paint
		driver_sel = cfg.driver
		helmet_sel = cfg.helmet
		preview()
	refresh()
	if PARENT.get(previous) == page or previous == "tune" and page == tune_return:
		cursor = maxi(0, rows.find(menu_focus.get(page, "")))
	hud.layout()


func refresh():
	match page:
		"home":
			rows = ["快速开赛", "赛事设置", "联机大厅", "驾驶学院", "车库与涂装", "驾驶调校", "车手档案", "操作指南", "系统设置", "退出游戏"]
			if account.offline:
				rows[2] = "联机登录"
		"school":
			rows = ["选择课程", "开始挑战", "自由训练", "车手生涯", "返回大厅"]
		"practice":
			rows = ["训练目标"]
			if drill != Academy.Drill.JUMP:
				rows.append_array(["训练赛道", "起始区段", "初始速度"])
			rows.append_array(["进入训练场", "返回学院"])
		"report":
			rows = ["重试", "返回学院"]
			if course.grade and lesson + 1 < Academy.LESSONS.size() and lesson + 1 != Academy.CAREER:
				rows.push_front("下一课")
		"setup":
			rows = ["比赛模式"]
			if cfg.mode != Session.CUP:
				rows.append("赛道")
				rows.append("反向赛道")
			if cfg.mode != Session.CUP or not cfg.cup:
				rows.append("比赛圈数")
				if cfg.mode != Session.TRIAL:
					rows.append("对手难度")
			if cfg.mode < 4:
				rows.append("参赛车辆")
			if cfg.mode == Session.TRIAL:
				rows.append("个人幽灵")
			rows.append_array(["开始比赛", "返回大厅"])
		"nickname":
			rows = ["车手昵称", "保存昵称", "取消编辑"]
		"onboard":
			rows = ["车手昵称", "选择车手", "初始赛车", "完成创建", "跳过引导"]
		"garage":
			rows = ["赛车", "涂装", "氮气尾焰", "车手", "冠饰", "保存并装备" if garage_cost() == 0 else "购买并装备", "返回大厅"]
		"buy":
			rows = ["取消", "确认购买"]
		"settings":
			rows = ["画面设置", "声音设置", "操作设置", "显示辅助", "返回大厅"]
		"audio":
			rows = ["音量", "音乐", "静音", "返回设置"]
		"controls":
			rows = ["按键设置", "自动油门", "手柄灵敏度", "摇杆死区", "手柄震动", "还原键位", "返回设置"]
		"bindings":
			rows = (
				Controls.LABELS.slice(binding_page * 5, binding_page * 5 + 5)
				+ ["下一页" if binding_page == 0 else "上一页", "返回操作设置"]
			)
		"video":
			rows = ["全屏", "窗口分辨率", "画质", "动态阴影", "垂直同步", "帧率上限", "返回设置"]
		"display":
			rows = ["加速视野", "镜头抖动", "色觉辅助", "漂移角度", "连续喷射", "界面缩放", "返回设置"]
		"profile":
			profile.refresh_quests()
			rows = ["账号与云存档", "车手头像", "编辑昵称", "领取任务奖励", "联机录像", "新手引导", "返回大厅"]
			if account.offline:
				rows[0] = "联机登录"
				rows.erase("联机录像")
		"library":
			recordings.refresh(self)
			rows = ["返回车手档案"]
			if recordings.files.size():
				rows = ["选择录像", "播放录像", "删除录像", "返回车手档案"]
		"erase_recording":
			rows = ["取消删除", "确认删除"]
		"account":
			account.menu()
		"guide":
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
			if race.replay and race.replay.frames.size() > 1:
				rows.insert(rows.size() - 1, "观看回放")
				var replay := race.replay
				replay.set_clips(race.drivers[0].stats.highlights(replay.times[0], replay.duration()))
				if replay.clips:
					rows.insert(rows.size() - 1, "精彩集锦")
		_:
			rows = []


func value(row: String) -> String:
	if row == "选择录像":
		return "%d / %d" % [recordings.index + 1, recordings.files.size()]
	if row == "车手头像":
		return ["连环佩", "山水册", "金凤杯", "飞羽赛车", "巧匠", "凌云", "金翎卷", "青玉轮", "云门"][cfg.avatar - 1]
	if row == "氮气尾焰":
		return Profile.FLAMES[flame_sel]
	if row in Controls.LABELS:
		var index := Controls.LABELS.find(row)
		return "请按新键" if index == controls.waiting else controls.label(index)
	if row == "手柄灵敏度":
		return "%d%%" % (cfg.sensitivity * 10)
	if row == "摇杆死区":
		return "%d%%" % cfg.deadzone
	if row == "界面缩放":
		return "%d%%" % (cfg.ui_scale * 10)
	if row == "榜单类型":
		return online.board_title()
	if row == "匹配玩法":
		return Session.MODES[online.quick_mode]
	if row == "选择联系人":
		return online.contact() if online.contact() else "暂无联系人"
	if page == "network" and row == "选择车手":
		return online.selected()
	match row:
		"训练目标":
			return Academy.DRILLS[drill]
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
		"赛车", "初始赛车":
			return Motor.MODELS[model_sel if page == "garage" else cfg.model].title
		"车手":
			return Profile.DRIVERS[driver_sel if page == "garage" else cfg.driver]
		"选择车手":
			return Profile.DRIVERS[cfg.driver]
		"车手昵称":
			return ""
		"涂装":
			return Profile.PAINTS[paint]
		"冠饰":
			return ["青玉簪", "鎏金冠"][helmet_sel if page == "garage" else cfg.helmet]
		"画质":
			return "自动 · " + QUALITY[quality] if cfg.quality == AUTO_QUALITY else QUALITY[cfg.quality]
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
	hud.queue_redraw()
	if row == "选择录像":
		recordings.index = posmod(recordings.index + dir, recordings.files.size())
		return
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
	if page == "network" and row == "选择车手":
		online.target += dir
		return
	match row:
		"训练目标":
			drill = posmod(drill + dir, Academy.DRILLS.size()) as Academy.Drill
			refresh()
			preview()
			return
		"训练赛道":
			practice_route = posmod(practice_route + dir, Circuit.NAMES.size())
			preview()
			return
		"起始区段":
			practice_gate = posmod(practice_gate + dir, 4)
			preview()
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
			preview()
		"赛道":
			cfg.route = posmod(cfg.route + dir, Circuit.NAMES.size())
			preview()
		"比赛圈数":
			cfg.laps = 1 + posmod(cfg.laps - 1 + dir, 5)
		"对手难度":
			cfg.level = posmod(cfg.level + dir, 3)
		"参赛车辆":
			var step := 2 if cfg.mode in [2, 3] else 1
			cfg.count = 2 + posmod(cfg.count - 2 + step * dir, 6 + step)
		"赛车":
			model_sel = posmod(model_sel + dir, Motor.MODELS.size())
		"初始赛车":
			cfg.model = posmod(cfg.model + dir, Motor.MODELS.size())
		"车手":
			driver_sel = posmod(driver_sel + dir, Profile.DRIVERS.size())
		"选择车手":
			var choices: Array = cfg.owned_drivers
			cfg.driver = choices[posmod(choices.find(cfg.driver) + dir, choices.size())]
		"车手头像":
			cfg.avatar = 1 + posmod(cfg.avatar - 1 + dir, 9)
		"氮气尾焰":
			flame_sel = posmod(flame_sel + dir, Profile.FLAMES.size())
			world.karts[0].set_flame(flame_sel)
			return
		"冠饰":
			helmet_sel = 1 - helmet_sel
		"涂装":
			paint = posmod(paint + dir, Profile.PAINTS.size())
		"手柄灵敏度":
			cfg.sensitivity = clampi(cfg.sensitivity + dir, 5, 15)
		"摇杆死区":
			cfg.deadzone = clampi(cfg.deadzone + dir * 2, 0, 30)
		"界面缩放":
			cfg.ui_scale = clampi(cfg.ui_scale + dir, 8, 12)
			hud.layout()
		"画质":
			cfg.quality = posmod(cfg.quality + dir, 4)
			if cfg.quality == AUTO_QUALITY:
				quality = 1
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
	if page in ["garage", "onboard"] and row in ["赛车", "初始赛车", "车手", "选择车手", "冠饰", "涂装"]:
		refresh()
		preview()
		if page == "garage":
			return
	elif page == "setup" and row == "反向赛道":
		preview()
	if row in ["音量", "静音"]:
		apply_volume()
	elif row in ["全屏", "动态阴影", "画质", "垂直同步", "窗口分辨率", "帧率上限"]:
		settings()
	profile.save(row in ["初始赛车", "选择车手", "车手头像"])


func start_ceremony(client = null):
	ceremony = Ceremony.new()
	ceremony.build(self, client)
	if not ceremony.places:
		end_ceremony()


func end_ceremony():
	ceremony.dismiss()
	ceremony.free()
	ceremony = null
	camera.fov = 58
	if page == "network":
		preview()


func training_route() -> int:
	return 2 if drill == Academy.Drill.JUMP else practice_route


func training_start() -> float:
	var track = get_track(training_route())
	return track.lip - 32.0 if drill == Academy.Drill.JUMP else practice_gate * track.length_m / 4


func start():
	if not account.can_play():
		return
	if ceremony:
		end_ceremony()
	if page == "practice" or (race and race.mode == Session.PRACTICE):
		drill_hits = 0
		air_sprayed = false
		load_course(training_route())
		race = Session.new(world.track, Session.PRACTICE, 1, 0, 1, cfg.model, cfg.tune)
		var driver := race.drivers[0]
		driver.gates = floori(practice_mark * 4 / world.track.length_m + 0.000001)
		race.partial_lap = practice_mark > 0
		driver.car.distance = practice_mark
		driver.car.recover(world.track)
		driver.car.speed = 35.0 if drill == Academy.Drill.JUMP else practice_speed / 3.6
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
		load_course(cfg.route, cfg.reverse and cfg.mode != Session.CUP)
		race = Session.new(
			world.track,
			cfg.mode,
			cfg.laps,
			cfg.level,
			8 if cfg.mode == Session.CUP else cfg.count,
			cfg.model,
			cfg.tune
		)
		race.replay = Session.Replay.new()
		race.replay.capture(race)
	race.drivers[0].car.automatic = cfg.auto and not (race.mode == Session.PRACTICE and drill)
	race.comparison = profile.cfg.get_value("splits", profile.key(), []) if race.mode == Session.TRIAL else []
	ghost = profile.ghost() if race.mode == Session.TRIAL else PackedVector4Array()
	preview_key = ""
	world.prepare_grid(race, [profile.outfit()], not ghost.is_empty(), [], 0, [cfg.flame])
	world.sync(race, false, ghost, 0)
	cam_angle = race.drivers[0].car.travel
	countdown = 0.0 if race.mode == Session.PRACTICE else 3.0
	intro = not course and countdown > 0
	watch = 0
	flash_time = 0
	open("drive")
	sound.beep(470)


func back():
	match page:
		"account":
			if account.token and not account.request and not account.recovery_code:
				open("profile")
			elif account.recovering:
				account.activate("返回登录")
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
		"replay":
			if online.client:
				online.menu("podium")
				preview()
			elif race.replay.labels:
				open("library")
			else:
				open("result")
		"buy":
			open("garage")
			cursor = rows.find("购买并装备")
		_:
			open(PARENT.get(page, "home"))


func activate():
	sound.beep(810, 0.065)
	var row: String = rows[cursor]
	if page == "account":
		account.activate(row)
		return
	if page == "network":
		online.activate(row)
		return
	match row:
		"联机登录":
			account.sign_out()
		"账号与云存档":
			open("account")
		"联机大厅":
			online.enter()
		"自由训练":
			open("practice")
		"进入训练场":
			practice_mark = training_start()
			start()
		"驾驶学院", "返回学院":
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
		"观看回放", "精彩集锦":
			race.replay.begin(row == "精彩集锦")
			world.marks.visible_instance_count = 0
			watch = 0
			open("replay")
		"赛事设置":
			open("setup")
		"车库与涂装":
			open("garage")
		"操作指南":
			open("guide")
		"编辑昵称":
			open("nickname")
			nick_field.grab_focus()
		"保存昵称", "取消编辑":
			if row == "保存昵称" and nick_field.text.strip_edges():
				cfg.nickname = nick_field.text.strip_edges()
				profile.save()
			open("profile")
		"新手引导":
			open("onboard")
		"完成创建", "跳过引导":
			var typed := nick_field.text.strip_edges()
			if row == "完成创建" and not typed.is_empty():
				cfg.nickname = typed
			cfg.onboarded = true
			profile.save()
			open("home")
		"车手昵称":
			nick_field.grab_focus()
		"联机录像", "取消删除":
			open("library")
		"播放录像":
			if not recordings.play(self):
				notice = "录像损坏或版本不兼容"
				notice_time = 3
		"删除录像":
			open("erase_recording")
		"确认删除":
			var err := recordings.erase()
			open("library")
			notice = "录像已删除" if err == OK else "删除录像失败"
			notice_time = 2
		"车手档案", "返回车手档案":
			open("profile")
		"操作设置", "返回操作设置":
			open("controls")
		"按键设置":
			binding_page = 0
			open("bindings")
		"下一页", "上一页":
			binding_page = 1 - binding_page
			open("bindings")
		"还原键位":
			cfg.bindings = Controls.DEFAULTS.duplicate()
			cfg.pad_bindings = Controls.PAD.duplicate()
			controls.configure(cfg.bindings, cfg.pad_bindings)
			profile.save(false)
			notice = "已恢复默认键位"
			notice_time = 2
		"声音设置":
			open("audio")
		"画面设置":
			open("video")
		"显示辅助":
			open("display")
		"系统设置", "返回设置":
			open("settings")
		"继续比赛":
			open("drive")
		"驾驶调校":
			tune_return = page
			open("tune")
		"恢复默认":
			reset_tune()
			profile.save(false)
		"完成", "取消":
			back()
		"确认退赛":
			if race.mode == Session.PRACTICE:
				open("practice")
				return
			if online.client:
				online.disconnect_game()
				return
			open("school" if course else "home")
		"返回大厅":
			open("home")
		"退出本局":
			open("leave")
		"退出游戏":
			open("quit")
		"确认退出", "重试同步并退出":
			request_quit()
		"放弃同步并退出":
			get_tree().quit()
		"领取任务奖励":
			var reward := profile.claim_quests()
			if reward > 0:
				hud.reward_time = 1.4
			notice = "已领取 %d 金币" % reward if reward > 0 else "暂无可领取的每日任务奖励"
			notice_time = 2.0
		"购买并装备":
			if cfg.coins >= garage_cost():
				open("buy")
			else:
				notice = "金币不足，完成对战或每日任务可获得金币"
				notice_time = 2
		"确认购买", "保存并装备":
			if row == "确认购买":
				cfg.coins -= garage_cost()
				if paint not in cfg.owned:
					cfg.owned.append(paint)
				if driver_sel not in cfg.owned_drivers:
					cfg.owned_drivers.append(driver_sel)
				if helmet_sel not in cfg.owned_helmets:
					cfg.owned_helmets.append(helmet_sel)
			cfg.model = model_sel
			cfg.flame = flame_sel
			cfg.paint = paint
			cfg.driver = driver_sel
			cfg.helmet = helmet_sel
			profile.save()
			open("garage")
			cursor = rows.find("保存并装备")
			if row == "确认购买":
				hud.reward_time = 1.4
			notice = "新装扮已解锁并装备" if row == "确认购买" else "搭配已装备"
			notice_time = 1.6
		_:
			adjust(row, 1)


func request_quit():
	if waiting_to_quit:
		return
	waiting_to_quit = true
	hud.queue_redraw()
	if await account.flush_before_exit():
		get_tree().quit()
		return
	waiting_to_quit = false
	hud.queue_redraw()
	if account.dirty:
		if page == "home":
			open("quit")
		notice = "云存档未同步，请重试或返回大厅处理"
		notice_time = 5
		if page == "quit":
			rows = ["取消", "重试同步并退出", "放弃同步并退出"]
			cursor = 0


func _notification(what):
	if what == NOTIFICATION_WM_CLOSE_REQUEST and account:
		request_quit()
		return
	if server or what not in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_FOCUS_IN]:
		return
	background = what == NOTIFICATION_APPLICATION_FOCUS_OUT
	if background and page == "drive":
		open("pause")
	else:
		update_frame_limit()


func _input(e):
	if waiting_to_quit:
		return
	if e.is_pressed():
		hud.queue_redraw()
	var cancel: bool = e.is_pressed() and (
		(e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_RIGHT)
		or (e is InputEventJoypadButton and e.button_index == JOY_BUTTON_B)
		or (e is InputEventKey and e.keycode == KEY_ESCAPE and not e.echo)
	)
	var field := get_viewport().gui_get_focus_owner()
	if field is LineEdit:
		if cancel:
			field.release_focus()
			return
		if e is InputEventKey:
			if field == nick_field and e.pressed and e.keycode in [KEY_DOWN, KEY_UP]:
				field.release_focus()
			else:
				return
	if ceremony or (page == "drive" and intro and countdown > INTRO_END):
		if (e is InputEventKey and e.pressed and not e.echo and e.keycode in [KEY_ENTER, KEY_SPACE, KEY_ESCAPE]) or (e is InputEventJoypadButton and e.pressed and e.button_index in [JOY_BUTTON_A, JOY_BUTTON_B]) or (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT):
			if ceremony:
				end_ceremony()
			else:
				intro = false
			return
	if e is InputEventMouseMotion:
		hud.move_pointer(hud.get_global_transform().affine_inverse() * e.position)
		return
	if e is InputEventKey and e.pressed:
		controls.pad = false
	elif (
		(e is InputEventJoypadButton and e.pressed)
		or (e is InputEventJoypadMotion and absf(e.axis_value) > 0.3)
	):
		if not controls.pad:
			hud.queue_redraw()
		controls.pad = true
		controls.pad_device = e.device
	if controls.waiting >= 0:
		if cancel:
			controls.waiting = -1
		elif e is InputEventKey and e.pressed and not e.echo:
			notice = controls.bind(e.keycode)
			notice_time = 2 if notice else 0
			if not notice:
				cfg.bindings = controls.keys.duplicate()
				profile.save(false)
		elif e is InputEventJoypadButton and e.pressed:
			notice = controls.bind_pad(e.button_index)
			notice_time = 2 if notice else 0
			if not notice:
				cfg.pad_bindings = controls.pad_buttons.duplicate()
				profile.save(false)
		return
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_RIGHT and rows:
		back()
		return
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		var local: Vector2 = hud.get_global_transform().affine_inverse() * e.position
		hud.move_pointer(local)
		if page == "home" and hud.COURSE_CARD.has_point(local):
			cursor = rows.find("赛事设置")
			open("setup")
			hud.mouse_mode = false
			if cfg.mode != Session.CUP:
				cursor = rows.find("赛道")
			return
		if page == "garage":
			for i in Profile.PAINTS.size():
				if local.distance_to(hud.paint_center(i)) <= 22:
					cursor = rows.find("涂装")
					adjust("涂装", i - paint)
					return
		for i in mini(hud.buttons.size(), rows.size()):
			var rect: Rect2 = hud.buttons[i]
			if rect.has_point(local):
				cursor = i
				if hud.has_arrows(rows[i], value(rows[i])) and absf(local.x - (rect.end.x - hud.LEFT_ARROW)) <= hud.ARROW_RADIUS:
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
	elif page == "account":
		if key in [KEY_UP, KEY_DOWN]:
			cursor = posmod(cursor + (1 if key == KEY_DOWN else -1), rows.size())
		elif key in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
			activate()
	elif key in [KEY_M, KEY_F11]:
		adjust("静音" if key == KEY_M else "全屏", 1)
	elif key == KEY_F1 and not online.client and not course and page in ["drive", "pause", "home", "tune"]:
		if page == "tune":
			back()
		else:
			tune_return = page
			open("tune")
	elif key == KEY_R and not online.client and page in ["drive", "result", "pause", "report"]:
		start()
	elif page == "replay":
		if key in [KEY_LEFT, KEY_RIGHT]:
			watch = posmod(watch + (1 if key == KEY_RIGHT else -1), race.drivers.size())
		elif key in [KEY_UP, KEY_DOWN]:
			race.replay.jump(1 if key == KEY_UP else -1)
		elif key in [KEY_SPACE, KEY_ENTER]:
			if race.replay.at_end():
				race.replay.begin(race.replay.clip_index >= 0)
			else:
				race.replay.paused = not race.replay.paused
	elif page == "drive":
		if countdown > 0:
			return
		var me := race.drivers[maxi(0, online.client.slot) if online.client else 0]
		if me.finish or (online.client and online.client.slot < 0):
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
		elif race.items and e.is_action_pressed("item"):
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
						var first := 1 + (cursor - 1) / 3 * 3
						var count := mini(3, rows.size() - first)
						cursor = first + posmod(cursor - first + (1 if key == KEY_RIGHT else -1), count)
				elif key == KEY_UP:
					cursor = 7 if not cursor else maxi(0, cursor - 3)
				else:
					cursor = 1 if not cursor else (0 if cursor + 3 >= rows.size() else cursor + 3)
				sound.beep(680, 0.045)
				return
		match key:
			KEY_UP, KEY_DOWN:
				cursor = posmod(cursor + (1 if key == KEY_DOWN else -1), rows.size())
				sound.beep(680, 0.045)
			KEY_LEFT, KEY_RIGHT:
				var row: String = rows[cursor]
				var val := value(row)
				if val in ["开", "关"]:
					if (key == KEY_RIGHT) != (val == "开"):
						adjust(row, 1)
				elif hud.has_arrows(row, val):
					adjust(row, 1 if key == KEY_RIGHT else -1)
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
				activate()
			KEY_BACKSPACE:
				if page == "tune":
					reset_tune()
					profile.save(false)


func next_camera(dir: int):
	for i in race.drivers.size():
		watch = posmod(watch + dir, race.drivers.size())
		if not race.drivers[watch].finish:
			break
	cam_angle = race.drivers[watch].car.travel
	bend_look = 0
	boost_kick = 0


func feedback(event: String):
	flash = event
	flash_time = 0.45
	sound.driving_event(event)
	if cfg.rumble and controls.pad and event in ["碰撞", "落地", "氮气"]:
		Input.start_joy_vibration(controls.pad_device, 0.35, 0.65 if event == "碰撞" else 0.2, 0.16)


func _exit_tree():
	if instance_lock:
		instance_lock.close()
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
			online.drive(dt, 0, pedal, brake, false, false)
			return
		var before := ceili(countdown)
		me.car.stage_start(countdown, dt, pedal, brake)
		countdown -= dt
		if countdown <= 0:
			sound.beep(940, 0.25)
			if not course:
				cfg.starts += 1
		elif ceili(countdown) != before:
			sound.beep(470)
		return
	var turn := controls.steering(cfg.sensitivity, cfg.deadzone)
	var shift := Input.is_action_pressed("drift")
	var nitro := not race.items and Input.is_action_pressed("boost")
	flash_time -= dt
	if online.client:
		race.message_time -= dt
		online.drive(dt, turn, pedal or (cfg.auto and not brake), brake, shift, nitro)
		return
	var m := me.car
	var collision := m.wall > 0 or m.bump > 0
	var air := m.airborne
	var boost := m.nitro
	var alert := me.alert
	var hit := me.slow > 0 or me.unstable > 0
	var finished := me.finish
	var gates := me.gates
	var tanks := me.car.tanks
	var inventory := me.inventory.size()
	race.tick(dt, turn, pedal or (m.automatic and not brake), brake, shift, nitro)
	if race.mode == Session.PRACTICE and drill:
		if not air and m.airborne:
			air_sprayed = false
		if m.sprayed:
			if m.spray == Motor.Spray.AIR:
				air_sprayed = true
			elif (drill == Academy.Drill.DOUBLE and m.spray == Motor.Spray.DOUBLE
				or drill == Academy.Drill.CHAIN and m.spray == Motor.Spray.CHAIN
				or drill == Academy.Drill.DRAG and m.spray == Motor.Spray.DRAG
				or drill == Academy.Drill.JUMP and air_sprayed and m.spray == Motor.Spray.LAND):
				drill_hits += 1
				sound.beep(1280, 0.18)
	if me.finish and not finished:
		feedback("冲线")
	elif me.alert > 0 and alert <= 0:
		feedback("来袭")
	elif not hit and (me.slow > 0 or me.unstable > 0):
		feedback("道具命中")
	elif not collision and (m.wall or m.bump):
		feedback("碰撞")
	elif air and not m.airborne:
		feedback("落地")
	elif m.nitro and not boost:
		feedback("氮气")
	elif m.sprayed:
		feedback(Motor.SPRAY_NAMES[m.spray])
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
		if race.mode != Session.TRIAL:
			start_ceremony()
		sound.beep(1280, 0.38)
	elif race.drivers[watch].finish:
		next_camera(1)


func flyover(dt: float):
	var track = world.track
	preview_distance = fposmod(preview_distance + dt * 35, track.length_m)
	var focus := preview_distance + 44.0
	var eye: Vector2 = track.sample_at(preview_distance)
	var target: Vector2 = track.sample_at(focus)
	camera.fov = 61
	camera.position = world.v3(eye, track.height(preview_distance) + 20 + 2 * sin(orbit * 0.55))
	camera.look_at(world.v3(target, track.height(focus) + 1.0))
	world.weather(orbit, quality, camera.position)
	hud.move_track_marker(track, preview_distance)


# Keep the kart at the same screen position as the camera moves back.
func frame_kart(center: Vector3, eye: Vector3, aim: Vector3, close_up := false):
	camera.position = center + eye * (1.36 if close_up else 1.6)
	camera.look_at(camera.position + aim - eye)


func _process(dt):
	if DriverRig.pending:
		DriverRig.collect_models()
	var display: bool = not race and world and world.karts.size() == 1 and page not in ["setup", "practice"]
	if world and world.sun.visible == display:
		world.sun.visible = not display
	if showroom.visible != display:
		showroom.visible = display
		camera.far = 12 if display else 720
		camera.environment = showroom.backdrop if display else null
	var cinematic := page == "drive" and intro and countdown > INTRO_END
	# Clip overhead signs as the chase camera passes through a gate.
	camera.near = 3.25 if page in ["drive", "replay"] and not cinematic else 0.05
	var portrait: bool = page == "garage" and rows[cursor] in ["车手", "冠饰"]
	fill_light.visible = page in ["home", "garage", "onboard"] or (cinematic and countdown <= 2)
	fill_light.position.z = -0.35 if portrait else -2.2
	if hud.reward_time > 0:
		hud.reward_time = maxf(0.0, hud.reward_time - dt)
		hud.queue_redraw()
	if notice_time > 0:
		notice_time -= dt
		if notice_time <= 0:
			hud.queue_redraw()
	if hud.focus_until and Time.get_ticks_msec() >= hud.focus_until:
		hud.focus_until = 0
	if page == "home" and cfg.fx and hud.focus_until and not hud.mouse_mode and cursor > 0:
		hud.queue_redraw()
	if pending_courses and not background and page in ["home", "setup", "practice", "garage", "school"]:
		warm_courses()
	if page in ["setup", "practice"]:
		for rotor in world.pavilions.rotors:
			rotor.rotation.z = orbit * 0.48
	if ceremony:
		ceremony.frame(camera, dt)
		if ceremony.elapsed >= Ceremony.DURATION:
			end_ceremony()
	elif page in ["setup", "practice"]:
		orbit += dt
		flyover(dt)
	elif not race:
		orbit += dt
		var show_flame: bool = page == "garage" and rows[cursor] == "氮气尾焰"
		if display:
			var standing := preview_key.ends_with("_standing")
			showroom.frame(dt, standing, quality, cfg.fx)
			var kart = world.karts[0]
			kart.fire.visible = show_flame
			if standing:
				kart.rig.scale = Vector3.ONE * 1.15
				kart.rig.stand(orbit, showroom.RIDER / Motor.KART_SCALE, dt)
			else:
				kart.pose(0.14 * sin(orbit * 0.9), 0, 0, 0, false, dt, Vector2.ZERO, false, orbit)
			var angle := 2.52 + sin(orbit * 0.34) * 0.19 if standing else 2.55 + (orbit - 5.7) * 0.32
			if show_flame:
				angle = 0.72
			camera.fov = 32 if portrait else 40
			var center := showroom.CENTER + Vector3.UP * (0.64 if standing else -0.065)
			var radius := 2.66 if show_flame else (2.77 if not standing else 2.64 - 0.055 * sin(orbit * 0.43))
			var height := 0.66 if standing else 0.93
			if portrait:
				angle = PI + 0.38 * sin(orbit * 0.65)
				center.y = showroom.CENTER.y + 1.42 * Motor.KART_SCALE
				radius = 1.55 * Motor.KART_SCALE
				height = 0.19 * Motor.KART_SCALE
			var eye := Vector3(sin(angle) * radius, height, cos(angle) * radius)
			var offset := radius * (0.17 if portrait else (0.117 if standing else 0.246))
			frame_kart(center, eye, Vector3(-cos(angle), 0, sin(angle)) * offset, portrait)
	elif page == "replay":
		race.replay.play(world, dt)
		var center: Vector3 = world.karts[watch].position
		var yaw: float = -world.karts[watch].rotation.y
		if race.replay.cut:
			cam_angle = yaw
			replay_offset = 0
			race.replay.cut = false
		cam_angle = lerp_angle(cam_angle, yaw, 1 - exp(-dt * 10))
		var ahead := Vector3.FORWARD.rotated(Vector3.UP, -cam_angle)
		var side := ahead.cross(Vector3.UP)
		var finish := 0.0
		var offset := 0.0
		if cfg.fx:
			for i in race.drivers.size():
				if i == watch:
					continue
				var delta: Vector3 = world.karts[i].position - center
				var weight := 1.0 - smoothstep(2.5, 7.5, delta.length())
				offset += delta.dot(side) * weight * 0.45
			if race.replay.clip_index >= 0:
				var clip: Dictionary = race.replay.clips[race.replay.clip_index]
				finish = smoothstep(0, 1.8, 1.8 + race.replay.time - clip.end)
			elif race.replay.duration() - race.replay.times[0] > 5:
				finish = smoothstep(0, 1.8, 1.8 + race.replay.time - race.replay.duration())
		replay_offset = lerpf(replay_offset, clampf(offset, -1.5, 1.5), 1 - exp(-dt * 4))
		var eye := -ahead * (8.2 - finish * 6) + Vector3.UP * (4.1 - finish * 2.4)
		eye += side * lerpf(replay_offset, 5.2, finish)
		frame_kart(center, eye, side * replay_offset * (1 - finish) + ahead * (5.5 - finish * 5.0) + Vector3.UP * (0.5 + finish * 0.52))
		camera.fov = 58
	else:
		var m := race.drivers[watch].car
		var active := page == "drive" and countdown <= 0
		world.sync(race, active, ghost, dt if active else 0.0)
		if online.client:
			online.smooth()
		var speed_ratio := absf(m.speed) / 45
		cam_angle = lerp_angle(cam_angle, m.travel + m.slip * 0.18, 1 - exp(-dt * 12))
		var ahead := Vector3.FORWARD.rotated(Vector3.UP, -cam_angle)
		var rear := Input.is_action_pressed("rear")
		if rear:
			ahead = -ahead
		var center: Vector3 = world.karts[watch].position
		var slope: float = world.track.grade(m.distance) * ahead.dot(Vector3(m.forward().x, 0, m.forward().y))
		ahead.y = slope * 0.7
		var shake := Vector3.ZERO
		if cfg.cam_shake:
			var impact := maxf(m.wall, m.bump)
			shake = ahead.cross(Vector3.UP) * sin(impact * 94) * impact * 0.85
			shake.y = sin(m.landing * 55) * m.landing * 0.4 + sin(impact * 73) * impact * 0.5
		var rush := smoothstep(34, 60, m.speed) if cfg.fx else 0.0
		var surge := 0.0
		if cfg.fx:
			var burst := maxf(smoothstep(Motor.NITRO_TIME - 0.5, Motor.NITRO_TIME, m.nitro), smoothstep(0.26, 0.68, m.mini) * 0.55)
			boost_kick = lerpf(boost_kick, burst, 1 - exp(-dt * (24 if burst > boost_kick else 8)))
			surge = boost_kick
		var side := ahead.cross(Vector3.UP).normalized()
		var look := 0.0
		if active and cfg.fx and not rear and m.speed > 12 and not m.airborne:
			var tangent: Vector2 = world.track.tangent(m.distance)
			var next: Vector2 = world.track.tangent(m.distance + m.speed * 0.55)
			look = clampf(tangent.angle_to(next), -0.65, 0.65) * smoothstep(12, 36, m.speed)
			look *= smoothstep(0.45, 0.9, m.forward().dot(tangent))
		bend_look = lerpf(bend_look, look, 1 - exp(-dt * 7))
		var eye := -ahead * (7.55 + speed_ratio * 0.4 + rush * 0.58 + 0.45 * surge) + Vector3.UP * (3.98 - rush * 0.38) + shake
		var lateral := m.slip * 1.25 + (0.0 if rear else bend_look * 1.8)
		eye *= 1.0 - 0.27 * smoothstep(4, 32, absf(m.speed))
		frame_kart(center, eye, ahead * (5.85 + rush * 1.4) + side * lateral + Vector3.UP * 0.50)
		camera.fov = lerpf(
			camera.fov, 58 + (speed_ratio * 6 + rush * 5 + 3.5 * surge if cfg.fx else 0.0), 1 - exp(-dt * 6)
		)
		if cinematic:
			if countdown > 2:
				var t := smoothstep(2, 3, countdown)
				camera.fov = 55
				camera.position = center - ahead * (12 + 16 * t) + side * (5 + 4 * t) + Vector3.UP * (12 + 14 * t)
				camera.look_at(center + ahead * (3 + 14 * t))
			else:
				var t := smoothstep(INTRO_END, 2, countdown)
				camera.fov = 44
				var portrait_eye := ahead * 3.4 + side * (1.2 + 1.6 * t) + Vector3.UP * 0.78
				frame_kart(center + Vector3.UP * (1.32 * Motor.KART_SCALE), portrait_eye * Motor.KART_SCALE, Vector3.ZERO, true)
		if page == "drive":
			var final_lap := active and not course and race.mode != Session.PRACTICE and race.drivers[watch].gates >= (race.goal - 1) * 4
			sound.soundtrack(true, cfg.music, final_lap)
			if active:
				sound.update(dt, race.track, m)
	if page in ["drive", "replay"]:
		if cfg.quality == AUTO_QUALITY and not background and (countdown <= 0 if page == "drive" else not race.replay.paused):
			sample_quality(dt)
		world.weather(race.replay.time if page == "replay" else race.elapsed, quality, camera.position)
		for kart in world.karts:
			if not kart.visible or not kart.name_tag:
				continue
			var distance := camera.position.distance_to(kart.position)
			kart.name_tag.visible = countdown <= 0 and kart != world.karts[watch] and distance > 2.6 and distance < 24
			if kart.name_tag.visible:
				kart.name_tag.pixel_size = minf(0.006, distance * 0.0004)
	if ceremony or page in ["drive", "replay", "result", "network"]:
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
