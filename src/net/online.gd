extends Node
const Client = preload("res://src/net/client.gd")
const ACTIONS := {
	"快速匹配": "quick",
	"排位匹配": "ranked",
	"创建房间": "create",
	"加入房间": "join",
	"刷新列表": "refresh",
	"准备 / 取消准备": "ready",
	"更换赛道": "route",
	"切换玩法": "mode",
	"切换圈数": "laps",
	"公开 / 仅房间码": "privacy",
	"移交房主": "transfer",
	"交换发车位": "swap_team",
	"移出房间": "kick_room",
	"离开房间": "leave",
	"取消匹配": "leave",
	"申请 / 接受好友": "friend",
	"删除 / 拒绝好友": "remove",
	"创建车队": "found",
	"邀请好友入队": "invite",
	"接受入队邀请": "accept",
	"移除队员": "kick",
	"离开 / 解散车队": "leave_team",
}
var client: Client
var field := LineEdit.new()
var host := "127.0.0.1"
var view := ""
var game
var key_file := "user://online.key"
var port := Client.PORT
var send_time := 0.0
var target := 0


func _ready():
	game = get_parent()
	field.position = Vector2(607, 186)
	field.size = Vector2(555, 48)
	field.max_length = 128
	field.add_theme_font_size_override("font_size", 22)
	field.visible = false
	field.text_submitted.connect(func(_text): field.release_focus())
	game.hud.add_child(field)


func menu(next: String):
	view = next
	game.race = null
	game.watch = 0
	game.open("network")
	field.visible = view in ["address", "lobby", "social"]
	field.text = host if view == "address" else ""
	field.placeholder_text = "服务器地址" if view == "address" else ("车手 ID" if view == "social" else "六位房间码")
	match view:
		"address":
			game.rows = ["连接服务器", "返回大厅"]
		"connecting", "error":
			game.rows = ["断开连接"]
		"queue":
			game.rows = ["取消匹配"]
		"lobby":
			game.rows = ["快速匹配", "排位匹配", "创建房间", "加入房间", "好友与车队", "赛季排行", "刷新列表", "断开连接"]
		"room":
			game.rows = ["准备 / 取消准备", "离开房间"]
			if client.rules.owner == client.identity:
				game.rows = ["准备 / 取消准备", "更换赛道", "切换玩法", "切换圈数", "公开 / 仅房间码", "成员管理", "离开房间"]
		"members":
			game.rows = ["选择车手", "交换发车位", "移交房主", "移出房间", "回到房间"]
		"social":
			game.rows = ["申请 / 接受好友", "删除 / 拒绝好友", "创建车队", "邀请好友入队", "接受入队邀请", "移除队员", "离开 / 解散车队", "返回联机大厅"]
		"board", "podium":
			game.rows = ["返回联机大厅"]


func members() -> Array:
	var peers := client.users.duplicate()
	peers.erase(client.identity)
	return peers


func selected() -> String:
	var peers := members()
	return peers[posmod(target, peers.size())] if peers else "暂无成员"


func activate(row: String):
	field.release_focus()
	match row:
		"返回大厅":
			disconnect_game()
		"连接服务器":
			host = field.text.strip_edges()
			client = Client.new()
			client.connect_to(host, port, key_file)
			menu("connecting")
		"断开连接":
			disconnect_game()
			menu("address")
		"成员管理":
			target = 0
			menu("members")
		"选择车手":
			target += 1
		"回到房间":
			menu("room")
		"移交房主", "移出房间", "交换发车位":
			if members():
				client.command(ACTIONS[row], selected())
			menu("room")
		"好友与车队":
			menu("social")
		"赛季排行":
			menu("board")
		"返回联机大厅":
			if view != "podium":
				menu("lobby")
			client.command("refresh")
		_:
			client.command(ACTIONS[row], field.text.strip_edges().to_lower())


func back():
	match view:
		"members":
			menu("room")
		"room", "queue":
			client.command("leave")
		"board", "social", "podium":
			activate("返回联机大厅")
		_:
			disconnect_game()


func disconnect_game():
	if client:
		client.close()
	client = null
	view = ""
	field.hide()
	game.watch = 0
	game.open("home")


func _exit_tree():
	if client:
		client.close()


func _physics_process(dt):
	if not client:
		return
	client.tick(dt)
	if (
		client.state == "room"
		and view == "room"
		and ((client.rules.owner == client.identity) != ("更换赛道" in game.rows))
	):
		menu("room")
	if client.state == "room" and view == "members" and client.rules.owner == client.identity:
		return
	if client.state == "racing":
		if view != "racing":
			view = "racing"
			field.hide()
			game.load_course(client.route)
			game.race = client.race
			game.watch = client.slot
			game.cam_angle = game.race.drivers[game.watch].car.travel
			game.flash_time = 0
			game.world.prepare_grid(game.race, 0, 0, false, client.users, client.slot)
			game.open("drive")
			client.send(1, ["loaded", client.serial])
		game.countdown = client.countdown
		if game.race.drivers[game.watch].finish:
			game.next_camera(1)
	elif client.state != view and not (client.state == "lobby" and view in ["board", "social"]):
		if game.race:
			game.preview()
		menu(client.state)


func drive(dt: float, turn: float, gas: bool, brake: bool, shift: bool, nitro: bool):
	var d = client.race.drivers[client.slot]
	if d.finish:
		return
	send_time -= dt
	if send_time <= 0:
		send_time += 1.0 / 60
		client.drive(turn, int(gas) + 2 * int(brake) + 4 * int(shift) + 8 * int(nitro))
	if client.countdown == 0:
		d.car.tick(
			dt,
			client.race.track,
			turn * (0.58 if d.unstable > 0 else 1.0),
			gas,
			brake,
			shift,
			nitro and not client.race.items
		)
		if d.slow > 0:
			d.car.speed = minf(24, d.car.speed)


func smooth():
	for d in client.race.drivers:
		var offset: Vector2 = client.offsets[d.id] * maxf(0, 1 - client.age * 20)
		game.world.karts[d.id].position += Vector3(offset.x, 0, offset.y)


func lines() -> Array:
	var list := []
	match view:
		"address":
			return ["输入局域网服务器地址，默认端口 UDP 29472", "Enter 完成输入，再选择连接服务器"]
		"connecting":
			return ["正在连接服务器…"]
		"error":
			return [client.error]
		"queue":
			return ["正在寻找排位对手…" if client.info.queue == 2 else "正在寻找竞速对手…"]
		"room", "members":
			list.append(
				(
					"房间 %s    %s    %d / 8"
					% [client.room_code, game.Circuit.NAMES[client.route], client.users.size()]
				)
			)
			var rule = client.rules
			list.append(
				(
					"%s   %d 圈    %s"
					% [game.Session.MODES[rule.mode], rule.laps, "仅房间码" if rule.hidden else "公开"]
				)
			)
			for id in client.users:
				list.append(
					(
						id
						+ ("   房主" if id == rule.owner else "")
						+ ("   你" if id == client.identity else "")
						+ (["   红队", "   蓝队"][client.users.find(id) % 2] if rule.mode >= 2 else "")
						+ ("   已准备" if id in client.ready else "   等待中")
					)
				)
			list.append("组队赛需偶数人，交换发车位可换队" if rule.mode >= 2 else "至少两人，全部准备后发车")
		"podium":
			list.append("比赛结束    %s    %d 分" % [client.info.rank, client.info.points])
			if client.rules.mode >= 2:
				list.append(
					(
						["红队获胜", "蓝队获胜", "无人完赛"][client.winner]
						+ ("   %d : %d" % client.scores if client.rules.mode == 2 else "")
					)
				)
			for entry in client.results:
				list.append(
					(
						entry[0]
						+ "     "
						+ (game.hud.stamp(entry[1]) if entry[1] else "DNF")
						+ ("   你" if entry[0] == client.identity else "")
					)
				)
		"lobby":
			list.append("ID  %s    %s    %d 分" % [client.identity, client.info.rank, client.info.points])
			list.append(client.info.message if client.info.message else "可加入的房间")
			for r in client.info.rooms.slice(0, 6):
				list.append(
					(
						"%s    %s    %d / 8    %s   %d 圈"
						% [r[0], game.Circuit.NAMES[r[1]], r[2], game.Session.MODES[r[3]], r[4]]
					)
				)
		"social":
			list.append("我的 ID    " + client.identity)
			list.append("好友    " + "   ".join(client.info.friends.slice(0, 3)))
			list.append("申请    " + "   ".join(client.info.requests.slice(0, 3)))
			list.append("队长    " + client.info.team)
			list.append("队员    " + "   ".join(client.info.roster.slice(0, 3)))
			list.append("邀请    " + "   ".join(client.info.invites.slice(0, 3)))
			list.append(client.info.message)
		"board":
			list.append("赛季 %s     %s    荣誉星 %d" % [client.info.season, client.info.rank, client.info.stars])
			for entry in client.info.board:
				list.append("%s     %d 分     %s" % entry)
			list.append("上赛季前三")
			for entry in client.info.last:
				list.append("%s     %d 分     %s" % entry)
	return list
