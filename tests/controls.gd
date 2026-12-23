extends SceneTree
const Main = preload("res://src/app/main.tscn")
var game


func _initialize():
	call_deferred("run")


func choose(name: String):
	game.cursor = game.rows.find(name)
	assert(game.cursor >= 0, name)
	game.activate()


func key(code: Key, pressed := true):
	var k := InputEventKey.new()
	k.keycode = code
	k.pressed = pressed
	Input.parse_input_event(k)
	Input.flush_buffered_events()


func joy(button: JoyButton, pressed: bool):
	var event := InputEventJoypadButton.new()
	event.button_index = button
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func click(point: Vector2, button := MOUSE_BUTTON_LEFT):
	var event := InputEventMouseButton.new()
	event.position = game.hud.get_global_transform() * point
	event.button_index = button
	event.pressed = true
	game._input(event)


func run():
	var path := "res://.godot/controls_%d.cfg" % OS.get_process_id()
	game = Main.instantiate()
	game.profile.path = path
	root.add_child(game)
	preload("res://tests/auth_server.gd").setup(game)
	game.set_physics_process(false)
	await process_frame
	for i in 10:
		var motion := InputEventMouseMotion.new()
		motion.position = game.hud.get_global_transform() * game.hud.buttons[i].get_center()
		game._input(motion)
		await process_frame
		assert(game.hud.tooltip == game.hud.HOME_HINTS[i] and game.hud.tooltip != game.rows[i])
	key(KEY_DOWN)
	key(KEY_DOWN, false)
	joy(JOY_BUTTON_DPAD_RIGHT, true)
	joy(JOY_BUTTON_DPAD_RIGHT, false)
	await process_frame
	assert(game.cursor == 2 and game.hud.tooltip == game.hud.HOME_HINTS[2])
	game.hud.focus_until = 0
	await process_frame
	assert(game.hud.tooltip.is_empty())
	var draws := [0]
	var count_draw := func(): draws[0] += 1
	game.hud.draw.connect(count_draw)
	for i in 3:
		await process_frame
	assert(draws[0] == 0, "idle lobby should retain its HUD")
	click(game.hud.COURSE_CARD.get_center())
	assert(game.page == "setup" and game.rows[game.cursor] == "赛道" and not game.hud.mouse_mode)
	await process_frame
	var marker: Vector2 = game.hud.track_marker.position
	draws[0] = 0
	for i in 3:
		await process_frame
	assert(draws[0] == 0 and game.hud.track_marker.position != marker)
	game.hud.draw.disconnect(count_draw)
	var track_button: Rect2 = game.hud.buttons[game.cursor]
	click(track_button.get_center())
	assert(game.cfg.route == 1 and game.world.track.index == 1)
	click(Vector2(track_button.end.x - game.hud.LEFT_ARROW, track_button.get_center().y))
	assert(game.cfg.route == 0 and game.world.track.index == 0)
	click(Vector2.ZERO, MOUSE_BUTTON_RIGHT)
	assert(game.page == "home" and game.rows[game.cursor] == "赛事设置")
	choose("车库与涂装")
	choose("赛车")
	choose("氮气尾焰")
	assert(game.model_sel == 1 and game.flame_sel == 1)
	game.back()
	assert(game.cfg.model == 0 and game.cfg.flame == 0)
	choose("车库与涂装")
	assert(game.model_sel == 0 and game.flame_sel == 0)
	game.cfg.coins = 120
	click(game.hud.paint_center(4))
	choose("购买并装备")
	assert(game.page == "buy")
	choose("取消")
	assert(game.paint == 4 and game.cfg.paint == 0 and game.cfg.coins == 120)
	assert(game.rows[game.cursor] == "购买并装备")
	click(game.hud.paint_center(1))
	choose("赛车")
	choose("氮气尾焰")
	choose("保存并装备")
	assert(game.cfg.paint == 1 and game.cfg.model == 1 and game.cfg.flame == 1)
	game.back()
	choose("系统设置")
	var first_fade: Tween = game.menu_fade
	choose("画面设置")
	assert(not first_fade.is_valid() and game.menu_fade.is_running())
	await game.menu_fade.finished
	assert(is_equal_approx(game.hud.modulate.a, 1))
	await process_frame
	assert(game.value("帧率上限") == "120" and Engine.max_fps == 60)
	choose("画质")
	assert(root.msaa_3d == Viewport.MSAA_4X)
	choose("画质")
	assert(game.value("画质") == "自动 · 标准")
	for i in 100:
		game.sample_quality(1.0 / 30)
	assert(game.quality == 0 and root.scaling_3d_scale == 0.75)
	for i in 1000:
		game.sample_quality(1.0 / 70)
	assert(game.quality == 1 and root.scaling_3d_scale == 1)
	game.adjust("画质", -1)
	choose("帧率上限")
	assert(game.value("帧率上限") == "144" and Engine.max_fps == 60)
	assert(game.hud.buttons.back().end.y < 666)
	game.back()
	assert(game.page == "settings" and game.rows[game.cursor] == "画面设置")
	choose("显示辅助")
	assert(game.page == "display")
	game.back()
	assert(game.page == "settings" and game.rows[game.cursor] == "显示辅助")
	choose("声音设置")
	assert("音量" in game.rows and "音乐" in game.rows)
	choose("返回设置")
	choose("操作设置")
	game.cursor = game.rows.find("自动油门")
	for i in 2:
		joy(JOY_BUTTON_DPAD_RIGHT, true)
		joy(JOY_BUTTON_DPAD_RIGHT, false)
		assert(game.cfg.auto)
	for i in 2:
		key(KEY_LEFT)
		key(KEY_LEFT, false)
		assert(not game.cfg.auto)
	choose("手柄灵敏度")
	choose("摇杆死区")
	assert(game.value("摇杆死区") == "18%")
	assert(game.controls.stick_turn(0.17, 10, 18) == 0)
	assert(game.controls.stick_turn(0.25, 10, 0) < 0.25)
	assert(is_equal_approx(game.controls.stick_turn(0.45, 10, 0), 0.45))
	for i in 100:
		assert(game.controls.stick_turn(i * 0.01, 10, 0) < game.controls.stick_turn((i + 1) * 0.01, 10, 0))
	assert(game.controls.stick_turn(-1, 5, 18) == -1)
	assert(game.controls.stick_turn(0.6, 5, 18) < game.controls.stick_turn(0.6, 15, 18))
	choose("按键设置")
	await process_frame
	choose("油门")
	click(Vector2.ZERO, MOUSE_BUTTON_RIGHT)
	assert(game.page == "bindings" and game.controls.waiting == -1)
	choose("油门")
	key(KEY_Q)
	key(KEY_Q, false)
	assert(game.controls.waiting == 0 and game.notice.contains("切换道具"))
	key(KEY_I)
	key(KEY_I, false)
	assert(game.controls.waiting == -1 and game.cfg.bindings[0] == KEY_I)
	choose("下一页")
	choose("使用道具")
	joy(JOY_BUTTON_X, true)
	joy(JOY_BUTTON_X, false)
	assert(game.controls.waiting == 6 and game.notice.contains("切换道具"))
	joy(JOY_BUTTON_RIGHT_STICK, true)
	joy(JOY_BUTTON_RIGHT_STICK, false)
	assert(game.controls.waiting == -1 and game.value("使用道具") == "RS")
	choose("复位")
	key(KEY_ESCAPE)
	key(KEY_ESCAPE, false)
	assert(game.page == "bindings" and game.controls.waiting == -1)
	game.free()
	game = Main.instantiate()
	game.profile.path = path
	root.add_child(game)
	preload("res://tests/auth_server.gd").setup(game)
	game.set_physics_process(false)
	assert(game.controls.pad_label(6) == "RS" and game.controls.pad_label(5) == "RB")
	assert(game.cfg.sensitivity == 11 and game.cfg.bindings[0] == KEY_I)
	assert(game.cfg.deadzone == 18)
	assert(game.Academy.new(0).hint(game.controls).contains(" I，"))
	choose("快速开赛")
	assert(Engine.max_fps == 144)
	game._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	assert(game.page == "pause" and Engine.max_fps == 15)
	game._notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	assert(Engine.max_fps == 60)
	game.back()
	assert(Engine.max_fps == 144)
	game.countdown = 0
	key(KEY_UP)
	assert(not Input.is_action_pressed("gas"))
	key(KEY_UP, false)
	key(KEY_I)
	for i in 150:
		game._physics_process(1.0 / 120)
	assert(game.race.drivers[0].car.speed > 13)
	key(KEY_I, false)
	var trigger := InputEventJoypadMotion.new()
	trigger.axis = JOY_AXIS_TRIGGER_RIGHT
	trigger.axis_value = 1
	Input.parse_input_event(trigger)
	Input.flush_buffered_events()
	assert(Input.is_action_pressed("gas"))
	key(KEY_RIGHT)
	joy(JOY_BUTTON_A, true)
	game._physics_process(1.0 / 120)
	assert(game.race.drivers[0].car.drift == 1 and game.controls.pad)
	joy(JOY_BUTTON_A, false)
	joy(JOY_BUTTON_Y, true)
	assert(game.race.drivers[0].car.speed == 0)
	joy(JOY_BUTTON_START, true)
	assert(game.page == "pause")
	game.cfg.mode = 1
	game.cfg.fps = 0
	game.start()
	assert(Engine.max_fps == 0)
	game.countdown = 0
	var me = game.race.drivers[0]
	me.inventory = [1]
	joy(JOY_BUTTON_RIGHT_SHOULDER, true)
	joy(JOY_BUTTON_RIGHT_SHOULDER, false)
	assert(me.shield == 0 and me.inventory == [1])
	joy(JOY_BUTTON_RIGHT_STICK, true)
	joy(JOY_BUTTON_RIGHT_STICK, false)
	assert(me.shield > 0 and me.inventory.is_empty())
	game.free()
	DirAccess.remove_absolute(path)
	print("CONTROLS PASS")
	quit()
