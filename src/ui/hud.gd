extends Control
const LOGO = preload("res://assets/branding/logo.svg")
const INK := Color("0a1429f5")
const PANEL := Color("192a44f5")
const GOLD := Color("ffda43")
const CYAN := Color("53ecff")
const WHITE := Color.WHITE
const DIM := Color("bbcae2")
const TITLES := {
	"network": "联机大厅",
	"school": "驾驶学院",
	"practice": "自由训练",
	"report": "挑战结果",
	"setup": "赛事设置",
	"garage": "车库与涂装",
	"settings": "系统设置",
	"video": "画面设置",
	"controls": "操作设置",
	"bindings": "键盘改键",
	"guide": "操作指南",
	"tune": "驾驶调校",
	"pause": "比赛暂停",
	"profile": "车手档案",
	"leave": "退出本局？",
	"quit": "退出游戏？",
	"buy": "确认购买"
}
const GUIDE := [
	"{0} {1} {2} {3} 或 WASD     油门、刹车、转向",
	"速度超过 47 km/h 后，按方向和 {4} 起漂",
	"反打回正或松 {4}，松开再按油门触发小喷",
	"{5} 使用氮气，{9} 后视，{8} 复位，R 重开",
	"道具赛碰礼盒拾取，{6} 使用，{7} 切换",
	"Esc 暂停，F1 调校，F11 全屏，M 静音",
	"手柄  RT / LT 油门刹车，左摇杆转向，A 漂移",
	"RB 加速或用道具，X 换槽，Y 复位，LB 后视"
]
var font := SystemFont.new()
var buttons := []
var styles := {}
var maps := {}
@onready var game = get_parent()


func _ready():
	font.font_names = ["Microsoft YaHei UI", "Microsoft YaHei"]
	font.font_weight = 700


func box(x, y, w, h, color = INK):
	if not styles.has(color):
		var style := StyleBoxFlat.new()
		style.bg_color = color
		style.set_corner_radius_all(9)
		styles[color] = style
	draw_style_box(styles[color], Rect2(x, y, w, h))


func text(x, y, s, size := 20, c := WHITE, center := false):
	var p := Vector2(x, y)
	if center:
		p.x -= font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x / 2
	draw_string(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, c)


func stamp(t):
	if t == INF or t <= 0:
		return "--:--.---"
	var ms := int(t * 1000)
	return "%02d:%02d.%03d" % [ms / 60000, (ms / 1000) % 60, ms % 1000]


func map_point(p, center, zoom):
	return center + (p - Vector2(165, 35)) * zoom


func minimap(track, center, zoom, live):
	var key := Vector4(track.index, center.x, center.y, zoom)
	if not maps.has(key):
		var path := PackedVector2Array()
		for i in range(0, track.points.size(), 4):
			path.append(map_point(track.points[i], center, zoom))
		path.append(path[0])
		maps[key] = path
	var route: PackedVector2Array = maps[key]
	draw_polyline(route, INK, 12, true)
	draw_polyline(route, WHITE, 5, true)
	var start: Vector2 = map_point(Vector2.ZERO, center, zoom)
	draw_line(start - Vector2(8, 0), start + Vector2(8, 0), GOLD, 4)
	if not live:
		return
	var r = game.race
	for d in r.drivers:
		if d.id == game.watch or d.finish:
			continue
		var p = map_point(d.car.pos, center, zoom)
		var tint := GOLD if r.teams and d.id % 2 == game.watch % 2 else Color("fc566a")
		draw_circle(p, 6, INK)
		draw_circle(p, 4, tint)
	var m = r.drivers[game.watch].car
	var pos = map_point(m.pos, center, zoom)
	var f: Vector2 = m.forward()
	draw_circle(pos, 10, INK)
	draw_colored_polygon([pos + f * 10, pos + f.rotated(2.25) * 9, pos + f.rotated(-2.25) * 9], CYAN)


func button(i: int, x: int, y: int, w: int):
	var row = game.rows[i]
	var selected: bool = game.cursor == i
	buttons.append(Rect2(x, y, w, 46))
	var hover: bool = buttons.back().has_point(get_local_mouse_position())
	box(x, y, w, 46, GOLD if selected else (Color("345178") if hover else PANEL))
	text(x + 19, y + 31, row, 20, INK if selected else WHITE)
	var val: String = game.value(row)
	if val:
		text(x + w - 112, y + 30, "‹   " + val + "   ›", 19, INK if selected else CYAN, true)
	else:
		text(x + w - 36, y + 31, "›", 25, INK if selected else DIM)


func _draw():
	buttons.clear()
	if game.page == "drive":
		driving()
	elif game.page == "result":
		results()
	else:
		menus()
	if game.profile.failed or game.notice_time > 0:
		box(434, 607, 412, 46)
		text(640, 637, "存档写入失败，请检查磁盘权限" if game.profile.failed else game.notice, 18, GOLD, true)


func menus():
	var g = game
	var c = g.cfg
	var page: String = g.page
	var right := (
		page in ["guide", "profile", "setup", "garage", "home", "school", "practice", "report", "network"]
	)
	if not right:
		draw_rect(Rect2(0, 0, 1280, 720), Color("050c2066"))
	var x := 48 if right else 404
	var height := 610 if page == "home" else maxi(278, 171 + g.rows.size() * 55)
	var top := (666 - height) / 2 if not right else 44
	box(x, top, 472, height)
	if page == "home":
		draw_texture_rect(LOGO, Rect2(x + 24, top + 18, 424, 87), false)
	else:
		for i in 3:
			var a := Vector2(x + 32 + i * 16, top + 27)
			draw_colored_polygon(
				[a, a + Vector2(11, 0), a + Vector2(4, 17), a + Vector2(-7, 17)], GOLD if i == 0 else CYAN
			)
		text(
			x + 90,
			top + 42,
			"KARTING   /   ONLINE" if page == "network" else "KARTING   /   OFFLINE",
			16,
			CYAN
		)
		text(
			x + 25,
			top + 100,
			"联机中 · 计时继续" if page == "pause" and g.online.client else TITLES[page],
			43,
			WHITE
		)
	for i in g.rows.size():
		button(i, x + 22, top + 127 + (48 if page == "home" else 55) * i, 428)
	if page == "leave":
		text(640, top + 267, "本局进度和奖励将丢失", 17, DIM, true)
	if page == "buy":
		text(
			640,
			top + 267,
			"花费 %d 金币购买%s" % [g.Profile.PRICES[g.paint], g.Profile.PAINTS[g.paint]],
			17,
			GOLD,
			true
		)
	if right and page != "network":
		box(1010, 44, 222, 48)
		text(1121, 76, "金币   %d    /    胜场   %d" % [c.coins, c.wins], 17, GOLD, true)
	match page:
		"network":
			box(565, 70, 670, 560)
			var labels := {
				"address": "连接服务器",
				"connecting": "连接中",
				"error": "连接失败",
				"lobby": "联机大厅",
				"room": "赛前准备",
				"members": "成员管理",
				"queue": "匹配中",
				"social": "好友与车队",
				"podium": "比赛成绩",
				"board": "赛季排行"
			}
			text(607, 141, labels[g.online.view], 30, CYAN)
			var y := 281 if g.online.field.visible else 190
			for line in g.online.lines():
				text(607, y, line, 19)
				y += 40
		"practice":
			var track = g.tracks[g.practice_route]
			box(615, 115, 617, 500)
			text(645, 161, "训练场    /    " + g.Circuit.NAMES[g.practice_route], 24, GOLD)
			var center := Vector2(915, 340)
			minimap(track, center, 0.6, false)
			draw_circle(
				map_point(track.sample_at(g.practice_gate * track.length_m / 4), center, 0.6), 9, CYAN
			)
			text(645, 546, "F2 记录起点，R 重跑，F1 调校", 19, CYAN)
			text(645, 585, "不限圈数，部分圈不计最佳。训练不发奖励。", 18, DIM)
		"school", "report":
			var a = g.Academy.new(g.lesson) if page == "school" else g.course
			box(565, 120, 667, 385)
			text(
				598,
				177,
				(
					"生涯 %d / 3    %s" % [a.route + 1, a.LESSONS[g.lesson]]
					if g.lesson >= a.CAREER
					else "%02d / %02d    %s" % [g.lesson + 1, a.CAREER, a.LESSONS[g.lesson]]
				),
				28,
				GOLD
			)
			text(598, 231, a.hint(g.controls), 20)
			if page == "school":
				box(565, 522, 667, 100)
				var chapter = g.Academy.new(g.Academy.CAREER + mini(2, c.career))
				text(598, 562, "车手生涯  %d / 3    %s" % [c.career, chapter.LESSONS[chapter.index]], 21, GOLD)
				text(598, 598, chapter.hint(g.controls) + "    首通 +100 金币", 18)
			if page == "report":
				text(598, 294, a.feedback, 21, CYAN if a.grade else GOLD)
				text(
					598,
					345,
					"用时   " + stamp(g.race.drivers[0].finish if g.race.drivers[0].finish else g.race.elapsed),
					20
				)
				text(598, 410, "经验 +%d      金币 +%d" % [g.profile.last_xp, g.profile.last_reward], 22, GOLD)
			elif g.lesson < a.EXAM:
				text(598, 305, "已通过" if g.lesson in c.lessons else "首次通过 +15 经验", 22, CYAN)
				text(598, 368, "基础课程    %d / %d" % [c.lessons.size(), a.EXAM], 20)
			else:
				text(
					598,
					305,
					"最佳   %s     %s" % [a.GRADES[c.licenses[a.route]], stamp(c.exam_times[a.route])],
					22,
					CYAN
				)
				text(598, 368, "每提升一档   +30 经验   +40 金币", 20)
			text(598, 470, "车手等级  Lv.%d     经验  %d / 100" % [g.profile.rank_level(), c.xp % 100], 18, DIM)
		"home":
			box(605, 44, 365, 48)
			text(
				626,
				76,
				"Lv.%d    经验 %d / 100     课程 %d / 7" % [g.profile.rank_level(), c.xp % 100, c.lessons.size()],
				18,
				CYAN
			)
			box(605, 545, 627, 110)
			text(
				634,
				590,
				(
					g.Session.MODES[c.mode]
					+ "    /    "
					+ g.Circuit.NAMES[
						c.cup.route if c.mode == 5 and c.cup else (0 if c.mode == 5 else c.route)
					]
				),
				28
			)
			var count: int = 8 if c.mode == 5 else (1 if c.mode == 4 else c.count)
			text(
				634,
				629,
				(
					"%d 车    ·    %d 圈    ·    %s"
					% [
						count,
						c.cup.laps if c.mode == 5 and c.cup else c.laps,
						(
							"个人纪录挑战"
							if c.mode == 4
							else g.Profile.LEVELS[c.cup.level if c.mode == 5 and c.cup else c.level]
						)
					]
				),
				18,
				CYAN
			)
		"setup":
			var idx: int = c.cup.route if c.mode == 5 and c.cup else (0 if c.mode == 5 else c.route)
			var track = g.tracks[idx]
			box(647, 115, 585, 495)
			text(680, 167, g.Circuit.NAMES[idx] + "   /   %.2f km" % [track.length_m / 1000], 27)
			minimap(track, Vector2(938, 340), 0.66, false)
			text(
				939,
				534,
				[
					"竞速集气，率先冲线获胜",
					"拾取礼盒，使用道具争夺第一",
					"红队对蓝队，按完赛名次累计积分",
					"最先冲线的车手所在队获胜",
					"个人最佳   " + stamp(g.profile.best()),
					"巡回杯   /   第 %d 站，共 3 站" % [idx + 1]
				][c.mode],
				20,
				CYAN,
				true
			)
			text(939, 573, "继续已保存的杯赛阵容" if c.mode == 5 and c.cup else "左右键调整，选择开始比赛进入发车区", 16, DIM, true)
		"garage":
			box(625, 522, 607, 133)
			for i in 8:
				var pos := Vector2(673 + i * 72, 557)
				if g.paint == i:
					draw_circle(pos, 23, WHITE)
				draw_circle(pos, 18, Color(g.Session.COLORS[i]))
			text(
				650,
				609,
				(
					g.Motor.MODELS[c.model].description()
					+ "    /    "
					+ ("已拥有" if g.paint in c.owned else "%d 金币" % g.Profile.PRICES[g.paint])
				),
				20,
				GOLD
			)
			text(650, 638, "车型与头盔自动保存，组队赛使用队色", 16, DIM)
		"guide", "profile":
			box(564, 114, 668, 501)
			if page == "guide":
				var keys: Array = g.controls.keys.map(func(code): return OS.get_keycode_string(code))
				for i in GUIDE.size():
					text(593, 168 + 56 * i, GUIDE[i].format(keys), 19, CYAN if i % 3 == 0 else WHITE)
			else:
				text(
					597, 175, "完赛 %d / %d      胜场 %d      冠军杯 %d" % [c.finishes, c.starts, c.wins, c.cups], 22
				)
				text(597, 222, "漂移 %d       小喷 %d" % [c.drifts, c.sprays], 20, CYAN)
				text(
					597, 254, "Lv.%d    经验 %d / 100    每级奖励 25 金币" % [g.profile.rank_level(), c.xp % 100], 18
				)
				text(597, 294, "成就    /    首次达成各得 40 金币", 20, GOLD)
				for i in 5:
					text(
						597,
						338 + i * 54,
						(
							("已达成    " if i in c.medals else "未达成    ")
							+ ["首次完赛", "累计小喷 5 次", "首次对战胜利", "累计漂移 50 次", "赢得巡回杯"][i]
						),
						20,
						CYAN if i in c.medals else DIM
					)
	box(48, 666, 1184, 40)
	text(
		72,
		693,
		(
			"按新键完成绑定，Esc 取消"
			if g.controls.waiting >= 0
			else (
				"十字键  选择 / 修改      A  确认      B  返回"
				if g.controls.pad
				else "↑ ↓   选择      ← →   修改      Enter   确认      Esc   返回"
			)
		),
		17,
		DIM
	)
	text(966, 693, "%s    PC" % ProjectSettings.get_setting("application/config/version"), 16, CYAN)


func driving():
	var g = game
	var r = g.race
	var d = r.drivers[g.watch]
	var m = d.car
	if g.cfg.fx and (m.nitro or m.mini or m.pad):
		for i in 24:
			var dir := Vector2.from_angle(TAU * i / 24) * Vector2(640, 360)
			var start := Vector2(640, 360) + dir * (0.73 + fposmod(r.elapsed * 2 + i * 0.13, 0.4))
			draw_line(start, start + dir * 0.14, Color("82faff77"), 2, true)
	if g.flash_time > 0:
		var hue := GOLD if g.flash in ["来袭", "碰撞"] else CYAN
		box(548, 540, 184, 43)
		text(640, 570, g.flash, 22, Color(hue, minf(1, g.flash_time * 4)), true)
	box(26, 26, 298, 108)
	text(
		43,
		60,
		g.Circuit.NAMES[r.track.index] + "   /   " + ("驾驶学院" if g.course else r.MODES[r.mode]),
		19,
		CYAN
	)
	text(43, 110, stamp(r.elapsed), 37)
	box(332, 26, 97, 108, GOLD)
	text(380, 60, "LAP", 18, INK, true)
	text(
		380,
		109,
		str(d.laps.size() + 1) if r.mode == r.PRACTICE else "%d/%d" % [mini(r.goal, d.gates / 4 + 1), r.goal],
		31,
		INK,
		true
	)
	if g.online.client:
		box(440, 26, 260, 50)
		text(
			570,
			60,
			(
				"同步延迟，等待更新"
				if g.online.client.age > 0.5 and g.countdown <= 0
				else ("排位赛" if g.online.client.ranked else "联机竞速")
			),
			19,
			CYAN,
			true
		)
	if r.mode == r.PRACTICE:
		box(26, 148, 298, 212)
		text(44, 181, "区段 %d    滑角 %+.1f°" % [d.gates % 4 + 1, rad_to_deg(m.slip)], 19, CYAN)
		text(44, 216, "漂移 %.2f 秒   集气 %d%%" % [m.drift_age if m.drift else 0, m.charge * 100], 18)
		text(44, 252, "小喷 %d 次   窗口 %.2f 秒" % [r.minis, m.mini_window], 18, GOLD)
		text(44, 291, "完整圈最佳   " + stamp(d.fastest), 17)
		text(44, 331, "F2 设起点    R 重跑    F1 调校", 16, DIM)
	elif g.course:
		if g.lesson >= g.Academy.CAREER:
			box(26, 143, 188, 63)
			text(45, 186, "#%d / 8" % [r.order.find(d) + 1], 30, GOLD)
		box(445, 26, 570, 96)
		text(730, 62, g.Academy.LESSONS[g.lesson], 21, GOLD, true)
		text(730, 100, g.course.hint(g.controls), 18, WHITE, true)
	elif r.mode != r.TRIAL:
		box(26, 143, 188, 63)
		text(45, 186, "#%d  /  %d" % [r.order.find(d) + 1, r.drivers.size()], 30, GOLD)
		if r.teams:
			box(26, 212, 188, 42)
			text(
				43,
				240,
				(["◆ 红队", "● 蓝队"][d.id % 2] + "    /    当前车辆") if g.online.client else "◆ 红队   /   ● 蓝队",
				16
			)
	else:
		box(26, 143, 298, 78)
		text(44, 173, "个人最佳   " + stamp(g.profile.best()), 17, CYAN)
		text(44, 202, "最快单圈   " + stamp(d.fastest), 17)
		if not r.ranked:
			box(26, 228, 298, 42)
			text(44, 256, "本局调校已变更，重开后计纪录", 16, GOLD)
		elif d.gates > 0 and d.gates <= r.comparison.size():
			var delta: float = d.splits.back() - r.comparison[d.gates - 1]
			box(26, 228, 298, 42)
			text(
				44, 256, "分段 %d    %+.3f 秒" % [(d.gates - 1) % 4 + 1, delta], 18, CYAN if delta <= 0 else GOLD
			)
	box(1032, 26, 222, 216, Color("0c1932bf"))
	minimap(r.track, Vector2(1143, 134), 0.43, true)
	if r.deadline - r.elapsed <= 20:
		var y := 147 if g.course else 39
		box(513, y, 254, 51)
		text(640, y + 35, "比赛结束还剩  %.1f" % [r.deadline - r.elapsed], 22, GOLD, true)
	box(26, 602, 293, 92)
	if r.items:
		text(45, 635, "%s   使用      %s   切换" % [g.controls.label(6), g.controls.label(7)], 17, CYAN)
		for i in 2:
			text(
				45 + i * 131,
				674,
				r.ITEMS[d.inventory[i]] if d.inventory.size() > i else "空槽",
				22,
				GOLD if i == 0 else DIM
			)
	else:
		text(44, 639, "N₂O   /   " + g.controls.label(5), 18, CYAN)
		for i in 2:
			box(193 + i * 44, 620, 37, 23, CYAN if i < m.tanks else Color("405470"))
		box(44, 657, 251, 16, Color("405470"))
		if m.charge > 0:
			box(44, 657, 251 * m.charge, 16, CYAN)
	box(1032, 605, 222, 89)
	text(1052, 673, "%03d" % roundi(absf(m.speed) * 3.6), 57, CYAN if m.nitro else WHITE)
	text(1175, 669, "km/h", 21, GOLD)
	var hint := (
		"%s 漂移     %s 复位     %s 暂停"
		% [g.controls.label(4), g.controls.label(8), "Start" if g.controls.pad else "Esc"]
	)
	if g.countdown > 0:
		hint = "联机竞速   /   等待统一发车" if g.online.client else "发车前最后 0.32 秒按油门，触发起步加速"
	elif g.online.client and g.watch != g.online.client.slot:
		hint = "观战  " + g.online.client.users[g.watch] + "   ← → 切换"
	elif g.watch and not g.online.client:
		hint = "已冲线    /    观战 " + r.NAMES[d.id] + "   ← → 切换"
	elif m.forward().dot(r.track.tangent(m.distance)) * signf(m.speed) < -0.4:
		hint = "逆行    /    " + g.controls.label(8) + " 复位"
	elif d.alert > 0:
		hint = "泡泡来袭！使用护盾"
	elif d.slow > 0:
		hint = "减速中"
	elif d.unstable > 0:
		hint = "扰流中，转向减弱"
	elif m.airborne:
		hint = "腾空中   /   保持车头朝向"
	elif m.landing > 0:
		hint = "落地！"
	elif m.pad > 0:
		hint = "加速带！"
	elif m.mini_window > 0:
		hint = "松开再按油门！"
	elif m.mini:
		hint = "小喷！"
	elif m.drift:
		hint = "漂移中    /    反打回正"
	elif r.message_time > 0:
		hint = r.message
	elif d.shield > 0:
		hint = "护盾   %.1f 秒" % d.shield
	elif m.nitro:
		hint = "加速中！"
	elif m.tanks:
		hint = g.controls.label(5) + "   氮气加速"
	elif d.inventory:
		hint = r.HELP[d.inventory[0]]
	box(401, 643, 478, 51)
	text(640, 677, hint, 19, GOLD, true)
	if g.countdown > 0 or r.elapsed < 0.65:
		box(565, 140, 150, 115)
		text(640, 223, str(ceili(g.countdown)) if g.countdown > 0 else "GO", 65, GOLD, true)


func results():
	var g = game
	var r = g.race
	var me = r.drivers[0]
	var title := "未完赛" if not me.finish else "第 %d 名" % [r.order.find(me) + 1]
	if r.teams:
		title = ["红队获胜", "蓝队获胜", "无人完赛"][r.winner()]
	if r.mode == r.TRIAL:
		title = "调校练习 · 不计纪录" if not r.ranked else ("新纪录！" if g.profile.new_best else "挑战完成")
	if r.mode == r.CUP and g.cfg.route == 2:
		title = (
			"巡回杯冠军！"
			if g.profile.cup_totals[0] == g.profile.cup_totals.max() and g.profile.cup_totals[0] > 0
			else "巡回杯结束"
		)
	if me.finish and (g.profile.new_best or r.winner() == 0):
		for i in 48:
			var p := Vector2((i * 173) % 1280, fposmod(i * 93 + Time.get_ticks_msec() * 0.12, 720))
			draw_line(p, p + Vector2(5, 10), GOLD if i % 2 else CYAN, 5)
	box(55, 60, 714, 595)
	text(87, 119, title, 36, GOLD)
	text(
		87,
		163,
		g.Circuit.NAMES[r.track.index] + "   /   " + r.MODES[r.mode] + "   /   %d 圈" % r.goal,
		19,
		CYAN
	)
	if r.mode == r.TRIAL:
		for i in me.laps.size():
			text(
				96,
				237 + 58 * i,
				"LAP   %d        " % [i + 1] + stamp(me.laps[i] - (me.laps[i - 1] if i else 0)),
				23
			)
		text(96, 571, "总成绩   " + stamp(me.finish) + "      最佳   " + stamp(g.profile.best()), 22, GOLD)
	else:
		for i in 5:
			text(
				[90, 160, 289, 463, 633][i],
				211,
				["名次", "车手", "总用时", "最快圈", "总分" if r.mode == 5 else "差距"][i],
				16,
				DIM
			)
		for i in r.order.size():
			var d = r.order[i]
			var y: int = 254 + 45 * i
			if not d.id:
				box(76, y - 30, 672, 41, PANEL)
			var tint := GOLD if d.id == 0 else WHITE
			text(92, y, str(i + 1), 18, tint)
			text(160, y, (("◆ " if d.id % 2 == 0 else "● ") if r.teams else "") + r.NAMES[d.id], 18, tint)
			text(289, y, stamp(d.finish) if d.finish else "DNF", 18, tint)
			text(463, y, stamp(d.fastest), 18, tint)
			text(
				633,
				y,
				(
					str(g.profile.cup_totals[d.id])
					if r.mode == 5
					else ("+%.2f" % [d.finish - r.order[0].finish] if d.finish else "—")
				),
				17,
				tint
			)
		if r.mode == 2:
			text(86, 623, "红队 %d 分     蓝队 %d 分" % r.scores(), 17, CYAN)
	box(797, 60, 426, 595)
	text(831, 123, "本局统计", 28)
	text(831, 186, "漂移   %d      小喷   %d" % [r.drift_count, r.minis], 20, CYAN)
	text(831, 234, "使用道具   %d" % r.uses, 20, DIM)
	text(
		831,
		350,
		"经验 +%d     Lv.%d   %d / 100" % [g.profile.last_xp, g.profile.rank_level(), g.cfg.xp % 100],
		20,
		CYAN
	)
	text(831, 295, "金币    +%d" % g.profile.last_reward, 29, GOLD)
	for i in g.rows.size():
		button(i, 822, 409 + i * 60, 377)
