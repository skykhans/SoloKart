extends "res://src/net/transport.gd"
const League = preload("res://src/net/league.gd")
const Room = preload("res://src/net/room.gd")
const Circuit = preload("res://src/track/circuit.gd")
var digest := simulation_digest()
var league: League
var tracks := {}
var pending := {}
var ids := {}
var online := {}
var outfits := {}
var rooms := {}
var membership := {}
var reports := {}
var queues := [[], [], [], [], []]
var serial := 0
var check := 0.0


func listen(address: String, port := PORT, path := "user://league.cfg", websocket := false) -> Error:
	league = League.new(path)
	if path and not league.path:
		return ERR_FILE_CORRUPT
	peer = WebSocketMultiplayerPeer.new() if websocket else ENetMultiplayerPeer.new()
	peer.peer_connected.connect(challenge)
	peer.peer_disconnected.connect(drop)
	if websocket:
		return peer.create_server(port, address)
	peer.set_bind_ip(address)
	return peer.create_server(port, 64)


func challenge(client: int):
	if ids.size() + pending.size() >= 64:
		peer.disconnect_peer(client)
		return
	var nonce := crypto.generate_random_bytes(32)
	pending[client] = {"nonce": nonce, "timeout": 10.0}
	send(client, ["challenge", PROTOCOL, nonce, digest])


static func valid_outfit(value) -> bool:
	const Profile = preload("res://src/data/profile.gd")
	return (
		value is Vector4i
		and value.x >= 0 and value.x < Room.Motor.MODELS.size()
		and value.y >= 0 and value.y < Profile.PAINTS.size()
		and value.z >= 0 and value.z < Profile.HELMET_PRICES.size()
		and value.w >= 0 and value.w < Profile.DRIVERS.size()
	)


func login(client: int, msg: Array):
	if msg.size() != 5 or msg[1] != PROTOCOL or not msg[2] is String or not msg[3] is PackedByteArray:
		return
	if not valid_outfit(msg[4]):
		send(client, ["error", "车库外观配置无效"])
		return
	var key := CryptoKey.new()
	if key.load_from_string(msg[2], true) != OK:
		return
	if not crypto.verify(HashingContext.HASH_SHA256, pending[client].nonce, msg[3], key):
		return
	var id := key.save_to_string(true).sha256_text().left(12)
	if online.has(id):
		send(client, ["error", "车手已在线"])
		return
	pending.erase(client)
	league.register(id)
	ids[client] = id
	online[id] = client
	outfits[id] = msg[4]
	if reports.has(id):
		send(client, reports[id].packet)
	elif membership.has(id):
		begin_for(id, membership[id])
	else:
		lobby(id)


func drop(client: int):
	pending.erase(client)
	if not ids.has(client):
		return
	var id: String = ids[client]
	online.erase(id)
	outfits.erase(id)
	clear_invitations(id)
	ids.erase(client)
	if not reports.has(id):
		leave(id)


func leave(id: String):
	for q in queues:
		q.erase(id)
	if not membership.has(id):
		return
	var room: Room = membership[id]
	if room.matched and not room.race:
		cancel(room, "有车手取消了匹配")
		return
	if room.race:
		if room.loading > 0:
			room.ready.erase(id)
			loading_status(room)
		var control = room.inputs[room.users.find(id)]
		control.flags = 0
		control.turn = 0.0
		control.seq = -1
		return
	membership.erase(id)
	room.users.erase(id)
	if room.owner == id:
		revoke(room)
		if room.users:
			room.owner = room.users[0]
	room.ready.clear()
	if room.users.is_empty():
		rooms.erase(room.code)
	else:
		refresh(room)


func queue_for(id: String) -> int:
	for i in queues.size():
		if id in queues[i]:
			return i
	return -1


func offer(room: Room):
	for id in room.users:
		if not online.has(id):
			continue
		send(
			online[id],
			[
				"offer",
				room.code,
				room.route,
				room.mode,
				room.ranked,
				room.users,
				room.ready,
				room.confirmation
			]
		)


func loading_status(room: Room):
	for id in room.users:
		if online.has(id):
			send(online[id], ["loading", room.serial, room.ready.size()])


func cancel(room: Room, reason: String):
	rooms.erase(room.code)
	for id in room.users:
		membership.erase(id)
		if online.has(id):
			lobby(id, reason)


func lobby(id: String, notice := ""):
	if not online.has(id):
		return
	var listings := []
	for r in rooms.values():
		if not r.race and not r.matched and not r.hidden and r.users.size() < 8:
			listings.append([r.code, r.route, r.users.size(), r.mode, r.laps])
	var info := league.summary(id)
	info.rooms = listings
	info.message = notice
	info.queue = queue_for(id)
	send(online[id], ["lobby", info])


func refresh(room: Room):
	for id in room.users:
		if reports.has(id) or not online.has(id):
			continue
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
	clear_invitations(id)
	membership[id] = room
	room.users.append(id)
	room.ready.clear()


func begin_for(id: String, room: Room):
	send(online[id], ["begin", room.serial, room.route, room.users, room.ranked, room.rules(), room.outfits])


func launch(room: Room):
	revoke(room)
	serial += 1
	if not tracks.has(room.route):
		tracks[room.route] = Circuit.new(room.route)
	room.outfits = room.users.map(func(id): return outfits.get(id, Vector4i.ZERO))
	room.begin(tracks[room.route], serial)
	for id in room.users:
		begin_for(id, room)


func revoke(room: Room):
	var invited := room.invitations.keys()
	room.invitations.clear()
	for id in invited:
		contacts(id, "房间邀请已撤销")


func clear_invitations(id: String):
	for room in rooms.values():
		room.invitations.erase(id)


func related(id: String, other: String) -> bool:
	var p = league.players[id]
	var q = league.players[other]
	if other in p.get("blocked", []) or id in q.get("blocked", []):
		return false
	return other != id and (other in p.friends or (p.team != "" and q.team == p.team))


func status(id: String) -> String:
	if not online.has(id):
		return "离线"
	if reports.has(id):
		return "结算中"
	if membership.has(id):
		var room: Room = membership[id]
		if room.race:
			return "比赛中"
		return "匹配中" if room.matched else "房间中"
	return "匹配中" if queue_for(id) >= 0 else "大厅"


func contacts(id: String, notice := ""):
	if not online.has(id):
		return
	var p = league.players[id]
	var list := {}
	for other in p.friends + p.requests + p.invites + p.get("blocked", []):
		list[other] = []
	if p.team:
		for other in league.players:
			if other != id and league.players[other].team == p.team:
				list[other] = []
	for other in list:
		var tags := []
		if other in p.friends:
			tags.append("好友")
		if other in p.requests:
			tags.append("好友申请")
		if other in p.invites:
			tags.append("入队邀请")
		if other in p.get("blocked", []):
			tags.append("已屏蔽")
		if p.team and league.players[other].team == p.team:
			tags.append("队长" if other == p.team else "队友")
		list[other] = [status(other) if related(id, other) else "", tags]
	var offers := {}
	for room in rooms.values():
		if id in room.invitations and related(id, room.owner):
			offers[room.owner] = [room.code, room.route, room.mode]
	send(online[id], ["contacts", list, offers, p.team, notice])


func invite_driver(id: String, room: Room, other: String):
	if other not in online or not related(id, other) or status(other) != "大厅":
		contacts(id, "只能邀请大厅中的好友或队友")
		return
	if room.users.size() >= 8:
		contacts(id, "房间已满")
		return
	if id in league.players[other].get("blocked", []):
		contacts(id, "对方已屏蔽来自你的邀请")
		return
	room.invitations[other] = 30.0
	contacts(other, "收到房间邀请，请在 30 秒内回应")
	contacts(id, "已发出房间邀请")


func receive(client: int, msg: Array):
	var action: String = msg[0]
	if pending.has(client) and action == "login":
		login(client, msg)
	if not ids.has(client) or action == "login":
		return
	var id: String = ids[client]
	var room: Room = membership.get(id)
	if reports.has(id):
		if action not in ["rejoin", "refresh"] or msg.size() != 2 or msg[1] != reports[id].packet[1]:
			return
		reports.erase(id)
		if action == "rejoin" and room:
			refresh(room)
		else:
			leave(id)
			lobby(id)
		return
	if room and room.race:
		if msg.size() < 2 or msg[1] != room.serial:
			return
		match action:
			"loaded":
				if room.loading > 0 and id not in room.ready:
					room.ready.append(id)
					loading_status(room)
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
	if room and room.matched:
		if action == "leave":
			cancel(room, "有车手取消了匹配")
		elif action == "confirm" and msg.size() == 2 and msg[1] == room.code and id not in room.ready:
			room.ready.append(id)
			if room.ready.size() == room.users.size():
				launch(room)
			else:
				offer(room)
		return
	if action == "leave":
		leave(id)
		lobby(id)
		return
	var arg: String = msg[1] if msg.size() == 2 and msg[1] is String else ""
	if action == "contacts":
		contacts(id)
		return
	if room:
		if action == "room_invite" and id == room.owner:
			invite_driver(id, room, arg)
			return
		if action == "chat" and not arg.is_empty():
			var text := arg.left(40)
			for peer_id in room.users:
				if online.has(peer_id) and id not in league.players[peer_id].get("blocked", []):
					send(online[peer_id], ["chat", id, text])
			return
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
					room.route = (room.route + 1) % Circuit.NAMES.size()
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
						revoke(room)
						room.owner = arg
					elif action == "kick_room":
						leave(arg)
						if not reports.has(arg):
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
	if queue_for(id) >= 0:
		return
	match action:
		"accept_room", "decline_room":
			room = rooms.get(arg)
			if not room or not room.invitations.has(id) or not related(id, room.owner):
				contacts(id, "房间邀请已失效")
				return
			room.invitations.erase(id)
			if action == "decline_room" or room.users.size() >= 8:
				contacts(id, "已拒绝邀请" if action == "decline_room" else "房间已满")
				return
			join_room(id, room)
			refresh(room)
		"create", "join":
			room = create_room(0, false) if action == "create" else rooms.get(arg)
			if not room or room.matched or room.race or room.users.size() >= 8:
				lobby(id, "房间不可加入")
				return
			join_room(id, room)
			refresh(room)
		"quick", "ranked":
			if action == "quick" and arg not in ["0", "1", "2", "3"]:
				return
			var index := RANKED if action == "ranked" else int(arg)
			var q: Array = queues[index]
			clear_invitations(id)
			q.append(id)
			if q.size() < MATCH_SIZE[index]:
				lobby(id)
				return
			room = create_room(randi_range(0, Circuit.NAMES.size() - 1), index == RANKED)
			room.matched = true
			room.mode = 0 if room.ranked else index
			for driver in q:
				join_room(driver, room)
			q.clear()
			offer(room)
		"standings":
			if msg.size() != 4 or not (msg[1] is int and msg[2] is int and msg[3] is int):
				return
			if msg[1] < -1 or msg[1] >= Circuit.NAMES.size() or msg[2] < 0 or msg[2] > league.history.size():
				return
			send(client, ["standings", league.standings(id, msg[1], msg[2], msg[3])])
		"refresh":
			lobby(id)
		"friend", "remove", "found", "leave_team", "invite", "accept", "kick", "block", "report":
			var result := league.social(id, action, arg)
			lobby(id, result)
			contacts(id, result)
			if action != "report" and online.has(arg) and not membership.has(arg) and not reports.has(arg):
				lobby(arg)
				contacts(arg)


func settle(room: Room):
	var order := []
	for d in room.race.order:
		order.append([room.users[d.id], d.finish])
	var delta := 0
	if room.ranked and order[0][1]:
		delta = league.settle(order, room.route)
	var winner := room.race.winner()
	var scores := room.race.scores()
	for id in room.users:
		if room.matched:
			membership.erase(id)
		var info := league.summary(id)
		if room.ranked:
			info.delta = delta if id == order[0][0] else -delta
		var packet := ["finish", room.serial, order, info, winner, scores, room.rules(), not room.matched]
		reports[id] = {"packet": packet, "remaining": 60.0}
		if online.has(id):
			send(online[id], packet)
	if room.matched:
		rooms.erase(room.code)
	else:
		room.race = null
		room.ready.clear()
		room.inputs.clear()


func tick(dt: float):
	poll()
	for client in pending.keys():
		pending[client].timeout -= dt
		if pending[client].timeout <= 0:
			pending.erase(client)
			peer.disconnect_peer(client)
	for id in reports.keys():
		if not online.has(id):
			reports[id].remaining -= dt
			if reports[id].remaining <= 0:
				reports.erase(id)
				leave(id)
	check -= dt
	if check <= 0:
		league.rollover(Time.get_date_string_from_system(true).left(7))
		check = 30
	for room in rooms.values():
		if not room.race:
			for id in room.invitations.keys():
				room.invitations[id] -= dt
				if room.invitations[id] <= 0:
					room.invitations.erase(id)
					contacts(id, "房间邀请已过期")
			if room.matched:
				room.confirmation -= dt
				if room.confirmation <= 0:
					cancel(room, "匹配确认超时，本局未开始")
			continue
		if room.loading > 0 and room.ready.size() < room.users.size():
			room.loading -= dt
			if room.loading <= 0:
				cancel(room, "赛道加载超时，本局未开始，未计分")
			continue
		room.tick(dt)
		if room.race.done:
			settle(room)
		elif room.loading <= 0 and room.frame % 6 == 0:
			var packet := ["state", room.serial, room.snapshot()]
			for id in room.users:
				if online.has(id):
					send(online[id], packet, true)
