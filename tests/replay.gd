extends SceneTree

const Main = preload("res://src/app/main.tscn")
const Session = preload("res://src/race/session.gd")
const STEP := 1.0 / 120
var game


func _initialize():
	call_deferred("run")


func press(code: int):
	var key := InputEventKey.new()
	key.pressed = true
	key.keycode = code
	game._input(key)


func check_stats():
	var track := preload("res://src/track/circuit.gd").new(0)
	var race := Session.new(track, 0, 1, 1, 2, 0, Session.Motor.DEFAULTS)
	var d := race.drivers[0]
	var rival := race.drivers[1].car
	var m := d.car
	m.distance = 20
	d.stats.sample(m, 1)
	m.distance = 60
	d.stats.sample(m, 2)
	assert(d.stats.gap(40, 3) == 1.5 and is_inf(d.stats.gap(10, 3)))
	m.speed = 50
	m.mini = 0.5
	d.stats.sprays(m, 1)
	m.mini = 0.62
	d.stats.sprays(m, 1.3)
	assert(d.stats.streak == 2)
	d.stats.sprays(m, 3)
	assert(d.stats.streak == 0)
	race.elapsed = 4
	for diff in [5, 0.4, -0.3, 0.2, -2, -3]:
		rival.distance = m.distance + diff
		d.stats.record(race, d)
	assert(d.stats.passes == 1 and d.stats.top_speed == 180)
	m.distance = track.length_m - 20
	race.elapsed = 40
	rival.distance = m.distance + 5
	d.stats.record(race, d)
	rival.distance -= 10
	d.stats.record(race, d)
	d.finish = 40.5
	d.stats.record(race, d)
	var clips := d.stats.highlights(0, 41)
	assert(clips.size() == 2 and clips[0].events == [0] and clips[1].events == [1, 2])
	assert(clips[1].end == d.finish)


func run():
	check_stats()
	game = Main.instantiate()
	game.profile.path = "res://.godot/replay_%d.cfg" % OS.get_process_id()
	root.add_child(game)
	preload("res://tests/auth_server.gd").setup(game)
	game.set_physics_process(false)
	game.cfg.mode = 1
	game.cfg.laps = 5
	game.cfg.reverse = true
	game.start()
	var race = game.race
	race.rng.seed = 147
	assert(race.track.reversed)
	var replay = race.replay
	assert(replay.times[0] == 0.0)
	while not race.done:
		race.tick(STEP, 0, false, false, false, false, true)
	assert(race.elapsed > 120 and replay.duration() == race.elapsed)
	assert(replay.frames.size() > 3600)
	game.open("result")
	game._process(STEP)
	assert(not game.world.karts[race.order[0].id].visible)
	var coins = game.cfg.coins
	game.cursor = game.rows.find("观看回放")
	assert(game.cursor >= 0)
	game.activate()
	assert(game.page == "replay")
	game._process(STEP)
	assert(game.world.karts[race.order[0].id].visible)
	press(KEY_RIGHT)
	assert(game.watch == 1)
	press(KEY_SPACE)
	press(KEY_UP)
	game._process(1.0)
	assert(replay.paused and is_equal_approx(replay.time, 5.0 + STEP))
	press(KEY_DOWN)
	assert(is_equal_approx(replay.time, STEP))
	replay.seek(replay.duration())
	game._process(STEP)
	for d in race.drivers:
		var expected := Vector3(d.car.pos.x, d.car.altitude, d.car.pos.y)
		assert(game.world.karts[d.id].position.is_equal_approx(expected))
	press(KEY_ENTER)
	assert(not replay.paused and replay.time == 0.0)
	press(KEY_ESCAPE)
	assert(game.page == "result" and game.cfg.coins == coins)
	assert("精彩集锦" in game.rows and replay.clips.back().events.has(2))
	game.cursor = game.rows.find("精彩集锦")
	game.activate()
	assert(replay.clip_index == 0 and replay.time == replay.clips.front().start)
	press(KEY_UP)
	assert(replay.clip_index == mini(1, replay.clips.size() - 1))
	press(KEY_DOWN)
	for i in replay.clips.size():
		assert(replay.clip_index == i and not replay.clip_title().is_empty())
		replay.play(game.world, 10)
	assert(replay.at_end() and replay.paused)
	press(KEY_SPACE)
	assert(not replay.paused and replay.clip_index == 0)
	press(KEY_ESCAPE)
	assert(game.page == "result" and game.cfg.coins == coins)
	game.cursor = game.rows.find("观看回放")
	game.activate()
	assert(replay.clip_index == -1 and replay.time == 0)
	game.back()
	game.cfg.mode = Session.CUP
	game.start()
	assert(not game.race.track.reversed and game.cfg.reverse)
	game.cfg.mode = Session.TRIAL
	game.start()
	var trial = game.race
	for i in trial.replay.CAPACITY + 1:
		trial.tick_number += 4
		trial.elapsed += STEP * 4
		trial.replay.capture(trial)
	trial.done = true
	trial.elapsed += STEP
	trial.replay.capture(trial)
	assert(trial.replay.times[0] == 0.0 and trial.replay.duration() == trial.elapsed)
	assert(trial.replay.stride == 8 and trial.replay.frames.size() <= trial.replay.CAPACITY)
	print("REPLAY PASS ", replay.frames.size(), " frames, ", replay.duration(), " seconds")
	game.free()
	quit()
