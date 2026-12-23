extends SceneTree

const Main = preload("res://src/app/main.tscn")
const Session = preload("res://src/race/session.gd")

const STEP := 1.0 / 120.0
var game
var failed := false
var test_path := "res://.godot/test_%d.cfg" % OS.get_process_id()


func _initialize():
	call_deferred("run")


func check(ok: bool, label: String):
	if not ok:
		failed = true
		push_error(label)


func choose(label: String):
	game.cursor = game.rows.find(label)
	check(game.cursor >= 0, label)
	game.activate()


func make_game():
	game = Main.instantiate()
	game.profile.path = test_path
	root.add_child(game)
	choose("单机试玩")
	game.set_physics_process(false)


func finish():
	var race = game.race
	game.countdown = 0
	for d in race.drivers:
		d.car.distance = race.track.length_m * race.goal - 0.2 - d.id * 4
		d.car.recover(race.track)
		d.car.speed = 41
		d.gates = 4 * race.goal - 1
		d.laps = [31.0, 62.0]
	race.elapsed = 93.0
	for i in 260:
		game._physics_process(STEP)
		if game.page == "result":
			break
	check(game.page == "result" and race.done, "finish")
	var coins = game.cfg.coins
	game._physics_process(STEP)
	check(coins == game.cfg.coins, "repeat reward")


func check_cup_scores():
	var profile = game.profile
	var race = game.race
	var before = game.cfg.finishes
	game.cfg.cups = 0
	game.cfg.medals.erase(4)
	for d in race.drivers:
		d.finish = 0.0
	game.cfg.cup = {"scores": [20, 16, 12, 10, 8, 6, 4, 2]}
	profile.record(race)
	check(profile.last_reward == 190 and profile.last_xp == 0 and 4 in game.cfg.medals, "champion despite final DNF")
	check(game.cfg.finishes == before and game.cfg.cups == 1, "no DNF finish credit")
	profile.record(race)
	check(profile.cup_player.rank == 0 and profile.last_reward == 0, "all zero scores")
	for d in race.drivers:
		d.finish = 91.0 + d.id
	game.cfg.cup = {"scores": [16, 18, 12, 10, 8, 6, 4, 2]}
	profile.record(race)
	check(profile.cup_player.tied and game.cfg.cups == 2, "shared title")
	check(profile.cup_table[1].rank == 1 and profile.cup_table[2].rank == 3, "competition ranking")
	game.cfg.cup = {"scores": [12, 20, 16, 10, 8, 6, 4, 2]}
	profile.record(race)
	check(profile.cup_player.rank == 2 and game.cfg.cups == 2, "stage win without title")


func run():
	make_game()
	await process_frame
	check(game.page == "onboard" and not game.account.token, "offline onboarding")
	await process_frame
	check(game.hud.buttons[0].encloses(game.nick_field.get_rect()), "nickname field inside button")
	game.adjust("选择车手", -1)
	check(game.cfg.driver == 4 and game.profile.valid_profile(game.cfg), "free starter")
	choose("完成创建")
	await process_frame
	check(game.page == "home" and game.hud.buttons.size() == 10, "home")
	choose("联机登录")
	check(game.page == "account" and game.profile.path == test_path and not game.account.can_play(), "account isolation")
	choose("单机试玩")
	check(game.page == "home" and game.cfg.driver == 4 and not game.account.request, "offline reload")
	for menu in ["操作指南", "车手档案", "驾驶调校", "系统设置", "车库与涂装"]:
		choose(menu)
		await process_frame
		var first: Rect2 = game.hud.buttons[0]
		check(first.size.x < 428, "compact menu " + menu)
		if game.page in ["guide", "profile", "garage"]:
			check(first.position.x == 70, "left aligned menu " + menu)
		game.back()
	choose("赛事设置")
	game.adjust("比赛模式", 1)
	game.adjust("赛道", 1)
	await process_frame
	choose("开始比赛")
	await process_frame
	check(game.world.karts.size() == 8 and game.world.crates.size() == 27, "grid")
	game.back()
	game._physics_process(STEP)
	check(game.countdown == 3, "paused")
	await process_frame
	var tune_button: Rect2 = game.hud.buttons[1]
	check(tune_button.size.x < 300 and tune_button.get_center().x == 640, "compact pause menu")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = game.hud.get_global_transform() * tune_button.get_center()
	game._input(click)
	check(game.page == "tune", "pause menu click")
	game.adjust("普通转向", 1)
	check(is_equal_approx(game.race.drivers[0].car.tune[0], 1.05), "tune")
	game.back()
	choose("继续比赛")
	for i in 380:
		game._physics_process(STEP)
	check(game.race.elapsed > 0, "start")
	var me = game.race.drivers[0]
	var track = game.race.track
	me.car.distance = track.shortcut.start
	me.car.recover(track)
	me.car.speed = 40
	me.car.nitro = me.car.NITRO_TIME
	game._process(2 * STEP)
	var bend: float = track.tangent(me.car.distance).angle_to(track.tangent(me.car.distance + 22))
	check(game.bend_look * bend > 0 and game.boost_kick > 0 and game.boost_kick < 1, "corner and boost camera")
	game.next_camera(1)
	check(game.bend_look == 0 and game.boost_kick == 0, "switch camera")
	game.next_camera(-1)
	game.cfg.fx = false
	game._process(2 * STEP)
	check(game.bend_look == 0 and game.boost_kick == 0, "disable dynamic camera")
	game.cfg.fx = true
	me.inventory = [1, 2]
	game.race.use_item(me)
	me.hit(1.5)
	check(me.shield == 0 and me.slow <= 0, "shield")
	finish()
	await process_frame
	choose("再来一局")
	check(game.world.karts.size() == 8 and game.race.elapsed == 0, "restart")
	game.back()
	choose("退出本局")
	choose("确认退赛")
	game.cfg.mode = Session.TRIAL
	game.start()
	finish()
	await process_frame
	check(game.hud.buttons[0].size.x < 388, "compact race stats")
	var ghost_path = game.profile.ghost_path()
	game.start()
	check(game.ghost.size() > 0 and game.world.karts.size() == 2, "ghost")
	var cloud = game.profile.cloud_data()
	check(game.profile.restore_cloud(cloud) and game.profile.ghost().size() > 0, "same record keeps ghost")
	cloud.times[game.profile.key()] -= 1.0
	check(game.profile.restore_cloud(cloud) and game.profile.ghost().is_empty(), "new cloud record hides old ghost")
	check(game.race.comparison.size() == 1, "splits saved")
	var original = game.profile.key()
	game.back()
	choose("驾驶调校")
	game.adjust("普通转向", 1)
	check(not game.race.ranked and game.ghost.is_empty(), "practice on retune")
	check(original != game.profile.key() and game.profile.best() == 0, "separate records")
	game.back()
	choose("继续比赛")
	finish()
	check(game.profile.best() == 0, "no mixed record")
	game.cfg.mode = Session.CUP
	game.start()
	for i in 3:
		check(game.world.track.index == i, "cup track")
		finish()
		await process_frame
		if i == 0:
			game.free()
			make_game()
			choose("快速开赛")
		elif i == 1:
			choose("下一站")
	check(game.cfg.cups == 1 and not game.cfg.cup, "cup save")
	var reward_balance = game.cfg.coins
	choose("观看回放")
	game.back()
	check(game.cfg.coins == reward_balance and game.cfg.cups == 1, "cup replay reward")
	check_cup_scores()
	choose("返回大厅")
	choose("车库与涂装")
	for i in 4:
		game.adjust("涂装", 1)
	var before = game.cfg.coins
	choose("购买并装备")
	choose("确认购买")
	check(game.cfg.coins == before - 120 and game.cfg.paint == 4, "purchase")
	var offline_path: String = game.profile.path
	game.free()
	DirAccess.remove_absolute(ghost_path)
	DirAccess.remove_absolute(offline_path)
	print("FLOW ", "FAIL" if failed else "PASS")
	quit(int(failed))
