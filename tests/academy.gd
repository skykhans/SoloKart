extends SceneTree
const Main = preload("res://src/app/main.tscn")
const Score = preload("res://src/audio/score.gd")
const STEP := 1.0 / 120
var game


func _initialize():
	call_deferred("run")


func choose(label: String):
	game.cursor = game.rows.find(label)
	assert(game.cursor >= 0)
	game.activate()


func run():
	game = Main.instantiate()
	var path := "res://.godot/school_%d.cfg" % OS.get_process_id()
	game.profile.path = path
	root.add_child(game)
	preload("res://tests/auth_server.gd").setup(game)
	game.set_physics_process(false)
	for racing in [true, false]:
		var song := Score.track(racing)
		assert(song.data.size() == song.loop_end * 2 and song.data.decode_s16(800) != 0)
	assert(game.sound.synthesize(Vector4(160, 0.19, -115, 2.2)).data.size() > 8000)
	choose("驾驶学院")
	await process_frame
	choose("自由训练")
	choose("训练赛道")
	choose("起始区段")
	choose("初始速度")
	await process_frame
	choose("进入训练场")
	var practice = game.race
	assert(game.countdown == 0 and practice.drivers.size() == 1 and practice.partial_lap)
	assert(practice.track.index == 1 and is_equal_approx(practice.drivers[0].car.speed, 30 / 3.6))
	await process_frame
	for lap in 2:
		while practice.drivers[0].laps.size() <= lap and practice.elapsed < 180:
			practice.tick(STEP, 0, false, false, false, false, true)
		assert(practice.elapsed < 180 and not practice.done)
		assert((practice.drivers[0].fastest == INF) == (lap == 0))
	game.start()
	assert(game.race.drivers[0].gates == 1 and game.cfg.starts == 0 and game.cfg.coins == 0)
	game.back()
	choose("退出本局")
	choose("确认退赛")
	assert(game.page == "practice")
	game.cfg.auto = true
	for goal in [game.Academy.Drill.DOUBLE, game.Academy.Drill.CHAIN, game.Academy.Drill.JUMP, game.Academy.Drill.DRAG]:
		choose("训练目标")
		assert(game.drill == goal)
		choose("进入训练场")
		var car = game.race.drivers[0].car
		assert(not car.automatic and game.cfg.auto)
		await process_frame
		if goal == game.Academy.Drill.JUMP:
			assert(game.race.track.index == 2)
			for i in 360:
				if car.mini_window:
					Input.action_press("gas")
				else:
					Input.action_release("gas")
				game._physics_process(STEP)
				if game.drill_hits:
					break
			Input.action_release("gas")
			assert(game.drill_hits == 1 and car.spray == game.Motor.Spray.LAND)
		elif goal == game.Academy.Drill.DRAG:
			car.speed = 32
			Input.action_press("gas")
			Input.action_press("left")
			Input.action_press("drift")
			for i in 55:
				if i == 10:
					Input.action_release("left")
				game._physics_process(STEP)
			assert(car.drag_hold >= car.DRAG_TIME)
			Input.action_release("drift")
			Input.action_release("gas")
			game._physics_process(STEP)
			Input.action_press("gas")
			game._physics_process(STEP)
			Input.action_release("gas")
			assert(game.drill_hits == 1 and car.spray == game.Motor.Spray.DRAG)
			car.cut = true
			car.mini_window = car.DRIFT_WINDOW
			car.drag_hold = car.DRAG_TIME
			assert("反打" in game.Academy.coach(goal, car, game.controls))
		else:
			car.speed = 26
			Input.action_press("left")
			Input.action_press("drift")
			for i in 31:
				game._physics_process(STEP)
			Input.action_release("left")
			if goal == game.Academy.Drill.DOUBLE:
				Input.action_press("right")
				for i in 14:
					game._physics_process(STEP)
				Input.action_release("right")
			Input.action_release("drift")
			Input.action_press("gas")
			game._physics_process(STEP)
			Input.action_release("gas")
			if goal == game.Academy.Drill.CHAIN:
				Input.action_press("right")
				Input.action_press("drift")
			for i in 31:
				game._physics_process(STEP)
			Input.action_release("right")
			Input.action_release("drift")
			Input.action_press("gas")
			game._physics_process(STEP)
			Input.action_release("gas")
			assert(game.drill_hits == 1)
		game.back()
		choose("退出本局")
		choose("确认退赛")
	game.cfg.auto = false
	game.back()
	choose("开始挑战")
	game.countdown = 0
	game._physics_process(STEP)
	assert(game.page == "report" and not game.course.grade)
	await process_frame
	choose("重试")
	game.countdown = 0
	game.race.drivers[0].car.mini = 0.65
	game._physics_process(STEP)
	assert(game.cfg.xp == 15)
	choose("重试")
	game.countdown = 0
	game.race.drivers[0].car.mini = 0.65
	game._physics_process(STEP)
	assert(game.cfg.xp == 15)
	for i in range(1, 10):
		choose("下一课")
		game.countdown = 0
		var r = game.race
		var d = r.drivers[0]
		var m = d.car
		match i:
			1:
				m.speed = 21
				game.course.update(r, false)
				m.speed = 14
				game.course.update(r, true)
				m.steer = 1
			2:
				m.speed = 30
				for j in 39:
					r.tick(STEP, 1, true, false, true, false)
				game.course.update(r, false)
			3:
				m.speed = 30
				for j in 39:
					r.tick(STEP, 1, true, false, true, false)
				r.tick(STEP, 0, false, false, false, false)
				r.tick(STEP, 0, true, false, false, false)
			4:
				m.tanks = 1
				r.tick(STEP, 0, true, false, false, true)
			5:
				d.inventory.reverse()
				r.use_item(d)
				r.elapsed = 4
			_:
				r.level = 2
				while not r.done:
					r.tick(STEP, 0, false, false, false, false, true)
				print(i, " lap ", d.finish)
		game._physics_process(STEP)
		assert(game.page == "report" and game.course.grade > 0, str(i))
		await process_frame
	choose("返回学院")
	choose("车手生涯")
	for i in 3:
		assert(game.race.goal == i + 1 and game.race.drivers.size() == 8)
		game.countdown = 0
		for d in game.race.drivers:
			d.finish = 40 + d.id
		game._physics_process(STEP)
		assert(game.cfg.career == i + 1 and game.profile.last_xp == 60)
		if i < 2:
			choose("下一课")
	choose("重试")
	game.back()
	choose("退出本局")
	choose("确认退赛")
	assert(game.page == "school" and game.cfg.starts == 0 and game.cfg.finishes == 0)
	var saved = game.Profile.new()
	saved.path = path
	saved.load_data()
	assert(saved.data.career == 3 and saved.data.lessons.size() == 7 and saved.data.licenses.min() > 0)
	game.free()
	DirAccess.remove_absolute(path)
	print("ACADEMY PASS")
	quit()
