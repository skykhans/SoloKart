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


func run():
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
