extends Control
const RELICS = preload("res://assets/ui/relics.png")
const RELIC_IDS := [
	0, 29, 30, 31, 16, 17, 18, 19, 20, 21, 34, 10, 13, 12, 36, 11,
	14, 15, 23, 24, 25, 26, 27, 28, 32, 33, 35, 37, 38, 39, 45, 46
]
const HOME = preload("res://assets/ui/home.png")
const SEALS = preload("res://assets/ui/seals.png")
const CREST = preload("res://assets/branding/icon.svg")
const LOGO = preload("res://assets/branding/logo.svg")
const SYMBOL := {
	"快速开赛": 0,
	"联机大厅": 1,
	"驾驶学院": 2,
	"赛事设置": 3,
	"车库与涂装": 4,
	"驾驶调校": 5,
	"车手档案": 6,
	"操作指南": 7,
	"系统设置": 8,
	"退出游戏": 9,
	"开始挑战": 0,
	"开始比赛": 0,
	"继续比赛": 11,
	"重新开赛": 15,
	"再来一局": 15,
	"退出本局": 9,
	"重试": 15,
	"下一课": 11,
	"下一站": 11,
	"再战巡回杯": 15,
	"观看回放": 11,
	"返回大厅": 12,
	"返回学院": 12,
	"返回设置": 12,
	"返回操作设置": 12,
	"返回联机大厅": 12,
	"回到房间": 12,
	"返回原房间": 35,
	"下一页": 11,
	"上一页": 12,
	"选择课程": 7,
	"自由训练": 34,
	"进入训练场": 11,
	"车手生涯": 3,
	"起始区段": 0,
	"训练赛道": 33,
	"初始速度": 32,
	"赛车": 29,
	"初始赛车": 29,
	"车手": 6,
	"车手昵称": 6,
	"新手引导": 2,
	"领取任务奖励": 10,
	"完成创建": 13,
	"跳过引导": 11,
	"冠饰": 30,
	"涂装": 31,
	"装备涂装": 13,
	"购买并装备": 10,
	"画面设置": 24,
	"显示辅助": 36,
	"返回画面设置": 12,
	"操作设置": 25,
	"音量": 26,
	"音乐": 27,
	"静音": 28,
	"自动油门": 32,
	"按键设置": 37,
	"还原键位": 15,
	"全屏": 39,
	"窗口分辨率": 24,
	"画质": 36,
	"动态阴影": 45,
	"帧率上限": 32,
	"垂直同步": 46,
	"比赛模式": 3,
	"赛道": 33,
	"反向赛道": 33,
	"比赛圈数": 0,
	"对手难度": 38,
	"参赛车辆": 29,
	"个人幽灵": 45,
	"完成": 13,
	"恢复默认": 15,
	"连接服务器": 1,
	"断开连接": 9,
	"快速匹配": 16,
	"匹配玩法": 3,
	"开始匹配": 16,
	"确认参赛": 13,
	"排位匹配": 3,
	"创建房间": 35,
	"加入房间": 11,
	"好友与车队": 6,
	"选择联系人": 6,
	"邀请车手": 1,
	"邀请进房": 35,
	"接受房间邀请": 13,
	"拒绝房间邀请": 14,
	"车队管理": 5,
	"返回好友列表": 12,
	"申请 / 接受好友": 7,
	"创建车队": 0,
	"邀请好友入队": 1,
	"接受入队邀请": 13,
	"赛季排行": 38,
	"榜单类型": 3,
	"回到联机大厅": 35,
	"刷新列表": 15,
	"取消匹配": 14,
	"准备 / 取消准备": 13,
	"快捷发言": 7,
	"屏蔽 / 解除屏蔽": 9,
	"删除 / 拒绝好友": 14,
	"举报车手": 14,
	"离开房间": 9,
	"更换赛道": 33,
	"切换玩法": 3,
	"切换圈数": 0,
	"成员管理": 6,
	"交换发车位": 46,
	"选择车手": 6,
	"手柄灵敏度": 25,
	"手柄震动": 21,
	"加速视野": 45,
	"刹车": 14,
	"镜头抖动": 25,
	"色觉辅助": 36,
	"界面缩放": 24,
	"油门": 32,
	"左转": 12,
	"右转": 11,
	"漂移": 34,
	"氮气": 16,
	"使用道具": 36,
	"切换道具": 46,
	"复位": 15,
	"后视": 45
}
var mouse_mode := false
var pointer := Vector2.ZERO
var focus_until := 0
var tooltip := ""
var anchor := Vector2.ZERO
const INK := Color("082624ef")
const PANEL := Color("153f39ed")
const GOLD := Color("f1cd83")
const CYAN := Color("a6ead6")
const WHITE := Color.WHITE
const DIM := Color("d2d7b5")
const TITLES := {
	"onboard": "创建车手",
	"network": "联机大厅",
	"school": "驾驶学院",
	"practice": "自由训练",
	"report": "挑战结果",
	"setup": "赛事设置",
	"garage": "车库与涂装",
	"settings": "系统设置",
	"video": "画面设置",
	"display": "显示辅助",
	"controls": "操作设置",
	"bindings": "按键设置",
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
	"道具赛碰灵灯拾取，{6} 使用，{7} 切换",
	"Esc 暂停，F1 调校，F11 全屏，M 静音",
	"手柄  RT / LT 油门刹车，左摇杆转向，{14} 漂移",
	"{15} 氮气，{16} 道具，{17} 换槽，{18} 复位，{19} 后视"
]
var font := SystemFont.new()
var buttons := []
var styles := {}
var maps := {}
var speed_dirs: PackedVector2Array = []
@onready var game = get_parent()


func _ready():
	size = Vector2(1280, 720)
	get_viewport().size_changed.connect(layout)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	font.font_names = ["KaiTi", "STKaiti", "Microsoft YaHei UI"]
	font.font_weight = 700
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func layout():
	var viewport := get_viewport_rect().size
	var factor: float = game.cfg.ui_scale * 0.1
	# Keep the full driving HUD inside the safe area. Compact menus have more room.
	var compact: bool = game.page in ["settings", "controls", "display", "bindings", "video"]
	var design := Vector2(540, 171 + 55 * game.rows.size()) if compact else Vector2(1280, 720)
	var space := viewport - Vector2(0, 64) if compact else viewport
	factor = minf(factor, minf(space.x / design.x, space.y / design.y))
	scale = Vector2.ONE * factor
	position = (space * 0.5 - Vector2(640, 333 if compact else 360) * factor).round()


func box(x, y, w, h, color = INK):
	if not styles.has(color):
		var style := StyleBoxFlat.new()
		style.bg_color = color
		style.set_corner_radius_all(5)
		style.set_border_width_all(1)
		style.border_color = Color("c49c5b") if color == INK else Color("a9996f9a")
		style.shadow_color = Color("031f1a55")
		style.shadow_size = 3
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
		var tint := (
			(Color("56b4e9") if r.teams and d.id % 2 == game.watch % 2 else Color("e69f00"))
			if game.cfg.colorblind
			else (GOLD if r.teams and d.id % 2 == game.watch % 2 else Color("c95648"))
		)
		draw_circle(p, 6, INK)
		draw_circle(p, 4, tint)
	var m = r.drivers[game.watch].car
	var pos = map_point(m.pos, center, zoom)
	var f: Vector2 = m.forward()
	draw_circle(pos, 10, INK)
	draw_colored_polygon([pos + f * 10, pos + f.rotated(2.25) * 9, pos + f.rotated(-2.25) * 9], CYAN)


func draw_standings(online):
	var data: Dictionary = online.client.standings
	if not data:
		text(607, 194, "读取中…", 19)
		return
	var title := "赛季积分" if data.route < 0 else "排位单圈纪录"
	text(607, 184, "%s    %s" % [online.board_title(), title], 21, GOLD)
	text(1144, 184, "%d / %d" % [data.page + 1, data.pages], 19, DIM, true)
	var personal := "未上榜"
	if data.personal:
		personal = "第 %d 名    %s" % [data.personal[0], online.board_score(data.personal[1])]
	box(595, 202, 610, 47, PANEL)
	text(612, 232, "我的成绩    " + personal, 19, CYAN)
	text(1052, 232, "荣誉星 %d" % online.client.info.stars, 19, GOLD)
	if not data.entries:
		text(900, 349, "暂无排位成绩", 22, DIM, true)
	for i in data.entries.size():
		var entry: Array = data.entries[i]
		var y: int = 286 + i * 42
		var mine: bool = entry[1] == online.client.identity
		if mine:
			box(595, y - 26, 610, 37, Color("236053"))
		text(639, y, str(entry[0]), 20, GOLD if entry[0] <= 3 else DIM, true)
		text(700, y, entry[1], 19, CYAN if mine else WHITE)
		text(888, y, online.board_score(entry[2]), 19, GOLD if mine else WHITE)
		if data.route < 0:
			text(1030, y, entry[3], 18, DIM)
		if mine:
			icon(6, Vector2(1174, y - 7), 22, "你")


func icon(id: int, center: Vector2, size: int, title := ""):
	var extent := Vector2.ONE * (size + 12)
	var rect := Rect2(center - extent * 0.5, extent)
	if id in range(1, 10):
		seal(id, center, size + 7)
	else:
		var slot := RELIC_IDS.find(id)
		var cell := RELICS.get_size() / Vector2(4, 8)
		var source := Rect2(Vector2(slot % 4, slot / 4) * cell, cell)
		draw_texture_rect_region(RELICS, rect, source)
	if title and mouse_mode and rect.has_point(pointer):
		tooltip = title
		anchor = center


func focus_button():
	mouse_mode = false
	focus_until = Time.get_ticks_msec() + 1600


func navigation_box(rect: Rect2, active: bool, background: Color):
	box(rect.position.x, rect.position.y, rect.size.x, rect.size.y, Color("236053") if active else background)
	if active:
		draw_rect(rect.grow(-4), GOLD, false, 1, true)
		for x in [rect.position.x + 5, rect.end.x - 5]:
			var p := Vector2(x, rect.get_center().y)
			draw_colored_polygon([p + Vector2(-4, 0), p + Vector2(0, -9), p + Vector2(4, 0), p + Vector2(0, 9)], GOLD)


const HOME_HINTS := [
	"按当前赛事设置发车", "创建房间或匹配对手", "练习技巧、考驾照和挑战生涯", "选择赛道、圈数和对手",
	"更换赛车、车手和涂装", "调整转向和漂移手感", "查看成绩、成就和任务", "查看按键和驾驶技巧",
	"调整画面、声音和操作", "关闭游戏"
]


func home_button(i: int):
	var rect := (
		Rect2(53, 146, 288, 74) if not i else Rect2(52 + (i - 1) % 3 * 100, 228 + (i - 1) / 3 * 106, 92, 104)
	)
	buttons.append(rect)
	var hover := mouse_mode and rect.has_point(pointer)
	var active: bool = hover or (not mouse_mode and game.cursor == i)
	var center := rect.get_center()
	var tint := GOLD if active else WHITE
	if not i:
		navigation_box(rect, active, INK)
		icon(0, center - Vector2(64, 0), 44)
		text(center.x + 27, center.y + 9, game.rows[i], 26, tint, true)
	else:
		var emblem := center - Vector2(0, 12)
		if active:
			draw_circle(emblem, 39, Color("7cffe195"), true, -1, true)
			draw_arc(emblem, 39, 0, TAU, 64, GOLD, 2, true)
		seal(i, emblem, 80 if active else 74)
		text(center.x, center.y + 47, game.rows[i], 17, tint, true)
	if active and (hover or Time.get_ticks_msec() < focus_until):
		tooltip = HOME_HINTS[i]
		anchor = Vector2(384 + font.get_string_size(tooltip, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x / 2, center.y + 43)


func seal(i: int, center: Vector2, size: int):
	var cell := SEALS.get_size() / 3.0
	var region := Rect2(Vector2((i - 1) % 3, (i - 1) / 3) * cell, cell)
	draw_texture_rect_region(SEALS, Rect2(center - Vector2.ONE * size * 0.5, Vector2.ONE * size), region)


func button(i: int, x: int, y: int, w: int):
	var row = game.rows[i]
	var val: String = game.value(row)
	var selected: bool = game.cursor == i and not mouse_mode
	buttons.append(Rect2(x, y, w, 46))
	var hover: bool = mouse_mode and buttons.back().has_point(pointer)
	var active: bool = selected or hover
	navigation_box(buttons.back(), active, PANEL)
	var tint := GOLD if active else WHITE
	if SYMBOL.has(row):
		var label_width := font.get_string_size(row, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
		var cx := x + 37.0 if val or row == "车手昵称" else x + (w - label_width - 10) / 2.0
		icon(SYMBOL[row], Vector2(cx, y + 23), 28)
		if row != "车手昵称":
			text(cx + 28, y + 31, row, 20, tint)
	else:
		text(x + 19, y + 31, row, 20, tint)
	if val in ["开", "关"]:
		box(x + w - 92, y + 10, 62, 26, INK if active else Color("49695e"))
		draw_circle(Vector2(x + w - (44 if val == "开" else 78), y + 23), 9, CYAN if val == "开" else DIM)
	elif val:
		text(x + w - 112, y + 30, val, 18, GOLD if active else CYAN, true)
		if game.page != "bindings":
			for side in [-1, 1]:
				var tip := Vector2(x + w - 112 + side * 89, y + 23)
				var inset := tip - Vector2(side * 9, 0)
				draw_colored_polygon([tip, inset + Vector2(0, 6), inset - Vector2(0, 6)], GOLD)
	elif not SYMBOL.has(row):
		icon(11, Vector2(x + w - 36, y + 23), 20)


func _draw():
	buttons.clear()
	tooltip = ""
	if game.page == "drive":
		driving()
	elif game.page == "replay":
		var g = game
		var replay = g.race.replay
		box(32, 26, 440, 100)
		icon(11, Vector2(65, 59), 34, "比赛回放")
		text(96, 65, g.race.track.title() + "    ·    " + g.Session.NAMES[g.watch], 19, GOLD)
		text(52, 98, "%s / %s" % [stamp(replay.time), stamp(replay.duration())], 21, CYAN)
		if replay.paused:
			text(389, 98, "已结束" if replay.time == replay.duration() else "已暂停", 16, GOLD)
		draw_line(Vector2(52, 112), Vector2(450, 112), DIM, 3)
		var total := maxf(replay.duration(), 0.001)
		var progress := Vector2(52 + 398 * replay.time / total, 112)
		draw_line(Vector2(52, 112), progress, GOLD, 3)
		draw_circle(progress, 5, CYAN)
		box(32, 666, 800, 40)
		var keys := ["A", "B"] if g.controls.pad else ["Space", "Esc"]
		text(52, 693, "左右切换车手    上下快进 / 快退 5 秒    %s 暂停 / 继续    %s 返回结算" % keys, 17, DIM)
	elif game.ceremony:
		awards()
	elif game.page == "result":
		results()
	else:
		menus()
	if tooltip:
		var width := font.get_string_size(tooltip, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 32
		var x := clampf(anchor.x, width * 0.5 + 6, 1274 - width * 0.5)
		var y := anchor.y - 62 if anchor.y > 72 else anchor.y + 26
		box(x - width * 0.5, y, width, 38, Color("082c27"))
		draw_rect(Rect2(x - width * 0.5 + 3, y + 3, width - 6, 32), Color("cfa76c"), false, 1)
		text(x, y + 26, tooltip, 18, GOLD, true)
	if game.profile.error or game.notice_time > 0:
		box(434, 607, 412, 46)
		text(640, 637, game.profile.error if game.profile.error else game.notice, 18, GOLD, true)


func menus():
	var g = game
	var c = g.cfg
	var page: String = g.page
	var right := (
		page in ["onboard", "guide", "profile", "setup", "garage", "home", "school", "practice", "report", "network"]
	)
	if not right:
		draw_rect(Rect2(-position / scale, get_viewport_rect().size / scale), Color("09232177"))
	var x := 48 if right else 404
	var step_y := 50 if g.rows.size() > 8 else 55
	var height := 610 if page == "home" else maxi(278, 171 + g.rows.size() * step_y)
	var top := (666 - height) / 2 if not right else 44
	if page == "home":
		var area := Rect2(-position / scale, get_viewport_rect().size / scale)
		var extent := Vector2(1280, 720) * maxf(area.size.x / 1280, area.size.y / 720)
		draw_texture_rect(HOME, Rect2(area.get_center() - extent * 0.5, extent), false)
		box(32, 44, 330, 522, Color("082624db"))
		draw_rect(Rect2(37, 49, 320, 512), Color("d8bd80"), false, 1)
		draw_texture_rect(LOGO, Rect2(48, 64, 300, 62), false)
	else:
		box(x, top, 472, height)
		draw_texture_rect(CREST, Rect2(x + 25, top + 17, 40, 40), false)
		text(
			x + 25,
			top + 100,
			"联机中 · 计时继续" if page == "pause" and g.online.client else TITLES[page],
			43,
			WHITE
		)
	for i in g.rows.size():
		if page == "home":
			home_button(i)
		else:
			button(i, x + 22, top + 127 + step_y * i, 428)
	if page == "leave":
		text(640, top + 267, "本局进度和奖励将丢失", 17, DIM, true)
	if page == "buy":
		var items_buy := PackedStringArray()
		if g.paint not in c.owned:
			items_buy.append(g.Profile.PAINTS[g.paint] + "涂装")
		if g.driver_sel not in c.owned_drivers:
			items_buy.append(g.Profile.DRIVERS[g.driver_sel])
		if g.helmet_sel not in c.owned_helmets:
			items_buy.append(["青玉簪", "鎏金冠"][g.helmet_sel])
		text(
			640,
			top + 267,
			"花费 %d 金币购买%s" % [g.garage_cost(), "、".join(items_buy)],
			17,
			GOLD,
			true
		)
	if right and page != "network":
		box(1010, 44, 222, 48)
		icon(10, Vector2(1037, 68), 26, "金币")
		text(1057, 75, str(c.coins), 17, GOLD)
		icon(3, Vector2(1155, 68), 26, "胜场")
		text(1177, 75, str(c.wins), 17, GOLD)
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
				"modes": "快速匹配",
				"offer": "匹配成功",
				"social": "好友与车队",
				"team": "车队管理",
				"invite": "邀请车手",
				"podium": "比赛成绩",
				"board": "赛季排行"
			}
			text(607, 141, labels[g.online.view], 30, CYAN)
			if g.online.view == "board":
				draw_standings(g.online)
			else:
				var net_lines: Array = g.online.lines()
				var step := 28 if net_lines.size() > 10 else 40
				var y := 281 if g.online.field.visible else 190
				for line in net_lines:
					text(607, y, line, 17 if step < 40 else 19)
					y += step
		"practice":
			var track = g.get_track(g.practice_route)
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
			icon(6, Vector2(634, 68), 25, "车手等级")
			text(655, 75, str(g.profile.rank_level()), 18, WHITE)
			box(696, 63, 121, 10, Color("49695e"))
			if c.xp % 100:
				box(696, 63, 1.21 * (c.xp % 100), 10, CYAN)
			if mouse_mode and Rect2(696, 50, 121, 36).has_point(pointer):
				tooltip = "经验 %d / 100" % (c.xp % 100)
				anchor = Vector2(756, 68)
			icon(2, Vector2(869, 68), 27, "课程进度")
			text(894, 75, "%d / 7" % c.lessons.size(), 18, WHITE)
			box(32, 579, 330, 79)
			text(
				55,
				610,
				(
					g.Session.MODES[c.mode]
					+ "  /  "
					+ g.Circuit.NAMES[
						c.cup.route if c.mode == 5 and c.cup else (0 if c.mode == 5 else c.route)
					]
					+ ("（反向）" if c.reverse and c.mode != 5 else "")
				),
				23
			)
			var count: int = 8 if c.mode == 5 else (1 if c.mode == 4 else c.count)
			text(
				55,
				640,
				(
					"%d 车  ·  %d 圈  ·  %s"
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
			var track = g.get_track(idx, c.reverse and c.mode != g.Session.CUP)
			box(647, 115, 585, 495)
			text(680, 167, track.title() + "   /   %.2f km" % [track.length_m / 1000], 27)
			minimap(track, Vector2(938, 340), 0.66, false)
			text(
				939,
				534,
				[
					"竞速集气，率先冲线获胜",
					"拾取灵灯，使用道具争夺第一",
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
		"onboard":
			box(607, 536, 600, 56)
			text(907, 572, "输入昵称，选择车手与初始赛车", 20, GOLD, true)
		"garage":
			box(625, 522, 607, 133)
			for i in 8:
				var pos := Vector2(673 + i * 72, 557)
				if g.paint == i:
					draw_arc(pos, 25, 0, TAU, 48, GOLD, 2, true)
				var tint := Color(g.Session.COLORS[i])
				draw_circle(pos, 21, GOLD, true, -1, true)
				draw_circle(pos, 19, tint.darkened(0.45), true, -1, true)
				draw_circle(pos + Vector2(0, -1), 17, tint, true, -1, true)
				draw_arc(pos, 14, 3.6, 4.8, 16, tint.lightened(0.55), 3, true)
			var cost: int = g.garage_cost()
			text(
				650,
				609,
				(
					g.Motor.MODELS[c.model].description()
					+ "  /  "
					+ ("已拥有" if cost == 0 else "需 %d 金币" % cost)
				),
				20,
				GOLD
			)
			text(650, 638, "车型自动保存，车手、冠饰与涂装需装备或购买，组队赛使用队色", 16, DIM)
		"guide", "profile":
			box(564, 114, 668, 501)
			if page == "guide":
				var keys: Array = g.controls.keys.map(func(code): return OS.get_keycode_string(code))
				for i in g.controls.pad_buttons.size():
					keys.append(g.controls.pad_label(i))
				for i in GUIDE.size():
					text(593, 168 + 56 * i, GUIDE[i].format(keys), 19, CYAN if i % 3 == 0 else WHITE)
			else:
				var rate := "%.1f%%" % (100.0 * c.finishes / c.starts) if c.starts else "—"
				icon(6, Vector2(632, 176), 74, "车手档案")
				text(
					690,
					165,
					"%s · %s · 等级 %d  经验 %d / 100" % [c.nickname, g.Profile.DRIVERS[c.driver], g.profile.rank_level(), c.xp % 100],
					19,
					GOLD
				)
				text(690, 201, "参赛 %d    完赛 %d    完赛率 %s" % [c.starts, c.finishes, rate], 19)
				text(
					600,
					249,
					"胜场 %d      冠军杯 %d      漂移 %d      小喷 %d" % [c.wins, c.cups, c.drifts, c.sprays],
					20,
					CYAN
				)
				draw_line(Vector2(596, 275), Vector2(1200, 275), GOLD, 1)
				text(600, 315, "成就    ·    每项 40 金币", 20, GOLD)
				for i in 5:
					var y := 363 + i * 49
					var earned: bool = i in c.medals
					icon(13 if earned else 10, Vector2(617, y - 7), 27, "已达成" if earned else "未达成")
					text(
						648,
						y,
						["首次完赛", "累计小喷 5 次", "首次对战胜利", "累计漂移 50 次", "赢得巡回杯"][i],
						19,
						CYAN if earned else DIM
					)
				text(912, 315, "%s计时最佳  ·  %d 圈" % ["反向" if c.reverse else "正向", c.laps], 20, GOLD)
				for i in g.Circuit.NAMES.size():
					text(912, 345 + i * 29, g.Circuit.NAMES[i], 19)
					text(1045, 345 + i * 29, stamp(g.profile.best(i)), 20, CYAN)
				text(912, 519, "今日任务", 18, GOLD)
				for i in g.Profile.QUESTS.size():
					var q: Dictionary = g.Profile.QUESTS[i]
					var prog: int = c.quest_prog[i]
					var claimed: bool = i in c.quest_claimed
					var status := "已领" if claimed else ("%d/%d" % [prog, q.goal])
					text(912, 548 + i * 24, "%s (%s +%d)" % [q.title, status, q.reward], 15, DIM if claimed else CYAN)
	var footer := roundi((get_viewport_rect().size.y - position.y - 54 * scale.y) / scale.y)
	if g.controls.waiting >= 0:
		box(430, footer, 420, 40)
		text(640, footer + 27, "按键盘或手柄按键，Esc 或 B 取消", 17, DIM, true)
	else:
		var left := roundi(32 - position.x / scale.x)
		box(left, footer, 330, 40)
		var labels := ["十字键", "A", "B"] if g.controls.pad else ["↑↓←→", "Enter", "Esc"]
		for i in 3:
			icon([25, 13, 12][i], Vector2(left + 23 + 118 * i, footer + 20), 22, ["选择 / 修改", "确认", "返回"][i])
			text(left + 41 + 118 * i, footer + 26, labels[i], 16, WHITE)


func driving():
	var g = game
	var r = g.race
	var d = r.drivers[g.watch]
	var m = d.car
	if g.cfg.fx and (m.nitro or m.mini or m.pad):
		if speed_dirs.is_empty():
			for i in 24:
				speed_dirs.append(Vector2.from_angle(TAU * i / 24) * Vector2(640, 360))
		for i in 24:
			var dir := speed_dirs[i]
			var start := Vector2(640, 360) + dir * (0.73 + fposmod(r.elapsed * 2 + i * 0.13, 0.4))
			draw_line(start, start + dir * 0.14, Color("b2ffe477"), 2, true)
	if g.flash_time > 0:
		var hue := Color("ffb347") if g.cfg.colorblind and g.flash in ["来袭", "碰撞"] else (GOLD if g.flash in ["来袭", "碰撞"] else CYAN)
		box(548, 540, 184, 43)
		text(640, 570, g.flash, 22, Color(hue, minf(1, g.flash_time * 4)), true)
	box(26, 26, 298, 108)
	text(
		43,
		60,
		r.track.title() + "   /   " + ("驾驶学院" if g.course else r.MODES[r.mode]),
		19,
		CYAN
	)
	text(43, 110, stamp(r.elapsed), 37)
	box(332, 26, 97, 108, GOLD)
	icon(0, Vector2(380, 53), 30, "圈数")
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
	box(1032, 26, 222, 216, Color("092c28ce"))
	minimap(r.track, Vector2(1143, 134), 0.43, true)
	if r.deadline - r.elapsed <= 20:
		var y := 147 if g.course else 39
		box(513, y, 254, 51)
		text(640, y + 35, "比赛结束还剩  %.1f" % [r.deadline - r.elapsed], 22, GOLD, true)
	box(26, 602, 293, 92)
	if r.items:
		for i in 2:
			var pos := Vector2(74 + i * 138, 648)
			box(pos.x - 31, 617, 62, 62, PANEL)
			if i < d.inventory.size():
				var item: int = d.inventory[i]
				icon(16 + item, pos, 42, r.ITEMS[item])
			else:
				draw_arc(pos, 20, 0, TAU, 48, Color("64877a"), 2, true)
			text(pos.x + 60, 655, g.controls.label(6 + i), 17, CYAN, true)
	else:
		icon(16, Vector2(61, 633), 31, "氮气")
		text(88, 639, g.controls.label(5), 18, CYAN)
		for i in 2:
			box(193 + i * 44, 620, 37, 23, CYAN if i < m.tanks else Color("49695e"))
		box(44, 657, 251, 16, Color("49695e"))
		if m.charge > 0:
			box(44, 657, 251 * m.charge, 16, CYAN)
	box(1032, 605, 222, 89)
	text(1052, 673, "%03d" % roundi(absf(m.speed) * 3.6), 57, CYAN if m.nitro else WHITE)
	text(1175, 669, "km/h", 21, GOLD)
	var hint := ""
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
	elif m.follow_up > 0:
		hint = "断位喷 · 松油门" if m.follow_up > 0.31 else "双喷 · 再按油门"
	elif m.airborne:
		hint = "空喷 · 松开再按油门" if m.mini_window else ("空喷！" if m.mini and m.spray == m.Spray.AIR else "腾空中")
	elif m.landing > 0:
		hint = "落地喷 · 松开再按油门" if m.mini_window else "落地！"
	elif m.pad > 0:
		hint = "加速带！"
	elif m.mini_window > 0:
		hint = "松开再按油门！"
	elif m.mini:
		hint = m.SPRAY_NAMES[m.spray] + "！"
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
	if hint:
		box(401, 643, 478, 51)
		text(640, 677, hint, 19, GOLD, true)
	else:
		box(448, 648, 384, 46)
		for i in 3:
			icon([34, 15, 23][i], Vector2(476 + 128 * i, 671), 25, ["漂移", "复位", "暂停"][i])
			text(
				496 + 128 * i,
				678,
				[g.controls.label(4), g.controls.label(8), "Start" if g.controls.pad else "Esc"][i],
				17,
				WHITE
			)
	if g.online.client and g.online.client.frame < 0:
		box(485, 145, 310, 65)
		text(640, 187, "赛道加载    %d / %d" % [g.online.client.loaded, g.online.client.users.size()], 24, GOLD, true)
	elif g.countdown > 0 or r.elapsed < 0.65:
		box(565, 140, 150, 115)
		text(640, 223, str(ceili(g.countdown)) if g.countdown > 0 else "GO", 65, GOLD, true)


func awards():
	var scene = game.ceremony
	box(414, 32, 452, 73)
	icon(3, Vector2(462, 68), 49)
	text(669, 79, scene.title, 27, GOLD, true)
	for i in scene.places.size():
		var place = scene.places[i]
		var x: float = [640, 330, 950][i]
		box(x - 123, 540, 246, 50)
		text(x - 90, 574, str(place.rank), 26, GOLD, true)
		draw_string(font, Vector2(x - 57, 573), place.label, HORIZONTAL_ALIGNMENT_LEFT, 167, 21, CYAN)
	box(534, 638, 212, 48)
	icon(13, Vector2(570, 662), 27)
	text(603, 670, "A  查看成绩" if game.controls.pad else "Enter  查看成绩", 18, GOLD)


func results():
	var g = game
	var r = g.race
	var me = r.drivers[0]
	var title := "未完赛" if not me.finish else "第 %d 名" % [r.order.find(me) + 1]
	if r.teams:
		title = ["红队获胜", "蓝队获胜", "无人完赛"][r.winner()]
	if r.mode == r.TRIAL:
		title = "调校练习 · 不计纪录" if not r.ranked else ("新纪录！" if g.profile.new_best else "挑战完成")
	var celebrate: bool = me.finish > 0 and (g.profile.new_best or r.winner() == 0)
	if r.mode == r.CUP:
		var player = g.profile.cup_player
		var final: bool = g.cfg.route == 2
		var place := "未得分"
		if player.rank:
			place = ("并列" if player.tied else "") + ("冠军" if final and player.rank == 1 else "第 %d 名" % player.rank)
		title = ("巡回杯总榜" if final else "第 %d 站积分榜" % (g.cfg.route + 1)) + "  " + place
		if final:
			celebrate = player.rank == 1
	if celebrate:
		for i in 48:
			var p := Vector2((i * 173) % 1280, fposmod(i * 93 + Time.get_ticks_msec() * 0.12, 720))
			draw_line(p, p + Vector2(5, 10), GOLD if i % 2 else CYAN, 5)
	box(55, 60, 714, 595)
	text(87, 119, title, 36, GOLD)
	text(
		87,
		163,
		r.track.title() + "   /   " + r.MODES[r.mode] + "   /   %d 圈" % r.goal,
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
	elif r.mode == r.CUP:
		icon(3, Vector2(694, 117), 72, "巡回杯")
		for i in 6:
			text([90, 176, 360, 460, 590, 680][i], 211, ["总排名", "车手", "本站名次", "本站用时", "得分", "总分"][i], 16, DIM)
		for i in g.profile.cup_table.size():
			var row = g.profile.cup_table[i]
			var d = r.drivers[row.id]
			var y: int = 254 + 45 * i
			var tint := GOLD if row.id == 0 else WHITE
			if row.id == 0:
				navigation_box(Rect2(76, y - 30, 672, 41), true, PANEL)
			var nickname: String = g.cfg.nickname if row.id == 0 and g.cfg.nickname else r.NAMES[row.id]
			text(90, y, (("并列 " if row.tied else "") + str(row.rank)) if row.rank else "—", 18, tint)
			draw_string(font, Vector2(176, y), nickname, HORIZONTAL_ALIGNMENT_LEFT, 168, 18, tint)
			text(392, y, str(row.place) if d.finish else "—", 18, tint, true)
			text(460, y, stamp(d.finish) if d.finish else "DNF", 18, tint)
			text(605, y, "+%d" % row.points, 18, tint, true)
			text(696, y, str(row.total), 20, GOLD if row.rank == 1 else tint, true)
		text(90, 623, "三站累计积分 · 同分并列", 17, CYAN)
	else:
		for i in 5:
			text(
				[90, 160, 289, 463, 633][i],
				211,
				["名次", "车手", "总用时", "最快圈", "差距"][i],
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
			var name_str: String = g.cfg.nickname if d.id == 0 and not g.cfg.nickname.is_empty() else r.NAMES[d.id]
			text(160, y, (("◆ " if d.id % 2 == 0 else "● ") if r.teams else "") + name_str, 18, tint)
			text(289, y, stamp(d.finish) if d.finish else "DNF", 18, tint)
			text(463, y, stamp(d.fastest), 18, tint)
			text(633, y, "+%.2f" % [d.finish - r.order[0].finish] if d.finish else "—", 17, tint)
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
