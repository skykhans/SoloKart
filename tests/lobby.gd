extends SceneTree
const Main = preload("res://src/app/main.tscn")
const Server = preload("res://src/net/server.gd")
var server := Server.new()
var games := []
var dt := 1.0 / 120


func _initialize():
	call_deferred("run")


func pump(count := 20):
	for step in count:
		server.tick(dt)
		for g in games:
			g._physics_process(dt)
			g.online._physics_process(dt)
		OS.delay_usec(700)


func select_row(g, label):
	g.cursor = g.rows.find(label)
	assert(g.cursor >= 0, label)
	g.activate()


func run():
	assert(server.listen("127.0.0.1", 39473, "") == OK)
	for i in 2:
		var g = Main.instantiate()
		g.profile.path = "res://.godot/net_test_%d_%d.cfg" % [OS.get_process_id(), i]
		root.add_child(g)
		g.set_physics_process(false)
		g.online.set_physics_process(false)
		g.online.port = 39473
		g.online.key_file = g.profile.path + ".key"
		games.append(g)
		select_row(g, "联机大厅")
		await process_frame
		select_row(g, "连接服务器")
	pump(80)
	await process_frame
	var a = games[0]
	var b = games[1]
	assert(a.online.view == "lobby" and b.online.view == "lobby")
	select_row(a, "好友与车队")
	await process_frame
	a.back()
	select_row(a, "创建房间")
	pump()
	select_row(a, "公开 / 仅房间码")
	select_row(a, "切换圈数")
	for i in 3:
		select_row(a, "切换玩法")
	pump()
	select_row(b, "刷新列表")
	pump()
	assert(b.online.client.info.rooms.is_empty())
	b.online.field.text = a.online.client.room_code
	select_row(b, "加入房间")
	pump()
	await process_frame
	select_row(a, "成员管理")
	await process_frame
	assert(a.online.selected() == b.online.client.identity)
	select_row(a, "移交房主")
	pump()
	assert("成员管理" in b.rows and "成员管理" not in a.rows)
	select_row(a, "准备 / 取消准备")
	select_row(b, "准备 / 取消准备")
	pump(400)
	await process_frame
	assert(a.page == "drive" and b.watch == 1 and b.countdown == 0)
	assert(b.race.mode == 3 and b.race.goal == 2 and b.world.crates.size() == 27)
	var active = server.rooms.values()[0].race
	active.drivers[1].inventory = [2, 1]
	active.boxes[0].timer = 3
	pump()
	assert(b.race.drivers[1].inventory == [2, 1] and b.race.boxes[0].timer > 0)
	var key := InputEventKey.new()
	key.pressed = true
	key.keycode = KEY_Q
	b._input(key)
	key.keycode = KEY_E
	b._input(key)
	b._input(key)
	pump()
	assert(a.race.drivers[1].shield > 0 and b.race.drivers[1].inventory == [2])
	pump(65)
	b._input(key)
	pump()
	assert(a.race.traps.size() == 1 and b.race.traps.size() == 1)
	var uid = b.online.client.identity
	b.online.disconnect_game()
	pump(40)
	select_row(b, "联机大厅")
	select_row(b, "连接服务器")
	pump(80)
	assert(b.page == "drive" and b.online.client.identity == uid)
	var room = server.rooms.values()[0]
	assert(room.inputs[1].seq > 0 and b.race.traps.size() == 1 and b.race.drivers[1].shield > 0)
	room.race.deadline = room.race.elapsed
	pump()
	await process_frame
	for g in games:
		assert(g.online.view == "podium" and g.cfg.starts == 0)
		select_row(g, "返回联机大厅")
	pump()
	await process_frame
	for g in games:
		assert(g.online.view == "lobby")
		DirAccess.remove_absolute(g.online.key_file)
		g.free()
	server.close()
	print("LOBBY PASS")
	quit()
