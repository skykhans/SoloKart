extends Node
const Client = preload("res://src/net/client.gd")
const ACTIONS := {
	"排位匹配": "ranked",
	"创建房间": "create",
	"加入房间": "join",
	"观战房间": "watch",
	"AI 补位": "bots",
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
const PARENT := {
	"modes": "lobby", "board": "lobby", "social": "lobby", "history": "lobby",
	"team": "social", "whisper": "social", "members": "room", "invite": "room", "chat": "room"
}
var menu_focus := {}
var view := ""
var game
var port := Client.PORT
var send_time := 0.0
var target := 0
var quick_mode := 0
var chat_index := 0
const QUICK_CHATS := ["准备好了！", "一起组队吧", "这局精彩！", "请多指教"]
var contact_id := ""
var poll_contacts := 0.0
var retries := 0
var retry_delay := 0.0
var last_impact := false


func _ready():
	game = get_parent()
	field.max_length = 128
	game.hud.style_input(field, 20)
	field.visible = false
	field.text_submitted.connect(func(_text): field.release_focus())
	game.hud.add_child(field)


func menu(next: String):
	var previous := view
	if PARENT.get(next) == view and game.rows:
		menu_focus[view] = game.rows[game.cursor]
	view = next
	game.race = null
	game.watch = 0
	game.open("network")
	field.visible = view in ["address", "lobby", "social", "chat", "whisper"]
	field.max_length = 24 if view in ["chat", "whisper"] else 128
	if not field.visible:
		field.release_focus()
	field.text = host if view == "address" else ""
	if view in ["social", "team", "invite"]:
		client.social_notice = ""
		poll_contacts = 0.0
	field.placeholder_text = {"address": "服务器地址", "social": "车手 ID", "lobby": "六位房间码"}.get(view, "输入消息，最多 24 字")
	match view:
		"address":
			game.rows = ["连接服务器", "返回大厅"]
		"connecting", "error", "retry":
			game.rows = ["断开连接"]
		"modes":
			game.rows = ["匹配玩法", "开始匹配", "返回联机大厅"]
		"offer":
			game.rows = ["确认参赛", "取消匹配"]
		"queue":
			game.rows = ["取消匹配"]
		"lobby":
			game.rows = ["快速匹配", "排位匹配", "创建房间", "加入房间", "观战房间", "好友与车队", "赛季排行", "比赛历史", "刷新列表", "断开连接"]
		"history":
			game.rows = ["返回联机大厅"]
		"room":
			game.rows = ["准备 / 取消准备"]
			if client.rules.owner == client.identity:
				game.rows.append_array(["更换赛道", "切换玩法", "切换圈数", "公开 / 仅房间码", "AI 补位", "成员管理", "邀请车手"])
			game.rows.append_array(["聊天与分享", "离开房间"])
		"chat":
			game.rows = ["发送消息", "快捷发言", "复制房间码", "回到房间"]
		"whisper":
			game.rows = ["发送消息", "返回好友列表"]
		"members":
			game.rows = ["选择车手", "交换发车位", "移交房主", "移出房间", "回到房间"]
		"social":
			game.rows = ["选择联系人", "好友私聊", "申请 / 接受好友", "删除 / 拒绝好友", "屏蔽 / 解除屏蔽", "举报车手", "接受房间邀请", "拒绝房间邀请", "车队管理", "返回联机大厅"]
		"team":
			game.rows = ["选择联系人", "创建车队", "邀请好友入队", "接受入队邀请", "移除队员", "离开 / 解散车队", "返回好友列表"]
		"invite":
			game.rows = ["选择联系人", "邀请进房", "回到房间"]
		"board":
			game.rows = ["榜单类型", "上一页", "下一页", "返回联机大厅"]
		"podium":
			game.rows = ["返回联机大厅"]
			if client.race and client.race.replay and client.race.replay.frames.size() > 1:
				game.rows.push_front("观看回放")
				if client.race.replay.clips:
					game.rows.append("精彩集锦")
				if not client.race.replay.saved:
					game.rows.insert(1, "保存录像")
			if client.can_return:
				game.rows.push_front("返回原房间")
	if PARENT.get(previous) == view:
		game.cursor = maxi(0, game.rows.find(menu_focus.get(view, "")))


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
	host = game.account.endpoint.get_slice("://", 1).get_slice(":", 0)
	menu("address")


func connect_game(address: String):
	host = address
	client = Client.new()
	client.session_token = game.account.token
	client.identity = game.account.identity
	client.outfit = game.profile.outfit()
	client.nickname = game.cfg.nickname
	client.flame = game.cfg.flame
	client.connect_to(address, port)
	menu("connecting")


func activate(row: String):
	field.release_focus()
	match row:
		"返回大厅":
			disconnect_game()
		"连接服务器":
			connect_game(field.text.strip_edges())
		"断开连接":
			disconnect_game()
		"快速匹配":
			menu("modes")
		"匹配玩法", "选择车手", "选择联系人", "榜单类型":
			game.adjust(row, 1)
		"开始匹配":
			client.command("quick", str(quick_mode))
		"确认参赛":
			client.command("confirm", client.room_code)
		"成员管理":
			target = 0
			menu("members")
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
		"接受房间邀请", "拒绝房间邀请":
			if contact() in client.offers:
				client.command(
					"accept_room" if row == "接受房间邀请" else "decline_room", client.offers[contact_id][0]
				)
			else:
				client.social_notice = "所选联系人没有房间邀请"
		"邀请进房":
			client.command("room_invite", contact())
		"聊天与分享":
			menu("chat")
		"好友私聊":
			if contact() and "好友" in client.contacts[contact_id][1]:
				client.social_notice = ""
				menu("whisper")
			else:
				client.social_notice = "请先选择好友"
		"发送消息":
			var text := field.text.strip_edges()
			if text:
				if view == "chat":
					client.command("chat", text)
				else:
					client.send(1, ["whisper", contact_id, text])
				field.clear()
		"复制房间码":
			DisplayServer.clipboard_set(client.room_code)
			game.notice = "已复制到剪贴板"
			game.notice_time = 1.5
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
		"比赛历史":
			menu("history")
		"保存录像":
			if game.recordings.save(game, client):
				game.rows.erase(row)
				game.notice = "已保存到车手档案 · 联机录像"
			else:
				game.notice = "录像保存失败，请检查磁盘空间"
			game.notice_time = 3
		"观看回放", "精彩集锦":
			game.load_course(client.route)
			game.race = client.race
			game.watch = maxi(0, client.slot)
			game.world.prepare_grid(client.race, client.outfits, false, client.labels, client.slot, client.flames)
			game.race.replay.begin(row == "精彩集锦")
			game.open("replay")
		"上一页", "下一页":
			var data := client.standings
			if data:
				var page: int = posmod(data.page + (1 if row == "下一页" else -1), data.pages)
				client.send(1, ["standings", data.route, data.previous, page])
		"返回原房间":
			client.send(1, ["rejoin", client.serial])
		"返回联机大厅":
			if view == "podium":
				client.send(1, ["refresh", client.serial])
			else:
				menu("lobby")
				client.command("refresh")
		_:
			client.command(ACTIONS[row], field.text.strip_edges().to_lower())


func back():
	if view in PARENT:
		if PARENT[view] == "lobby":
			activate("返回联机大厅")
		else:
			menu(PARENT[view])
		return
	match view:
		"room", "queue", "offer":
			client.command("leave")
		"podium":
			activate("返回联机大厅")
		_:
			disconnect_game()


func disconnect_game():
	retries = 0
	if client:
		client.close()
	client = null
	view = ""
	field.hide()
	game.watch = 0
	game.race = null
	game.open("home")


func _exit_tree():
	if client:
		client.close()


func _physics_process(dt):
	if not client:
		return
	if view == "retry":
		retry_delay -= dt
		if retry_delay <= 0:
			connect_game(host)
		return
	client.tick(dt)
	if client.interrupted and retries < 3:
		client.close()
		retry_delay = pow(2, retries)
		retries += 1
		menu("retry")
		return
	if client.state not in ["connecting", "error"]:
		retries = 0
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
	if client.state == "room" and view == "chat":
		return
	if client.state == "racing":
		if view != "racing":
			view = "racing"
			last_impact = false
			field.hide()
			game.load_course(client.route)
			game.race = client.race
			game.intro = true
			game.watch = maxi(0, client.slot)
			game.cam_angle = game.race.drivers[game.watch].car.travel
			game.flash_time = 0
			game.world.prepare_grid(game.race, client.outfits, false, client.labels, client.slot, client.flames)
			game.open("drive")
			if client.slot >= 0:
				client.send(1, ["loaded", client.serial])
		game.countdown = client.countdown
		var driver = game.race.drivers[game.watch]
		var collision: bool = driver.car.wall > 0 or driver.car.bump > 0
		var hit: bool = collision or driver.slow > 0 or driver.unstable > 0
		if hit and not last_impact:
			game.feedback("碰撞" if collision else "道具命中")
		last_impact = hit
		if game.race.drivers[game.watch].finish:
			game.next_camera(1)
	elif (
		client.state != view
		and not (client.state == "lobby" and view in ["board", "social", "team", "modes", "history", "whisper"])
	):
		menu(client.state)
		if client.state == "podium" and client.race and game.world.karts.size() == client.users.size():
			game.start_ceremony(client)
		elif game.world and game.world.karts.size() != 1:
			game.preview()


func drive(dt: float, turn: float, gas: bool, brake: bool, shift: bool, nitro: bool):
	if client.slot < 0:
		return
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
			return ["输入对局服务器 IP 或域名", "使用 UDP 29472 端口", "Enter 完成输入，再选择连接服务器"]
		"connecting":
			return ["正在连接服务器…"]
		"retry":
			return ["连接中断，%d 秒后重连  ·  %d / 3" % [ceili(retry_delay), retries]]
		"history":
			list.append("最近 10 场联机比赛  ·  UTC")
			for r in client.info.recent:
				list.append("%s  %s  %s  %d/%d  %s" % [r[0], game.Circuit.NAMES[r[1]], "排位" if r[3] else game.Session.MODES[r[2]], r[4], r[5], game.hud.stamp(r[6]) if r[6] else "DNF"])
			if list.size() == 1:
				list.append("暂无比赛记录")
		"chat":
			list.append("房间 " + client.room_code)
			for line in client.chats:
				list.append("▸ " + line)
		"whisper":
			list.append("私聊  ·  " + contact_id)
			for line in client.whispers.get(contact_id, []):
				list.append("▸ " + line)
			if client.social_notice:
				list.append(client.social_notice)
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
			list = ["%s    %d 人" % [mode, Client.MATCH_SIZE[index]], "已等待 %d 秒" % int(client.waiting)]
			if index == Client.RANKED:
				list.append("优先匹配相近积分，每 10 秒扩大范围")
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
					"%s   %d 圈    %s   AI × %d"
					% [game.Session.MODES[rule.mode], rule.laps, "仅房间码" if rule.hidden else "公开", rule.bots]
				)
			)
			for id in client.users:
				list.append(
					(
						client.labels[client.users.find(id)].left(8) + "  " + id
						+ ("   房主" if id == rule.owner else "")
						+ ("   你" if id == client.identity else "")
						+ (["   红队", "   蓝队"][client.users.find(id) % 2] if rule.mode >= 2 else "")
						+ ("   已准备" if id in client.ready else "   等待中")
					)
				)
			list.append("组队赛需偶数车，交换发车位可换队" if rule.mode >= 2 else "至少两辆车，全部准备后发车")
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
			var stats: Array = client.info.race_stats
			list.append("最快单圈  %s     极速  %.0f km/h" % [game.hud.stamp(stats[0]), stats[1]])
			list.append("超车  %d 次     最佳漂移  %.2f 秒" % [stats[2], stats[3]])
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
			if client.social_notice.begins_with("收到私聊"):
				list.append(client.social_notice)
			elif client.offers:
				list.append("收到房间邀请，进入好友与车队查看")
			else:
				list.append(client.info.message if client.info.message else "可加入的房间")
			for r in client.info.rooms.slice(0, 6):
				list.append(
					(
						"%s    %s    %d / 8    %s   %d 圈"
						% [r[0], game.Circuit.NAMES[r[1]], r[2], game.Session.MODES[r[3]], r[4]] + ("   可观战" if r[5] else "")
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
