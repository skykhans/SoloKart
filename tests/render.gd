extends SceneTree
const Main = preload("res://src/app/main.tscn")
var game


func _initialize():
	call_deferred("run")


func capture(label: String):
	for i in 4:
		await RenderingServer.frame_post_draw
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
	game.set_physics_process(false)
	await capture("home")
	var motion := InputEventMouseMotion.new()
	motion.position = game.hud.buttons[4].get_center()
	game._input(motion)
	await capture("tooltip")
	assert(game.hud.tooltip == "车库与涂装")
	game.hud.mouse_mode = false
	game.open("garage")
	await capture("garage")
	game.open("school")
	await capture("school")
	game.open("home")
	for i in 3:
		game.cfg.route = i
		game.cfg.mode = i
		game.cfg.model = i
		game.start()
		game.countdown = 0
		for step in 450:
			game.race.tick(1.0 / 120, 0, false, false, false, false, true)
		game.cam_angle = game.race.drivers[0].car.travel
		await capture("drive%d" % i)
		game.open("home")
	root.size = Vector2i(1920, 1080)
	game.cfg.mode = 1
	game.start()
	game.watch = 7
	game.countdown = 0
	await capture("grid")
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
			game.cfg.route = (game.cfg.route + 1) % 3
			game.start()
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
	game.free()
	print("RENDER PASS")
	quit()
