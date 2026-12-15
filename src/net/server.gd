extends "res://src/net/transport.gd"
const League = preload("res://src/net/league.gd")
const Room = preload("res://src/net/room.gd")
const Circuit = preload("res://src/track/circuit.gd")
var league: League
var tracks := [Circuit.new(0), Circuit.new(1), Circuit.new(2)]
var pending := {}
var ids := {}
var online := {}
var rooms := {}
var membership := {}
var queues := [[], []]
var serial := 0
var check := 0.0


func listen(address: String, port := PORT, path := "user://league.cfg") -> Error:
	league = League.new(path)
	if path and not league.path:
		return ERR_FILE_CORRUPT
	peer.set_bind_ip(address)
	peer.peer_connected.connect(challenge)
	peer.peer_disconnected.connect(drop)
	return peer.create_server(port, 64)


func challenge(client: int):
	pending[client] = crypto.generate_random_bytes(32)
	send(client, ["challenge", PROTOCOL, pending[client]])


func login(client: int, msg: Array):
	if msg.size() != 4 or msg[1] != PROTOCOL or not msg[2] is String or not msg[3] is PackedByteArray:
		return
	var key := CryptoKey.new()
	if key.load_from_string(msg[2], true) != OK:
		return
	if not crypto.verify(HashingContext.HASH_SHA256, pending[client], msg[3], key):
		return
	pending.erase(client)
	var id := key.save_to_string(true).sha256_text().left(12)
	if online.has(id):
		send(client, ["error", "车手已在线"])
		return
	league.register(id)
	ids[client] = id
	online[id] = client
	if membership.has(id):
		begin_for(id, membership[id])
	else:
		lobby(id)


func drop(client: int):
	pending.erase(client)
	if not ids.has(client):
		return
	var id: String = ids[client]
	online.erase(id)
	ids.erase(client)
	leave(id)


func leave(id: String):
	for q in queues:
		q.erase(id)
	if not membership.has(id):
		return
	var room: Room = membership[id]
	if room.race:
		var control = room.inputs[room.users.find(id)]
		control.flags = 0
		control.turn = 0.0
		control.seq = -1
		return
	membership.erase(id)
	room.users.erase(id)
	if room.owner == id and room.users:
		room.owner = room.users[0]
	room.ready.clear()
	if room.users.is_empty():
		rooms.erase(room.code)
	else:
		refresh(room)


func lobby(id: String, notice := ""):
	var listings := []
	for r in rooms.values():
		if not r.race and not r.hidden and r.users.size() < 8:
			listings.append([r.code, r.route, r.users.size(), r.mode, r.laps])
	var info := league.summary(id)
	info.rooms = listings
	info.message = notice
	info.queue = 1 if id in queues[0] else (2 if id in queues[1] else 0)
	send(online[id], ["lobby", info])


func refresh(room: Room):
	for id in room.users:
		send(online[id], ["room", room.code, room.route, room.users, room.ready, room.rules()])


func create_room(route: int, ranked: bool) -> Room:
	var code := str(randi_range(100000, 999999))
	while rooms.has(code):
		code = str(randi_range(100000, 999999))
	var r := Room.new(code, route, ranked)
	rooms[code] = r
	return r


func join_room(id: String, room: Room):
	if not room.users:
		room.owner = id
	membership[id] = room
	room.users.append(id)
	room.ready.clear()


func begin_for(id: String, room: Room):
	send(online[id], ["begin", room.serial, room.route, room.users, room.ranked, room.rules()])


func launch(room: Room):
	serial += 1
	room.begin(tracks[room.route], serial)
	for id in room.users:
		begin_for(id, room)


func receive(client: int, msg: Array):
	var action: String = msg[0]
	if pending.has(client) and action == "login":
		login(client, msg)
	if not ids.has(client) or action == "login":
		return
	var id: String = ids[client]
	var room: Room = membership.get(id)
	if room and room.race:
		if msg.size() < 2 or msg[1] != room.serial:
			return
		match action:
			"loaded":
				if id not in room.ready:
					room.ready.append(id)
			"input":
				if msg.size() == 5 and msg[2] is int and msg[3] is float and msg[4] is int:
					room.control(id, msg[2], msg[3], msg[4])
			"use", "swap":
				var driver = room.race.drivers[room.users.find(id)]
				if room.countdown > 0 or not room.race.items or driver.finish:
					return
				if action == "swap":
					driver.inventory.reverse()
				else:
					var before: int = driver.inventory.size()
					room.race.use_item(driver)
					send(client, ["item", room.serial, driver.inventory.size() < before])
			"reset":
				var d = room.race.drivers[room.users.find(id)]
				if not d.finish and d.safe <= 0 and room.countdown == 0:
					d.recover(room.race.track)
		return
	if action == "leave":
		leave(id)
		lobby(id)
		return
	var arg: String = msg[1] if msg.size() == 2 and msg[1] is String else ""
	if room:
		if action == "ready":
			if id in room.ready:
				room.ready.erase(id)
			else:
				room.ready.append(id)
			var count := room.users.size()
			if room.ready.size() == count and count >= 2 and (room.mode < 2 or count % 2 == 0):
				launch(room)
				return
		elif id == room.owner:
			match action:
				"route":
					room.route = (room.route + 1) % tracks.size()
				"mode":
					room.mode = (room.mode + 1) % 4
				"laps":
					room.laps = 1 + room.laps % 5
				"privacy":
					room.hidden = not room.hidden
				"transfer", "kick_room", "swap_team":
					if arg == id or arg not in room.users:
						return
					if action == "transfer":
						room.owner = arg
					elif action == "kick_room":
						leave(arg)
						lobby(arg, "已被移出房间")
						return
					else:
						var i := room.users.find(id)
						var j := room.users.find(arg)
						room.users[i] = arg
						room.users[j] = id
				_:
					return
			room.ready.clear()
		else:
			return
		refresh(room)
		return
	if id in queues[0] or id in queues[1]:
		return
	match action:
		"create", "join":
			room = create_room(0, false) if action == "create" else rooms.get(arg)
			if not room or room.race or room.users.size() >= 8:
				lobby(id, "房间不可加入")
				return
			join_room(id, room)
			refresh(room)
		"quick", "ranked":
			var q: Array = queues[int(action == "ranked")]
			if not q:
				q.append(id)
				lobby(id)
			else:
				room = create_room(randi_range(0, 2), action == "ranked")
				join_room(q.pop_front(), room)
				join_room(id, room)
				launch(room)
		"refresh":
			lobby(id)
		"friend", "remove", "found", "leave_team", "invite", "accept", "kick":
			lobby(id, league.social(id, action, arg))
			if online.has(arg) and not membership.has(arg):
				lobby(arg)


func tick(dt: float):
	poll()
	check -= dt
	if check <= 0:
		league.rollover(Time.get_date_string_from_system(true).left(7))
		check = 30
	for room in rooms.values():
		if not room.race:
			continue
		room.tick(dt)
		if room.race.done:
			var order := []
			for d in room.race.order:
				order.append([room.users[d.id], d.finish])
			if room.ranked and order[0][1]:
				league.settle(order[0][0], order[1][0])
			for id in room.users:
				membership.erase(id)
				if online.has(id):
					send(
						online[id],
						[
							"finish",
							room.serial,
							order,
							league.summary(id),
							room.race.winner(),
							room.race.scores()
						]
					)
			rooms.erase(room.code)
		elif room.loading <= 0 and room.frame % 6 == 0:
			var packet := ["state", room.serial, room.snapshot()]
			for id in room.users:
				if online.has(id):
					send(online[id], packet, true)
