extends RefCounted

# Interpolate the leader's first passage at the trailing car's exact race distance.
var distances := PackedFloat64Array()
var times := PackedFloat64Array()
var top_speed := 0.0
var best_drift := 0.0
var passes := 0
var streak := 0
var last_spray := -INF
var last_mini := 0.0
var behind := 0
var moments := []


func sample(m, elapsed: float):
	if distances.is_empty() or m.distance > distances[-1]:
		distances.append(m.distance)
		times.append(elapsed)


func sprays(m, elapsed: float):
	if m.mini > last_mini and m.spray not in [m.Spray.START, m.Spray.PERFECT_START]:
		streak = streak + 1 if elapsed - last_spray <= 1.5 else 1
		last_spray = elapsed
	elif elapsed - last_spray > 1.5:
		streak = 0
	last_mini = m.mini


func gap(distance: float, elapsed: float) -> float:
	var i := distances.bsearch(distance)
	if i == 0 and times.size() and distance == distances[0]:
		return elapsed - times[0]
	if i == 0 or i >= times.size():
		return INF
	var part := inverse_lerp(distances[i - 1], distances[i], distance)
	return maxf(0, elapsed - lerpf(times[i - 1], times[i], part))


func record(race, driver):
	var m = driver.car
	top_speed = maxf(top_speed, m.speed * 3.6)
	if m.drift and not m.wall:
		best_drift = maxf(best_drift, m.drift_age)
	for rival in race.drivers:
		if rival == driver:
			continue
		var bit := 1 << int(rival.id)
		var lead: float = m.distance - rival.car.distance
		if driver.safe > 0 or rival.safe > 0 or m.distance < 0:
			behind &= ~bit
		elif lead < -1.2:
			behind |= bit
		elif behind & bit and (lead > 1.2 or driver.finish):
			behind &= ~bit
			if rival.finish and (not driver.finish or rival.finish <= driver.finish):
				continue
			if m.speed < 8 or rival.car.speed < 0:
				continue
			passes += 1
			var late: bool = race.track.length_m * race.goal - m.distance < 120
			var score: float = m.speed - rival.car.speed + (10 if m.nitro or m.mini else 0)
			moments.append([race.elapsed, 1 if late else 0, score])
	if driver.finish:
		moments.append([driver.finish, 2, 0.0])


# Keep two strongest passes, the last late pass and the finish. Merge overlapping cuts.
func highlights(start: float, end: float) -> Array:
	var chosen := []
	var ordinary := []
	var late := []
	for event in moments:
		if event[0] < start or event[0] > end + 0.01:
			continue
		match event[1]:
			0: ordinary.append(event)
			1: late = event
			2: chosen.append(event)
	if late:
		chosen.push_front(late)
	ordinary.sort_custom(func(a, b): return a[2] > b[2])
	chosen.append_array(ordinary.slice(0, 2))
	chosen.sort_custom(func(a, b): return a[0] < b[0])
	var clips := []
	for event in chosen:
		var first := maxf(start, event[0] - 3.2)
		var last := minf(end, event[0] + (0.0 if event[1] == 2 else 1.35))
		if clips and first <= clips.back().end:
			var clip: Dictionary = clips.back()
			clip.end = last if event[1] == 2 else maxf(clip.end, last)
			if event[1] not in clip.events:
				clip.events.append(event[1])
		elif last > first:
			clips.append({"start": first, "end": last, "events": [event[1]]})
	return clips
