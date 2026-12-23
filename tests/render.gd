extends SceneTree
const Main = preload("res://src/app/main.tscn")
var game


func _initialize():
	call_deferred("run")


func capture(label: String):
	if game.menu_fade and game.menu_fade.is_running():
		await game.menu_fade.finished
	for i in 4:
		await RenderingServer.frame_post_draw
	var hud = game.hud
	for i in hud.buttons.size():
		var button: Rect2 = hud.buttons[i]
		assert(hud.get_viewport_rect().encloses(hud.get_global_transform() * button), label + " button outside viewport")
		for j in i:
			assert(not button.intersects(hud.buttons[j]), label + " overlapping buttons")
	var image := root.get_texture().get_image()
	assert(image != null and image.get_width() >= 1280)
	assert(image.save_png("res://.godot/qa_" + label + ".png") == OK)
	print("captured ", label, " ", image.get_size())


func run():
	print(RenderingServer.get_video_adapter_name())
	game = Main.instantiate()
	game.cfg.vsync = false
	game.cfg.fps = 3
	game.profile.path = "res://.godot/render_%d.cfg" % OS.get_process_id()
	root.add_child(game)
	await capture("account")
	preload("res://tests/auth_server.gd").setup(game, 0, true)
	game.set_physics_process(false)
	assert(game.page == "onboard")
	await capture("onboard")
	game.cursor = game.rows.find("完成创建")
	game.activate()
	assert(game.cfg.onboarded and game.page == "home")
	await capture("home")
	assert(game.showroom.visible and not game.world.sun.visible and game.camera.environment == game.showroom.backdrop)
	var outline: Array[float] = []
	for wheel in game.world.karts[0].wheels:
		var bounds: AABB = wheel.mesh.get_aabb()
		for corner in 8:
			outline.append(game.camera.unproject_position(wheel.to_global(bounds.get_endpoint(corner))).x)
	var coverage: float = (outline.max() - outline.min()) / root.size.x
	print("Lobby wheel span ", coverage)
	assert(coverage > 0.35 and coverage < 0.45)
	var motion := InputEventMouseMotion.new()
	motion.position = game.hud.get_global_transform() * game.hud.buttons[4].get_center()
	game._input(motion)
	await capture("tooltip")
	assert(game.hud.tooltip == "更换赛车、车手和涂装")
	game.hud.mouse_mode = false
	game.open("garage")
	await capture("garage")
	game.orbit = 8.2
	await capture("front")
	game.cursor = game.rows.find("车手")
	for driver in game.Profile.DRIVERS.size():
		game.orbit = 8.2
		game.hud.queue_redraw()
		await capture("portrait" if driver == 0 else "portrait%d" % driver)
		game.adjust("车手", 1)
	game.adjust("冠饰", 1)
	game.orbit = 0
	await capture("crown")
	game.adjust("冠饰", -1)
	game.cursor = game.rows.find("氮气尾焰")
	for style in 3:
		assert(game.flame_sel == style and game.cfg.flame == 0)
		await capture("flame%d" % style)
		game.adjust("氮气尾焰", 1)
	game.open("setup")
	game.cursor = game.rows.find("赛道")
	await capture("setup")
	assert(not game.showroom.visible and game.world.sun.visible and not game.camera.environment and game.camera.far >= 720)
	for route in range(1, game.Circuit.NAMES.size()):
		game.adjust("赛道", 1)
		assert(game.world.track.index == route)
		await capture("bend%d" % route)
	var eye: Vector3 = game.camera.position
	game.adjust("反向赛道", 1)
	await capture("reverse")
	assert(game.world.track.reversed and game.camera.position != eye)
	game.adjust("反向赛道", 1)
	game.adjust("赛道", 1)
	game.open("settings")
	await capture("settings")
	for page in ["audio", "controls", "bindings", "tune", "video"]:
		game.open(page)
		await capture(page)
	game.open("display")
	game.adjust("漂移角度", 1)
	game.adjust("连续喷射", 1)
	for size in [Vector2i(1280, 720), Vector2i(1280, 800), Vector2i(1680, 720)]:
		root.size = size
		for factor in [8, 12]:
			game.cfg.ui_scale = factor
			game.hud.layout()
			await capture("display_%d_%d_%d" % [size.x, size.y, factor])
			assert(root.size == size)
			var screen := root.get_texture().get_image()
			var panel := screen.get_pixel(size.x / 2, size.y / 2)
			assert(panel.r > 0.9 and panel.g > 0.84 and panel.r >= panel.b, "Missing ivory menu panel")
			var rect: Rect2 = game.hud.get_global_transform() * game.hud.buttons.back()
			assert(game.hud.get_viewport_rect().encloses(rect))
			motion.position = rect.get_center()
			game._input(motion)
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			assert(game.hud.buttons.back().has_point(game.hud.pointer) and game.hud.tooltip.is_empty())
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = motion.position
	game._input(click)
	assert(game.page == "settings")
	game.cfg.ui_scale = 10
	game.hud.mouse_mode = false
	root.size = Vector2i(1280, 720)
	game.open("guide")
	await capture("guide")
	game.open("profile")
	await capture("profile")
	game.open("school")
	await capture("school")
	game.online.menu("modes")
	game.adjust("匹配玩法", -1)
	await capture("match")
	var league = preload("res://src/net/league.gd").new("")
	for i in 11:
		var id := str(i).sha256_text().left(12)
		league.register(id)
		league.players[id].games = 5
		league.players[id].points = 1300 - i * 40
	var client = preload("res://src/net/client.gd").new()
	client.identity = "3".sha256_text().left(12)
	client.info = league.summary(client.identity)
	client.standings = league.standings(client.identity, -1, 0, 0)
	game.online.set_physics_process(false)
	game.online.client = client
	game.online.menu("board")
	await capture("board")
	game.online.menu("social")
	for i in 6:
		var contact := str(i + 20).sha256_text().left(12)
		client.contacts[contact] = [["房间中", "大厅", "比赛中", "离线"][i % 4], ["好友", "队友"]]
	client.offers[game.online.contact()] = ["123456", 1, 3]
	client.social_notice = "收到房间邀请，请在 30 秒内回应"
	await capture("social")
	for i in 4:
		game.adjust("选择联系人", 1)
	assert(game.online.contact() == client.contacts.keys()[4])
	game.online.disconnect_game()
	assert(not game.online.field.visible)
	game.open("practice")
	game.adjust("训练目标", 1)
	await capture("training")
	game.start()
	var trainee = game.race.drivers[0].car
	trainee.speed = 32
	for i in 35:
		game.race.tick(1.0 / 120, 1, true, false, true, false)
		game.world.sync(game.race, true, [], 1.0 / 120)
		if i % 2 == 0:
			await RenderingServer.frame_post_draw
	assert(game.world.marks.visible_instance_count > 10 and game.world.karts[0].embers[0].emitting)
	await capture("drift")
	assert(game.sound.skid.pitch_scale > 1.0)
	for i in 5:
		game.race.tick(1.0 / 120, 0, false, false, false, false)
	assert(trainee.mini_window > trainee.DRIFT_WINDOW - trainee.PERFECT_TIME)
	await capture("spray_window")
	game.open("pause")
	await capture("pause")
	game.open("home")
	for i in game.Circuit.NAMES.size():
		game.cfg.route = i
		game.cfg.mode = i % 3
		game.cfg.model = i % 3
		game.start()
		if i == 0:
			game.countdown = 2.65
			await capture("aerial")
			game.countdown = 1.4
			await capture("driver")
			assert(not game.world.karts[1].name_tag.visible)
			game.countdown = 0.25
			await capture("countdown")
			var kart: Node3D = game.world.karts[0]
			var left: Vector2 = game.camera.unproject_position(kart.to_global(Vector3(-1.16, 0.4, 0.94)))
			var right: Vector2 = game.camera.unproject_position(kart.to_global(Vector3(1.16, 0.4, 0.94)))
			var width_ratio: float = left.distance_to(right) / root.size.x
			print("Starting kart width ratio ", width_ratio)
			assert(width_ratio > 0.05 and width_ratio < 0.075)
		game.countdown = 0
		for step in 450:
			game.race.tick(1.0 / 120, 0, false, false, false, false, true)
		game.cam_angle = game.race.drivers[0].car.travel
		await capture("drive%d" % i)
		assert(game.sound.gear > 0 and game.sound.rpm > 1200)
		var surface: int = [0, 1, 2, 0, 0, 2][i]
		assert(game.sound.road.stream == game.sound.tires[surface])
		assert(game.sound.music.stream == game.sound.songs[1])
		var approach: float = game.race.track.bends[0].x - 35.0
		while game.race.drivers[0].car.distance < approach and not game.race.done:
			game.race.tick(1.0 / 120, 0, false, false, false, false, true)
		assert(not game.race.done)
		game.cam_angle = game.race.drivers[0].car.travel
		await capture("narrow%d" % i)
		if i == 0:
			game.race.drivers[0].gates = 4 * (game.race.goal - 1)
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			assert(game.sound.music.stream == game.sound.songs[2])
		if i in [0, 2]:
			var car = game.race.drivers[0].car
			car.recover(game.race.track)
			if i == 0:
				game.race.elapsed = 2.0
				car.speed = 36
				await process_frame
				await process_frame
				car.landing = game.Motor.LAND_WINDOW
				for frame in 12:
					game.race.tick(1.0 / 120, 0, true, false, false, false)
					await RenderingServer.frame_post_draw
				await capture("landing")
				assert(game.world.karts[0].touchdown.draw_pass_1 == game.world.karts[0].dust_mesh)
			game.race.elapsed = 18 if i == 0 else 67
			car.nitro = game.Motor.NITRO_TIME
			car.speed = 57
			for frame in 22:
				game.race.tick(1.0 / 120, 0, true, false, false, false)
				await RenderingServer.frame_post_draw
			await capture("rain" if i == 0 else "snow")
			assert(game.world.karts[0].smoke[0].emitting)
			assert(game.boost_kick > 0)
		if i == 1:
			while not game.race.done:
				game.race.tick(1.0 / 120, 0, false, false, false, false, true)
			game.profile.record(game.race)
			game.open("result")
			await capture("stats")
			var name: String = game.cfg.nickname
			game.cfg.nickname = "风车谷的车手今天也要努力练习漂移"
			await capture("long_name")
			game.cfg.nickname = name
			game.cursor = game.rows.find("精彩集锦")
			assert(game.cursor >= 0)
			game.activate()
			await capture("clips")
			game.back()
			game.cursor = game.rows.find("观看回放")
			game.activate()
			game.race.replay.seek(2.5)
			game.race.replay.paused = true
			await capture("replay")
			game.race.replay.seek(game.race.replay.duration())
			game.cam_angle = game.race.replay.frames.back().poses[game.watch].w
			await capture("replay_end")
			game.back()
		game.open("home")
	game.cfg.mode = game.Session.CUP
	game.cfg.cup = {"route": 2, "scores": [16, 18, 12, 10, 8, 6, 4, 2], "laps": 3, "model": 2, "level": 1}
	game.start()
	for d in game.race.drivers:
		d.finish = 96.32 + d.id * 1.26 if d.id < 7 else 0.0
	game.profile.record(game.race)
	game.open("result")
	game.ceremony = game.Ceremony.new()
	game.ceremony.build(game)
	game.ceremony.elapsed = 0.85
	await capture("victory")
	var champion = game.ceremony.entries[0].rig
	var head: Vector3 = champion.skeleton.to_global(champion.skeleton.get_bone_global_pose(champion.head_idx).origin)
	var screen_y: float = game.camera.unproject_position(head).y / root.size.y
	assert(screen_y > 0.3 and screen_y < 0.65, "Champion outside close-up")
	for arm in [champion.l_hand_idx, champion.r_hand_idx]:
		assert(champion.skeleton.get_bone_global_pose(arm).origin.y > 1.45)
	game.ceremony.elapsed = 3.0
	await capture("awards")
	game.end_ceremony()
	await capture("cup")
	game.open("home")
	root.size = Vector2i(1920, 1080)
	game.cfg.mode = 1
	game.start()
	game.watch = 7
	game.countdown = 0
	await capture("grid")
	assert(not game.world.karts[game.watch].name_tag.visible)
	assert(root.size == Vector2i(1920, 1080))
	var soak: bool = "--soak" in OS.get_cmdline_user_args()
	var times := PackedInt64Array()
	var start := Time.get_ticks_msec()
	var next_log := start + 60000
	var rounds := 0
	if soak:
		Engine.max_fps = 75
	while Time.get_ticks_msec() - start < 1800000 if soak else times.size() < 240:
		var t := Time.get_ticks_usec()
		if game.race.done:
			rounds += 1
			game.cfg.route = (game.cfg.route + 1) % game.Circuit.NAMES.size()
			game.start()
			if soak:
				Engine.max_fps = 75
			game.countdown = 0
			game.watch = 7
		if game.race.drivers[game.watch].finish:
			game.next_camera(1)
		for j in 2:
			game.race.tick(1.0 / 120, 0, false, false, false, false, true)
		await RenderingServer.frame_post_draw
		times.append(Time.get_ticks_usec() - t)
		if Time.get_ticks_msec() >= next_log:
			print(
				"minutes=",
				(next_log - start) / 60000,
				" races=",
				rounds,
				" frames=",
				times.size(),
				" memory=",
				OS.get_static_memory_usage(),
				" nodes=",
				get_node_count()
			)
			next_log += 60000
	times.sort()
	print(
		"Frame us median ",
		times[times.size() / 2],
		" p95 ",
		times[int(times.size() * 0.95)],
		" draw calls ",
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		" triangles ",
		Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
	)
	if not soak:
		game.cfg.route = 5
		game.cfg.model = 0
		game.start()
		game.watch = 7
		game.countdown = 0
		for step in 24:
			game.race.tick(1.0 / 120, 0, false, false, false, false, true)
		await capture("start")
	DirAccess.remove_absolute(game.profile.path)
	game.free()
	print("RENDER PASS")
	quit()
