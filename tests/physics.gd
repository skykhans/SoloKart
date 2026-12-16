extends SceneTree
const Circuit = preload("res://src/track/circuit.gd")
const Motor = preload("res://src/kart/motor.gd")
const Session = preload("res://src/race/session.gd")
const Room = preload("res://src/net/room.gd")
const DT := 1.0 / 120
var failed := false


func verify(ok: bool, label: String):
	if not ok:
		failed = true
		push_error(label)


func _initialize():
	var flat := Circuit.new(0)
	var angles := []
	for model in [1, 0, 2]:
		var car := Motor.new()
		car.model = model
		car.recover(flat)
		car.speed = 30
		for frame in 28:
			car.tick(DT, flat, 1, true, false, true, false)
		angles.append(car.travel)
	verify(angles[0] < angles[1] and angles[1] < angles[2], "model drift radius")
	for brake in [false, true]:
		var buffered := Motor.new()
		buffered.recover(flat)
		buffered.speed = 30
		buffered.follow_up = 0.36
		buffered.tick(DT, flat, 0, true, false, false, false)
		verify(not buffered.sprayed and buffered.pedal_buffer > 0, "queued second press")
		for frame in 7:
			buffered.tick(DT, flat, 0, true, brake, false, false)
		verify((buffered.spray == Motor.Spray.DOUBLE) != brake, "double spray buffer and brake cancellation")
	for auto in [false, true]:
		var kart := Motor.new()
		kart.speed = 35
		kart.automatic = auto
		for i in 32:
			kart.tick(DT, flat, 1, true, false, true, false)
		kart.tick(DT, flat, 0, true, false, false, false)
		verify((kart.mini > 0) == auto, "auto spray")
		if not auto:
			kart.tick(DT, flat, 0, false, false, false, false)
			kart.tick(DT, flat, 0, true, false, false, false)
			verify(kart.mini > 0, "manual spray")
	var cut := Motor.new()
	cut.recover(flat)
	cut.speed = 26
	cut.pos = flat.sample_at(0, -4)
	for i in 23:
		cut.tick(DT, flat, 1, true, false, true, false)
	for i in 14:
		cut.tick(DT, flat, -1, false, false, true, false)
	cut.tick(DT, flat, 0, true, false, false, false)
	verify(cut.spray == Motor.Spray.CUT and cut.follow_up > 0, "counter release")
	cut.tick(DT, flat, 0, false, false, false, false)
	cut.tick(DT, flat, 0, true, false, false, false)
	verify(not cut.sprayed, "early double")
	for i in 22:
		cut.tick(DT, flat, 0, false, false, false, false)
	cut.tick(DT, flat, 0, true, false, false, false)
	verify(cut.spray == Motor.Spray.DOUBLE and cut.follow_up == 0, "double spray")
	for i in 30:
		cut.tick(DT, flat, -1, true, false, true, false)
	cut.tick(DT, flat, 0, false, false, false, false)
	cut.tick(DT, flat, 0, true, false, false, false)
	verify(cut.sprayed and cut.spray == Motor.Spray.CHAIN, "chained drift")
	cut.recover(flat)
	verify(not cut.mini and not cut.follow_up and not cut.mini_window, "reset spray")
	var room := Room.new("123456", 0, false)
	room.users = ["pilot", "rival"]
	room.begin(flat, 1)
	room.loading = 0
	room.countdown = 0
	var pilot := room.race.drivers[0].car
	pilot.speed = 30
	pilot.mini_window = 0.3
	pilot.throttle_last = true
	room.control("pilot", 1, 0.0, 17)
	room.tick(DT)
	verify(pilot.sprayed and pilot.automatic, "online automatic throttle")
	var remote := Room.create_race(flat, 0, 1, 2)
	pilot.spray = Motor.Spray.CUT
	pilot.follow_up = 0.25
	pilot.pedal_buffer = 0.05
	Room.apply(remote, room.snapshot())
	var mirror := remote.drivers[0].car
	verify(mirror.automatic and mirror.spray == Motor.Spray.CUT and mirror.follow_up == 0.25, "spray sync")
	verify(is_equal_approx(mirror.pedal_buffer, 0.05), "pedal buffer sync")
	var rival := room.race.drivers[1].car
	rival.pos = pilot.pos + pilot.forward() * 1.9
	rival.altitude = pilot.altitude
	room.race.separate(room.race.drivers[0], room.race.drivers[1])
	Room.apply(remote, room.snapshot())
	verify(mirror.bump > 0 and rival.bump > 0 and absf(mirror.bump_angle) < 0.001, "collision sync")
	var bay := Circuit.new(1)
	var motor := Motor.new()
	motor.distance = 109.9
	motor.recover(bay)
	motor.speed = 40
	motor.tick(DT, bay, 0, true, false, false, false)
	verify(motor.pad > 0, "pad")
	motor.distance = 295
	motor.recover(bay)
	verify(motor.altitude > 11.9 and motor.pad == 0, "crest recovery")
	var ridge := Circuit.new(2)
	var race := Session.new(ridge, 1, 3, 1, 2, 0, Motor.DEFAULTS)
	var a := race.drivers[0]
	var b := race.drivers[1]
	for lap in 3:
		a.car.distance = lap * ridge.length_m + ridge.lip - 0.1
		a.car.recover(ridge)
		a.car.speed = 42
		a.car.tick(DT, ridge, 0, true, false, false, false)
		verify(a.car.airborne, "launch")
		a.car.tick(DT, ridge, 0, false, false, false, false)
		var launch_speed := a.car.speed
		a.car.tick(DT, ridge, 0, true, false, false, false)
		verify(a.car.spray == Motor.Spray.AIR and a.car.speed > launch_speed, "air spray")
		var peak := 0.0
		for i in 200:
			if not a.car.airborne:
				break
			a.car.tick(DT, ridge, 0.5 if lap == 0 else -0.25, true, false, true, false)
			verify(a.car.drift == 0 and a.car.charge == 0, "midair drift")
			var gap := a.car.altitude - ridge.height(a.car.distance)
			if gap > peak:
				peak = gap
			if gap > 3:
				b.car.pos = a.car.pos
				b.car.altitude = ridge.height(a.car.distance)
				race.separate(a, b)
				verify(b.car.pos == a.car.pos, "vertical separation")
		verify(peak > 3 and not a.car.airborne and a.car.landing > 0, "landing")
		a.car.tick(DT, ridge, 0, false, false, false, false)
		a.car.tick(DT, ridge, 0, true, false, false, false)
		if lap == 0:
			verify(a.car.wall > 0 and not a.car.sprayed, "wall cancels landing spray")
		else:
			verify(a.car.sprayed and a.car.spray == Motor.Spray.LAND, "landing spray")
		print("Lap ", lap + 1, " clearance ", peak)
	a.inventory = [0, 1]
	a.alert = 0.3
	race.choose_item(a, true)
	verify(a.shield > 0 and a.inventory == [0], "shield priority")
	a.car.distance = b.car.distance + 10
	b.inventory = [4]
	race.use_item(b)
	verify(b.inventory == [4] and a.alert == 0.3, "preserve bubble on pending attack")
	race.traps[1] = {"owner": a, "height": b.car.altitude, "pos": b.car.pos + b.car.forward() * 10}
	verify(absf(race.avoid_traps(b, 0)) == 5, "trap avoidance")
	print("PHYSICS ", "FAIL" if failed else "PASS")
	quit(int(failed))
