extends SceneTree
const Circuit = preload("res://src/track/circuit.gd")
const Session = preload("res://src/race/session.gd")
const Motor = preload("res://src/kart/motor.gd")
const STEP := 1.0 / 120


func check_learning(track):
	var planner := Session.Planner.new(1, 0)
	var m := Motor.new()
	m.speed = 40
	var length: float = track.length_m / ceili(track.length_m / 52.0)
	for lap in 2:
		m.distance = lap * track.length_m + 2
		m.pos = track.sample_at(m.distance, 3 if lap == 0 else -3)
		var choice := planner.learn(track, m, lap * 40, 0)
		if lap == 1:
			assert(choice > 0)
		m.distance += length
		m.pos = track.sample_at(m.distance)
		planner.learn(track, m, lap * 40 + 1.2 + lap, 0)
	assert(planner.best[0].x < 1.3 and planner.best[0].y > 2.9)


func _initialize():
	var args := OS.get_cmdline_user_args()
	var track := Circuit.new(2, "--reverse" in args)
	check_learning(track)
	var race := Session.new(track, 0, 3, 1, 8, 0, Motor.DEFAULTS)
	race.rng.seed = 146 + race.mode
	var stats := []
	for d in race.drivers:
		stats.append({
			"drifts": 0, "boosts": 0, "double": 0, "chain": 0,
			"pads": 0, "brakes": 0, "bumps": 0, "prev": 0
		})
	while not race.done:
		race.tick(STEP, 0, false, false, false, false, true)
		for d in race.drivers:
			if d.finish:
				continue
			d.stats.record(race, d)
			var s: Dictionary = stats[d.id]
			var m := d.car
			var flags := int(m.drift != 0) + 2 * int(m.nitro > 0) + 4 * int(m.bump > 0) + 8 * int(m.pad > 0) + 16 * int(d.ai.brake)
			var rising: int = flags & ~s.prev
			s.prev = flags
			s.drifts += int(bool(rising & 1))
			s.boosts += int(bool(rising & 2))
			s.bumps += int(bool(rising & 4))
			s.brakes += int(bool(rising & 16))
			s.pads += int(rising & 8 and track.in_shortcut(m.distance))
			s.double += int(m.sprayed and m.spray == Motor.Spray.DOUBLE)
			s.chain += int(m.sprayed and m.spray == Motor.Spray.CHAIN)
	var styles := {}
	var totals := {"double": 0, "chain": 0, "pads": 0, "brakes": 0, "boosts": 0, "passes": 0}
	for d in race.order:
		var s: Dictionary = stats[d.id]
		s.erase("prev")
		s.passes = d.stats.passes
		styles[d.ai.style] = true
		assert(d.finish and d.gates == 12 and d.ai.best.size() == ceili(track.length_m / 52.0))
		match d.ai.style:
			d.ai.Style.TECH:
				totals.double += s.double
				totals.chain += s.chain
				totals.pads += s.pads
			d.ai.Style.SAFE:
				totals.brakes += s.brakes
			d.ai.Style.ATTACK:
				totals.boosts += s.boosts
				totals.passes += s.passes
		print(d.id, " ", d.ai.NAMES[d.ai.style], " ", snappedf(d.finish, 0.01), " ", s)
	assert(styles.size() == 5 and race.drivers[5].ai.mistake_until > 0)
	for key in totals:
		assert(totals[key] > 0, key)
	var gap := race.order[1].finish - race.order[0].finish
	assert(gap < 5 and race.order.back().finish - race.order[0].finish < 20)
	var guard := race.drivers[4]
	var chaser := race.drivers[1]
	chaser.finish = 0
	guard.finish = 0
	chaser.car.distance = guard.car.distance - 8
	guard.inventory = [1, 2]
	race.choose_item(guard, false)
	assert(guard.inventory == [1] and race.traps.size() == 1)
	guard.item_delay = 0
	guard.alert = 0.2
	race.choose_item(guard, false)
	assert(guard.shield > 0)
	guard.shield = 0
	guard.alert = 0
	guard.item_delay = 0
	guard.inventory = [1, 1]
	race.choose_item(guard, false)
	assert(guard.inventory == [1] and guard.shield > 0)
	print("RIVALS PASS gap=", snappedf(gap, 0.001), " ", totals)
	quit()
