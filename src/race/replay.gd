extends RefCounted

# 30 Hz through the longest standard race. Unlimited trials thin older samples uniformly.
const CAPACITY := 16384
var stride := 4
var times := PackedFloat64Array()
var frames: Array[Dictionary] = []
var time := 0.0
var paused := false
var labels := []
var saved := false


func capture(race):
	if not race.done and race.tick_number % stride != 0:
		return
	if frames.size() == CAPACITY:
		for i in CAPACITY / 2:
			frames[i] = frames[i * 2]
			times[i] = times[i * 2]
		frames.resize(CAPACITY / 2)
		times.resize(CAPACITY / 2)
		stride *= 2
	var poses := PackedVector4Array()
	var motion := PackedVector4Array()
	var effects := PackedByteArray()
	for d in race.drivers:
		var m = d.car
		poses.append(Vector4(m.pos.x, m.altitude, m.pos.y, m.travel + m.slip))
		motion.append(Vector4(m.pitch, m.steer, m.speed, m.slip))
		var flags := 0
		if d.shield > 0 or d.safe > 0:
			flags |= 1
		if m.nitro or m.mini or m.pad:
			flags |= 2
		if m.nitro:
			flags |= 4
		if m.airborne:
			flags |= 8
		if m.drift:
			flags |= 16
			if m.drift_age >= 0.23:
				flags |= 32
		if m.mini and m.spray in [m.Spray.DOUBLE, m.Spray.CHAIN, m.Spray.LAND]:
			flags |= 64
		effects.append(flags)
	var crates := 0
	for i in race.boxes.size():
		if race.boxes[i].timer <= 0:
			crates |= 1 << i
	var traps := {}
	for id in race.traps:
		var trap = race.traps[id]
		traps[id] = {"pos": trap.pos, "height": trap.height}
	times.append(race.elapsed)
	frames.append({"poses": poses, "motion": motion, "effects": effects, "crates": crates, "traps": traps})


func duration() -> float:
	return times[-1] if not times.is_empty() else 0.0


func seek(t: float):
	time = clampf(t, times[0], duration())
	if time == duration():
		paused = true


func play(world, dt: float):
	if frames.size() < 2:
		return
	if not paused:
		seek(time + dt)
	var i := clampi(times.bsearch(time, false) - 1, 0, frames.size() - 2)
	var a := frames[i]
	var b := frames[i + 1]
	var span := times[i + 1] - times[i]
	var weight := clampf((time - times[i]) / span, 0.0, 1.0) if span > 0.0 else 1.0
	var state := b if weight == 1.0 else a
	for j in a.poses.size():
		var p: Vector4 = a.poses[j]
		var q: Vector4 = b.poses[j]
		var pos := p.lerp(q, weight)
		var m: Vector4 = a.motion[j].lerp(b.motion[j], weight)
		var kart = world.karts[j]
		kart.visible = true
		kart.position = Vector3(pos.x, pos.y, pos.z)
		kart.rotation = Vector3(m.x, -lerp_angle(p.w, q.w, weight), 0)
		var flags: int = state.effects[j]
		kart.shield.visible = bool(flags & 1)
		kart.fire.visible = bool(flags & 2)
		kart.low_quality = world.low_quality
		kart.tire_fx(bool(flags & 16), bool(flags & 32), not paused)
		if kart.contact:
			kart.contact.visible = not (flags & 8)
		kart.pose(m.y, m.z, m.w, 0.0, bool(flags & 4), 0.0 if paused else dt)
		if flags & 64:
			kart.fire.scale.z += 0.32
	if world.karts.size() > a.poses.size():
		world.karts.back().visible = false
	for rotor in world.pavilions.rotors:
		rotor.rotation.z = time * 0.48
	for j in world.crates.size():
		var show := bool(state.crates & (1 << j))
		world.crates[j].visible = show
		if show:
			world.crates[j].rotation.y = time * 1.8
	world.sync_spills(state.traps)
