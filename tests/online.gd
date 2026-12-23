extends SceneTree
const Server = preload("res://tests/auth_server.gd")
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
	const Profile = preload("res://src/data/profile.gd")
	assert(Server.valid_outfit(Vector4i(2, 7, 1, 4)))
	for invalid in [null, [0, 0, 0, 0], Vector4i(-1, 0, 0, 0), Vector4i(0, 8, 0, 0), Vector4i(0, 0, 2, 0), Vector4i(0, 0, 0, Profile.DRIVERS.size())]:
		assert(not Server.valid_outfit(invalid))
	var outdated := Client.new()
	outdated.receive(1, ["challenge", "SK16-4", PackedByteArray()])
	assert(outdated.error == "版本不匹配")
	var different := Client.new()
	different.receive(1, ["challenge", Client.PROTOCOL, PackedByteArray(), PackedByteArray([1])])
	assert("配置不一致" in different.error)
	assert(server.listen("127.0.0.1", 0, "") == OK)
	var test_port: int = server.peer.host.get_local_port()
	for i in 8:
		var c := Client.new()
		c.outfit = Vector4i(i % 3, i, i % 2, i % Profile.DRIVERS.size())
		Server.identify(c, i)
		c.connect_to("127.0.0.1", test_port)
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
	a.send(1, ["whisper", b.identity, "一起比赛"])
	pump()
	assert(b.whispers[a.identity].size() == 1 and not players[2].whispers)
	assert(a.ping >= 0 and a.population > 0)
	a.command("create")
	pump()
	a.command("room_invite", players[2].identity)
	pump()
	assert(not players[2].offers)
	a.command("room_invite", b.identity)
	pump()
	players[2].command("accept_room", a.room_code)
	pump()
	assert(players[2].state == "lobby" and b.offers.has(a.identity))
	players[2].command("join", a.room_code)
	pump()
	a.command("transfer", players[2].identity)
	pump()
	assert(not b.offers and "撤销" in b.social_notice)
	players[2].command("transfer", a.identity)
	pump()
	players[2].command("leave")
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
			a.command("swap_team", b.identity)
			for i in 2:
				a.command("mode")
		pump()
		for i in size:
			players[i].command("ready")
		pump()
		for i in size:
			assert(players[i].state == "racing")
			for j in size:
				var owner = players[j ^ 1] if size == 4 and j < 2 else players[j]
				assert(players[i].users[j] == owner.identity)
				assert(players[i].outfits[j] == owner.outfit)
				assert(players[i].race.drivers[j].car.model == 0)
			players[i].send(1, ["loaded", a.serial])
		pump(30 if size == 8 else 16)
		var room = server.rooms.values()[0]
		for d in room.race.drivers:
			assert(d.car.model == 0 and d.car.tune == d.car.DEFAULTS)
		if size == 2:
			room.countdown = 0.1
			a.drive(0.0, 1)
			pump(24)
			assert(a.race.drivers[a.slot].car.spray == Profile.Motor.Spray.PERFECT_START)
			assert(room.race.drivers[a.slot].car.mini > 0 and not room.race.drivers[b.slot].car.mini)
		else:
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
			players[i].send(1, ["refresh", players[i].serial])
		pump()
		print(size, " peers OK")
	# Separate playlists, reject stale confirmations and keep matched rooms private.
	a.command("quick", "1")
	b.command("quick", "0")
	pump()
	assert(a.state == "queue" and b.state == "queue")
	b.command("leave")
	pump()
	b.command("quick", "1")
	pump()
	assert(a.state == "offer" and a.rules.mode == 1)
	a.command("confirm", "invalid")
	players[2].command("join", a.room_code)
	pump()
	assert(a.ready.is_empty() and players[2].state == "lobby" and not players[2].info.rooms)
	b.command("leave")
	pump()
	assert(a.state == "lobby" and not server.membership)
	for mode in [2, 3]:
		for c in players.slice(0, 4):
			c.command("quick", str(mode))
		pump()
		for c in players.slice(0, 4):
			assert(c.state == "offer" and c.users.size() == 4 and c.rules.mode == mode)
			c.command("confirm", c.room_code)
		pump()
		var grouped = server.rooms.values()[0]
		assert(grouped.race.teams and grouped.race.items == (mode == 3))
		for c in players.slice(0, 4):
			c.send(1, ["loaded", c.serial])
		pump()
		assert(grouped.loading == 0 and grouped.countdown < 3)
		grouped.countdown = 0
		grouped.race.deadline = 0
		pump()
		for c in players.slice(0, 4):
			assert(c.state == "podium")
			c.send(1, ["refresh", c.serial])
		pump()
	for phase in ["confirm", "load"]:
		a.command("ranked")
		b.command("ranked")
		pump()
		a.command("confirm", a.room_code)
		a.command("confirm", a.room_code)
		pump()
		assert(a.ready.size() == 1 and b.state == "offer")
		if phase == "load":
			b.command("confirm", b.room_code)
			pump()
			a.send(1, ["loaded", a.serial])
			pump()
			assert(a.loaded == 1 and b.frame == -1)
		server.tick(16)
		pump()
		assert(a.state == "lobby" and b.state == "lobby" and not server.rooms and not server.membership)
		assert(server.league.players[a.identity].games == 0 and "超时" in a.info.message)
	for mode in ["quick", "ranked", "ranked", "ranked"]:
		a.command(mode, "0")
		pump()
		assert(a.state == "queue")
		b.command(mode, "0")
		pump()
		for c in [a, b]:
			c.command("confirm", c.room_code)
		pump()
		for c in [a, b]:
			c.send(1, ["loaded", c.serial])
		pump()
		var room = server.rooms.values()[0]
		assert(room.loading == 0)
		room.countdown = 0
		for d in room.race.drivers:
			d.car.distance = room.race.track.length_m - 0.3 - d.id * 5
			d.car.recover(room.race.track)
			d.gates = 3
			d.car.speed = 40
		pump(50)
		assert(a.state == "podium" and a.results[0][0] == a.identity)
		assert(not a.can_return and not b.can_return)
		if mode == "ranked":
			assert(a.info.delta > 0 and a.info.delta == -b.info.delta)
			var points: int = a.info.points
			players.pop_front()
			a.close()
			pump(40)
			assert(not server.online.has(a.identity))
			a = Client.new()
			players.push_front(a)
			Server.identify(a, 0)
			a.connect_to("127.0.0.1", test_port)
			pump(80)
			assert(a.state == "podium" and a.results == b.results and a.info.points == points)
			assert(a.info.delta == -b.info.delta and not a.can_return)
		else:
			assert(not a.info.has("delta"))
		a.send(1, ["refresh", a.serial])
		b.send(1, ["refresh", b.serial])
		pump()
	assert(a.info.points > 1000 and server.league.players[a.identity].games == 3)
	var file := "res://.godot/ranking_%d.cfg" % OS.get_process_id()
	server.league.path = file
	server.league.save()
	var restored = Server.League.new(file)
	assert(restored.players[a.identity].games == 3 and restored.players[b.identity].team == a.identity)
	assert(restored.records == server.league.records and not restored.records.is_empty())
	server.league.path = ""
	DirAccess.remove_absolute(file)
	var previous := server.league.season
	server.league.rollover("next")
	var past := server.league.standings(a.identity, -1, 1, 0)
	assert(past.season == previous and past.personal == [1, a.info.points])
	assert(server.league.standings(a.identity, -1, 0, 0).entries.is_empty())
	assert(server.league.records == restored.records)
	var book := Server.League.new("")
	book.records[1] = {"a": 40000}
	assert(book.standings("a", 1, 0, 0).entries.is_empty())
	for driver in ["b", "a", "c"]:
		book.register(driver)
	book.settle([["b", 61.1003], ["a", 61.1008]], 1)
	book.settle([["a", 62.1], ["c", 0.0]], 1)
	var tied := book.standings("c", 1, 0, 0)
	assert(tied.personal.is_empty() and tied.entries == [[1, "a", 61100], [1, "b", 61100]])
	book.settle([["a", 55.0], ["b", 72.0]], 1)
	assert(book.standings("b", 1, 0, 0).personal == [2, 61100])
	assert(book.records[1] == {"a": 40000})
	assert(server.league.players[a.identity].stars > 0 and server.league.players[a.identity].points == 1000)
	a.command("create")
	pump()
	b.command("join", a.room_code)
	pump()
	a.command("chat", "准备好了！")
	pump()
	assert(b.chats.size() == 1 and "准备好了！" in b.chats[0])
	a.command("leave")
	b.command("leave")
	pump()
	b.command("block", a.identity)
	pump()
	assert(b.contacts.has(a.identity) and "已屏蔽" in b.contacts[a.identity][1])
	a.command("create")
	pump()
	a.command("room_invite", b.identity)
	pump()
	assert(not b.offers)
	b.command("report", a.identity)
	pump()
	assert(server.league.players[a.identity].reports == 1)
	b.command("block", a.identity)
	pump()
	assert(b.contacts.has(a.identity) and "已屏蔽" not in b.contacts[a.identity][1])
	a.command("leave")
	pump()
	server.league.rollover(Time.get_date_string_from_system(true).left(7))
	server.league.players[b.identity].points = 1400
	a.command("ranked")
	b.command("ranked")
	pump()
	assert(a.state == "queue" and b.state == "queue")
	for i in 61:
		server.tick(1)
	pump()
	assert(a.state == "offer" and b.state == "offer")
	a.command("leave")
	pump()
	a.command("create")
	pump()
	a.command("bots")
	a.command("ready")
	pump()
	assert(a.users.size() == 2 and a.users[1].begins_with("AI"))
	a.send(1, ["loaded", a.serial])
	pump()
	var practice = server.rooms.values()[0]
	practice.countdown = 0
	b.command("watch", practice.code)
	pump(90)
	assert(b.state == "racing" and b.slot == -1 and b.race.drivers[1].car.speed > 0)
	b.drive(1, 1)
	pump()
	assert(practice.inputs.size() == 1 and practice.inputs[0].seq == -1)
	practice.race.deadline = practice.race.elapsed
	pump()
	assert(a.state == "podium" and b.state == "lobby" and not server.reports.has(b.identity))
	assert(a.info.recent[0][5] == 2 and not server.league.players.has(a.users[1]))
	for c in players:
		c.close()
	server.close()
	print("ONLINE PASS")
	quit()
