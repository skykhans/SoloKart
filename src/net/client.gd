extends "res://src/net/transport.gd"
const Room = preload("res://src/net/room.gd")
const Session = preload("res://src/race/session.gd")
const Motor = preload("res://src/kart/motor.gd")
const Circuit = preload("res://src/track/circuit.gd")
var state := "connecting"
var error := ""
var key: CryptoKey
var info := {}
var room_code := ""
var route := 0
var users := []
var ready := []
var serial := 0
var seq := 0
var frame := -1
var slot := 0
var ranked := false
var rules := {}
var winner := -1
var scores := []
var countdown := 3.0
var race: Session
var results := []
var timeout := 10.0
var offsets := []
var age := 0.0
var identity := ""
var pending_inputs := []


func connect_to(host: String, port := PORT, file := "user://online.key"):
	if file and FileAccess.file_exists(file):
		key = CryptoKey.new()
		if key.load(file) != OK:
			fail("车手密钥读取失败")
			return
	else:
		key = crypto.generate_rsa(2048)
		if file and key.save(file) != OK:
			fail("车手密钥保存失败")
			return
	identity = key.save_to_string(true).sha256_text().left(12)
	if peer.create_client(host, port) != OK:
		fail("连接失败")


func fail(message: String):
	state = "error"
	error = message


func tick(dt: float):
	if state == "error":
		return
	poll()
	if state == "connecting":
		timeout -= dt
	if timeout <= 0 or peer.get_connection_status() == MultiplayerPeer.CONNECTION_DISCONNECTED:
		fail("连接中断，请重新连接")
	age += dt


func command(action: String, arg := ""):
	send(1, [action, arg])


func drive(turn: float, flags: int):
	seq += 1
	pending_inputs.append([seq, turn, flags])
	if pending_inputs.size() > 12:
		pending_inputs.pop_front()
	send(1, ["input", serial, seq, turn, flags], true)


func receive(id: int, msg: Array):
	if id != 1:
		return
	match msg[0]:
		"challenge":
			if msg[1] != PROTOCOL:
				fail("版本不匹配")
				return
			send(
				1,
				[
					"login",
					PROTOCOL,
					key.save_to_string(true),
					crypto.sign(HashingContext.HASH_SHA256, msg[2], key)
				]
			)
		"error":
			fail(msg[1])
		"lobby":
			info = msg[1]
			state = "queue" if info.queue else "lobby"
		"room":
			room_code = msg[1]
			route = msg[2]
			users = msg[3]
			ready = msg[4]
			rules = msg[5]
			state = "room"
		"begin":
			serial = msg[1]
			route = msg[2]
			users = msg[3]
			ranked = msg[4]
			rules = msg[5]
			slot = users.find(identity)
			race = Session.new(Circuit.new(route), rules.mode, rules.laps, 0, users.size(), 0, Motor.DEFAULTS)
			frame = -1
			seq = 0
			pending_inputs.clear()
			countdown = 3
			offsets.resize(users.size())
			offsets.fill(Vector2.ZERO)
			state = "racing"
		"state":
			if state != "racing" or msg[1] != serial or msg[2][0] <= frame:
				return
			var values: PackedFloat32Array = msg[2]
			frame = int(values[0])
			countdown = values[1]
			for d in race.drivers:
				offsets[d.id] = d.car.pos + offsets[d.id] * maxf(0, 1 - age * 20)
			Room.apply(race, values)
			var ack := int(values[4 + slot * (Room.FIELDS.size() + 6) + 5])
			while pending_inputs and pending_inputs[0][0] <= ack:
				pending_inputs.pop_front()
			var local = race.drivers[slot]
			if not local.finish and countdown == 0:
				for sample in pending_inputs:
					var flags: int = sample[2]
					for i in 2:
						local.car.tick(
							1.0 / 120,
							race.track,
							sample[1] * (0.58 if local.unstable > 0 else 1.0),
							bool(flags & 1),
							bool(flags & 2),
							bool(flags & 4),
							bool(flags & 8) and not race.items
						)
			if local.slow > 0:
				local.car.speed = minf(local.car.speed, 24)
			for d in race.drivers:
				offsets[d.id] -= d.car.pos
				if offsets[d.id].length() > 6:
					offsets[d.id] = Vector2.ZERO
			age = 0
		"item":
			if msg[1] == serial and state == "racing":
				race.speak("道具已使用" if msg[2] else "当前无法使用，检查目标或冷却")
		"finish":
			if msg[1] != serial:
				return
			results = msg[2]
			info = msg[3]
			winner = msg[4]
			scores = msg[5]
			state = "podium"
