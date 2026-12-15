extends Control
const RELICS = preload("res://assets/ui/relics.png")
const RELIC_IDS := [
	0, 29, 30, 31, 16, 17, 18, 19, 20, 21, 34, 10, 13, 12, 36, 11,
	14, 15, 23, 24, 25, 26, 27, 28, 32, 33, 35, 37, 38, 39, 45, 46
]
const HOME = preload("res://assets/ui/home.png")
const CLOUD_PANEL = preload("res://assets/ui/cloud_panel.png")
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
	"公开 / 仅房间码": 45,
	"移交房主": 30,
	"移出房间": 14,
	"移除队员": 14,
	"离开 / 解散车队": 9,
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
const CLOUD := Color("f1f9fff2")
const PANEL := Color("ffffffbb")
const CARD := Color("e0f3ff")
const ACTIVE_FILL := Color("ffedbf")
const SLOT := Color("e1effa")
const AMBER := Color("91500b")
const GOLD := Color("db9d40")
const SKY := Color("2688cb")
const EMPHASIS := Color("793c0a")
const EDGE := Color("97bdda")
const RULE := Color("7da7c294")
const BLUE := Color("09619e")
const INK := Color("153556")
const DIM := Color("445f78")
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
var title_font := SystemFont.new()
var buttons := []
var styles := {}
var maps := {}
var speed_dirs: PackedVector2Array = []
@onready var game = get_parent()


func _ready():
	size = Vector2(1280, 720)
	get_viewport().size_changed.connect(layout)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	font.font_names = ["Microsoft YaHei UI", "Noto Sans SC", "PingFang SC"]
	font.font_weight = 600
	title_font.font_names = ["KaiTi", "STKaiti", "Source Han Serif SC", "Microsoft YaHei UI"]
	title_font.font_weight = 700
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func style_input(field: LineEdit, sz := 19):
	field.add_theme_font_override("font", font)
	field.add_theme_font_size_override("font_size", sz)
	field.add_theme_color_override("font_color", INK)
	field.add_theme_color_override("font_placeholder_color", Color("536e86"))
	field.add_theme_color_override("caret_color", BLUE)
	field.add_theme_color_override("selection_color", Color("a4d9ff"))
	field.add_theme_color_override("font_selected_color", INK)
	for pair in [["normal", SLOT, EDGE, 1], ["focus", Color.WHITE, SKY, 2]]:
		var style := StyleBoxFlat.new()
		style.bg_color = pair[1]
		style.border_color = pair[2]
		style.set_border_width_all(pair[3])
		style.set_corner_radius_all(6)
		style.content_margin_left = 14
		style.content_margin_right = 14
		style.content_margin_top = 4
		style.content_margin_bottom = 4
		field.add_theme_stylebox_override(pair[0], style)


func layout():
	var viewport := get_viewport_rect().size
	var factor: float = game.cfg.ui_scale * 0.1
	# Keep the full driving HUD inside the safe area. Compact menus have more room.
	var compact: bool = game.page in ["settings", "controls", "display", "bindings", "video"]
	var design := Vector2(540, 140 + 54 * game.rows.size()) if compact else Vector2(1280, 720)
	var space := viewport - Vector2(0, 64) if compact else viewport
	factor = minf(factor, minf(space.x / design.x, space.y / design.y))
	scale = Vector2.ONE * factor
	position = (space * 0.5 - Vector2(640, 333 if compact else 360) * factor).round()


func box(x, y, w, h, color = CLOUD, radius := 8, border := RULE):
	var key := [color, radius, border]
	if not styles.has(key):
		var style := StyleBoxFlat.new()
		style.bg_color = color
		style.set_corner_radius_all(radius)
		style.set_border_width_all(1)
		style.border_color = border
		if color == CLOUD:
			style.shadow_color = Color("15395e40")
			style.shadow_size = 6
			style.shadow_offset = Vector2(0, 2)
		styles[key] = style
	draw_style_box(styles[key], Rect2(x, y, w, h))


func _diamond(center: Vector2, r: float, color: Color):
	draw_colored_polygon(
		[center + Vector2(0, -r), center + Vector2(r, 0), center + Vector2(0, r), center + Vector2(-r, 0)],
		color
	)


func frame(x: float, y: float, w: float, h: float):
	var decorated := w >= 300 and h >= 100
	box(x, y, w, h, CLOUD, 12, GOLD if decorated else EDGE)
	if decorated:
		var area := Rect2(x + 5, y + 5, w - 10, h - 10)
		var source := Rect2(Vector2.ZERO, CLOUD_PANEL.get_size())
		source.size.y *= clampf(area.size.y / area.size.x, 0.4, 1.0)
		source.position.y = CLOUD_PANEL.get_height() - source.size.y
		draw_texture_rect_region(CLOUD_PANEL, area, source)


func divider(x1: float, x2: float, y: float):
	draw_line(Vector2(x1, y), Vector2(x2, y), RULE, 1)
	_diamond(Vector2((x1 + x2) * 0.5, y), 4.0, GOLD)


func pill(x: float, y: float, w: float, h: float, label_text: String, fg := AMBER, bg := SLOT, sz := 14, border := RULE):
	box(x, y, w, h, bg, 8, border)
	text(x + w * 0.5, y + h * 0.5 + sz * 0.36, label_text, sz, fg, true)


func keycap(x: float, y: float, h: float, key_text: String, fg := AMBER, sz := 14) -> float:
	var w := maxf(32.0, font.get_string_size(key_text, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x + 18.0)
	pill(x, y, w, h, key_text, fg, SLOT, sz, EDGE)
	return w


func progress_bar(x: float, y: float, w: float, h: float, ratio: float, fill := BLUE):
	box(x, y, w, h, SLOT, int(h * 0.5), EDGE)
	var clamped := clampf(ratio, 0.0, 1.0)
	if clamped > 0:
		var fw := maxf(h, (w - 4) * clamped)
		var bar := Rect2(x + 2, y + 2, minf(w - 4, fw), h - 4)
		draw_rect(bar, fill)
		bar.size.y = maxf(1.0, bar.size.y * 0.35)
		draw_rect(bar, Color(Color.WHITE, 0.28))


func panel_header(x: float, top: float, w: float, heading: String, badge := ""):
	draw_texture_rect(CREST, Rect2(x + 24, top + 20, 34, 34), false)
	text(x + 68, top + 49, heading, 32, INK, false, 0, title_font)
	if badge:
		var bw := font.get_string_size(badge, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 20
		pill(x + w - 24 - bw, top + 24, bw, 26, badge, AMBER, SLOT, 13)
	divider(x + 22, x + w - 22, top + 72)


func stat_bar(x: float, y: float, w: float, label_text: String, ratio: float, col := BLUE):
	text(x, y + 12, label_text, 13, DIM)
	progress_bar(x + 42, y + 3, w - 42, 8, ratio, col)


func text(x, y, s, sz := 20, c := INK, center := false, outline := 0, fnt: Font = font):
	var p := Vector2(x, y)
	if center:
		p.x -= fnt.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x / 2
	if outline:
		draw_string_outline(fnt, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, outline, Color(CLOUD, c.a))
	draw_string(fnt, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, c)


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
	draw_polyline(route, CLOUD, 7 if live else 12, true)
	draw_polyline(route, INK, 3 if live else 5, true)
	var start: Vector2 = map_point(Vector2.ZERO, center, zoom)
	draw_line(start - Vector2(8, 0), start + Vector2(8, 0), AMBER, 4)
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
			else (AMBER if r.teams and d.id % 2 == game.watch % 2 else Color("c95648"))
		)
		draw_circle(p, 4, CLOUD)
		draw_circle(p, 3, tint)
	var m = r.drivers[game.watch].car
	var pos = map_point(m.pos, center, zoom)
	var f: Vector2 = m.forward()
	draw_circle(pos, 8, CLOUD)
	draw_colored_polygon([pos + f * 8, pos + f.rotated(2.25) * 6, pos + f.rotated(-2.25) * 6], BLUE)


func draw_standings(online):
	var data: Dictionary = online.client.standings
	if not data:
		text(600, 178, "读取中…", 18, DIM)
		return
	var title := "赛季积分" if data.route < 0 else "排位单圈纪录"
	text(596, 152, "%s  ·  %s" % [online.board_title(), title], 19, AMBER)
	pill(1148, 132, 68, 26, "%d / %d" % [data.page + 1, data.pages], BLUE, SLOT, 14)
	var personal := "未上榜"
	if data.personal:
		personal = "第 %d 名  ·  %s" % [data.personal[0], online.board_score(data.personal[1])]
	box(594, 168, 622, 46, PANEL, 6, EDGE)
	text(612, 197, "我的成绩    " + personal, 17, BLUE)
	pill(1086, 178, 116, 26, "荣誉星 %d" % online.client.info.stars, AMBER, SLOT, 14)
	box(594, 226, 622, 32, SLOT, 5)
	text(628, 247, "名次", 14, DIM, true)
	text(694, 247, "车手", 14, DIM)
	text(890, 247, "成绩", 14, DIM)
	if data.route < 0:
		text(1040, 247, "段位", 14, DIM)
	if not data.entries:
		text(905, 360, "暂无排位成绩", 20, DIM, true)
		return
	for i in data.entries.size():
		var entry: Array = data.entries[i]
		var y: int = 290 + i * 42
		var mine: bool = entry[1] == online.client.identity
		if mine:
			navigation_box(Rect2(594, y - 26, 622, 37), true, CARD)
		elif i % 2 == 0:
			box(594, y - 26, 622, 37, Color("ddecf9a0"), 5, Color("00000000"))
		text(628, y, str(entry[0]), 18, AMBER if entry[0] <= 3 else DIM, true)
		text(694, y, entry[1], 17, BLUE if mine else INK)
		text(890, y, online.board_score(entry[2]), 17, AMBER if mine else INK)
		if data.route < 0:
			text(1040, y, entry[3], 16, BLUE if mine else DIM)
		if mine:
			icon(6, Vector2(1186, y - 7), 20, "你")


func icon(id: int, center: Vector2, sz: int, title := ""):
	var extent := Vector2.ONE * (sz + 12)
	var rect := Rect2(center - extent * 0.5, extent)
	if id in range(1, 10):
		seal(id, center, sz + 7)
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
	box(
		rect.position.x,
		rect.position.y,
		rect.size.x,
		rect.size.y,
		ACTIVE_FILL if active else background,
		9,
		GOLD if active else RULE
	)
	if active:
		_diamond(Vector2(rect.position.x + 10, rect.get_center().y), 4.5, AMBER)


const HOME_HINTS := [
	"按当前赛事设置发车", "创建房间或匹配对手", "练习技巧、考驾照和挑战生涯", "选择赛道、圈数和对手",
	"更换赛车、车手和涂装", "调整转向和漂移手感", "查看成绩、成就和任务", "查看按键和驾驶技巧",
	"调整画面、声音和操作", "关闭游戏"
]


func home_button(i: int):
	var rect := (
		Rect2(50, 140, 296, 68) if not i else Rect2(50 + (i - 1) % 3 * 100, 222 + (i - 1) / 3 * 112, 92, 102)
	)
	buttons.append(rect)
	var hover := mouse_mode and rect.has_point(pointer)
	var active: bool = hover or (not mouse_mode and game.cursor == i)
	var center := rect.get_center()
	var tint := EMPHASIS if active else INK
	if not i:
		box(rect.position.x, rect.position.y, rect.size.x, rect.size.y, Color("ffd279") if active else ACTIVE_FILL, 12, GOLD)
		for side in [-1, 1]:
			_diamond(center + Vector2(side * 126, 0), 5.0, AMBER if active else GOLD)
		icon(0, center - Vector2(68, 0), 42)
		text(center.x + 22, center.y + 9, game.rows[i], 25, tint, true, 0, title_font)
	else:
		var emblem := center - Vector2(0, 12)
		if active:
			box(rect.position.x, rect.position.y, rect.size.x, rect.size.y, ACTIVE_FILL, 12, GOLD)
		seal(i, emblem, 72 if active else 66)
		text(center.x, center.y + 42, game.rows[i], 16, tint, true)
	if active and (hover or Time.get_ticks_msec() < focus_until):
		tooltip = HOME_HINTS[i]
		anchor = Vector2(384 + font.get_string_size(tooltip, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x / 2, center.y + 40)


func seal(i: int, center: Vector2, sz: int):
	var cell := SEALS.get_size() / 3.0
	var region := Rect2(Vector2((i - 1) % 3, (i - 1) / 3) * cell, cell)
	draw_texture_rect_region(SEALS, Rect2(center - Vector2.ONE * sz * 0.5, Vector2.ONE * sz), region)


func button(i: int, x: int, y: int, w: int, h := 46):
	var row = game.rows[i]
	var val: String = game.value(row)
	var selected: bool = game.cursor == i and not mouse_mode
	buttons.append(Rect2(x, y, w, h))
	var hover: bool = mouse_mode and buttons.back().has_point(pointer)
	var active: bool = selected or hover
	navigation_box(buttons.back(), active, PANEL)
	var tint := EMPHASIS if active else INK
	var cy := y + h * 0.5
	if SYMBOL.has(row):
		var label_width := font.get_string_size(row, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
		var cx := x + 36.0 if val or row == "车手昵称" else x + (w - label_width - 10) / 2.0
		icon(SYMBOL[row], Vector2(cx, cy), 26)
		text(cx + 26, cy + 7, row, 18, tint)
	else:
		text(x + 19, cy + 7, row, 18, tint)
	if val in ["开", "关"]:
		var on: bool = val == "开"
		box(x + w - 90, cy - 13, 60, 26, SKY if on else SLOT, 13, BLUE if on else EDGE)
		var kx := x + w - (43 if on else 77)
		draw_circle(Vector2(kx, cy), 9, Color.WHITE if on else DIM, true, -1, true)
	elif val:
		text(x + w - 112, cy + 6, val, 16, EMPHASIS if active else BLUE, true)
		if game.page != "bindings":
			for side in [-1, 1]:
				var tip := Vector2(x + w - 112 + side * 88, cy)
				var inset := tip - Vector2(side * 8, 0)
				draw_colored_polygon([tip, inset + Vector2(0, 5), inset - Vector2(0, 5)], AMBER if active else Color(AMBER, 0.78))
	elif not SYMBOL.has(row):
		icon(11, Vector2(x + w - 34, cy), 18)


func _draw():
	buttons.clear()
	tooltip = ""
	if game.page == "drive":
		driving()
	elif game.page == "replay":
		var g = game
		var replay = g.race.replay
		frame(24, 22, 464, 108)
		icon(11, Vector2(58, 56), 30, "比赛回放")
		text(88, 63, g.race.track.title() + "  ·  " + g.Session.NAMES[g.watch], 18, AMBER)
		text(44, 94, "%s / %s" % [stamp(replay.time), stamp(replay.duration())], 18, BLUE)
		if replay.paused:
			pill(390, 74, 78, 24, "已结束" if replay.time == replay.duration() else "已暂停", AMBER, SLOT, 13)
		var total := maxf(replay.duration(), 0.001)
		progress_bar(44, 106, 424, 10, replay.time / total, AMBER)
		var prog_x := 44 + 424 * clampf(replay.time / total, 0.0, 1.0)
		draw_circle(Vector2(prog_x, 111), 6, BLUE)
		frame(28, 662, 764, 42)
		var keys := ["A", "B"] if g.controls.pad else ["Space", "Esc"]
		var cx := 44.0
		cx += keycap(cx, 670, 26, "← →") + 8
		text(cx, 689, "切换车手", 15, DIM)
		cx += 82
		cx += keycap(cx, 670, 26, "↑ ↓") + 8
		text(cx, 689, "快进/退 5s", 15, DIM)
		cx += 98
		cx += keycap(cx, 670, 26, keys[0]) + 8
		text(cx, 689, "暂停/继续", 15, DIM)
		cx += 88
		cx += keycap(cx, 670, 26, keys[1]) + 8
		text(cx, 689, "返回结算", 15, DIM)
	elif game.ceremony:
		awards()
	elif game.page == "result":
		results()
	else:
		menus()
	if tooltip:
		var width := font.get_string_size(tooltip, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 34
		var x := clampf(anchor.x, width * 0.5 + 8, 1272 - width * 0.5)
		var y := anchor.y - 58 if anchor.y > 72 else anchor.y + 24
		frame(x - width * 0.5, y, width, 36)
		text(x, y + 24, tooltip, 16, EMPHASIS, true)
	if game.profile.error or game.notice_time > 0:
		var msg: String = game.profile.error if game.profile.error else game.notice
		var nw := maxf(412.0, font.get_string_size(msg, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 64.0)
		frame(640 - nw * 0.5, 606, nw, 46)
		text(640, 635, msg, 17, EMPHASIS, true)


func _draw_network_panel(g):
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
	frame(564, 36, 684, 616)
	panel_header(564, 36, 684, labels[g.online.view], "联机模式" if g.online.client else "未连接")
	if g.online.view == "board":
		draw_standings(g.online)
		return
	var net_lines: Array = g.online.lines()
	var y := 194 if g.online.field.visible else 128
	var count := net_lines.size()
	var step := 32 if count > 10 else 44
	var card_h := 28 if step < 40 else 38
	for i in count:
		var line: String = net_lines[i]
		if line.is_empty():
			continue
		if i == 0:
			box(594, y, 624, 44, PANEL, 6, EDGE)
			text(612, y + 28, line, 18, BLUE)
			y += 56
			continue
		var is_notice: bool = g.online.view in ["social", "team", "invite"] and i == count - 1
		var selected := line.begins_with("◆")
		var chat := line.begins_with("▸")
		if is_notice:
			box(594, 584, 624, 42, CARD, 6, AMBER)
			text(612, 611, line, 16, EMPHASIS)
		elif selected:
			navigation_box(Rect2(594, y, 624, card_h), true, CARD)
			text(618, y + card_h * 0.5 + 6, line.trim_prefix("◆  "), 16 if step < 40 else 17, EMPHASIS)
			y += step
		elif chat:
			box(594, y, 624, card_h, SLOT, 5)
			text(612, y + card_h * 0.5 + 6, line, 15, BLUE)
			y += step
		elif line.begins_with("邀请"):
			box(594, y + 4, 624, card_h, PANEL, 6, EDGE)
			text(612, y + 4 + card_h * 0.5 + 6, line, 15, AMBER)
			y += step + 4
		else:
			if i % 2 == 1:
				box(594, y, 624, card_h, Color("ddecf9a0"), 5, Color("00000000"))
			text(612, y + card_h * 0.5 + 6, line, 15 if step < 40 else 17, INK)
			y += step


func _draw_guide(g):
	frame(564, 102, 684, 514)
	panel_header(564, 102, 684, "按键与操控指南")
	var keys: Array = g.controls.keys.map(func(code): return OS.get_keycode_string(code))
	for i in g.controls.pad_buttons.size():
		keys.append(g.controls.pad_label(i))
	box(588, 188, 636, 260, PANEL, 7)
	text(606, 214, "键盘操控", 16, AMBER)
	var kb_rows := [
		[keys[0] + " " + keys[1] + " " + keys[2] + " " + keys[3] + " / WASD", "油门 · 刹车 · 转向"],
		["速度 > 47 km/h + 方向 + " + keys[4], "触发漂移"],
		["反打回正或松 " + keys[4] + " 后再按油门", "触发小喷"],
		[keys[5] + " / " + keys[9] + " / " + keys[8] + " / R", "氮气 · 后视 · 复位 · 重开"],
		[keys[6] + " 使用   " + keys[7] + " 切换", "道具赛碰灵灯拾取"],
		["Esc / F1 / F11 / M", "暂停 · 调校 · 全屏 · 静音"]
	]
	for i in kb_rows.size():
		var ry := 230 + i * 35
		var kw := keycap(606, ry, 26, kb_rows[i][0], BLUE if i % 2 == 0 else AMBER, 13)
		text(606 + kw + 16, ry + 19, kb_rows[i][1], 16, INK)
	box(588, 462, 636, 132, PANEL, 7)
	text(606, 488, "手柄操控", 16, AMBER)
	var pad_rows := [
		["RT / LT  ·  左摇杆", "油门刹车 · 转向"],
		[keys[14] + "  ·  " + keys[15], "漂移 · 氮气"],
		[keys[16] + " / " + keys[17] + " / " + keys[18] + " / " + keys[19], "道具 · 换槽 · 复位 · 后视"]
	]
	for i in pad_rows.size():
		var ry := 502 + i * 29
		var kw := keycap(606, ry, 24, pad_rows[i][0], AMBER, 13)
		text(606 + kw + 16, ry + 17, pad_rows[i][1], 15, INK)


func _draw_profile(g, c):
	frame(564, 102, 684, 554)
	box(588, 124, 636, 114, PANEL, 7, EDGE)
	icon(6, Vector2(636, 174), 56, "车手档案")
	var lv: int = g.profile.rank_level()
	var xp: int = c.xp % 100
	text(688, 158, "%s  ·  %s" % [c.nickname, g.Profile.DRIVERS[c.driver]], 22, AMBER)
	pill(950, 138, 66, 24, "Lv.%d" % lv, EMPHASIS, SLOT, 14)
	progress_bar(1028, 144, 118, 12, xp / 100.0, BLUE)
	text(1156, 155, "%d/100" % xp, 13, DIM)
	var rate := "%.1f%%" % (100.0 * c.finishes / c.starts) if c.starts else "—"
	var kpis := [
		["参赛", str(c.starts)],
		["完赛率", "%d (%s)" % [c.finishes, rate]],
		["胜场 / 冠军", "%d / %d" % [c.wins, c.cups]],
		["漂移 / 小喷", "%d / %d" % [c.drifts, c.sprays]]
	]
	for i in 4:
		var kx := 688 + i * 132
		box(kx, 174, 124, 48, SLOT, 5)
		text(kx + 10, 194, kpis[i][0], 12, DIM)
		text(kx + 10, 214, kpis[i][1], 15, BLUE if i >= 2 else INK)
	box(588, 252, 304, 384, PANEL, 7)
	text(606, 282, "成就勋章", 18, AMBER)
	pill(790, 263, 86, 24, "每项 +40 金", AMBER, SLOT, 12)
	divider(606, 874, 296)
	var medal_names := ["首次完赛", "累计小喷 5 次", "首次对战胜利", "累计漂移 50 次", "赢得巡回杯"]
	for i in 5:
		var my := 314 + i * 60
		var earned: bool = i in c.medals
		box(604, my, 272, 50, CARD if earned else SLOT, 6, AMBER if earned else RULE)
		icon(13 if earned else 10, Vector2(630, my + 25), 24, "已达成" if earned else "未达成")
		text(656, my + 31, medal_names[i], 15, INK if earned else DIM)
		pill(810, my + 13, 56, 22, "已达成" if earned else "未达成", BLUE if earned else DIM, SLOT, 12)
	box(906, 252, 318, 384, PANEL, 7)
	text(924, 282, "%s计时最佳  ·  %d 圈" % ["反向" if c.reverse else "正向", c.laps], 17, AMBER)
	divider(924, 1206, 296)
	for i in g.Circuit.NAMES.size():
		var ty: int = 322 + i * 27
		text(926, ty, g.Circuit.NAMES[i], 15, INK)
		text(1078, ty, stamp(g.profile.best(i)), 16, BLUE)
	divider(924, 1206, 478)
	text(924, 504, "今日任务", 17, AMBER)
	for i in g.Profile.QUESTS.size():
		var q: Dictionary = g.Profile.QUESTS[i]
		var prog: int = c.quest_prog[i]
		var claimed: bool = i in c.quest_claimed
		var qy: int = 516 + i * 38
		text(924, qy + 14, q.title, 14, DIM if claimed else INK)
		text(1096, qy + 14, "%d/%d" % [mini(prog, q.goal), q.goal], 12, DIM)
		pill(1136, qy - 1, 70, 20, "已领" if claimed else "+%d 金" % q.reward, DIM if claimed else AMBER, SLOT, 12)
		progress_bar(924, qy + 22, 282, 7, 1.0 if claimed else float(prog) / maxf(1.0, float(q.goal)), DIM if claimed else BLUE)


func menus():
	var g = game
	var c = g.cfg
	var page: String = g.page
	var right := (
		page in ["onboard", "guide", "profile", "setup", "garage", "home", "school", "practice", "report", "network"]
	)
	if not right:
		draw_rect(Rect2(-position / scale, get_viewport_rect().size / scale), Color("22467066"))
	var x := 48 if right else 404
	var step_y := 50 if g.rows.size() > 8 else 54
	var btn_h := 44 if g.rows.size() > 8 else 46
	var height := 540 if page == "home" else maxi(278, 114 + g.rows.size() * step_y)
	var top := (666 - height) / 2 if not right else 36
	if page == "home":
		var area := Rect2(-position / scale, get_viewport_rect().size / scale)
		var extent := Vector2(1280, 720) * maxf(area.size.x / 1280, area.size.y / 720)
		draw_texture_rect(HOME, Rect2(area.get_center() - extent * 0.5, extent), false)
		frame(32, 36, 332, 540)
		draw_texture_rect(LOGO, Rect2(48, 52, 300, 62), false)
		divider(54, 342, 126)
	else:
		frame(x, top, 472, height)
		var heading: String = "联机中 · 计时继续" if page == "pause" and g.online.client else TITLES[page]
		panel_header(x, top, 472, heading)
	for i in g.rows.size():
		if page == "home":
			home_button(i)
		else:
			button(i, x + 22, top + 92 + step_y * i, 428, btn_h)
	if page == "leave":
		text(640, top + 244, "本局进度和奖励将丢失", 16, DIM, true)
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
			top + 244,
			"花费 %d 金币购买%s" % [g.garage_cost(), "、".join(items_buy)],
			16,
			AMBER,
			true
		)
	if right and page != "network":
		frame(996, 36, 252, 48)
		icon(10, Vector2(1026, 60), 24, "金币")
		text(1048, 66, str(c.coins), 17, AMBER)
		draw_line(Vector2(1126, 46), Vector2(1126, 74), RULE, 1)
		icon(3, Vector2(1156, 60), 24, "胜场")
		text(1178, 66, str(c.wins), 17, AMBER)
	match page:
		"network":
			_draw_network_panel(g)
		"practice":
			var track = g.get_track(g.practice_route)
			frame(564, 102, 684, 514)
			panel_header(564, 102, 684, "训练场 · " + g.Circuit.NAMES[g.practice_route], "自由练习")
			box(588, 190, 636, 326, SLOT, 8)
			var center := Vector2(906, 353)
			minimap(track, center, 0.58, false)
			var gate_pos: Vector2 = map_point(track.sample_at(g.practice_gate * track.length_m / 4), center, 0.58)
			draw_circle(gate_pos, 12, Color(BLUE, 0.25))
			draw_circle(gate_pos, 7, BLUE)
			box(588, 530, 636, 64, PANEL, 6)
			var px := 606.0
			px += keycap(px, 540, 24, "F2", BLUE, 13) + 8
			text(px, 557, "记录起点", 14, INK)
			px += 74
			px += keycap(px, 540, 24, "R", BLUE, 13) + 8
			text(px, 557, "重跑", 14, INK)
			px += 48
			px += keycap(px, 540, 24, "F1", BLUE, 13) + 8
			text(px, 557, "调校", 14, INK)
			text(606, 583, "不限圈数 · 部分圈不计最佳 · 训练不发放奖励", 13, DIM)
		"school", "report":
			var a = g.Academy.new(g.lesson) if page == "school" else g.course
			frame(564, 102, 684, 386)
			var tag := (
				"生涯 %d / 3" % [a.route + 1]
				if g.lesson >= a.CAREER
				else "课程 %02d / %02d" % [g.lesson + 1, a.CAREER]
			)
			panel_header(564, 102, 684, a.LESSONS[g.lesson], tag)
			box(588, 190, 636, 60, PANEL, 6)
			text(608, 226, a.hint(g.controls), 18, INK)
			box(588, 264, 636, 138, PANEL, 6)
			if page == "report":
				pill(608, 280, 120, 28, "挑战通过" if a.grade else "未达目标", BLUE if a.grade else AMBER, SLOT, 14)
				text(746, 300, a.feedback, 19, BLUE if a.grade else AMBER)
				text(608, 344, "本次用时   " + stamp(g.race.drivers[0].finish if g.race.drivers[0].finish else g.race.elapsed), 18, INK)
				pill(608, 362, 134, 26, "经验 +%d" % g.profile.last_xp, BLUE, SLOT, 14)
				pill(754, 362, 134, 26, "金币 +%d" % g.profile.last_reward, AMBER, SLOT, 14)
			elif g.lesson < a.EXAM:
				var passed: bool = g.lesson in c.lessons
				pill(608, 282, 130, 28, "已通过" if passed else "未完成", BLUE if passed else AMBER, SLOT, 14)
				text(754, 302, "可重复练习巩固技巧" if passed else "首次通过可获 +15 经验", 18, BLUE if passed else INK)
				text(608, 356, "基础课程完成进度    %d / %d" % [c.lessons.size(), a.EXAM], 17, DIM)
				progress_bar(826, 343, 370, 12, float(c.lessons.size()) / a.EXAM, AMBER)
			else:
				pill(608, 282, 148, 28, "最佳评级  " + a.GRADES[c.licenses[a.route]], BLUE, SLOT, 14)
				text(772, 302, "最佳用时  " + stamp(c.exam_times[a.route]), 19, INK)
				text(608, 356, "驾照每提升一档，奖励 +30 经验 · +40 金币", 16, AMBER)
			text(590, 448, "车手等级 Lv.%d" % g.profile.rank_level(), 16, AMBER)
			progress_bar(720, 436, 420, 12, (c.xp % 100) / 100.0, BLUE)
			text(1152, 448, "%d / 100" % (c.xp % 100), 15, DIM)
			if page == "school":
				frame(564, 502, 684, 114)
				var chapter = g.Academy.new(g.Academy.CAREER + mini(2, c.career))
				text(590, 538, "车手生涯  %d / 3  ·  %s" % [c.career, chapter.LESSONS[chapter.index]], 20, AMBER)
				pill(1110, 518, 114, 26, "首通 +100 金", AMBER, SLOT, 13)
				text(590, 578, chapter.hint(g.controls), 16, INK)
		"home":
			frame(594, 36, 388, 48)
			icon(6, Vector2(624, 60), 24, "车手等级")
			text(644, 66, "Lv.%d" % g.profile.rank_level(), 16, AMBER)
			progress_bar(696, 54, 142, 12, (c.xp % 100) / 100.0, BLUE)
			if mouse_mode and Rect2(696, 44, 142, 32).has_point(pointer):
				tooltip = "经验 %d / 100" % (c.xp % 100)
				anchor = Vector2(767, 68)
			draw_line(Vector2(856, 46), Vector2(856, 74), RULE, 1)
			icon(2, Vector2(886, 60), 24, "课程进度")
			text(908, 66, "%d / 7" % c.lessons.size(), 16, INK)
			frame(32, 588, 332, 70)
			pill(50, 598, 68, 22, "当前配置", AMBER, SLOT, 12)
			text(
				128,
				615,
				(
					g.Session.MODES[c.mode]
					+ " · "
					+ g.Circuit.NAMES[
						c.cup.route if c.mode == 5 and c.cup else (0 if c.mode == 5 else c.route)
					]
					+ ("(反向)" if c.reverse and c.mode != 5 else "")
				),
				17,
				INK
			)
			var count: int = 8 if c.mode == 5 else (1 if c.mode == 4 else c.count)
			text(
				52,
				642,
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
				15,
				BLUE
			)
		"setup":
			var idx: int = c.cup.route if c.mode == 5 and c.cup else (0 if c.mode == 5 else c.route)
			var track = g.get_track(idx, c.reverse and c.mode != g.Session.CUP)
			frame(564, 102, 684, 514)
			panel_header(564, 102, 684, track.title(), "%.2f km" % [track.length_m / 1000])
			box(588, 190, 636, 300, SLOT, 8)
			minimap(track, Vector2(906, 340), 0.62, false)
			box(588, 504, 636, 90, PANEL, 6)
			pill(606, 518, 92, 26, g.Session.MODES[c.mode], AMBER, SLOT, 14)
			text(
				714,
				537,
				[
					"竞速集气，率先冲线获胜",
					"拾取灵灯，使用道具争夺第一",
					"红队对蓝队，按完赛名次累计积分",
					"最先冲线的车手所在队获胜",
					"个人最佳   " + stamp(g.profile.best()),
					"巡回杯   /   第 %d 站，共 3 站" % [idx + 1]
				][c.mode],
				17,
				BLUE
			)
			text(606, 574, "继续已保存的杯赛阵容" if c.mode == 5 and c.cup else "左右键切换选项，点击开始比赛即可发车", 14, DIM)
		"onboard":
			frame(564, 526, 684, 128)
			text(594, 562, "%s  ·  %s" % [g.Profile.DRIVERS[c.driver], g.Motor.MODELS[c.model].title], 20, AMBER)
			text(594, 594, g.Motor.MODELS[c.model].description(), 16, BLUE)
			text(594, 628, "点击上方输入框输入车手昵称，挑选初始搭档后选择完成创建", 14, DIM)
		"garage":
			frame(564, 468, 684, 186)
			var spec = g.Motor.MODELS[c.model]
			var cost: int = g.garage_cost()
			text(590, 500, "%s  ·  %s" % [spec.title, spec.description()], 18, AMBER)
			pill(1108, 480, 114, 26, "已拥有" if cost == 0 else "需 %d 金币" % cost, BLUE if cost == 0 else AMBER, SLOT, 14)
			divider(590, 1222, 514)
			for i in 8:
				var pos := Vector2(636 + i * 78, 550)
				if g.paint == i:
					draw_circle(pos, 26, Color(AMBER, 0.16), true, -1, true)
					draw_arc(pos, 25, 0, TAU, 48, EMPHASIS, 2, true)
				var tint := Color(g.Session.COLORS[i])
				draw_circle(pos, 20, EDGE, true, -1, true)
				draw_circle(pos, 18, tint.darkened(0.45), true, -1, true)
				draw_circle(pos + Vector2(0, -1), 16, tint, true, -1, true)
				draw_arc(pos, 13, 3.6, 4.8, 16, tint.lightened(0.55), 3, true)
			stat_bar(590, 590, 210, "加速", clampf((spec.acceleration - 0.75) / 0.5, 0.2, 1.0), BLUE)
			stat_bar(822, 590, 210, "转向", clampf((spec.steering - 0.75) / 0.5, 0.2, 1.0), AMBER)
			pill(1054, 586, 168, 24, "涂装 · " + g.Profile.PAINTS[g.paint], AMBER, SLOT, 13)
			text(590, 636, "车型自动保存，车手、冠饰与涂装需装备或购买，组队赛使用队色", 14, DIM)
		"guide":
			_draw_guide(g)
		"profile":
			_draw_profile(g, c)
	var footer := roundi((get_viewport_rect().size.y - position.y - 52 * scale.y) / scale.y)
	if g.controls.waiting >= 0:
		frame(430, footer, 420, 40)
		text(640, footer + 26, "按键盘或手柄按键，Esc 或 B 取消", 16, EMPHASIS, true)
	else:
		var left := roundi(32 - position.x / scale.x)
		frame(left, footer, 368, 40)
		var labels := ["十字键", "A", "B"] if g.controls.pad else ["↑↓←→", "Enter", "Esc"]
		var hints := ["选择/调整", "确认", "返回"]
		var fx := left + 14.0
		for i in 3:
			fx += keycap(fx, footer + 7, 26, labels[i], AMBER, 13) + 7
			text(fx, footer + 25, hints[i], 14, INK)
			fx += 78 if i == 0 else 48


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
			draw_line(start, start + dir * 0.14, Color("d5f5ff99"), 2, true)
	if g.flash_time > 0:
		var hue := Color("924400") if g.cfg.colorblind and g.flash in ["来袭", "碰撞"] else (EMPHASIS if g.flash in ["来袭", "碰撞"] else BLUE)
		pill(570, 578, 140, 32, g.flash, Color(hue, minf(1, g.flash_time * 4)), CLOUD, 17)
	var lap := str(d.laps.size() + 1) if r.mode == r.PRACTICE else "%d/%d" % [mini(r.goal, d.gates / 4 + 1), r.goal]
	var ranked: bool = r.drivers.size() > 1
	var left := 112 if ranked else 32
	frame(18, 18, left + 114, 62)
	if ranked:
		text(34, 60, str(r.order.find(d) + 1), 34, EMPHASIS)
		text(58, 59, "/ %d" % r.drivers.size(), 15, DIM)
		draw_line(Vector2(98, 28), Vector2(98, 68), RULE, 1)
	text(left, 41, "圈数 " + lap, 14, BLUE)
	text(left, 67, stamp(r.elapsed), 21, INK)
	if g.countdown > 0:
		var mode: String = "驾驶学院" if g.course else r.MODES[r.mode]
		if g.online.client and g.online.client.ranked:
			mode += " · 排位"
		var banner: String = r.track.title() + " · " + mode
		pill(18, 88, maxf(180.0, font.get_string_size(banner, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + 28), 28, banner, INK, CLOUD, 14)
	if g.online.client and g.online.client.age > 0.5 and g.countdown <= 0:
		pill(540, 68, 200, 30, "同步延迟，等待更新", EMPHASIS, CLOUD, 15)
	if r.mode == r.PRACTICE:
		frame(18, 88, 248, 138)
		text(34, 114, "区段 %d    滑角 %+.1f°" % [d.gates % 4 + 1, rad_to_deg(m.slip)], 15, BLUE)
		text(34, 138, "漂移 %.2f 秒   集气 %d%%" % [m.drift_age if m.drift else 0, m.charge * 100], 15, INK)
		text(34, 162, "小喷 %d 次   窗口 %.2f 秒" % [r.minis, m.mini_window], 15, AMBER)
		text(34, 186, "完整圈最佳   " + stamp(d.fastest), 15, INK)
		text(34, 210, "F2 设起点 · R 重跑 · F1 调校", 13, DIM)
	elif g.course:
		frame(390, 18, 500, 58)
		text(640, 42, g.Academy.LESSONS[g.lesson], 17, AMBER, true)
		text(640, 64, g.course.hint(g.controls), 15, INK, true)
	elif r.teams and g.countdown <= 0:
		pill(18, 88, 92, 28, ["◆ 红队", "● 蓝队"][d.id % 2], AMBER if d.id % 2 == 0 else BLUE, CLOUD, 14)
	elif r.mode == r.TRIAL and g.countdown <= 0:
		frame(18, 88, 214, 76 if not r.ranked or (d.gates > 0 and d.gates <= r.comparison.size()) else 54)
		text(32, 110, "个人最佳  " + stamp(g.profile.best()), 14, BLUE)
		text(32, 131, "最快单圈  " + stamp(d.fastest), 14, INK)
		if not r.ranked:
			text(32, 152, "已改调校，重开后计纪录", 13, AMBER)
		elif d.gates > 0 and d.gates <= r.comparison.size():
			var delta: float = d.splits.back() - r.comparison[d.gates - 1]
			text(32, 152, "分段 %d    %+.3f 秒" % [(d.gates - 1) % 4 + 1, delta], 14, BLUE if delta <= 0 else AMBER)
	frame(1106, 16, 156, 148)
	minimap(r.track, Vector2(1184, 90), 0.25, true)
	if r.deadline - r.elapsed <= 20:
		pill(540, 86 if g.course else 34, 200, 32, "比赛结束还剩 %.1f" % [r.deadline - r.elapsed], EMPHASIS, CLOUD, 16)
	if r.items:
		for i in d.inventory.size():
			var pos := Vector2(46 + i * 96, 672)
			draw_circle(pos, 28, CLOUD)
			draw_arc(pos, 28, 0, TAU, 48, EDGE, 1.5, true)
			var item: int = d.inventory[i]
			icon(16 + item, pos, 28, r.ITEMS[item])
			keycap(pos.x + 28, 660, 24, g.controls.label(6 + i), BLUE, 13)
	else:
		frame(18, 646, 224, 58)
		icon(16, Vector2(42, 675), 24, "氮气")
		var kw := keycap(68, 656, 22, g.controls.label(5), BLUE, 12)
		var tx := 68 + kw + 8
		for i in 2:
			var filled: bool = i < m.tanks
			box(tx + i * 32, 658, 26, 16, BLUE if filled else SLOT, 4, AMBER if filled else Color("87a8c0"))
		progress_bar(68, 685, 158, 9, m.charge, BLUE)
	frame(1096, 646, 166, 58)
	text(1168, 691, "%03d" % roundi(absf(m.speed) * 3.6), 38, BLUE if m.nitro else INK, true)
	text(1214, 690, "km/h", 14, AMBER)
	var hint := ""
	if g.countdown > 0:
		hint = "联机竞速 · 等待统一发车" if g.online.client else "发车前最后 0.32 秒按油门触发起步加速"
	elif g.online.client and g.watch != g.online.client.slot:
		hint = "观战 " + g.online.client.users[g.watch] + "  ·  ← → 切换"
	elif g.watch and not g.online.client:
		hint = "观战 " + r.NAMES[d.id] + "  ·  ← → 切换"
	elif m.forward().dot(r.track.tangent(m.distance)) * signf(m.speed) < -0.4:
		hint = "逆行中  ·  按 " + g.controls.label(8) + " 复位"
	elif d.alert > 0:
		hint = "泡泡来袭！请使用护盾"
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
		hint = "漂移中  ·  反打回正"
	elif r.message_time > 0:
		hint = r.message
	elif d.shield > 0:
		hint = "护盾剩余 %.1f 秒" % d.shield
	elif m.nitro:
		hint = "加速中！"
	elif m.tanks:
		hint = g.controls.label(5) + " 氮气加速"
	elif d.inventory:
		hint = r.HELP[d.inventory[0]]
	if hint:
		var hw := maxf(210.0, font.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 36)
		pill(640 - hw * 0.5, 666, hw, 34, hint, EMPHASIS, CLOUD, 15)
	if g.online.client and g.online.client.frame < 0:
		pill(540, 88, 200, 34, "赛道加载 %d / %d" % [g.online.client.loaded, g.online.client.users.size()], EMPHASIS, CLOUD, 16)
	elif g.countdown > 0 or r.elapsed < 0.65:
		var start := str(ceili(g.countdown)) if g.countdown > 0 else "GO"
		var cy := 134 if g.course else 92
		frame(574, cy - 44, 132, 58)
		text(640, cy, start, 44, EMPHASIS, true, 0, title_font)


func awards():
	var scene = game.ceremony
	frame(398, 26, 484, 72)
	icon(3, Vector2(444, 62), 44)
	text(668, 72, scene.title, 28, EMPHASIS, true, 0, title_font)
	for i in scene.places.size():
		var place = scene.places[i]
		var x: float = [640, 330, 950][i]
		frame(x - 130, 536, 260, 54)
		var rcol: Color = [EMPHASIS, Color("455c77"), Color("90452e")][mini(2, place.rank - 1)]
		pill(x - 116, 548, 36, 30, str(place.rank), rcol, SLOT, 17, rcol)
		draw_string(font, Vector2(x - 68, 570), place.label, HORIZONTAL_ALIGNMENT_LEFT, 184, 19, INK)
	frame(514, 636, 252, 46)
	var kw := keycap(534, 646, 26, "A" if game.controls.pad else "Enter", AMBER, 14)
	text(534 + kw + 14, 666, "查看比赛成绩", 16, INK)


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
		title = ("巡回杯总榜" if final else "第 %d 站积分榜" % (g.cfg.route + 1)) + " · " + place
		if final:
			celebrate = player.rank == 1
	if celebrate:
		for i in 48:
			var p := Vector2((i * 173) % 1280, fposmod(i * 93 + Time.get_ticks_msec() * 0.12, 720))
			draw_line(p, p + Vector2(5, 10), AMBER if i % 2 else BLUE, 5)
	frame(48, 50, 728, 608)
	text(80, 106, title, 34, EMPHASIS, false, 0, title_font)
	text(80, 142, r.track.title() + "   ·   " + r.MODES[r.mode] + "   ·   %d 圈" % r.goal, 16, BLUE)
	divider(76, 748, 162)
	if r.mode == r.TRIAL:
		for i in me.laps.size():
			var ly: int = 192 + i * 54
			box(76, ly, 672, 44, PANEL, 6)
			text(96, ly + 28, "第 %d 圈" % [i + 1], 17, AMBER)
			text(230, ly + 28, stamp(me.laps[i] - (me.laps[i - 1] if i else 0)), 20, INK)
		box(76, 540, 672, 54, CARD, 6, EDGE)
		text(96, 574, "总成绩   " + stamp(me.finish) + "        个人最佳   " + stamp(g.profile.best()), 20, EMPHASIS)
	elif r.mode == r.CUP:
		icon(3, Vector2(716, 104), 60, "巡回杯")
		box(76, 178, 672, 34, SLOT, 5)
		for i in 6:
			text([92, 180, 362, 462, 592, 682][i], 200, ["总排名", "车手", "本站名次", "本站用时", "得分", "总分"][i], 14, DIM)
		for i in g.profile.cup_table.size():
			var row = g.profile.cup_table[i]
			var d = r.drivers[row.id]
			var y: int = 250 + 44 * i
			var tint := EMPHASIS if row.id == 0 else INK
			if row.id == 0:
				navigation_box(Rect2(76, y - 28, 672, 38), true, CARD)
			elif i % 2 == 0:
				box(76, y - 28, 672, 38, Color("ddecf9a0"), 5, Color("00000000"))
			var nickname: String = g.cfg.nickname if row.id == 0 and g.cfg.nickname else r.NAMES[row.id]
			text(92, y, (("并列 " if row.tied else "") + str(row.rank)) if row.rank else "—", 16, tint)
			draw_string(font, Vector2(180, y), nickname, HORIZONTAL_ALIGNMENT_LEFT, 168, 16, tint)
			text(392, y, str(row.place) if d.finish else "—", 16, tint, true)
			text(462, y, stamp(d.finish) if d.finish else "DNF", 16, tint)
			text(608, y, "+%d" % row.points, 16, BLUE if row.id == 0 else tint, true)
			text(698, y, str(row.total), 18, EMPHASIS if row.rank == 1 else tint, true)
		pill(76, 606, 224, 28, "三站累计积分 · 同分并列", BLUE, SLOT, 14)
	else:
		box(76, 178, 672, 34, SLOT, 5)
		for i in 5:
			text([92, 164, 294, 466, 636][i], 200, ["名次", "车手", "总用时", "最快圈", "差距"][i], 14, DIM)
		for i in r.order.size():
			var d = r.order[i]
			var y: int = 250 + 44 * i
			if not d.id:
				navigation_box(Rect2(76, y - 28, 672, 38), true, CARD)
			elif i % 2 == 0:
				box(76, y - 28, 672, 38, Color("ddecf9a0"), 5, Color("00000000"))
			var tint := EMPHASIS if d.id == 0 else INK
			text(94, y, str(i + 1), 16, tint)
			var name_str: String = g.cfg.nickname if d.id == 0 and not g.cfg.nickname.is_empty() else r.NAMES[d.id]
			text(164, y, (("◆ " if d.id % 2 == 0 else "● ") if r.teams else "") + name_str, 16, tint)
			text(294, y, stamp(d.finish) if d.finish else "DNF", 16, tint)
			text(466, y, stamp(d.fastest), 16, tint)
			text(636, y, "+%.2f" % [d.finish - r.order[0].finish] if d.finish else "—", 15, tint)
		if r.mode == 2:
			pill(76, 606, 240, 28, "红队 %d 分   ·   蓝队 %d 分" % r.scores(), BLUE, SLOT, 14)
	frame(796, 50, 436, 608)
	panel_header(796, 50, 436, "本局统计")
	box(820, 140, 388, 70, PANEL, 6)
	text(840, 168, "漂移   %d          小喷   %d" % [r.drift_count, r.minis], 17, BLUE)
	text(840, 196, "使用道具   %d" % r.uses, 15, DIM)
	box(820, 224, 388, 126, PANEL, 6, EDGE)
	icon(10, Vector2(854, 260), 30, "金币")
	text(882, 268, "金币  +%d" % g.profile.last_reward, 25, EMPHASIS)
	text(840, 304, "经验 +%d     Lv.%d   %d / 100" % [g.profile.last_xp, g.profile.rank_level(), g.cfg.xp % 100], 16, BLUE)
	progress_bar(840, 320, 348, 10, (g.cfg.xp % 100) / 100.0, BLUE)
	for i in g.rows.size():
		button(i, 820, 386 + i * 58, 388)
