extends RefCounted

const Motor = preload("res://src/kart/motor.gd")
const Planner = preload("res://src/race/planner.gd")
const MODES := ["个人竞速", "个人道具", "组队竞速", "组队道具", "计时赛", "巡回杯", "自由训练"]
const TRIAL := 4
const CUP := 5
const PRACTICE := 6
const NAMES := ["你", "阿澈", "栗子", "青柠", "流星", "小麦", "千夏", "白夜"]
const COLORS := ["438d7b", "30558b", "b57741", "a34030", "664987", "c88987", "c79849", "343735"]
const SCORE := [10, 8, 6, 5, 4, 3, 2, 1]
const ITEMS := ["涡轮包", "护盾", "黏胶带", "牵引环", "泡泡云", "扰流圈"]
const HELP := ["立即加速", "抵挡一次干扰", "在身后布置减速带", "追赶前方对手", "让前车减速", "干扰附近对手"]


class Driver:
	var id: int
	var car := Motor.new()
	var laps := []
	var finish := 0.0
	var fastest := INF
	var ai: Planner
	var stats := preload("res://src/race/stats.gd").new()
	var protection := 0.0
	var slow := 0.0
	var shield := 0.0
	var alert := 0.0
	var unstable := 0.0
	var stuck := 0.0
	var inventory := []
	var item_delay := 0.0
	var gates := 0
	var splits := []
	var safe := 0.0
	var tow := -1
	var pickup := 0.0

	func recover(course):
		car.recover(course)
		safe = 1.6
		slow = 0
		unstable = 0
		alert = 0
		shield = 0
		tow = -1
		stuck = 0

	func hit(duration: float, slide := false):
		if protection > 0 or safe > 0:
			return
		if shield > 0:
			shield = 0
		else:
			if slide:
				unstable = duration
			else:
				slow = duration
				car.speed *= 0.57
		protection = duration + 1.3


var track
var mode: int
var goal: int
var level: int
var teams: bool
var items: bool
var drivers: Array[Driver] = []
var order: Array[Driver] = []
var elapsed := 0.0
var deadline := INF
var done := false
var boxes := []
var traps := {}
var trap_id := 0
var rng := RandomNumberGenerator.new()
var message := ""
var message_time := 0.0
var ranked := true
var comparison := []
var samples := PackedVector4Array()
const Replay = preload("res://src/race/replay.gd")
var replay: Replay
var tick_number := 0
var drift_count := 0
var minis := 0
var uses := 0
var partial_lap := false


func _init(course, rule: int, laps: int, difficulty: int, count: int, model: int, tune: Array):
	track = course
	mode = rule
	goal = laps
	level = difficulty
	teams = mode in [2, 3]
	items = mode in [1, 3]
	if mode in [TRIAL, PRACTICE]:
		count = 1
	else:
		deadline = 90.0 * goal + 60
	for i in count:
		var d := Driver.new()
		d.id = i
		d.car.model = model if i == 0 else i % 3
		if i == 0:
			d.car.tune = tune
		d.ai = Planner.new(i, 0.0 if count == 1 else (-3.0 if i % 2 == 0 else 3.0))
		d.car.distance = -13 - floori(i / 2.0) * 6.0 - i % 2 * 1.5
		d.car.recover(track)
		d.car.pos = track.sample_at(d.car.distance, d.ai.lane)
		drivers.append(d)
	order = drivers.duplicate()
	if items:
		for i in 9:
			var s: float = (i + 0.6) * track.length_m / 9
			var road: Vector2 = track.road_at(s)
			for slot in [-1, 0, 1]:
				var lane: float = road.x + slot * minf(4, road.y - 1.6)
				boxes.append({"pos": track.sample_at(s, lane), "height": track.height(s), "timer": 0.0})


func speak(msg: String):
	message = msg
	message_time = 1.25


func enemy(a: Driver, b: Driver) -> bool:
	return b != a and b.finish == 0 and (not teams or a.id % 2 != b.id % 2)


func ahead(d: Driver) -> Driver:
	var nearest: Driver
	var gap := 120.0
	for other in drivers:
		if not enemy(d, other):
			continue
		var diff: float = other.car.distance - d.car.distance
		if diff > 0 and diff < gap:
			nearest = other
			gap = diff
	return nearest


func use_item(d: Driver):
	if d.inventory.is_empty() or d.item_delay > 0 or d.finish > 0:
		return
	var item: int = d.inventory[0]
	var target := ahead(d)
	if item in [3, 4] and not target:
		if d.id == 0:
			speak("前方 120 米内没有对手")
		return
	match item:
		0:
			d.car.nitro = 2.2
		1:
			d.shield = 6.0
		2:
			trap_id += 1
			traps[trap_id] = {
				"pos": d.car.pos - d.car.forward() * 2.2,
				"height": track.height(d.car.distance - 2.2),
				"owner": d,
				"until": elapsed + 10
			}
		3:
			d.tow = target.id
			d.car.nitro = 2.8
		4:
			if target.alert > 0 or target.protection > 0 or target.safe > 0:
				if d.id == 0:
					speak("前车已被锁定或受保护")
				return
			target.alert = 0.78
		5:
			var hit := false
			for other in drivers:
				if enemy(d, other) and d.car.pos.distance_squared_to(other.car.pos) < 576.0:
					other.hit(1.6, true)
					hit = true
			if not hit:
				if d.id == 0:
					speak("附近 24 米内没有对手")
				return
	if d.id == 0:
		speak(ITEMS[item] + "  ·  " + HELP[item])
		uses += 1
	d.inventory.pop_front()
	d.item_delay = 0.5


func update_items(dt: float):
	for box in boxes:
		if box.timer > 0.0:
			box.timer -= dt
			if box.timer > 0.0:
				continue
		for d in drivers:
			if d.finish or d.inventory.size() == 2 or d.pickup > 0:
				continue
			if absf(d.car.altitude - box.height) > 2 or d.car.pos.distance_squared_to(box.pos) > 4.84:
				continue
			var pool: Array = [1, 2, 2, 5, 0] if order[0] == d else [0, 1, 2, 3, 4, 5]
			if order.find(d) >= drivers.size() / 2.0:
				pool = [0, 0, 1, 3, 3, 4, 5] if ahead(d) else [0, 0, 1]
				# A second close-range pulse can block both slots while chasing the pack.
				if 5 in d.inventory:
					pool.erase(5)
			d.inventory.append(pool[rng.randi_range(0, pool.size() - 1)])
			d.pickup = 0.5
			box.timer = 3.0
			if d.id == 0:
				speak("获得  " + ITEMS[d.inventory.back()])
			break
	for id in traps.keys():
		var trap = traps[id]
		if elapsed >= trap.until:
			traps.erase(id)
			continue
		for d in drivers:
			if not d.car.airborne and enemy(trap.owner, d) and d.car.pos.distance_squared_to(trap.pos) < 6.0025:
				d.hit(1.2)
				traps.erase(id)
				break


func avoid_traps(d: Driver, lane: float) -> float:
	var m := d.car
	var nearest := 12.0 + 8.0 * level
	var result := lane
	for trap in traps.values():
		if not enemy(trap.owner, d) or absf(trap.height - m.altitude) > 3:
			continue
		var gap := m.forward().dot(trap.pos - m.pos)
		if gap <= 0 or gap >= nearest:
			continue
		var offset := m.forward().cross(trap.pos - m.pos)
		if absf(offset) < 3:
			nearest = gap
			result = -5.0 if offset >= 0 else 5.0
	return result


func choose_item(d: Driver, straight: bool):
	var slot := -1
	var priority := 0
	for i in d.inventory.size():
		var score := 0
		match d.inventory[i]:
			0:
				if straight and not d.car.nitro:
					score = 3
			1:
				if d.shield <= 0 and d.protection <= 0:
					var spare: bool = d.inventory.size() == 2 and (d.ai.style != Planner.Style.GUARD or d.inventory[1 - i] == 1)
					score = 10 if d.alert > 0 else int(spare)
			2, 5:
				for other in drivers:
					if not enemy(d, other):
						continue
					var gap := d.car.distance - other.car.distance
					if d.inventory[i] == 2 and gap > 0 and gap < 36:
						score = 6 if d.ai.style == Planner.Style.GUARD and gap < 16 else 2
					elif d.inventory[i] == 5 and d.car.pos.distance_squared_to(other.car.pos) < 576:
						score = 4
			3, 4:
				var target := ahead(d)
				if target and d.inventory[i] == 3 and straight and not d.car.nitro:
					score = 3
				elif target and d.inventory[i] == 4 and target.alert <= 0 and target.protection <= 0 and target.safe <= 0:
					score = 5
		if score > priority:
			slot = i
			priority = score
	if slot >= 0:
		if slot == 1:
			d.inventory.reverse()
		use_item(d)


func drive_ai(d: Driver, dt: float):
	var m = d.car
	var ai := d.ai
	ai.decision -= dt
	if ai.decision <= 0:
		ai.plan(self, d)
	var limit: float = [34.5, 40.5, 46.0][level] - d.id * 0.10
	var gas: bool = m.speed < limit
	if m.mini_window or (m.follow_up and ai.style == Planner.Style.TECH):
		gas = not m.throttle_last and (m.mini_window > 0 or m.follow_up <= m.DOUBLE_WINDOW)
	if elapsed < d.id * 0.065 or ai.brake:
		gas = false
	m.tick(dt, track, ai.turn * (0.58 if d.unstable > 0 else 1.0), gas, ai.brake, ai.drift,
		ai.boost and m.tanks > 0 and not m.nitro)
	d.stuck = d.stuck + dt if m.speed < 4 or m.forward().dot(track.tangent(m.distance)) < 0 else 0.0
	if d.stuck > 1.65:
		d.recover(track)


func separate(a: Driver, b: Driver):
	if absf(a.car.altitude - b.car.altitude) > 1.8 * Motor.KART_SCALE or a.safe > 0 or b.safe > 0 or a.finish or b.finish:
		return
	var diff := b.car.pos - a.car.pos
	var squared := diff.length_squared()
	if squared > Motor.CONTACT_LENGTH * Motor.CONTACT_LENGTH:
		return
	var normal := diff.normalized() if squared > 0.0001 else Vector2.RIGHT
	var dist := lerpf(2 * Motor.RADIUS, Motor.CONTACT_LENGTH, absf(normal.dot(a.car.forward()))) - sqrt(squared)
	if dist <= 0:
		return
	var impulse := maxf(0, (a.car.forward() * a.car.speed - b.car.forward() * b.car.speed).dot(normal)) * 0.48
	_apply_separation(a, -normal, dist, impulse)
	_apply_separation(b, normal, dist, impulse)


func _apply_separation(d: Driver, n: Vector2, dist: float, impulse: float):
	if impulse >= 2.0 and not d.car.bump:
		d.car.bump = 0.16
		d.car.bump_angle = d.car.forward().angle_to(-n) - d.car.slip
	var forward := d.car.forward()
	var side := forward.cross(n)
	# Resolve longitudinal momentum and cap the heading change from a side impact.
	d.car.speed += impulse * n.dot(forward)
	if d.car.speed > 8 and not d.car.airborne:
		d.car.travel += clampf(impulse * side / d.car.speed, -0.115, 0.115)
	d.car.pos += n * dist * 0.51
	d.car.pos -= track.wall_excess(d.car.pos, d.car.distance)


func progress(d: Driver, previous: float, dt: float):
	# Continuous projection plus four ordered timing gates per lap.
	var gate: float = (d.gates + 1) * track.length_m / 4.0
	if previous >= gate or d.car.distance < gate:
		return
	var time := elapsed - dt + dt * (gate - previous) / (d.car.distance - previous)
	d.gates += 1
	if mode != PRACTICE:
		d.splits.append(time)
	if d.gates % 4:
		return
	var lap_time: float = time - (d.laps.back() if d.laps else 0.0)
	if not partial_lap:
		d.fastest = minf(d.fastest, lap_time)
	d.laps.append(time)
	if mode == PRACTICE:
		speak("已通过起点，开始完整圈计时" if partial_lap else "本圈 %.3f 秒    最佳 %.3f 秒" % [lap_time, d.fastest])
		partial_lap = false
		message_time = 3
	elif d.laps.size() == goal:
		d.finish = time
		deadline = minf(deadline, time + 20)


func tick(
	dt: float,
	turn: float,
	gas: bool,
	brake: bool,
	shift: bool,
	nitro: bool,
	auto_drive := false,
	controls := []
):
	if done:
		return
	elapsed += dt
	message_time -= dt
	if mode == TRIAL and tick_number % 6 == 0:
		var m := drivers[0].car
		samples.append(Vector4(m.pos.x, m.travel + m.slip, m.pos.y, m.altitude))
	tick_number += 1
	for d in drivers:
		if d.finish:
			continue
		var m := d.car
		var previous := m.distance
		d.safe -= dt
		d.shield -= dt
		d.slow -= dt
		d.unstable -= dt
		d.protection -= dt
		d.item_delay -= dt
		d.pickup -= dt
		if d.alert > 0:
			d.alert -= dt
			if d.alert <= 0:
				d.hit(1.45)
		if (
			d.tow >= 0
			and (
				not m.nitro
				or drivers[d.tow].finish
				or drivers[d.tow].car.distance - m.distance > 120
				or drivers[d.tow].car.distance < m.distance
			)
		):
			d.tow = -1
			m.nitro = 0
		if d.id < controls.size():
			var c = controls[d.id]
			m.automatic = bool(c.flags & 16)
			m.tick(
				dt,
				track,
				c.turn * (0.58 if d.unstable > 0 else 1.0),
				bool(c.flags & 1),
				bool(c.flags & 2),
				bool(c.flags & 4),
				bool(c.flags & 8) and not items
			)
		elif d.id or auto_drive:
			drive_ai(d, dt)
		else:
			var sliding := m.drift
			m.tick(
				dt, track, turn * (0.58 if d.unstable > 0 else 1.0), gas, brake, shift, nitro and not items
			)
			if not sliding and m.drift:
				drift_count += 1
			if m.sprayed:
				minis += 1
		if items:
			m.charge = 0
			m.tanks = 0
			if d.slow > 0:
				m.speed = minf(m.speed, 24)
		progress(d, previous, dt)
		if not controls and (replay or not auto_drive):
			if drivers.size() > 1:
				d.stats.sample(m, elapsed)
			d.stats.sprays(m, elapsed)
	for i in maxi(controls.size(), int(replay != null)):
		var d := drivers[i]
		if not d.finish or d.finish > elapsed - dt:
			d.stats.record(self, d)
	for i in drivers.size():
		for j in range(i):
			separate(drivers[i], drivers[j])
	sort_order()
	if items:
		update_items(dt)
	done = elapsed >= deadline or order.back().finish > 0
	if replay:
		replay.capture(self)


func sort_order():
	for i in range(1, order.size()):
		var key_d := order[i]
		var j := i - 1
		while j >= 0 and in_front(key_d, order[j]):
			order[j + 1] = order[j]
			j -= 1
		order[j + 1] = key_d


func in_front(a: Driver, b: Driver) -> bool:
	if a.finish != b.finish:
		return a.finish > 0 and (not b.finish or a.finish < b.finish)
	if not a.finish and a.car.distance != b.car.distance:
		return a.car.distance > b.car.distance
	return a.id < b.id


func scores() -> Array:
	var result := [0, 0]
	for i in order.size():
		if order[i].finish:
			result[order[i].id % 2] += SCORE[i]
	return result


func winner() -> int:
	if not order[0].finish:
		return -1
	if mode == 2:
		var total := scores()
		if total[0] != total[1]:
			return int(total[1] > total[0])
	return order[0].id % 2 if teams else order[0].id
