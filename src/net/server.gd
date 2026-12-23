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
var account_dir := OS.get_environment("SOLOKART_ACCOUNTS")
var sessions := {}
var session_check := 0.0
var outfits := {}
var labels := {}
var flames := {}
var last_chat := {}
var ranked_wait := {}
var match_check := 0.0
var rooms := {}
var membership := {}
var reports := {}
var queues := [[], [], [], [], []]
var serial := 0
var check := 0.0


func listen(address: String, port := PORT, path := "user://league.cfg") -> Error:
	if not account_dir:
		var home := OS.get_environment("USERPROFILE" if OS.has_feature("windows") else "HOME")
		account_dir = home.path_join(".solokart/accounts")
	league = League.new(path)
	if path and not league.path:
		return ERR_FILE_CORRUPT
	peer = ENetMultiplayerPeer.new()
	peer.peer_connected.connect(challenge)
	peer.peer_disconnected.connect(drop)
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


func account_session(id: String) -> String:
	if account_dir.is_empty() or id.length() != 17 or not id.begins_with("u") or not id.substr(1).is_valid_hex_number():
		return ""
	var file := FileAccess.open(account_dir.path_join(id + ".json"), FileAccess.READ)
	if not file:
		return ""
	var account = JSON.parse_string(file.get_as_text())
	if account is not Dictionary or account.get("expires", 0) <= Time.get_unix_time_from_system() * 1000:
		return ""
	return account.get("session", "")


func login(client: int, msg: Array):
	if msg.size() != 7 or msg[1] != PROTOCOL or not msg[2] is String or not msg[3] is PackedByteArray:
		return
	if not valid_outfit(msg[4]) or msg[5] is not String or msg[6] is not int or msg[6] not in [0, 1, 2]:
		send(client, ["error", "车库外观配置无效"])
		return
	var id: String = msg[2]
	var session := account_session(id)
	if not session or not crypto.constant_time_compare(
		crypto.hmac_digest(HashingContext.HASH_SHA256, session.hex_decode(), pending[client].nonce), msg[3]
	):
		send(client, ["error", "账号登录已失效，请重新登录"])
		return
	if online.has(id) and sessions[online[id]] != session:
		revoke_session(online[id])
	if online.has(id):
		send(client, ["error", "车手已在线"])
		return
	pending.erase(client)
	sessions[client] = session
	league.register(id)
	ids[client] = id
	online[id] = client
	outfits[id] = msg[4]
	labels[id] = msg[5].strip_escapes().strip_edges().left(16)
	flames[id] = msg[6]
	if reports.has(id):
		send(client, reports[id].packet)
	elif membership.has(id):
		begin_for(id, membership[id])
	else:
		lobby(id)


func revoke_session(client: int):
	drop(client)
	peer.disconnect_peer(client)


func drop(client: int):
	pending.erase(client)
	sessions.erase(client)
	if not ids.has(client):
		return
	var id: String = ids[client]
	online.erase(id)
	outfits.erase(id)
	labels.erase(id)
	flames.erase(id)
	last_chat.erase(id)
	clear_invitations(id)
	ids.erase(client)
	if not reports.has(id):
		leave(id)


func leave(id: String):
	ranked_wait.erase(id)
	for q in queues:
		q.erase(id)
	if not membership.has(id):
		return
	var room: Room = membership[id]
	if id in room.spectators:
		room.spectators.erase(id)
		membership.erase(id)
		return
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
		if not r.matched and not r.hidden and (r.race or r.users.size() < 8):
			listings.append([r.code, r.route, r.users.size(), r.mode, r.laps, r.race != null])
	var info := league.summary(id)
	info.rooms = listings
	info.message = notice
	info.queue = queue_for(id)
	send(online[id], ["lobby", info])


func refresh(room: Room):
	for id in room.users:
		if reports.has(id) or not online.has(id):
			continue
		send(online[id], ["room", room.code, room.route, room.users, room.ready, room.rules(), room.users.map(func(uid): return labels.get(uid, ""))])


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
	room.bots = mini(room.bots, 8 - room.users.size())
	room.ready.clear()


func begin_for(id: String, room: Room):
	send(online[id], ["begin", room.serial, room.route, room.grid, room.ranked, room.rules(), room.outfits, room.labels, room.flames])


func launch(room: Room):
	revoke(room)
	serial += 1
	if not tracks.has(room.route):
		tracks[room.route] = Circuit.new(room.route)
	room.outfits = room.users.map(func(id): return outfits.get(id, Vector4i.ZERO))
	room.labels = room.users.map(func(id): return labels[id] if labels[id] else id)
	room.flames = room.users.map(func(id): return flames[id])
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
		if id in room.spectators:
			return "观战中"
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


func chat(id: String, room: Room, msg: Array):
	var direct: bool = msg[0] == "whisper"
	if msg.size() != (3 if direct else 2) or msg.back() is not String:
		return
	var text: String = msg.back().strip_escapes().strip_edges().left(24)
	var now := Time.get_ticks_msec()
	if not text or now - last_chat.get(id, -500) < 500:
		return
	last_chat[id] = now
	if direct:
		var target = msg[1]
		if target not in online or target not in league.players[id].friends or not related(id, target):
			contacts(id, "只能向在线好友发送私聊")
			return
		for uid in [id, target]:
			send(online[uid], ["whisper", id, target, text])
	elif room and not room.race and not room.matched:
		for uid in room.users:
			if online.has(uid) and id not in league.players[uid].get("blocked", []):
				send(online[uid], ["chat", id, text])


func pair_ranked():
	var queue: Array = queues[RANKED]
	while queue.size() >= 2:
		var pair := []
		var closest := INF
		for i in queue.size():
			var a = queue[i]
			for j in range(i + 1, queue.size()):
				var b = queue[j]
				var gap := absi(league.players[a].points - league.players[b].points)
				var wait := maxf(ranked_wait[a], ranked_wait[b])
				if gap < closest and (wait >= 60 or gap <= 100 + 50 * floori(wait / 10)):
					closest = gap
					pair = [a, b]
		if not pair:
			return
		for id in pair:
			queue.erase(id)
			ranked_wait.erase(id)
		match_group(pair, RANKED)


func match_group(group: Array, index: int):
	var room := create_room(randi_range(0, Circuit.NAMES.size() - 1), index == RANKED)
	room.matched = true
	room.mode = 0 if room.ranked else index
	for driver in group:
		join_room(driver, room)
	offer(room)


func receive(client: int, msg: Array):
	var action: String = msg[0]
	if pending.has(client) and action == "account":
		login(client, msg)
		return
	if not ids.has(client):
		return
	var id: String = ids[client]
	var room: Room = membership.get(id)
	if action == "ping" and msg.size() == 2 and msg[1] is int:
		send(client, ["pong", msg[1], online.size()])
		return
	if action in ["chat", "whisper"]:
		chat(id, room, msg)
		return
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
		if id in room.spectators:
			if action == "leave":
				leave(id)
				lobby(id)
			return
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
		if action == "ready":
			if id in room.ready:
				room.ready.erase(id)
			else:
				room.ready.append(id)
			var count := room.users.size() + room.bots
			if room.ready.size() == room.users.size() and count >= 2 and (room.mode < 2 or count % 2 == 0):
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
				"bots":
					room.bots = (room.bots + 1) % (9 - room.users.size())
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
		"watch":
			room = rooms.get(arg)
			if not room or room.matched or room.hidden or not room.race or room.loading > 0:
				lobby(id, "暂时无法观战，请刷新列表")
				return
			clear_invitations(id)
			membership[id] = room
			room.spectators.append(id)
			begin_for(id, room)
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
			if index == RANKED:
				ranked_wait[id] = 0.0
				pair_ranked()
				if id in q:
					lobby(id)
			elif q.size() < MATCH_SIZE[index]:
				lobby(id)
			else:
				match_group(q, index)
				q.clear()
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
		order.append([room.grid[d.id], d.finish])
	var delta := 0
	if room.ranked and order[0][1]:
		delta = league.settle(order, room.route)
	var winner := room.race.winner()
	var scores := room.race.scores()
	for id in room.spectators.duplicate():
		leave(id)
		lobby(id, "观战结束")
	var date := Time.get_date_string_from_system(true)
	var final_state := room.snapshot()
	for id in room.users:
		if room.matched:
			membership.erase(id)
		var player = league.players[id]
		var recent: Array = player.get("recent", [])
		var d = room.race.drivers[room.users.find(id)]
		recent.push_front([date, room.route, room.mode, room.ranked, room.race.order.find(d) + 1, order.size(), d.finish])
		if recent.size() > 10:
			recent.pop_back()
		player.recent = recent
		var info := league.summary(id)
		if room.ranked:
			info.delta = delta if id == order[0][0] else -delta
		var stats = d.stats
		info.race_stats = [d.fastest, stats.top_speed, stats.passes, stats.best_drift]
		var packet := ["finish", room.serial, order, info, winner, scores, room.rules(), not room.matched,
			final_state, stats.highlights(0, room.race.elapsed)]
		reports[id] = {"packet": packet, "remaining": 60.0}
		if online.has(id):
			send(online[id], packet)
	league.save()
	if room.matched:
		rooms.erase(room.code)
	else:
		room.race = null
		room.ready.clear()
		room.inputs.clear()


func tick(dt: float):
	poll()
	for id in ranked_wait:
		ranked_wait[id] += dt
	match_check -= dt
	if match_check <= 0:
		pair_ranked()
		match_check = 1.0
	session_check -= dt
	if session_check <= 0:
		session_check = 5.0
		for client in sessions.keys():
			if account_session(ids[client]) != sessions[client]:
				revoke_session(client)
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
			for id in room.users + room.spectators:
				if online.has(id):
					send(online[id], packet, true)
