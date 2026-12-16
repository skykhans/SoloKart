extends SceneTree
const DT := 1.0 / 120


# Delay only the unreliable driving and state streams. ENet delivers the control messages directly.
class Link:
	var delayed := []
	var tick := 0
	var sent := 0
	var lost := 0
	var rng := RandomNumberGenerator.new()

	func enqueue(to: int, message: Array):
		sent += 1
		if rng.randf() < 0.02:
			lost += 1
			return
		delayed.append([tick + rng.randi_range(5, 7), to, message])

	func flush(sender: Callable):
		tick += 1
		for entry in delayed.duplicate():
			if entry[0] <= tick:
				sender.call(entry[1], entry[2])
				delayed.erase(entry)


class Host:
	extends "res://tests/auth_server.gd"
	var link := Link.new()

	func send(to: int, data: Array, fast := false):
		if fast:
			link.enqueue(to, data)
		else:
			super.send(to, data)

	func deliver(to: int, data: Array):
		super.send(to, data, true)


class Racer:
	extends "res://src/net/client.gd"
	var link := Link.new()

	func send(to: int, data: Array, fast := false):
		if fast:
			link.enqueue(to, data)
		else:
			super.send(to, data)

	func deliver(to: int, data: Array):
		super.send(to, data, true)

	func steer():
		var m = race.drivers[slot].car
		var target: Vector2 = race.track.sample_at(m.distance + 15, -2.0 if slot % 2 == 0 else 2.0) - m.pos
		var turn := clampf(m.forward().angle_to(target) * 4, -1, 1)
		drive(turn, int(m.speed < 27))


var host := Host.new()
var racers := []


func pump(count: int):
	for i in count:
		host.link.flush(host.deliver)
		host.tick(DT)
		for r in racers:
			r.link.flush(r.deliver)
			r.tick(DT)
			if r.state == "racing" and r.countdown <= 0 and i % 2 == 0:
				r.steer()
		if i % 40 == 0:
			OS.delay_usec(600)
		if (
			racers[0].state == "podium"
			and racers[0].results.size() == 4
			and racers.all(func(c): return c.state == "podium")
		):
			return


func _initialize():
	assert(host.listen("127.0.0.1", 0, "") == OK)
	var test_port: int = host.peer.host.get_local_port()
	host.link.rng.seed = 193
	for i in 4:
		var r := Racer.new()
		r.link.rng.seed = 710 + i
		Host.identify(r, i)
		r.connect_to("127.0.0.1", test_port)
		racers.append(r)
	pump(150)
	var a = racers[0]
	a.command("create")
	pump(45)
	for r in racers.slice(1):
		r.command("join", a.room_code)
	pump(45)
	a.command("mode")
	a.command("mode")
	a.command("transfer", racers[1].identity)
	pump(45)
	for r in racers:
		r.command("ready")
	pump(45)
	var room = host.rooms.values()[0]
	for r in racers:
		assert(r.state == "racing" and r.race.teams)
		r.send(1, ["loaded", a.serial])
	var race = room.race
	pump(19000)
	assert(a.state == "podium" and a.results.back()[1] > 0)
	var lost := host.link.lost
	var total := host.link.sent
	for r in racers:
		assert(r.results == a.results and r.scores == race.scores() and r.winner == race.winner())
		for i in 4:
			assert(r.results[i][0] == room.users[race.order[i].id])
		lost += r.link.lost
		total += r.link.sent
		r.close()
	host.close()
	print("Dropped %d/%d, scores %s" % [lost, total, str(a.scores)])
	print("LATENCY PASS")
	quit()
