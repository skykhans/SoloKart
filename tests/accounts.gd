extends SceneTree
const Main = preload("res://src/app/main.tscn")
const Server = preload("res://src/net/server.gd")


func _initialize():
	call_deferred("run")


func wait_request(account):
	while account.request:
		await process_frame


func run():
	var clients := []
	for i in 2:
		var game = Main.instantiate()
		game.profile.path = OS.get_environment("SOLOKART_ACCOUNTS").path_join("device%d.cfg" % i)
		root.add_child(game)
		game.back()
		game.open("home")
		game.start()
		assert(game.page == "account" and not game.race and "返回大厅" not in game.rows)
		game.account.fields["账号服务"].text = "http://127.0.0.1:" + OS.get_cmdline_user_args()[0]
		game.account.fields["账号"].text = "Example_1"
		game.account.fields["密码"].text = "test-only-123"
		clients.append(game)
	var a = clients[0].account
	var b = clients[1].account
	a.game.cfg.coins = 88
	a.activate("注册账号")
	await wait_request(a)
	assert(a.token and a.recovery_code, a.status)
	var recovery = a.recovery_code
	a.activate("已保存恢复码")
	assert(a.game.page == "onboard" and a.game.cfg.coins == 0)
	a.game.profile.cfg.set_value("times", a.game.profile.key(), 43.1)
	a.game.cfg.avatar = 2
	a.game.cfg.onboarded = true
	a.game.profile.save()
	a.game.cfg.coins = 99
	a.game.profile.save()
	assert(await a.flush_before_exit())
	assert(a.revision == 3 and not a.dirty, a.status)
	a.game.adjust("音量", -1)
	a.game.adjust("赛道", 1)
	assert(not a.request and not a.dirty and a.revision == 3)
	a.game.adjust("车手头像", 1)
	assert(a.request == "save" and await a.flush_before_exit())
	assert(a.revision == 4)
	a.game.open("home")
	var endpoint: String = a.endpoint
	a.endpoint += "/unavailable"
	a.game.profile.save()
	a.game._notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	assert(a.game.waiting_to_quit)
	await wait_request(a)
	assert(a.dirty and not a.game.waiting_to_quit and a.game.page == "quit")
	assert("重试同步并退出" in a.game.rows and "放弃同步并退出" in a.game.rows)
	a.endpoint = endpoint
	assert(await a.flush_before_exit() and a.revision == 5)
	a.game.back()
	a.check_in = 0
	a._process(0.01)
	a.game.profile.save()
	assert(a.request == "check" and a.dirty)
	assert(await a.flush_before_exit() and a.revision == 6)
	var server := Server.new()
	assert(server.listen("127.0.0.1", 0, "") == OK)
	var port := server.peer.host.get_local_port()
	var rejected := preload("res://src/net/client.gd").new()
	rejected.identity = a.identity
	rejected.session_token = "invalid-test-session"
	rejected.connect_to("127.0.0.1", port)
	for i in 30:
		server.tick(0.016)
		rejected.tick(0.016)
		if rejected.state == "error":
			break
		await process_frame
	assert("登录已失效" in rejected.error and server.online.is_empty())
	rejected.close()
	a.game.online.port = port
	a.game.online.enter()
	assert(a.game.online.field.text == "127.0.0.1")
	a.game.online.activate("连接服务器")
	for i in 30:
		server.tick(0.016)
		await process_frame
	assert(server.online.has(a.identity))
	b.activate("登录")
	await wait_request(b)
	assert(a.identity == b.identity and b.game.cfg.coins == 99 and b.game.cfg.avatar == 3, b.status)
	assert(b.game.page == "home")
	assert(is_equal_approx(b.game.profile.best(), 43.1))
	server.tick(6.0)
	assert(server.online.is_empty())
	a.game.online.disconnect_game()
	server.close()
	a.sync()
	await wait_request(a)
	assert(not a.token and a.game.page == "account" and a.game.cfg.coins == 0)
	b.game.open("account")
	b.activate("退出登录")
	await wait_request(b)
	assert(not b.token and b.game.cfg.coins == 0)
	for i in 2:
		b.activate("忘记密码")
		b.fields["密码"].text = "changed-123"
		b.fields["恢复码"].text = recovery
		b.activate("重置密码")
		await wait_request(b)
		if i == 0:
			assert(b.recovery_code and b.recovery_code != recovery, b.status)
			b.activate("已保存恢复码")
			b.game.open("account")
			b.activate("退出登录")
			await wait_request(b)
		else:
			assert(not b.token and "恢复码错误" in b.status)
	for game in clients:
		game.free()
	print("ACCOUNTS PASS")
	quit()
