extends SceneTree
const Circuit = preload("res://src/track/circuit.gd")
const Session = preload("res://src/race/session.gd")
const Motor = preload("res://src/kart/motor.gd")
const STEP := 1.0 / 120


func _initialize():
	var failed := 0
	var args := OS.get_cmdline_user_args()
	var reverse := "--reverse" in args
	var routes := range(Circuit.NAMES.size())
	if args and args[0].is_valid_int():
		routes = [int(args[0])]
	for route in routes:
		var track := Circuit.new(route, reverse)
		for mode in 4:
			for level in 3:
				var race := Session.new(track, mode, 3, level, 8, 0, Motor.DEFAULTS)
				race.rng.seed = 146 + mode
				while not race.done:
					race.tick(STEP, 0, false, false, false, false, true)
				var times := []
				for d in race.order:
					times.append(snappedf(d.finish, 0.1))
					if d.finish == 0 or d.gates != 12:
						failed += 1
				print(route, "/", mode, "/", level, " ", times)
	print("DNFs: ", failed)
	quit(int(failed > 0))
