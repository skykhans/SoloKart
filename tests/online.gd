extends SceneTree
const Server = preload("res://src/net/server.gd")
const Client = preload("res://src/net/client.gd")
const DT := 1.0 / 120
var server := Server.new()
var players := []


func pump(count := 16):
	for i in count:
		server.tick(DT)
		for c in players:
			c.tick(DT)
		OS.delay_usec(600)


func _initialize():
	assert(server.listen("127.0.0.1", 39472, "") == OK)
	for i in 8:
		var c := Client.new()
		c.connect_to("127.0.0.1", 39472, "")
		players.append(c)
	pump(120)
	print("connected ", server.online.size())
	for c in players:
		assert(c.state == "lobby", c.state)
	var a = players[0]
	var b = players[1]
	a.command("friend", b.identity)
	pump()
	b.command("friend", a.identity)
	pump()
	a.command("found")
	a.command("invite", b.identity)
	pump()
	b.command("accept", a.identity)
	pump()
	assert(b.info.roster.size() == 2)
	a.command("create")
	pump()
	for i in [1, 2]:
		players[i].command("join", a.room_code)
	pump()
	b.command("mode")
	pump()
	assert(a.rules.mode == 0)
	for i in 2:
		a.command("mode")
	pump()
	for i in 3:
		players[i].command("ready")
	pump()
	assert(a.state == "room" and a.ready.size() == 3)
	a.command("swap_team", b.identity)
	pump()
	assert(a.users[0] == b.identity and not a.ready)
	a.command("kick_room", players[2].identity)
	pump()
	assert(players[2].state == "lobby" and a.users.size() == 2)
	a.command("leave")
	pump()
	assert(b.rules.owner == b.identity)
	b.command("leave")
	pump()
	for size in [2, 4, 8]:
		a.command("create")
		pump()
		for i in range(1, size):
			players[i].command("join", a.room_code)
		pump()
		assert(a.users.size() == size)
		a.command("route")
		if size == 2:
			a.command("mode")
		if size == 4:
			for i in 2:
				a.command("mode")
		pump()
		for i in size:
			players[i].command("ready")
		pump()
		for i in size:
			assert(players[i].state == "racing")
			players[i].send(1, ["loaded", a.serial])
		pump()
		var room = server.rooms.values()[0]
		room.countdown = 0
		for step in 20:
			for i in size:
				players[i].drive(0.0, 1)
			pump(5)
		assert(a.frame > 50 and b.race.drivers[0].car.speed > 5)
		if size == 8:
			for step in 3000:
				if a.state == "podium":
					break
				for c in players:
					var m = c.race.drivers[c.slot].car
					var lane: float = (c.slot % 4 - 1.5) * 2.0
					var target: Vector2 = (
						c.race.track.sample_at(m.distance + maxf(9, m.speed * 0.5), lane) - m.pos
					)
					var turn: float = clampf(m.forward().angle_to(target) * 6, -1, 1)
					if (step + c.slot) % 17 != 0:
						c.drive(turn, int(m.speed < 30))
				for j in 5:
					server.tick(DT)
					for c in players:
						c.tick(DT)
				if step % 10 == 0:
					OS.delay_usec(500)
			print(a.results)
			assert(a.state == "podium" and a.results.back()[1] > 0)
			for c in players:
				assert(c.results == a.results)
		else:
			if size == 4:
				for i in 4:
					room.race.drivers[i].finish = [32, 30, 33, 31][i]
			room.race.deadline = room.race.elapsed
		pump()
		for i in size:
			assert(players[i].state == "podium")
			if size == 4:
				assert(players[i].scores == [11, 18] and players[i].winner == 1)
			players[i].command("refresh")
		pump()
		print(size, " peers OK")
	for mode in ["quick", "ranked", "ranked", "ranked"]:
		a.command(mode)
		pump()
		assert(a.state == "queue")
		b.command(mode)
		pump()
		var room = server.rooms.values()[0]
		room.loading = 0
		room.countdown = 0
		for d in room.race.drivers:
			d.car.distance = room.race.track.length_m - 0.3 - d.id * 5
			d.car.recover(room.race.track)
			d.gates = 3
			d.car.speed = 40
		pump(50)
		assert(a.state == "podium" and a.results[0][0] == a.identity)
		a.command("refresh")
		b.command("refresh")
		pump()
	assert(a.info.points > 1000 and server.league.players[a.identity].games == 3)
	var file := "res://.godot/ranking_%d.cfg" % OS.get_process_id()
	server.league.path = file
	server.league.save()
	var restored = Server.League.new(file)
	assert(restored.players[a.identity].games == 3 and restored.players[b.identity].team == a.identity)
	server.league.path = ""
	DirAccess.remove_absolute(file)
	server.league.rollover("next")
	assert(server.league.players[a.identity].stars > 0 and server.league.players[a.identity].points == 1000)
	for c in players:
		c.close()
	server.close()
	print("ONLINE PASS")
	quit()
