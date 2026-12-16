extends Node
const Client = preload("res://src/net/client.gd")
const ACTIONS := {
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
	"删除 / 拒绝好友": "remove",
	"屏蔽 / 解除屏蔽": "block",
	"举报车手": "report",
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
var quick_mode := 0
var chat_index := 0
const QUICK_CHATS := ["准备好了！", "一起组队吧", "这局精彩！", "请多指教"]
var contact_id := ""
var poll_contacts := 0.0


func _ready():
	game = get_parent()
	field.max_length = 128
	game.hud.style_input(field, 20)
	field.visible = false
	field.text_submitted.connect(func(_text): field.release_focus())
	game.hud.add_child(field)


func menu(next: String):
	view = next
	game.race = null
	game.watch = 0
	game.open("network")
	field.visible = view in ["address", "lobby", "social"]
	if not field.visible:
		field.release_focus()
	field.text = host if view == "address" else ""
	if view in ["social", "team", "invite"]:
		client.social_notice = ""
		poll_contacts = 0.0
	field.placeholder_text = "服务器地址" if view == "address" else ("车手 ID" if view == "social" else "六位房间码")
	match view:
		"address":
			game.rows = ["连接服务器", "返回大厅"]
		"connecting", "error":
			game.rows = ["断开连接"]
		"modes":
			game.rows = ["匹配玩法", "开始匹配", "返回联机大厅"]
		"offer":
			game.rows = ["确认参赛", "取消匹配"]
		"queue":
			game.rows = ["取消匹配"]
		"lobby":
			game.rows = ["快速匹配", "排位匹配", "创建房间", "加入房间", "好友与车队", "赛季排行", "刷新列表", "断开连接"]
		"room":
			game.rows = ["准备 / 取消准备", "快捷发言", "离开房间"]
			if client.rules.owner == client.identity:
				game.rows = ["准备 / 取消准备", "更换赛道", "切换玩法", "切换圈数", "公开 / 仅房间码", "成员管理", "邀请车手", "快捷发言", "离开房间"]
		"members":
			game.rows = ["选择车手", "交换发车位", "移交房主", "移出房间", "回到房间"]
		"social":
			game.rows = ["选择联系人", "申请 / 接受好友", "删除 / 拒绝好友", "屏蔽 / 解除屏蔽", "举报车手", "接受房间邀请", "拒绝房间邀请", "车队管理", "返回联机大厅"]
		"team":
			game.rows = ["选择联系人", "创建车队", "邀请好友入队", "接受入队邀请", "移除队员", "离开 / 解散车队", "返回好友列表"]
		"invite":
			game.rows = ["选择联系人", "邀请进房", "回到房间"]
		"board":
			game.rows = ["榜单类型", "上一页", "下一页", "回到联机大厅"]
		"podium":
			game.rows = ["返回联机大厅"]
			if client.can_return:
				game.rows.push_front("返回原房间")


func contact() -> String:
	if contact_id not in client.contacts:
		contact_id = client.contacts.keys()[0] if client.contacts else ""
	return contact_id


func cycle_contact(direction: int):
	if client.contacts:
		var ids := client.contacts.keys()
		contact_id = ids[posmod(ids.find(contact()) + direction, ids.size())]
		field.clear()


func members() -> Array:
	var peers := client.users.duplicate()
	peers.erase(client.identity)
	return peers


func selected() -> String:
	var peers := members()
	return peers[posmod(target, peers.size())] if peers else "暂无成员"


func board_title() -> String:
	var data := client.standings
	if not data:
		return "读取中"
	return data.season if data.route < 0 else game.Circuit.NAMES[data.route]


func change_board(direction: int):
	var data := client.standings
	if not data:
		return
	var count: int = game.Circuit.NAMES.size()
	var index: int = data.route + 1 if data.route >= 0 else (count + data.previous if data.previous else 0)
	index = posmod(index + direction, 1 + count + data.archives)
	client.send(
		1, ["standings", index - 1 if index <= count else -1, index - count if index > count else 0, 0]
	)


func enter():
	if OS.has_feature("web"):
		var location = JavaScriptBridge.get_interface("location")
		var scheme := "wss://" if location.protocol == "https:" else "ws://"
		connect_game(scheme + location.host + "/ws")
	else:
		menu("address")


func connect_game(address: String):
	client = Client.new()
	client.outfit = game.profile.outfit()
	client.connect_to(address, port, key_file)
	menu("connecting")


func activate(row: String):
	field.release_focus()
	match row:
		"返回大厅":
			disconnect_game()
		"连接服务器":
			host = field.text.strip_edges()
			if host.is_empty():
				host = "127.0.0.1"
			connect_game(host)
		"断开连接":
			disconnect_game()
			if not OS.has_feature("web"):
				menu("address")
		"快速匹配":
			menu("modes")
		"匹配玩法":
			quick_mode = (quick_mode + 1) % 4
		"开始匹配":
			client.command("quick", str(quick_mode))
		"确认参赛":
			client.command("confirm", client.room_code)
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
		"好友与车队", "返回好友列表":
			menu("social")
		"车队管理":
			menu("team")
		"邀请车手":
			menu("invite")
		"选择联系人":
			cycle_contact(1)
		"接受房间邀请", "拒绝房间邀请":
			if contact() in client.offers:
				client.command(
					"accept_room" if row == "接受房间邀请" else "decline_room", client.offers[contact_id][0]
				)
			else:
				client.social_notice = "所选联系人没有房间邀请"
		"邀请进房":
			client.command("room_invite", contact())
		"申请 / 接受好友":
			var typed := field.text.strip_edges().to_lower()
			client.command("friend", typed if typed else contact())
			field.clear()
		"快捷发言":
			client.command("chat", QUICK_CHATS[chat_index])
			chat_index = (chat_index + 1) % QUICK_CHATS.size()
		"删除 / 拒绝好友", "屏蔽 / 解除屏蔽", "举报车手", "邀请好友入队", "接受入队邀请", "移除队员":
			var typed_id := field.text.strip_edges().to_lower()
			client.command(ACTIONS[row], typed_id if typed_id and row in ["屏蔽 / 解除屏蔽", "举报车手"] else contact())
			field.clear()
		"赛季排行":
			client.standings = {}
			client.send(1, ["standings", -1, 0, 0])
			menu("board")
		"榜单类型":
			change_board(1)
		"上一页", "下一页":
			var data := client.standings
			if data:
				var page: int = posmod(data.page + (1 if row == "下一页" else -1), data.pages)
				client.send(1, ["standings", data.route, data.previous, page])
		"返回原房间":
			client.send(1, ["rejoin", client.serial])
		"返回联机大厅", "回到联机大厅":
			if view == "podium":
				client.send(1, ["refresh", client.serial])
			else:
				menu("lobby")
				client.command("refresh")
		_:
			client.command(ACTIONS[row], field.text.strip_edges().to_lower())


func back():
	match view:
		"members", "invite":
			menu("room")
		"team":
			menu("social")
		"room", "queue", "offer":
			client.command("leave")
		"board", "social", "modes", "podium":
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
	if view in ["social", "team", "invite"] and client.state in ["room", "lobby"]:
		poll_contacts -= dt
		if poll_contacts <= 0:
			client.command("contacts")
			poll_contacts = 2
	if (
		client.state == "room"
		and view == "room"
		and ((client.rules.owner == client.identity) != ("更换赛道" in game.rows))
	):
		menu("room")
	if client.state == "room" and view in ["members", "invite"] and client.rules.owner == client.identity:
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
			game.world.prepare_grid(game.race, client.outfits, false, client.users, client.slot)
			game.open("drive")
			client.send(1, ["loaded", client.serial])
		game.countdown = client.countdown
		if game.race.drivers[game.watch].finish:
			game.next_camera(1)
	elif (
		client.state != view
		and not (client.state == "lobby" and view in ["board", "social", "team", "modes"])
	):
		menu(client.state)
		if game.world and game.world.karts.size() != 1:
			game.preview()


func drive(dt: float, turn: float, gas: bool, brake: bool, shift: bool, nitro: bool):
	var d = client.race.drivers[client.slot]
	if d.finish:
		return
	d.car.automatic = game.cfg.auto
	send_time -= dt
	if send_time <= 0:
		send_time += 1.0 / 60
		client.drive(turn, int(gas) + 2 * int(brake) + 4 * int(shift) + 8 * int(nitro) + 16 * int(d.car.automatic))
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
			return ["跨端联机  wss://游戏域名/ws", "局域网输入 IP，默认端口 UDP 29472", "Enter 完成输入，再选择连接服务器"]
		"connecting":
			return ["正在连接服务器…"]
		"error":
			return [client.error]
		"modes":
			return [
				game.Session.MODES[quick_mode],
				"%d 人    随机赛道    1 圈" % Client.MATCH_SIZE[quick_mode],
				"仅匹配真人，满员后确认参赛"
			]
		"queue":
			var index: int = client.info.queue
			var mode: String = "排位竞速" if index == Client.RANKED else game.Session.MODES[index]
			return ["%s    %d 人" % [mode, Client.MATCH_SIZE[index]], "已等待 %d 秒" % int(client.waiting)]
		"offer":
			var mode: String = "排位竞速" if client.ranked else game.Session.MODES[client.rules.mode]
			return [
				"%s    %s" % [mode, game.Circuit.NAMES[client.route]],
				"已确认 %d / %d    剩余 %d 秒" % [client.ready.size(), client.users.size(), ceili(client.waiting)],
				"已确认，等待其他车手" if client.identity in client.ready else "请选择确认参赛或取消匹配"
			]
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
			for line in client.chats:
				list.append("▸ " + line)
		"podium":
			var title := "比赛结束    %s    %d 分" % [client.info.rank, client.info.points]
			if client.info.has("delta"):
				title += "    本局 %+d" % client.info.delta
			list.append(title)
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
			if client.offers:
				list.append("收到房间邀请，进入好友与车队查看")
			else:
				list.append(client.info.message if client.info.message else "可加入的房间")
			for r in client.info.rooms.slice(0, 6):
				list.append(
					(
						"%s    %s    %d / 8    %s   %d 圈"
						% [r[0], game.Circuit.NAMES[r[1]], r[2], game.Session.MODES[r[3]], r[4]]
					)
				)
		"social", "team", "invite":
			list.append("我的 ID    " + client.identity)
			if view == "team":
				list.append("队长    " + client.team if client.team else "尚未加入车队")
			elif view == "invite":
				list.append("邀请大厅中的好友或队友，30 秒内有效")
			else:
				list.append("输入 ID 添加好友，左右切换联系人    %d 人" % client.contacts.size())
			var id := contact()
			if id:
				var ids := client.contacts.keys()
				var index := ids.find(id)
				var start := index / 4 * 4
				for other in ids.slice(start, start + 4):
					var data: Array = client.contacts[other]
					var tags := " · ".join(data[1])
					if other in client.offers:
						tags += " · 邀请进房"
					list.append(
						("◆  " if other == id else "     ") + other + "    " + data[0] + "    " + tags
					)
				if id in client.offers:
					var offer: Array = client.offers[id]
					list.append(
						"邀请    %s    %s" % [game.Circuit.NAMES[offer[1]], game.Session.MODES[offer[2]]]
					)
			else:
				list.append("暂无联系人")
			list.append(client.social_notice)
	return list


func board_score(value: int) -> String:
	if client.standings.route < 0:
		return "%d 分" % value
	return "%02d:%02d.%03d" % [value / 60000, (value / 1000) % 60, value % 1000]
