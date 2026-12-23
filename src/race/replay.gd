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
var clips := []
var clip_index := -1
var cut := false


func set_clips(segments: Array):
	clips.clear()
	for segment in segments:
		if segment.end > times[0]:
			segment.start = maxf(times[0], segment.start)
			clips.append(segment)


func begin(highlights: bool):
	clip_index = 0 if highlights else -1
	time = clips[0].start if highlights else times[0]
	paused = false
	cut = true


func clip_title() -> String:
	var labels_now := PackedStringArray()
	for index in clips[clip_index].events:
		labels_now.append(["精彩超车", "极限反超", "冲线瞬间"][index])
	return " · ".join(labels_now)


func jump(direction: int):
	if clip_index < 0:
		seek(time + direction * 5)
	else:
		clip_index = clampi(clip_index + direction, 0, clips.size() - 1)
		time = clips[clip_index].start
	cut = true


func at_end() -> bool:
	return time >= duration() if clip_index < 0 else clip_index == clips.size() - 1 and time >= clips[-1].end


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
				if m.drift_quality() >= 0.8:
					flags |= 128
		if m.mini and m.spray in [m.Spray.DOUBLE, m.Spray.CHAIN, m.Spray.LAND, m.Spray.DRAG]:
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
		if clip_index < 0:
			seek(time + dt)
		else:
			var clip: Dictionary = clips[clip_index]
			time += dt * (0.55 if clip.end - time < 1.2 else 1.0)
			if time >= clip.end:
				if clip_index + 1 < clips.size():
					jump(1)
				else:
					time = clip.end
					paused = true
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
		var airborne := bool(flags & 8)
		var spray: float = 0.0 if airborne else world.coverage * smoothstep(12, 50, m.z)
		kart.tire_fx(not airborne and bool(flags & 16), bool(flags & 32), not paused, bool(flags & 128), spray, world.snowy)
		if kart.contact:
			kart.contact.visible = not airborne
		var landing := 0.0
		if not cut and not airborne:
			if kart.droop > 0 and not paused:
				kart.land(world.coverage, world.snowy)
				landing = preload("res://src/kart/motor.gd").LAND_WINDOW
			else:
				landing = maxf(0, kart.last_landing - (0.0 if paused else dt))
		kart.pose(m.y, m.z, m.w, landing, bool(flags & 4), 0.0 if paused else dt, Vector2.ZERO, airborne)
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
