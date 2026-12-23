extends RefCounted

# One planner per car. Learned lines live only for the current race and direction.
enum Style { ATTACK, SAFE, TECH, GUARD, RISK }
const NAMES := ["激进型", "稳健型", "技巧型", "防守型", "冒险型"]
const GRID := [Style.TECH, Style.ATTACK, Style.SAFE, Style.TECH, Style.GUARD, Style.RISK, Style.ATTACK, Style.SAFE]
const CAR_WIDTH := 2.0 * preload("res://src/kart/motor.gd").RADIUS
var style: Style
var lane := 0.0
var turn := 0.0
var drift := false
var brake := false
var boost := false
var decision := 0.0
var brake_until := -1.0
var cutting := false
var sector := -1
var sector_start := 0.0
var line_sum := 0.0
var samples := 0
var penalty := 0.0
var best := {}
var mistake_until := 0.0
var last_risk := -1


func _init(id: int, start_lane: float):
	style = GRID[id]
	lane = start_lane


func learn(track, m, elapsed: float, target: float) -> float:
	if m.distance < 0:
		return target
	var count := ceili(track.length_m / 52.0)
	var next := floori(m.distance * count / track.length_m)
	if next != sector:
		if sector >= 0 and next == sector + 1 and samples > 0:
			var key := sector % count
			var cost := elapsed - sector_start + penalty
			if not best.has(key) or cost < best[key].x:
				best[key] = Vector2(cost, line_sum / samples)
		sector = next
		sector_start = elapsed
		penalty = 0
		samples = 0
		line_sum = 0
	var side: Vector2 = track.tangent(m.distance).rotated(PI / 2)
	line_sum += clampf((m.pos - track.sample_at(m.distance)).dot(side), -5.5, 5.5)
	samples += 1
	if m.wall or m.bump:
		penalty += 0.16
	if best.has(next % count):
		var previous: Vector2 = best[next % count]
		var reference: float = track.length_m / count / maxf(25, m.speed)
		return lerpf(target, previous.y, clampf(reference / previous.x - 0.55, 0.08, 0.55))
	return target


func plan(race, d):
	var track = race.track
	var m = d.car
	var level: int = race.level
	decision = [0.105, 0.068, 0.038][level]
	var look := maxf(9, m.speed * 0.43)
	var aim: float = m.distance + look
	var tangent: Vector2 = track.tangent(aim)
	var exit: Vector2 = track.tangent(aim + look * 1.4)
	var bend := tangent.angle_to(exit)
	var beyond: float = exit.angle_to(track.tangent(aim + look * 3.4))
	var apex := clampf(bend * 5.6, -3.2, 3.2)
	var target := sin(d.id * 4.6 + race.elapsed * 0.42) * (1.8 if level else 3.3)
	if level:
		target += apex * [1.25, 0.65, 0.85, 0.65, 1.45][style] - clampf(beyond, -0.8, 0.8)
		target = learn(track, m, race.elapsed, target)
	if race.items and d.inventory.size() < 2:
		target = snappedf(target, 4)
	var front := 25.0 if style == Style.ATTACK else 16.0
	var rear := 14.0
	var blocked := false
	for other in race.drivers:
		if other == d or other.finish:
			continue
		var gap: float = other.car.distance - m.distance
		if gap > front or gap < -rear:
			continue
		var lateral: float = m.forward().cross(other.car.pos - m.pos)
		if gap > 0 and absf(lateral) < CAR_WIDTH + (1.0 if style == Style.SAFE else 0.4):
			front = gap
			blocked = true
			var pass_side := -1.0 if lateral >= 0 else 1.0
			if style == Style.ATTACK and absf(apex) > 0.75 and absf(lane) < 3.0:
				pass_side = signf(apex)
			target = clampf(lane + pass_side * (CAR_WIDTH + 1.2), -5.5, 5.5)
		elif style == Style.GUARD and not blocked and gap < -4 and race.enemy(d, other):
			rear = -gap
			target = clampf(lane + lateral, -4.5, 4.5)
	var shortcut := false
	if level and (style in [Style.TECH, Style.RISK] or (style == Style.ATTACK and blocked)):
		var sc: Dictionary = track.shortcut
		var offset := fposmod(aim, track.length_m) - float(sc.pad)
		var width: float = sc.end - sc.start
		if offset > -width and offset < width * 0.7:
			shortcut = true
			# Commit before the road widens, then unwind the steering before the exit.
			var entry := smoothstep(-width, -width * 0.25, offset)
			var leave := smoothstep(width * 0.15, width * 0.7, offset)
			var line: float = sc.side * (14.0 if style == Style.RISK else 13.0)
			target = lerpf(target, line, entry * (1.0 - leave))
	if style == Style.RISK and absf(bend) > 0.42 and sector != last_risk and level:
		last_risk = sector
		if (sector * 17 + track.index * 7 + d.id) % 13 == 0:
			mistake_until = race.elapsed + 0.17
	if race.items and race.traps and d.shield <= 0 and not m.airborne:
		target = race.avoid_traps(d, target)
	var road: Vector2 = track.road_at(aim)
	if road.y < track.WIDTH:
		var room := road.y - 2.5
		target = road.x + clampf(target, -room, room)
	lane = move_toward(lane, target, decision * (21.0 if shortcut else (7.5 if blocked else 5.0)))
	if road.y < track.WIDTH:
		lane = clampf(lane, road.x - road.y + 2.0, road.x + road.y - 2.0)
	var error: float = m.forward().angle_to(track.sample_at(aim, lane) - m.pos)
	turn = clampf(error / 0.14, -1.0, 1.0)
	if race.elapsed < mistake_until:
		turn *= 0.35
	var sharp := absf(bend) > 0.52 or absf(beyond) > 0.85
	if style == Style.SAFE and not m.airborne and race.elapsed > brake_until + 1.2:
		if (sharp and m.speed > 54 and not drift) or (front < 5 and m.speed > 40):
			brake_until = race.elapsed + 0.09
	brake = race.elapsed < brake_until
	var threshold := 0.105 if style == Style.SAFE else (0.12 if style == Style.TECH else 0.145)
	# Start charging on gentler bends before the next straight.
	if not race.items and not m.tanks and not m.nitro:
		threshold = 0.095
	var entering := level > 0 and absf(error) > threshold and absf(bend) > 0.28 and error * bend > 0
	drift = (entering or absf(error) > 0.21 or (drift and absf(error) > 0.07)) and m.speed > 25 and (level > 0 or absf(error) > 0.34)
	if shortcut:
		cutting = false
	elif style == Style.TECH and level:
		cutting = m.drift != 0 and (cutting or (m.drift_age > 0.25 and error * m.drift < 0.06))
		if cutting:
			turn = -m.drift
			drift = true
		elif m.mini and absf(error) > 0.105 and error * bend > 0 and not m.follow_up:
			drift = true
	var straight: bool = absf(bend) < (0.42 if style == Style.ATTACK else 0.34) and not m.airborne
	var runway := absf(beyond) < (0.86 if style == Style.ATTACK else 0.58)
	var sprint: bool = track.length_m * race.goal - m.distance < 100
	boost = level > 0 and straight and (runway or sprint or m.tanks == 2) and not drift and absf(turn) < 0.5
	if race.items and d.inventory.size() and d.item_delay <= 0:
		race.choose_item(d, absf(error) < 0.19 and not brake)
