extends SceneTree

const Main = preload("res://src/app/main.tscn")
const STEP := 1.0 / 120


func _initialize():
	call_deferred("run")


func run():
	var game = Main.instantiate()
	game.profile.path = "res://.godot/perf_%d.cfg" % OS.get_process_id()
	root.add_child(game)
	preload("res://tests/auth_server.gd").setup(game)
	game.set_physics_process(false)
	game.set_process(false)
	var counts := {}
	var times := PackedInt64Array()
	for i in 12:
		game.cfg.route = i % game.Circuit.NAMES.size()
		game.cfg.mode = 1
		game.start()
		game.race.rng.seed = 47
		game.back()
		assert(game.page == "pause")
		game.start()
		game.countdown = 0
		assert(game.world.karts.size() == 8 and game.world.crates.size() == 27)
		for frame in 300:
			var begin := Time.get_ticks_usec()
			for step in 2:
				game.race.tick(STEP, 0, false, false, false, false, true)
			game._process(2 * STEP)
			times.append(Time.get_ticks_usec() - begin)
		game.open("home")
		await process_frame
		assert(game.world.karts.size() == 1 and game.world.crates.is_empty())
		var nodes := get_node_count()
		if counts.has(i % game.Circuit.NAMES.size()):
			assert(counts[i % game.Circuit.NAMES.size()] == nodes)
		counts[i % game.Circuit.NAMES.size()] = nodes
	times.sort()
	print(
		"CPU physics x2 + scene sync, us median=",
		times[times.size() / 2],
		" p95=",
		times[int(times.size() * 0.95)],
		" samples=",
		times.size()
	)
	print("Home nodes by route ", counts)
	game.free()
	print("PERFORMANCE PASS")
	quit()
