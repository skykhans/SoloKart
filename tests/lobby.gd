extends SceneTree
const Main = preload("res://src/app/main.tscn")
const Server = preload("res://tests/auth_server.gd")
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
	assert(server.listen("127.0.0.1", 0, "") == OK)
	var test_port := server.peer.host.get_local_port()
	for i in 2:
		var g = Main.instantiate()
		g.profile.path = "res://.godot/net_test_%d_%d.cfg" % [OS.get_process_id(), i]
		root.add_child(g)
		g.set_physics_process(false)
		g.online.set_physics_process(false)
		g.online.port = test_port
		Server.setup(g, i)
		g.cfg.model = 2 - i
		g.cfg.driver = i
		g.cfg.helmet = i
		g.cfg.paint = 4 + i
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
	select_row(b, "好友与车队")
	await process_frame
	a.online.field.text = b.online.client.identity
	select_row(a, "申请 / 接受好友")
	pump()
	assert(b.online.contact() == a.online.client.identity)
	assert(b.online.client.contacts[b.online.contact()][0] == "")
	select_row(b, "申请 / 接受好友")
	pump()
	assert(a.online.client.contacts[a.online.contact()][0] == "大厅")
	for g in games:
		select_row(g, "车队管理")
	select_row(a, "创建车队")
	pump()
	select_row(a, "邀请好友入队")
	pump()
	select_row(b, "接受入队邀请")
	pump()
	assert(b.online.client.team == a.online.client.identity)
	for g in games:
		g.back()
		g.back()
	pump()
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
	select_row(a, "邀请车手")
	pump()
	select_row(a, "邀请进房")
	pump()
	assert(b.online.client.offers.has(a.online.client.identity))
	select_row(b, "好友与车队")
	pump()
	assert(b.online.client.contacts[b.online.contact()][0] == "房间中")
	select_row(b, "拒绝房间邀请")
	pump()
	assert(not b.online.client.offers and b.online.view == "social")
	select_row(a, "邀请进房")
	pump()
	server.tick(31.0)
	pump()
	assert(not b.online.client.offers and "过期" in b.online.client.social_notice)
	select_row(a, "邀请进房")
	pump()
	select_row(b, "接受房间邀请")
	a.back()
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
	var grid := [a.profile.outfit(), b.profile.outfit()]
	for g in games:
		assert(g.online.client.outfits == grid)
		for i in 2:
			var kart = g.world.karts[i]
			var color = g.Session.COLORS[3 if i == 0 else 1]
			var body = kart.assemblies["shell_%d_%s" % [grid[i].x, color]]
			assert(kart.chassis.get_children().any(func(node): return node is MeshInstance3D and node.mesh == body))
			assert(kart.rig.root_node.scene_file_path == kart.rig.driver_path(grid[i].w))
			assert(kart.rig.crown_node.scene_file_path == kart.rig.crown_path(grid[i].z))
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
	b.cfg.paint = 7
	pump(40)
	select_row(b, "联机大厅")
	b.online.field.text = a.online.host
	select_row(b, "连接服务器")
	pump(80)
	assert(b.page == "drive" and b.online.client.identity == uid)
	assert(b.online.client.outfits == grid)
	var room = server.rooms.values()[0]
	assert(room.inputs[1].seq > 0 and b.race.traps.size() == 1 and b.race.drivers[1].shield > 0)
	var code = room.code
	var first = room.serial
	# Drop the host just before settlement and reconnect directly to the report.
	b.online.disconnect_game()
	pump(40)
	assert(not server.online.has(uid))
	room.race.deadline = room.race.elapsed
	pump()
	assert(a.online.view == "podium" and server.reports.has(uid))
	assert(a.online.client.info.race_stats.size() == 4)
	assert(a.online.client.race.replay.duration() == float(a.online.client.race.elapsed))
	select_row(a, "保存录像")
	assert("保存录像" not in a.rows and a.online.client.race.replay.saved)
	var recorded = a.online.client.race.replay
	select_row(a, "观看回放")
	pump()
	assert(a.page == "replay" and a.race.replay.duration() > 0)
	a.back()
	assert(a.online.view == "podium")
	select_row(a, "返回原房间")
	pump()
	assert(a.online.view == "room" and a.online.client.room_code == code)
	select_row(b, "联机大厅")
	b.online.field.text = a.online.host
	select_row(b, "连接服务器")
	pump(80)
	assert(b.online.view == "podium" and b.online.client.results == a.online.client.results)
	assert(b.online.client.scores == a.online.client.scores and b.online.client.rules.mode == 3)
	select_row(b, "返回原房间")
	pump()
	assert(room.owner == uid and room.hidden and room.laps == 2 and room.ready.is_empty())
	assert(room.inputs.is_empty() and server.reports.is_empty())
	select_row(b, "更换赛道")
	pump()
	for g in games:
		select_row(g, "准备 / 取消准备")
	pump(40)
	assert(room.serial > first and room.route == 1 and room.countdown > 2.5)
	assert(room.inputs.size() == 2 and room.frame < 40 and room.race.traps.is_empty())
	for g in games:
		assert(g.page == "drive" and g.race.track.index == 1 and g.countdown > 2.5)
		assert(g.online.client.outfits[1] == b.profile.outfit())
	pump(360)
	room.race.deadline = room.race.elapsed
	pump()
	a.online.client.send(1, ["rejoin", first])
	pump()
	for g in games:
		assert(g.online.view == "podium" and g.cfg.starts == 0)
	select_row(a, "返回原房间")
	pump()
	assert(b.online.view == "podium")
	b.online.disconnect_game()
	pump(40)
	server.tick(61.0)
	pump()
	assert(server.reports.is_empty() and room.users.size() == 1 and room.owner == a.online.client.identity)
	select_row(a, "离开房间")
	pump()
	assert(a.online.view == "lobby" and server.rooms.is_empty() and server.membership.is_empty())
	select_row(b, "联机大厅")
	b.online.field.text = a.online.host
	select_row(b, "连接服务器")
	pump(80)
	assert(b.online.view == "lobby")
	select_row(a, "快速匹配")
	pump()
	assert(a.online.view == "modes")
	a.adjust("匹配玩法", -1)
	assert(a.value("匹配玩法") == "组队道具")
	select_row(a, "开始匹配")
	pump()
	assert(a.online.view == "queue" and a.online.client.waiting > 0)
	select_row(a, "取消匹配")
	pump()
	select_row(a, "排位匹配")
	pump()
	select_row(b, "排位匹配")
	pump()
	for g in games:
		assert(g.online.view == "offer" and "排位竞速" in g.online.lines()[0])
		select_row(g, "确认参赛")
	pump(400)
	var ranked = server.rooms.values()[0].race
	for d in ranked.drivers:
		d.car.distance = ranked.track.length_m - 0.3 - d.id * 5
		d.car.recover(ranked.track)
		d.gates = 3
		d.car.speed = 40
	pump(60)
	assert("+16" in a.online.lines()[0] and "-16" in b.online.lines()[0])
	for g in games:
		assert(g.ceremony and g.ceremony.places.size() == 2)
		assert(g.ceremony.places[0].label == g.online.client.labels[0])
		g._process(0.8)
		g.end_ceremony()
		assert("精彩集锦" in g.rows and g.online.client.info.race_stats[1] > 0)
		select_row(g, "精彩集锦")
		assert(g.race.replay.clip_index == 0 and g.race.replay.clip_title() == "冲线瞬间")
		g.back()
		assert("返回联机大厅" in g.rows)
		select_row(g, "返回联机大厅")
	pump()
	assert(server.reports.is_empty() and server.rooms.is_empty())
	select_row(a, "赛季排行")
	pump()
	var client = a.online.client
	assert(client.standings.personal == [1, 1016] and client.standings.entries.size() == 2)
	for i in a.Circuit.NAMES.size():
		a.adjust("榜单类型", 1)
		pump()
		assert(client.standings.route == i and a.value("榜单类型") == a.Circuit.NAMES[i])
		if i == ranked.track.index:
			assert(client.standings.personal == [1, int(ranked.drivers[0].finish * 1000)])
		else:
			assert(client.standings.entries.is_empty())
	for i in 9:
		var uid2 := "test%d" % i
		server.league.register(uid2)
		server.league.players[uid2].games = 3
		server.league.players[uid2].points = 1100
	a.adjust("榜单类型", 1)
	pump()
	assert(client.standings.personal == [10, 1016] and client.standings.pages == 2)
	select_row(a, "下一页")
	pump()
	assert(client.standings.entries[0][0] == 1 and client.standings.entries[1][0] == 10)
	select_row(a, "上一页")
	pump()
	assert(client.standings.page == 0 and client.standings.entries.size() == 8)
	a.back()
	pump()
	assert(a.online.view == "lobby")
	var lost = a.online.client
	server.peer.disconnect_peer(server.online[lost.identity])
	pump(260)
	assert(a.online.client != lost and a.online.view == "lobby")
	a.online.disconnect_game()
	b.online.disconnect_game()
	select_row(b, "车手档案")
	select_row(b, "联机录像")
	assert(b.recordings.files.is_empty())
	select_row(a, "车手档案")
	select_row(a, "联机录像")
	await process_frame
	assert(a.recordings.files.size() == 1)
	assert(a.Circuit.NAMES[0] in a.hud.dialog_note() and "暂无录像" in b.hud.dialog_note())
	select_row(a, "播放录像")
	assert(a.page == "replay" and a.race.replay.times == recorded.times)
	assert(a.race.replay.labels == recorded.labels and a.race.replay.frames.back() == recorded.frames.back())
	a._process(0.1)
	a.back()
	assert(a.page == "library")
	var recording: String = a.recordings.folder.path_join(a.recordings.files[0])
	var damaged := FileAccess.open(recording, FileAccess.READ_WRITE)
	damaged.seek_end(-1)
	var last := damaged.get_8()
	damaged.seek_end(-1)
	damaged.store_8(last ^ 1)
	damaged.close()
	select_row(a, "播放录像")
	assert(a.page == "library" and "损坏" in a.notice)
	select_row(a, "删除录像")
	a.back()
	assert(a.recordings.files.size() == 1)
	select_row(a, "删除录像")
	select_row(a, "确认删除")
	assert(a.recordings.files.is_empty())
	DirAccess.remove_absolute(a.recordings.folder)
	DirAccess.remove_absolute(a.recordings.folder.get_base_dir())
	for g in games:
		g.free()
	server.close()
	print("LOBBY PASS")
	quit()
