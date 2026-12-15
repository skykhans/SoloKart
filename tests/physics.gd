extends SceneTree
const Circuit = preload("res://src/track/circuit.gd")
const Motor = preload("res://src/kart/motor.gd")
const Session = preload("res://src/race/session.gd")
const DT := 1.0 / 120
var failed := false


func verify(ok: bool, label: String):
	if not ok:
		failed = true
		push_error(label)


func _initialize():
	var flat := Circuit.new(0)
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
		var peak := 0.0
		for i in 200:
			if not a.car.airborne:
				break
			a.car.tick(DT, ridge, 0.5, true, false, true, false)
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
		print("Lap ", lap + 1, " clearance ", peak)
	print("PHYSICS ", "FAIL" if failed else "PASS")
	quit(int(failed))
