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
	"drift_age",
	"drag_hold",
	"charge",
	"mini_window",
	"follow_up",
	"pedal_buffer",
	"mini",
	"nitro",
	"wall",
	"bump",
	"bump_angle",
	"altitude",
	"vertical_speed",
	"pitch",
	"landing",
	"pad",
	"counter_time"
]
const FLAGS := ["perfect", "automatic", "cut", "chained", "airborne", "throttle_last", "shift_used", "nitro_last"]
const HEADER := 4
const DRIVER_HEADER := 6
const ACK := 4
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


static func driver_offset(slot: int) -> int:
	return HEADER + slot * (DRIVER_HEADER + FIELDS.size())


static func valid_size(r: Session, size: int) -> bool:
	var base := driver_offset(r.drivers.size())
	if not r.items:
		return size == base
	var extra := size - base - 2 * r.drivers.size() - 2
	return extra >= 0 and extra % 4 == 0


# Two 10-bit timers in physics ticks and one 3-bit item fit exactly in float32.
static func item_state(d: Session.Driver, slot: int, a: float, b: float) -> int:
	var item: int = d.inventory[slot] + 1 if slot < d.inventory.size() else 0
	return (item << 20) | (ceili(maxf(0, a) * 120) << 10) | ceili(maxf(0, b) * 120)


func snapshot() -> PackedFloat32Array:
	var values := PackedFloat32Array([frame, countdown, race.elapsed, race.deadline])
	for d in race.drivers:
		var m = d.car
		values.append(m.pos.x)
		values.append(m.pos.y)
		values.append(d.finish)
		values.append(d.safe)
		values.append(inputs[d.id].seq if d.id < inputs.size() else -1)
		var flags: int = (d.gates << 16) | (m.spray << 12) | (m.tanks << 10) | ((m.drift + 1) << 8)
		for i in FLAGS.size():
			flags |= int(m.get(FLAGS[i])) << i
		values.append(flags)
		for field in FIELDS:
			values.append(float(m.get(field)))
	if race.items:
		for d in race.drivers:
			values.append(item_state(d, 0, d.shield, d.alert))
			values.append(item_state(d, 1, d.unstable, d.slow))
		# Clients only render availability. Respawns are simulated by the host.
		var hidden_boxes := 0
		for i in race.boxes.size():
			if race.boxes[i].timer > 0:
				hidden_boxes |= 1 << i
		values.append(hidden_boxes & 0xffff)
		values.append(hidden_boxes >> 16)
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
	var offset := HEADER
	for d in r.drivers:
		var m = d.car
		m.pos = Vector2(values[offset], values[offset + 1])
		d.finish = values[offset + 2]
		d.safe = values[offset + 3]
		var flags := int(values[offset + 5])
		d.gates = flags >> 16
		m.spray = (flags >> 12) & 15
		m.tanks = (flags >> 10) & 3
		m.drift = ((flags >> 8) & 3) - 1
		for i in FLAGS.size():
			m.set(FLAGS[i], bool(flags & (1 << i)))
		offset += DRIVER_HEADER
		for field in FIELDS:
			m.set(field, type_convert(values[offset], typeof(m.get(field))))
			offset += 1
		if r.elapsed > 0:
			d.stats.sample(m, r.elapsed)
			d.stats.sprays(m, r.elapsed)
	r.sort_order()
	if r.items:
		for d in r.drivers:
			var first := int(values[offset])
			var second := int(values[offset + 1])
			d.shield = ((first >> 10) & 1023) / 120.0
			d.alert = (first & 1023) / 120.0
			d.unstable = ((second >> 10) & 1023) / 120.0
			d.slow = (second & 1023) / 120.0
			d.inventory.clear()
			if first >> 20:
				d.inventory.append((first >> 20) - 1)
			if second >> 20:
				d.inventory.append((second >> 20) - 1)
			offset += 2
		var hidden_boxes := int(values[offset]) | (int(values[offset + 1]) << 16)
		offset += 2
		for i in r.boxes.size():
			r.boxes[i].timer = 1.0 if hidden_boxes & (1 << i) else 0.0
		r.traps.clear()
		while offset < values.size():
			r.traps[int(values[offset])] = {
				"pos": Vector2(values[offset + 1], values[offset + 2]), "height": values[offset + 3]
			}
			offset += 4
