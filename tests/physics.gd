extends SceneTree
const Circuit = preload("res://src/track/circuit.gd")
const Motor = preload("res://src/kart/motor.gd")
const Session = preload("res://src/race/session.gd")
const Room = preload("res://src/net/room.gd")
const Client = preload("res://src/net/client.gd")
const DT := 1.0 / 120
var failed := false


func verify(ok: bool, label: String):
	if not ok:
		failed = true
		push_error(label)


func rolling(track, speed := 35.0) -> Motor:
	var car := Motor.new()
	car.recover(track)
	car.speed = speed
	return car


func item_snapshot(track):
	var room := Room.new("123456", 0, false)
	room.mode = 1
	room.users = ["pilot"]
	room.bots = 7
	room.begin(track, 42)
	var race := room.race
	var d := race.drivers[7]
	d.gates = 19
	d.inventory = [0, 5]
	d.shield = 6
	d.unstable = 1.6
	d.car.drift = -1
	d.car.spray = Motor.Spray.DRAG
	d.car.tanks = 2
	for flag in Room.FLAGS:
		d.car.set(flag, true)
	for i in [0, 15, 16, 26]:
		race.boxes[i].timer = 2
	race.traps[42] = {"pos": Vector2(1, 2), "height": 3.0}
	var state := room.snapshot()
	var size := var_to_bytes(["state", room.serial, state]).size()
	print("8-car item packet with one trap: ", size, " bytes")
	verify(size <= 1200 and Room.valid_size(race, state.size()), "item snapshot size")
	verify(not Room.valid_size(race, state.size() - 1), "partial trap")
	var remote := Room.create_race(track, 1, 1, 8)
	Room.apply(remote, state)
	var other := remote.drivers[7]
	verify(other.gates == 19 and other.inventory == [0, 5] and other.shield == 6 and other.unstable == 1.6, "items")
	verify(other.car.spray == d.car.spray and other.car.tanks == 2 and other.car.drift == -1, "motor flags")
	for flag in Room.FLAGS:
		verify(other.car.get(flag) and not remote.drivers[0].car.get(flag), flag)
	for i in race.boxes.size():
		verify((race.boxes[i].timer > 0) == (remote.boxes[i].timer > 0), "box visibility")
	verify(remote.traps == race.traps, "traps")


func handling(track):
	var slow := rolling(track, 20)
	var fast := rolling(track, 60)
	for i in 4:
		slow.tick(DT, track, 1, true, false, false, false)
		fast.tick(DT, track, 1, true, false, false, false)
	verify(fast.steer < slow.steer and fast.travel < slow.travel, "stable high speed correction")
	for i in 14:
		fast.tick(DT, track, 1, true, false, false, false)
	verify(fast.steer == 1, "full steering authority")
	for i in 8:
		fast.tick(DT, track, -1, true, false, false, false)
	verify(fast.steer < 0, "switchback response")
	for i in 8:
		fast.tick(DT, track, 0, true, false, false, false)
	verify(fast.steer == 0, "steering centers without overshoot")

	var tap := rolling(track)
	for i in 10:
		tap.tick(DT, track, 1, true, false, true, false)
	tap.tick(DT, track, 0, true, false, false, false)
	verify(not tap.drift and not tap.mini_window and tap.charge > 0, "tap drift earns only charge")
	var charge := tap.charge
	for i in 15:
		tap.tick(DT, track, -1, true, false, true, false)
	verify(tap.slip < 0 and tap.charge > charge, "opposite slide keeps charge")

	var tight := rolling(track)
	var wide := rolling(track)
	var drag := rolling(track)
	for i in 38:
		tight.tick(DT, track, 1, false, true, true, false)
		wide.tick(DT, track, 1, true, false, true, false)
		drag.tick(DT, track, 1 if i < 10 else 0, true, false, true, false)
	verify(tight.travel > wide.travel and tight.speed < wide.speed, "brake drift shortens radius")
	verify(drag.drift_quality() > 0.9 and drag.speed > wide.speed and drag.charge > wide.charge, "optimal slide")
	drag.tick(DT, track, 0, true, false, false, false)
	drag.tick(DT, track, 1, true, false, true, false)
	verify(drag.drift_age > 0.3 and not drag.mini_window, "continue slide before straightening")
	for i in 15:
		tight.tick(DT, track, 0, true, false, false, false)
	verify(tight.brake_load == 0 and tight.slip == 0, "release brake and recover grip")

	for graze in [true, false]:
		var car := rolling(track)
		car.pos = track.sample_at(0, track.WIDTH - Motor.RADIUS - 0.01)
		car.travel += 0.07 if graze else 0.85
		car.tanks = 1
		car.tick(DT, track, 1, true, false, true, true)
		verify(car.wall > 0 and (car.nitro > 0) == graze and (car.drift != 0) == graze, "wall impact angle")


func boost_timing(track):
	for frames in [55, 30, 12]:
		var car := Motor.new()
		for i in range(frames, 0, -1):
			car.stage_start(i * DT, DT, true, false)
		verify(car.mini == (0.78 if frames == 12 else (0.65 if frames == 30 else 0.0)), "launch timing")
	var aborted := Motor.new()
	aborted.stage_start(0.1, DT, true, false)
	aborted.stage_start(DT, DT, true, true)
	verify(not aborted.mini, "brake cancels launch")
	for first in [true, false]:
		var car := rolling(track, 48)
		car.tanks = 2
		car.follow_up = 0.3
		car.tick(DT, track, 0, not first, false, false, first)
		car.tick(DT, track, 0, true, false, false, true)
		verify(car.double_boost() and car.perfect and car.tanks == 1, "nitro double both orders")
		for i in 65:
			car.tick(DT, track, 0, true, false, false, true)
		verify(car.speed > 63 and car.speed <= 66, "bounded combination speed")
		for i in 16:
			car.tick(DT, track, 0, true, false, false, true)
		verify(not car.double_boost() and car.nitro > 0 and car.speed < 66, "combo fades to nitro")
	var late := rolling(track)
	late.mini_window = 0.4
	late.tick(DT, track, 0, true, false, false, false)
	verify(late.sprayed and not late.perfect, "late release still earns normal spray")


func narrow_bends():
	for route in Circuit.NAMES.size():
		var track := Circuit.new(route)
		var reverse := Circuit.new(route, true)
		for bend in track.bends:
			var s := bend.x
			var road := track.road_at(s)
			verify(is_equal_approx(road.y * 2, Circuit.MIN_WIDTH[route]), "minimum road width")
			for offset in [-32, 0, 32]:
				var limits := track.lateral_limits(s + offset)
				var mirrored := reverse.lateral_limits(track.length_m - s - offset)
				verify(limits.is_equal_approx(-Vector2(mirrored.y, mirrored.x)), "mirrored shoulder")
			var car := Motor.new()
			car.distance = s
			car.recover(track)
			verify(car.pos.is_equal_approx(track.sample_at(s, bend.y)), "recover in narrow lane")
			for side in [-1, 1]:
				var outside: Vector2 = track.sample_at(s) + track.tangent(s).rotated(PI / 2) * (bend.y + side * road.y)
				verify(absf(track.wall_excess(outside, s).length() - Motor.RADIUS) < 0.001, "narrow barrier contact")
		for marker in track.pads:
			verify(track.road_at(marker).y == track.WIDTH, "full width boost strip")
		verify(track.road_at(0).y == track.WIDTH, "full width starting grid")


func shortcut_contacts():
	for route in Circuit.NAMES.size():
		for reverse in [false, true]:
			var track := Circuit.new(route, reverse)
			var entry := track.tangent(track.shortcut.start)
			var exit := track.tangent(track.shortcut.end)
			verify(entry.angle_to(exit) * track.shortcut.side > 0, track.title() + " shortcut on inside bend")
			var race := Session.new(track, 0, 1, 1, 2, 0, Motor.DEFAULTS)
			var s: float = track.shortcut.pad
			var outward: Vector2 = track.tangent(s).rotated(PI / 2) * track.shortcut.side
			var center := track.sample_at(s)
			for d in race.drivers:
				d.car.distance = s
				d.car.recover(track)
				d.car.pos = center + outward * (11 + d.id)
			race.separate(race.drivers[0], race.drivers[1])
			for d in race.drivers:
				verify((d.car.pos - center).dot(outward) > track.WIDTH, "contact stays in shortcut")
			var edge: float = track.WIDTH + track.shortcut.extra
			verify(absf(track.wall_excess(center + outward * edge, s).length() - Motor.RADIUS) < 0.001, "outer barrier")


func race_lines(track):
	var race := Session.new(track, 0, 1, 2, 2, 0, Motor.DEFAULTS)
	var a := race.drivers[0]
	var b := race.drivers[1]
	a.car.distance = track.shortcut.start - 55
	a.car.recover(track)
	a.car.speed = 38
	for i in 480:
		race.drive_ai(a, DT)
		if a.car.distance > track.shortcut.pad:
			break
	verify(a.car.pad > 0, "expert takes shortcut pad")
	a.car.distance = 0
	a.car.recover(track)
	b.car.distance = 0
	b.car.recover(track)
	a.car.speed = 40
	a.car.travel = 0
	b.car.pos = a.car.pos + Vector2(2, 0)
	b.car.travel = -0.6
	b.car.speed = 35
	race.separate(a, b)
	verify(a.car.bump == 0 and b.car.bump == 0, "clearance between smaller karts")
	b.car.pos = a.car.pos + Vector2(2 * Motor.RADIUS - 0.05, 0)
	race.separate(a, b)
	verify(a.car.travel < 0 and a.car.travel >= -0.115 and a.car.bump > 0, "bounded flank impact")


func _initialize():
	narrow_bends()
	shortcut_contacts()
	var flat := Circuit.new(0)
	race_lines(flat)
	handling(flat)
	item_snapshot(flat)
	boost_timing(flat)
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
	pilot.drag_hold = 0.125
	pilot.brake_load = 0.75
	pilot.perfect = true
	pilot.tanks = 1
	Room.apply(remote, room.snapshot())
	var mirror := remote.drivers[0].car
	verify(mirror.automatic and mirror.spray == Motor.Spray.CUT and mirror.follow_up == 0.25, "spray sync")
	verify(is_equal_approx(mirror.pedal_buffer, 0.05), "pedal buffer sync")
	verify(mirror.drag_hold == 0.125 and mirror.brake_load == 0.75 and mirror.perfect, "brake and perfect spray sync")
	var client := Client.new()
	client.race = remote
	client.pending_inputs = [[2, 0.25, 0], [3, 0.25, 9], [4, -0.5, 1]]
	for sample in client.pending_inputs:
		room.control("pilot", sample[0], sample[1], sample[2])
		room.tick(DT)
		room.tick(DT)
	client.predict(1)
	verify(mirror.double_boost() and pilot.double_boost() and pilot.perfect == mirror.perfect, "predicted double boost")
	verify(mirror.pos.distance_to(pilot.pos) < 0.001 and is_equal_approx(mirror.speed, pilot.speed), "predicted handling")
	var rival := room.race.drivers[1].car
	rival.pos = pilot.pos + pilot.forward() * (Motor.CONTACT_LENGTH - 0.1)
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
		verify(a.car.spray == Motor.Spray.AIR and a.car.perfect and a.car.speed > launch_speed, "air spray")
		var peak := 0.0
		for i in 200:
			if not a.car.airborne:
				break
			a.car.tick(DT, ridge, 0.8 if lap == 0 else -0.25, true, false, true, false)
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
			verify(a.car.sprayed and a.car.spray == Motor.Spray.LAND and a.car.perfect, "landing spray")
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
