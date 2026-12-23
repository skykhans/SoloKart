extends RefCounted
const Session = preload("res://src/race/session.gd")
const Motor = preload("res://src/kart/motor.gd")
const FIELDS := [
	"travel",
	"slip",
	"speed",
	"distance",
	"steer",
	"brake_load",
	"drift",
	"drift_age",
	"drag_hold",
	"charge",
	"tanks",
	"mini_window",
	"spray",
	"perfect",
	"automatic",
	"follow_up",
	"pedal_buffer",
	"cut",
	"chained",
	"mini",
	"nitro",
	"wall",
	"bump",
	"bump_angle",
	"altitude",
	"vertical_speed",
	"pitch",
	"airborne",
	"landing",
	"pad",
	"counter_time",
	"throttle_last",
	"shift_used",
	"nitro_last"
]
var code: String
var route: int
var ranked: bool
var matched := false
var confirmation := 15.0
var mode := 0
var laps := 1
var hidden := false
var owner := ""
var users := []
var spectators := []
var bots := 0
var grid := []
var flames := []
var labels := []
var outfits := []
var ready := []
var invitations := {}
var inputs := []
var race: Session
var serial := 0
var countdown := 3.0
var loading := 0.0
var frame := 0


func _init(room: String, index: int, competitive: bool):
	code = room
	route = index
	ranked = competitive


func rules() -> Dictionary:
	return {"mode": mode, "laps": laps, "hidden": hidden, "owner": owner, "bots": bots}


static func create_race(track, rule: int, goal: int, count: int) -> Session:
	var session := Session.new(track, rule, goal, 1, count, 0, Motor.DEFAULTS)
	# Online drivers share one handling spec regardless of their seat or visual model.
	for d in session.drivers:
		d.car.model = 0
	return session


func begin(track, number: int):
	serial = number
	frame = 0
	countdown = 3.0
	grid = users.duplicate()
	for i in bots:
		grid.append("AI · " + Session.NAMES[i + 1])
		outfits.append(Vector4i(i % 3, i + 1, i % 2, i % 5))
		flames.append(i % 3)
		labels.append(grid.back())
	race = create_race(track, mode, laps, grid.size())
	ready.clear()
	inputs.clear()
	loading = 15
	for i in users.size():
		inputs.append({"seq": -1, "turn": 0.0, "flags": 0, "age": 0.0})


func control(id: String, seq: int, turn: float, flags: int):
	var c = inputs[users.find(id)]
	if seq <= c.seq or not is_finite(turn):
		return
	c.seq = seq
	c.turn = clampf(turn, -1, 1)
	c.flags = flags
	c.age = 0.0


func tick(dt: float):
	if loading > 0:
		loading = 0.0
		return
	frame += 1
	for c in inputs:
		c.age += dt
		if c.age > 0.35:
			c.flags = 0
			c.turn = 0.0
	if countdown > 0:
		for i in inputs.size():
			var flags: int = inputs[i].flags
			race.drivers[i].car.stage_start(countdown, dt, bool(flags & 1), bool(flags & 2))
		countdown = maxf(0, countdown - dt)
		return
	race.tick(dt, 0, false, false, false, false, false, inputs)


func snapshot() -> PackedFloat32Array:
	var values := PackedFloat32Array([frame, countdown, race.elapsed, race.deadline])
	for d in race.drivers:
		var m = d.car
		values.append(m.pos.x)
		values.append(m.pos.y)
		values.append(d.finish)
		values.append(d.gates)
		values.append(d.safe)
		values.append(inputs[d.id].seq if d.id < inputs.size() else -1)
		for field in FIELDS:
			values.append(float(m.get(field)))
	if race.items:
		for d in race.drivers:
			values.append(d.shield)
			values.append(d.alert)
			values.append(d.unstable)
			values.append(d.slow)
			values.append(d.inventory.size())
			for item in d.inventory:
				values.append(item)
		for box in race.boxes:
			values.append(box.timer)
		for id in race.traps:
			var t = race.traps[id]
			values.append(id)
			values.append(t.pos.x)
			values.append(t.pos.y)
			values.append(t.height)
	return values


static func apply(r, values: PackedFloat32Array):
	r.elapsed = values[2]
	r.deadline = values[3]
	var offset := 4
	for d in r.drivers:
		var m = d.car
		m.pos = Vector2(values[offset], values[offset + 1])
		d.finish = values[offset + 2]
		d.gates = int(values[offset + 3])
		d.safe = values[offset + 4]
		offset += 6
		for field in FIELDS:
			m.set(field, type_convert(values[offset], typeof(m.get(field))))
			offset += 1
		if r.elapsed > 0:
			d.stats.sample(m, r.elapsed)
			d.stats.sprays(m, r.elapsed)
	r.sort_order()
	if r.items:
		for d in r.drivers:
			d.shield = values[offset]
			d.alert = values[offset + 1]
			d.unstable = values[offset + 2]
			d.slow = values[offset + 3]
			d.inventory.clear()
			var count := int(values[offset + 4])
			offset += 5
			for i in count:
				d.inventory.append(int(values[offset]))
				offset += 1
		for box in r.boxes:
			box.timer = values[offset]
			offset += 1
		r.traps.clear()
		while offset < values.size():
			r.traps[int(values[offset])] = {
				"pos": Vector2(values[offset + 1], values[offset + 2]), "height": values[offset + 3]
			}
			offset += 4
