extends Node
const Profile = preload("res://src/data/profile.gd")
var game
var base_path: String
var fields := {}
var http := HTTPRequest.new()
var endpoint := "http://127.0.0.1:29474"
var username := ""
var identity := ""
var token := ""
var offline := false
var revision := 0
var request := ""
var status := ""
var recovering := false
var recovery_code := ""
var dirty := false
var check_in := 30.0


func _ready():
	game = get_parent()
	base_path = game.profile.path
	add_child(http)
	http.timeout = 12
	http.max_redirects = 0
	http.body_size_limit = 300000
	http.request_completed.connect(completed)
	for label in ["账号服务", "账号", "密码", "恢复码"]:
		var field := LineEdit.new()
		field.secret = label == "密码"
		field.max_length = 24 if label == "账号" else 128
		field.placeholder_text = {"账号服务": "https://游戏域名", "账号": "3 至 24 位字母、数字或下划线", "密码": "至少 8 位", "恢复码": "注册时保存的恢复码"}[label]
		game.hud.style_input(field, 17)
		field.hide()
		field.text_submitted.connect(func(_text): field.release_focus())
		game.hud.add_child(field)
		fields[label] = field
	fields["账号服务"].text = endpoint


func can_play() -> bool:
	return offline or (not token.is_empty() and recovery_code.is_empty())


func _process(dt):
	if not token or request or recovery_code:
		return
	check_in -= dt
	if check_in <= 0:
		check_in = 30
		post("check", {"token": token, "revision": revision})


func hide_fields():
	for field in fields.values():
		field.hide()
	fields["密码"].clear()
	fields["恢复码"].clear()
	recovering = false
	recovery_code = ""


func menu():
	var rows := []
	if token:
		if recovery_code:
			rows = ["恢复码", "已保存恢复码"]
		else:
			rows = ["重新同步", "退出登录", "返回大厅"]
	else:
		rows = ["账号服务", "账号", "密码"]
		rows.append_array(["恢复码", "重置密码", "返回登录"] if recovering else ["登录", "注册账号", "忘记密码"])
		if not recovering:
			rows.push_front("单机试玩")
			rows.append("退出游戏")
	for k in fields:
		fields[k].visible = k in rows
		fields[k].editable = not token and not request
	fields["密码"].placeholder_text = "输入新密码，至少 8 位" if recovering else "至少 8 位"
	fields["恢复码"].text = recovery_code
	game.rows = rows
	game.cursor = 0
	game.hud.buttons.clear()


func hint() -> String:
	if recovery_code:
		return "请复制并妥善保存恢复码，离开后不再显示"
	if request:
		return "正在同步…" if request == "save" else "正在连接账号服务…"
	if status:
		return status
	if token:
		return "云端已同步   ·   存档版本 %d" % revision
	return "重置后旧恢复码失效" if recovering else "单机进度仅保存在本机，联机请登录账号"


func activate(row: String):
	if request:
		return
	if fields.has(row):
		fields[row].grab_focus()
		return
	match row:
		"单机试玩":
			offline = true
			status = ""
			username = ""
			game.profile.path = base_path.get_basename() + "_offline.cfg"
			game.profile.load_data()
			game.profile.refresh_quests()
			enter_game()
		"退出游戏": get_tree().quit()
		"返回大厅": game.open("home")
		"已保存恢复码":
			recovery_code = ""
			enter_game()
		"忘记密码", "返回登录":
			recovering = row == "忘记密码"
			status = ""
			fields["密码"].clear()
			menu()
		"退出登录":
			if dirty:
				status = "尚未同步，请先重新同步再退出"
			else:
				post("logout", {"token": token})
		"重新同步":
			sync()
		"登录", "注册账号", "重置密码":
			var address: String = fields["账号服务"].text.strip_edges().trim_suffix("/")
			var pattern := RegEx.create_from_string("^(https://[a-zA-Z0-9.-]+|http://(localhost|127\\.0\\.0\\.1))(:[0-9]{1,5})?$")
			if not pattern.search(address):
				status = "请输入 HTTPS 地址，仅本机可用 HTTP"
				return
			endpoint = address
			username = fields["账号"].text.strip_edges().to_lower()
			var payload := {"password": fields["密码"].text}
			if recovering:
				payload.code = fields["恢复码"].text.strip_edges()
			post("recover" if recovering else ("login" if row == "登录" else "register"), payload)
			fields["密码"].clear()


func post(action: String, payload: Dictionary):
	game.hud.queue_redraw()
	payload.action = action
	payload.name = username
	request = action
	var result := http.request(endpoint + "/api/account", ["Content-Type: application/json"], HTTPClient.METHOD_POST, JSON.stringify(payload))
	if result == OK:
		for field in fields.values():
			field.editable = false
	else:
		request = ""
		status = "账号服务连接失败，请检查服务地址"


func sync():
	dirty = true
	if request:
		return
	dirty = false
	post("save", {"token": token, "revision": revision, "data": game.profile.cloud_data()})
	if not request:
		dirty = true


func flush_before_exit() -> bool:
	if dirty and not request:
		sync()
	while request == "save" or (request == "check" and dirty):
		await http.request_completed
		if not token:
			return false
	return not dirty


func completed(result: int, code: int, _headers, bytes: PackedByteArray):
	game.hud.queue_redraw()
	var action := request
	request = ""
	for field in fields.values():
		field.editable = not token
	var reply = JSON.parse_string(bytes.get_string_from_utf8()) if result == HTTPRequest.RESULT_SUCCESS else null
	if code != 200 or reply is not Dictionary:
		status = reply.get("error", "账号服务请求失败") if reply is Dictionary else "连接失败，请检查账号服务地址"
		if token and code in [401, 409]:
			sign_out(status)
		elif action == "save":
			dirty = true
			game.notice = status
			game.notice_time = 4.0
		return
	status = ""
	if action == "logout":
		sign_out()
	elif action in ["save", "check"]:
		revision = int(reply.revision)
		if dirty:
			sync()
	else:
		if reply.get("id") != "u" + username.sha256_text().left(16) or reply.get("token") is not String or not reply.token:
			status = "账号服务响应异常"
			return
		var profile := Profile.new()
		profile.path = base_path.get_basename() + "_" + endpoint.sha256_text().left(10) + "_" + reply.id + ".cfg"
		profile.load_data()
		if reply.get("data") is not Dictionary or not profile.restore_cloud(reply.data):
			status = "云端档案异常，未替换本机进度"
			return
		identity = reply.id
		token = reply.token
		revision = int(reply.revision)
		recovery_code = reply.get("code", "")
		check_in = 30
		profile.save()
		profile.saved.connect(sync)
		game.profile = profile
		game.cfg = profile.data
		if recovery_code:
			menu()
		else:
			enter_game()


func enter_game():
	game.controls.configure(game.cfg.bindings, game.cfg.pad_bindings)
	game.settings()
	game.open("home" if game.cfg.onboarded else "onboard")


func sign_out(message := ""):
	if not offline:
		game.profile.saved.disconnect(sync)
	offline = false
	identity = ""
	token = ""
	dirty = false
	status = message
	if game.online.client:
		game.online.disconnect_game()
	game.profile = Profile.new()
	game.profile.path = base_path
	game.cfg = game.profile.data
	game.race = null
	game.course = null
	game.open("account")
