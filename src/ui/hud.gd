extends Control
const INK := Color("0a1429f5")
const PANEL := Color("192a44f5")
const GOLD := Color("ffda43")
const CYAN := Color("53ecff")
const WHITE := Color.WHITE
const DIM := Color("bbcae2")
const TITLES := {
	"home": "SoloKart",
	"setup": "赛事设置",
	"garage": "车库与涂装",
	"settings": "系统设置",
	"guide": "操作指南",
	"tune": "驾驶调校",
	"pause": "比赛暂停",
	"profile": "车手档案",
	"leave": "退出本局？",
	"quit": "退出游戏？",
	"buy": "确认购买"
}
const GUIDE := [
	"↑ ↓ ← → 或 WASD     油门、刹车、转向",
	"速度超过 47 km/h 后，按方向和 Shift 起漂",
	"反打回正或松 Shift，松开再按油门触发小喷",
	"Ctrl 使用氮气，C 后视，空格复位，R 重开",
	"道具赛碰礼盒拾取，E 使用，Q 切换",
	"Esc 暂停，F1 调校，F11 全屏，M 静音",
	"手柄  RT / LT 油门刹车，左摇杆转向，A 漂移",
	"RB 加速或用道具，X 换槽，Y 复位，LB 后视"
]
var font := SystemFont.new()
var buttons := []
@onready var game = get_parent()


func _ready():
	font.font_names = ["Microsoft YaHei UI", "Microsoft YaHei"]
	font.font_weight = 700


func box(x, y, w, h, color = INK):
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(9)
	draw_style_box(style, Rect2(x, y, w, h))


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
	var route := PackedVector2Array()
	for i in range(0, track.points.size(), 4):
		route.append(map_point(track.points[i], center, zoom))
	route.append(route[0])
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
		var tint := GOLD if r.teams and d.id % 2 == 0 else Color("fc566a")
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
	var right := page in ["guide", "profile", "setup", "garage", "home"]
	if not right:
		draw_rect(Rect2(0, 0, 1280, 720), Color("050c2066"))
	var x := 48 if right else 404
	var height := maxi(278, 171 + g.rows.size() * 55)
	var top := (666 - height) / 2 if not right else 44
	box(x, top, 472, height)
	for i in 3:
		var a := Vector2(x + 32 + i * 16, top + 27)
		draw_colored_polygon(
			[a, a + Vector2(11, 0), a + Vector2(4, 17), a + Vector2(-7, 17)], GOLD if i == 0 else CYAN
		)
	text(x + 90, top + 42, "KARTING   /   OFFLINE", 16, CYAN)
	text(x + 25, top + 100, TITLES[page], 43, WHITE)
	for i in g.rows.size():
		button(i, x + 22, top + 127 + 55 * i, 428)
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
	if right:
		box(1010, 44, 222, 48)
		text(1121, 76, "金币   %d    /    胜场   %d" % [c.coins, c.wins], 17, GOLD, true)
	match page:
		"home":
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
					["原型手感", "低速加速提升 16%", "普通转向提升 12%"][c.model]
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
				for i in GUIDE.size():
					text(593, 168 + 56 * i, GUIDE[i], 19, CYAN if i % 3 == 0 else WHITE)
			else:
				text(
					597, 175, "完赛 %d / %d      胜场 %d      冠军杯 %d" % [c.finishes, c.starts, c.wins, c.cups], 22
				)
				text(597, 222, "漂移 %d       小喷 %d" % [c.drifts, c.sprays], 20, CYAN)
				text(597, 284, "成就    /    首次达成各得 40 金币", 20, GOLD)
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
	text(72, 693, "↑ ↓   选择      ← →   修改      Enter   确认      Esc   返回", 17, DIM)
	text(966, 693, "SoloKart    /    0.4.0    PC", 16, CYAN)


func driving():
	var g = game
	var r = g.race
	var d = r.drivers[g.watch]
	var m = d.car
	box(26, 26, 298, 108)
	text(43, 60, g.Circuit.NAMES[r.track.index] + "   /   " + r.MODES[r.mode], 19, CYAN)
	text(43, 110, stamp(r.elapsed), 37)
	box(332, 26, 97, 108, GOLD)
	text(380, 60, "LAP", 18, INK, true)
	text(380, 109, "%d/%d" % [mini(r.goal, d.laps.size() + 1), r.goal], 31, INK, true)
	if r.mode != r.TRIAL:
		box(26, 143, 188, 63)
		text(45, 186, "#%d  /  %d" % [r.order.find(d) + 1, r.drivers.size()], 30, GOLD)
		if r.teams:
			box(26, 212, 188, 42)
			text(43, 240, "◆ 红队   /   ● 蓝队", 16)
	else:
		box(26, 143, 298, 78)
		text(44, 173, "个人最佳   " + stamp(g.profile.best()), 17, CYAN)
		text(44, 202, "最快单圈   " + stamp(d.fastest), 17)
	box(1032, 26, 222, 216, Color("0c1932bf"))
	minimap(r.track, Vector2(1143, 134), 0.43, true)
	if r.deadline - r.elapsed <= 20:
		box(513, 39, 254, 51)
		text(640, 74, "比赛结束还剩  %.1f" % [r.deadline - r.elapsed], 22, GOLD, true)
	box(26, 602, 293, 92)
	if r.items:
		text(45, 635, "E   使用      Q   切换", 17, CYAN)
		for i in 2:
			text(
				45 + i * 131,
				674,
				r.ITEMS[d.inventory[i]] if d.inventory.size() > i else "空槽",
				22,
				GOLD if i == 0 else DIM
			)
	else:
		text(44, 639, "N₂O   /   CTRL", 18, CYAN)
		for i in 2:
			box(193 + i * 44, 620, 37, 23, CYAN if i < m.tanks else Color("405470"))
		box(44, 657, 251, 16, Color("405470"))
		if m.charge > 0:
			box(44, 657, 251 * m.charge, 16, CYAN)
	box(1032, 605, 222, 89)
	text(1052, 673, "%03d" % roundi(absf(m.speed) * 3.6), 57, CYAN if m.nitro else WHITE)
	text(1175, 669, "km/h", 21, GOLD)
	var hint := "Shift 漂移     空格 复位     Esc 暂停"
	if g.countdown > 0:
		hint = "发车前最后 0.32 秒按油门，触发起步加速"
	elif g.watch:
		hint = "已冲线    /    观战 " + r.NAMES[d.id] + "   ← → 切换"
	elif m.forward().dot(r.track.tangent(m.distance)) * signf(m.speed) < -0.4:
		hint = "逆行    /    空格复位"
	elif d.alert > 0:
		hint = "泡泡来袭！使用护盾"
	elif d.slow > 0:
		hint = "减速中"
	elif d.unstable > 0:
		hint = "扰流中，转向减弱"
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
		hint = "Ctrl   氮气加速"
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
		title = "新纪录！" if g.profile.new_best else "挑战完成"
	if r.mode == r.CUP and g.cfg.route == 2:
		title = (
			"巡回杯冠军！"
			if g.profile.cup_totals[0] == g.profile.cup_totals.max() and g.profile.cup_totals[0] > 0
			else "巡回杯结束"
		)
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
	text(831, 295, "金币    +%d" % g.profile.last_reward, 29, GOLD)
	for i in g.rows.size():
		button(i, 822, 409 + i * 60, 377)
