extends Control
const RELICS = preload("res://assets/ui/relics.png")
const ACTIONS = preload("res://assets/ui/actions.png")
const RELIC_IDS := [0, 29, 30, 31, 16, 17, 18, 19, 20, 21, 10, 13, 14, 11, 12, 15]
const ACTION_IDS := [33, 24, 25, 26, 27, 28, 32, 34, 35, 36, 37, 38, 39, 45, 46, 47]
const COURSES = preload("res://assets/ui/courses.png")
const ACCENTS := ["97efae", "ffb974", "a2eaff", "ffafc3", "ffdf91", "a2acff"]
var reward_time := 0.0
const HOME = preload("res://assets/ui/home.png")
const PANELS = preload("res://assets/ui/panels.png")
const RIBBONS = preload("res://assets/ui/ribbons.png")
const DIAL = preload("res://assets/ui/dial.png")
enum Ribbon { VERMILION, JADE, PEARL, GOLD, INK }
const RIBBON_CENTERS := [151, 395, 631, 866, 1106]
const SEALS = preload("res://assets/ui/seals.png")
const LOGO = preload("res://assets/branding/logo.png")
const SYMBOL := {
	"赛事设置": 3,
	"驾驶调校": 5,
	"账号与云存档": 6,
	"登录": 1,
	"注册账号": 6,
	"忘记密码": 7,
	"重置密码": 8,
	"退出登录": 9,
	"重新同步": 15,
	"重试同步并退出": 15,
	"放弃同步并退出": 9,
	"已保存恢复码": 11,
	"返回登录": 12,
	"联机登录": 1,
	"退出游戏": 9,
	"取消": 12,
	"确认退赛": 9,
	"确认退出": 9,
	"继续比赛": 11,
	"重新开赛": 15,
	"再来一局": 15,
	"退出本局": 9,
	"重试": 15,
	"下一课": 11,
	"下一站": 11,
	"再战巡回杯": 15,
	"观看回放": 11,
	"精彩集锦": 11,
	"联机录像": 11,
	"保存录像": 11,
	"播放录像": 11,
	"选择录像": 7,
	"删除录像": 14,
	"确认删除": 14,
	"取消删除": 12,
	"返回车手档案": 12,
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
	"车手生涯": 3,
	"起始区段": 0,
	"训练赛道": 33,
	"训练目标": 34,
	"初始速度": 32,
	"赛车": 29,
	"初始赛车": 29,
	"车手": 6,
	"车手昵称": 6,
	"车手头像": 6,
	"编辑昵称": 37,
	"保存昵称": 13,
	"取消编辑": 12,
	"新手引导": 2,
	"领取任务奖励": 10,
	"完成创建": 13,
	"跳过引导": 11,
	"冠饰": 30,
	"涂装": 31,
	"保存并装备": 13,
	"购买并装备": 10,
	"确认购买": 10,
	"画面设置": 24,
	"显示辅助": 36,
	"声音设置": 26,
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
	"观战房间": 45,
	"比赛历史": 7,
	"AI 补位": 29,
	"聊天与分享": 1,
	"发送消息": 11,
	"复制房间码": 2,
	"好友私聊": 1,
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
	"摇杆死区": 25,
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
	"漂移角度": 34,
	"普通转向": 5,
	"漂移转向": 34,
	"车尾滑角": 29,
	"反打回正": 15,
	"集气速度": 16,
	"连续喷射": 16,
	"氮气尾焰": 16,
	"氮气": 16,
	"使用道具": 36,
	"切换道具": 46,
	"复位": 15,
	"后视": 45
}
var mouse_mode := false
var pointer := Vector2.ZERO
var focus_until := 0:
	set(value):
		focus_until = value
		queue_redraw()
var tooltip := ""
var anchor := Vector2.ZERO
const CLOUD := Color("fff8e8")
const PANEL := Color("fffaf0dd")
const CARD := Color("f8efd6")
const ACTIVE_FILL := Color("ffebb1")
const SLOT := Color("e2ede4")
const AMBER := Color("93501c")
const GOLD := Color("cb913b")
const SKY := Color("148675")
const EMPHASIS := Color("873413")
const EDGE := Color("bca474")
const RULE := Color("b797588e")
const BLUE := Color("00685e")
const INK := Color("153936")
const DIM := Color("4a635d")
const NIGHT := Color("063837ed")
const GILT := Color("ffe0a0")
const JADE := Color("78f4d7")
const MIST := Color("d5ede2")
const TITLES := {
	"onboard": "创建车手",
	"network": "联机大厅",
	"nickname": "编辑昵称",
	"school": "驾驶学院",
	"practice": "自由训练",
	"report": "挑战结果",
	"setup": "赛事设置",
	"garage": "车库与涂装",
	"settings": "系统设置",
	"video": "画面设置",
	"audio": "声音设置",
	"display": "显示辅助",
	"controls": "操作设置",
	"bindings": "按键设置",
	"guide": "操作指南",
	"tune": "驾驶调校",
	"pause": "比赛暂停",
	"profile": "车手档案",
	"library": "本机联机录像",
	"erase_recording": "删除这场录像？",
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
var font: Font
var title_font: Font
const COURSE_CARD := Rect2(48, 466, 316, 82)
const VALUE_CENTER := 106
const ARROW_OFFSET := 76
const LEFT_ARROW := VALUE_CENTER + ARROW_OFFSET
const ARROW_RADIUS := 18
var buttons: Array[Rect2] = []
var hover_areas: Array[Rect2] = []
var track_marker := Node2D.new()
var maps := {}
var speed_dirs: PackedVector2Array = []
@onready var game = get_parent()


func _ready():
	size = Vector2(1280, 720)
	add_child(track_marker)
	track_marker.draw.connect(func():
		track_marker.draw_circle(Vector2.ZERO, 12, Color(GILT, 0.30))
		track_marker.draw_circle(Vector2.ZERO, 8, INK)
		track_marker.draw_circle(Vector2.ZERO, 6, GILT)
	)
	get_viewport().size_changed.connect(layout)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	font = SystemFont.new()
	font.font_names = ["Microsoft YaHei UI", "Noto Sans SC", "PingFang SC"]
	font.font_weight = 600
	title_font = SystemFont.new()
	title_font.font_names = ["KaiTi", "STKaiti", "Source Han Serif SC", "Microsoft YaHei UI"]
	title_font.font_weight = 700
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func move_pointer(pos: Vector2):
	# A retained menu only changes when the pointer crosses a control boundary.
	if not mouse_mode or crossed(buttons, pos) or crossed(hover_areas, pos):
		queue_redraw()
	mouse_mode = true
	pointer = pos


func crossed(areas: Array[Rect2], pos: Vector2) -> bool:
	for area in areas:
		if area.has_point(pointer) != area.has_point(pos):
			return true
	return false


func paint_center(index: int) -> Vector2:
	return Vector2(636 + index * 78, 550)


func has_arrows(row: String, val: String) -> bool:
	return game.page != "bindings" and val not in ["", "开", "关"] and not (row == "窗口分辨率" and game.cfg.fullscreen)


func style_input(field: LineEdit, sz := 19):
	field.add_theme_font_override("font", font)
	field.add_theme_font_size_override("font_size", sz)
	field.add_theme_color_override("font_color", INK)
	field.add_theme_color_override("font_placeholder_color", Color("657872"))
	field.add_theme_color_override("caret_color", BLUE)
	field.add_theme_color_override("selection_color", Color("a4decc"))
	field.add_theme_color_override("font_selected_color", INK)
	for pair in [["normal", SLOT, EDGE, 1], ["focus", Color.WHITE, SKY, 2]]:
		var style := StyleBoxFlat.new()
		style.bg_color = pair[1]
		style.border_color = pair[2]
		style.border_width_bottom = pair[3]
		style.set_corner_radius_all(2)
		style.content_margin_left = 10
		style.content_margin_right = 10
		style.content_margin_top = 4
		style.content_margin_bottom = 4
		field.add_theme_stylebox_override(pair[0], style)


func layout():
	queue_redraw()
	var viewport := get_viewport_rect().size
	var factor: float = game.cfg.ui_scale * 0.1
	# Keep the full driving HUD inside the safe area. Compact menus have more room.
	var compact: bool = game.page in ["settings", "controls", "display", "bindings", "video", "audio"]
	var design := Vector2(540, 140 + 54 * game.rows.size()) if compact else Vector2(1280, 720)
	var space := viewport - Vector2(0, 64) if compact else viewport
	factor = minf(factor, minf(space.x / design.x, space.y / design.y))
	scale = Vector2.ONE * factor
	position = (space * 0.5 - Vector2(640, 333 if compact else 360) * factor).round()


# Keep the painted ends at the same scale when a nameplate grows for a long label.
func ribbon(rect: Rect2, kind: Ribbon):
	var y: int = RIBBON_CENTERS[kind] - 101
	var cap := minf(rect.size.x * 0.17, rect.size.y * 0.94)
	var x := rect.position.x
	var w := rect.size.x
	draw_texture_rect_region(RIBBONS, Rect2(x, rect.position.y, cap, rect.size.y), Rect2(12, y, 278, 202))
	draw_texture_rect_region(RIBBONS, Rect2(x + cap, rect.position.y, w - cap * 2, rect.size.y), Rect2(290, y, 674, 202))
	draw_texture_rect_region(RIBBONS, Rect2(rect.end.x - cap, rect.position.y, cap, rect.size.y), Rect2(964, y, 278, 202))


func panel(rect: Rect2, dark: bool):
	var y := 629 if dark else 1
	var corner := minf(45, minf(rect.size.x * 0.18, rect.size.y * 0.34))
	var dx := [rect.position.x, rect.position.x + corner, rect.end.x - corner, rect.end.x]
	# Let the blank paper stretch vertically while the landscape stays near the foot.
	var rim := corner * 0.65
	var landscape := minf((rect.size.y - 2 * rim) * 0.5, rect.size.x * 229 / 1254)
	var foot := rect.end.y - rim
	var dy := [rect.position.y, rect.position.y + rim, foot - landscape, foot, rect.end.y]
	var sx := [0, 130, 1124, 1254]
	var sy := [y, y + 83, y + 312, y + 541, y + 624]
	for i in 3:
		for j in 4:
			var target := Rect2(dx[i], dy[j], dx[i + 1] - dx[i], dy[j + 1] - dy[j])
			var patch := Rect2(sx[i], sy[j], sx[i + 1] - sx[i], sy[j + 1] - sy[j])
			draw_texture_rect_region(PANELS, target, patch)



func box(x, y, w, h, color = CLOUD, cut := 8, border := RULE):
	var area := Rect2(x, y, w, h)
	if color == NIGHT:
		panel(area, true)
		return
	var d := minf(cut, minf(w, h) * 0.25)
	var edge := PackedVector2Array([
		Vector2(x + d, y), Vector2(x + w - d, y), Vector2(x + w, y + d), Vector2(x + w, y + h - d),
		Vector2(x + w - d, y + h), Vector2(x + d, y + h), Vector2(x, y + h - d), Vector2(x, y + d)])
	draw_colored_polygon(edge, color)
	if border.a > 0:
		edge.append(edge[0])
		draw_polyline(edge, border, 1, true)


func _diamond(center: Vector2, r: float, color: Color):
	draw_colored_polygon(
		[center + Vector2(0, -r), center + Vector2(r, 0), center + Vector2(0, r), center + Vector2(-r, 0)],
		color
	)


func dial(center: Vector2, radius: float):
	draw_texture_rect(DIAL, Rect2(center - Vector2.ONE * radius, Vector2.ONE * radius * 2), false)


func course_art(route: int, area: Rect2):
	var size := COURSES.get_size() / Vector2(3, 2)
	var crop := area.size * minf((size.x-8)/area.size.x, (size.y-8)/area.size.y)
	var source := Rect2(Vector2(route % 3, route / 3) * size + (size - crop) * 0.5, crop)
	draw_texture_rect_region(COURSES, area, source)
	draw_rect(area, Color(ACCENTS[route]), false, 2, true)


func frame(x: float, y: float, w: float, h: float):
	var rect := Rect2(x, y, w, h)
	if h < 80:
		ribbon(rect, Ribbon.PEARL)
	else:
		draw_rect(Rect2(x + 2, y + 5, w, h), Color("08272747"))
		panel(rect, false)


func divider(x1: float, x2: float, y: float):
	var mid := (x1 + x2) * 0.5
	for side in [-1, 1]:
		draw_line(Vector2(mid + side * 11, y), Vector2(mid + side * ((x2 - x1) * .5), y), RULE, 1, true)
		_diamond(Vector2(mid + side * 10, y), 2, GOLD)
	_diamond(Vector2(mid, y), 6, GOLD)
	_diamond(Vector2(mid, y), 4, BLUE)


func pill(x: float, y: float, w: float, h: float, label_text: String, fg := AMBER, bg := SLOT, sz := 14, border := RULE):
	if bg == NIGHT:
		ribbon(Rect2(x-8, y-1, w+16, h+2), Ribbon.INK)
	else:
		box(x, y, w, h, bg, 6, border)
	text(x + w * 0.5, y + h * 0.5 + sz * 0.36, label_text, sz, fg, true)


func text_width(s: String, sz: int, fnt: Font = font) -> float:
	return fnt.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x


func centered_pill(y: float, h: float, label: String, sz: int, tint := EMPHASIS):
	var w := text_width(label, sz) + 56
	pill(640 - w * 0.5, y, w, h, label, tint, CLOUD, sz)


func keycap_width(key_text: String, sz: int) -> float:
	return maxf(32, text_width(key_text, sz) + 18)


func keycap(x: float, y: float, h: float, key_text: String, fg := AMBER, sz := 14) -> float:
	var w := keycap_width(key_text, sz)
	pill(x, y, w, h, key_text, fg, SLOT, sz, EDGE)
	return w


func shortcut_strip(left: float, y: float, keys: Array, hints: Array, sz: int):
	var w := 28.0 + (keys.size() - 1) * 18
	for i in keys.size():
		w += keycap_width(keys[i], 13) + 8 + text_width(hints[i], sz)
	ribbon(Rect2(left - 16, y - 2, w + 32, 44), Ribbon.INK)
	var x := left + 14
	for i in keys.size():
		x += keycap(x, y + 7, 26, keys[i], INK, 13) + 8
		text(x, y + 25, hints[i], sz, Color.WHITE)
		x += text_width(hints[i], sz) + 18


func progress_bar(x: float, y: float, w: float, h: float, ratio: float, fill := BLUE):
	box(x, y, w, h, Color("164b48") if fill == JADE else Color("c9d8cb"), 4, EDGE)
	var fw := (w - 4) * clampf(ratio, 0, 1)
	if fw > 0:
		draw_rect(Rect2(x + 2, y + 2, fw, h - 4), fill)
		draw_rect(Rect2(x + 2, y + 2, fw, 1), Color(Color.WHITE, .48))
		_diamond(Vector2(x + 2 + fw, y + h * .5), h * .41, GILT if fill == JADE else GOLD)


func panel_header(x: float, top: float, w: float, heading: String, badge := ""):
	var cx := x + w * 0.5
	if badge:
		var bw := text_width(badge, 13) + 24
		pill(x + w - 24 - bw, top + 25, bw, 26, badge, AMBER, SLOT, 13)
		text(x + 30, top + 50, heading, 30, INK, false, 0, title_font)
	else:
		var pad := text_width(heading, 32, title_font) * .5 + 16
		text(cx, top + 50, heading, 32, INK, true, 0, title_font)
		for side in [-1, 1]:
			_diamond(Vector2(cx + side * pad, top + 39), 5, GOLD)
			draw_line(Vector2(cx + side * (pad + 7), top + 39), Vector2(cx + side * (w * .5 - 28), top + 39), RULE, 1)
	divider(x + 24, x + w - 24, top + 71)


func stat_bar(x: float, y: float, w: float, label_text: String, ratio: float, col := BLUE):
	text(x, y + 12, label_text, 13, DIM)
	progress_bar(x + 42, y + 3, w - 42, 8, ratio, col)


func text(x, y, s, sz := 20, c := INK, center := false, outline := 0, fnt: Font = font):
	var p := Vector2(x, y)
	if center:
		p.x -= text_width(s, sz, fnt) / 2
	if outline:
		draw_string_outline(fnt, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, outline, Color(CLOUD, c.a))
	draw_string(fnt, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, c)


func stamp(t):
	if t == INF or t <= 0:
		return "--:--.---"
	var ms := int(t * 1000)
	return "%02d:%02d.%03d" % [ms / 60000, (ms / 1000) % 60, ms % 1000]


func minimap(track, center: Vector2, live: bool) -> Transform2D:
	var key := Vector2i(track.index, int(live))
	if not maps.has(key):
		var bounds := Rect2(track.points[0], Vector2.ZERO)
		for p in track.points:
			bounds = bounds.expand(p)
		var size := Vector2(117, 106) if live else Vector2(304, 174)
		var zoom := minf(size.x / bounds.size.x, size.y / bounds.size.y)
		var projection := Transform2D(0, Vector2.ONE * zoom, 0, center - bounds.get_center() * zoom)
		var path := PackedVector2Array()
		for i in range(0, track.points.size(), 4):
			path.append(projection * track.points[i])
		path.append(path[0])
		var narrow: Array[PackedVector2Array] = []
		for bend: Vector2 in track.bends:
			var segment := PackedVector2Array()
			for j in range(-4, 5):
				segment.append(projection * track.sample_at(bend.x + j * 8.0))
			narrow.append(segment)
		maps[key] = [projection, path, narrow]
	var transform_2d: Transform2D = maps[key][0]
	var route: PackedVector2Array = maps[key][1]
	draw_polyline(route, Color("071c23"), 9 if live else 13, true)
	draw_polyline(route, Color("69bba5"), 6 if live else 9, true)
	draw_polyline(route, Color("fff5d5"), 3 if live else 5, true)
	for segment in maps[key][2]:
		draw_polyline(segment, Color("ff8651"), 4 if live else 6, true)
	var start: Vector2 = transform_2d.origin
	draw_line(start - Vector2(8, 0), start + Vector2(8, 0), GILT, 4)
	if not live:
		for part in [0.16, 0.41, 0.66, 0.91]:
			var dist: float = part * track.length_m
			var pos: Vector2 = transform_2d * track.sample_at(dist)
			var f: Vector2 = track.tangent(dist)
			draw_colored_polygon([pos + f * 7, pos + f.rotated(2.2) * 8, pos + f.rotated(-2.2) * 8], SKY)
		return transform_2d
	var r = game.race
	for d in r.drivers:
		if d.id == game.watch or d.finish:
			continue
		var p = transform_2d * d.car.pos
		var tint := (
			(Color("56b4e9") if r.teams and d.id % 2 == game.watch % 2 else Color("e69f00"))
			if game.cfg.colorblind
			else (AMBER if r.teams and d.id % 2 == game.watch % 2 else Color("c95648"))
		)
		draw_circle(p, 4, CLOUD)
		draw_circle(p, 3, tint)
	var m = r.drivers[game.watch].car
	var pos = transform_2d * m.pos
	var f: Vector2 = m.forward()
	draw_circle(pos, 8, GILT)
	draw_colored_polygon([pos + f * 8, pos + f.rotated(2.25) * 6, pos + f.rotated(-2.25) * 6], BLUE)
	return transform_2d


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
		table_row(Rect2(594, y - 26, 622, 37), mine, i % 2 == 0)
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
		var action := id in ACTION_IDS
		var slot := ACTION_IDS.find(id) if action else RELIC_IDS.find(id)
		var atlas := ACTIONS if action else RELICS
		var cell := atlas.get_size() / 4.0
		var source := Rect2(Vector2(slot % 4, slot / 4) * cell, cell)
		draw_texture_rect_region(atlas, rect, source)
	if title:
		hover_areas.append(rect)
	if title and mouse_mode and rect.has_point(pointer):
		tooltip = title
		anchor = center


func focus_button():
	mouse_mode = false
	focus_until = Time.get_ticks_msec() + 1600


func table_row(rect: Rect2, selected: bool, shaded: bool):
	if not selected:
		box(rect.position.x, rect.position.y, rect.size.x, rect.size.y, Color("d4e5dac9") if shaded else PANEL, 5, Color.TRANSPARENT)
		return
	box(rect.position.x, rect.position.y, rect.size.x, rect.size.y, ACTIVE_FILL, 7, GOLD)
	_diamond(Vector2(rect.position.x + 7, rect.get_center().y), 4, AMBER)


const HOME_ICONS := [0, 3, 1, 2, 4, 5, 6, 7, 8, 9]
const HOME_HINTS := [
	"按当前赛事设置发车", "选择赛道、模式、圈数和对手", "创建房间或匹配对手", "练习技巧、考驾照和挑战生涯",
	"更换赛车、车手和涂装", "调整转向和漂移手感", "查看成绩、成就和任务", "查看按键和驾驶技巧",
	"调整画面、声音和操作", "关闭游戏"
]


func race_button(rect: Rect2, label: String, active: bool, sz: int):
	var center := rect.get_center()
	ribbon(rect.grow(2 if active else 0), Ribbon.VERMILION if active else Ribbon.JADE)
	text(center.x, center.y + sz * 0.34, label, sz, CLOUD, true, 0, title_font)


func home_button(i: int):
	var rect := Rect2(48, 560, 316, 68) if i == 0 else Rect2(48 + (i - 1) % 3 * 106, 144 + (i - 1) / 3 * 102, 104, 98)
	buttons.append(rect)
	var hover := mouse_mode and rect.has_point(pointer)
	var active: bool = hover or (not mouse_mode and game.cursor == i)
	var center := rect.get_center()
	if not i:
		race_button(rect, game.rows[i], active, 30)
	else:
		var lift := 2.0 + 2.0 * sin(Time.get_ticks_msec() * 0.005) if active and game.cfg.fx else 0.0
		seal(HOME_ICONS[i], center - Vector2(0, 15 + lift), 74 if active else 64)
		if active:
			ribbon(Rect2(center.x - 54, center.y + 16, 108, 33), Ribbon.JADE)
		text(center.x, center.y + 39, game.rows[i], 16, CLOUD if active else INK, true)
	if active and (hover or Time.get_ticks_msec() < focus_until):
		tooltip = "切换到账号登录，单机进度独立保存" if i == 2 and game.account.offline else HOME_HINTS[i]
		anchor = Vector2(436 + text_width(tooltip, 16) / 2, center.y + 40)


func seal(i: int, center: Vector2, sz: int):
	var boundaries := [0, 414, 828, 1254]
	var row := (i - 1) / 3
	var region := Rect2((i - 1) % 3 * 418, boundaries[row], 418, boundaries[row + 1] - boundaries[row])
	draw_texture_rect_region(SEALS, Rect2(center - Vector2.ONE * sz * 0.5, Vector2.ONE * sz), region)


func button(i: int, x: int, y: int, w: int, h := 46):
	var row = game.rows[i]
	var val: String = game.value(row)
	var selected: bool = game.cursor == i and not mouse_mode
	buttons.append(Rect2(x, y, w, h))
	var hover: bool = mouse_mode and buttons.back().has_point(pointer)
	var active: bool = selected or hover
	if row in ["单机试玩", "开始比赛", "开始挑战", "进入训练场"]:
		race_button(buttons.back(), row, active, 19)
		return
	var cy := y + h * .5
	var field_row: bool = game.page == "account" and game.account.fields.has(row)
	var editable: bool = field_row or row == "车手昵称"
	ribbon(buttons.back(), Ribbon.JADE if active else Ribbon.PEARL)
	var tint := CLOUD if active else INK
	if field_row:
		text(x + 27, cy + 6, row, 17, tint)
		var field: LineEdit = game.account.fields[row]
		field.position = Vector2(x + 106, y + 6)
		field.size = Vector2(w - 136, h - 12)
		return
	var label_width := text_width(row, 18)
	var label_x := x + 66.0 if val or editable else x + (w - label_width) * 0.5 + 19
	icon(SYMBOL[row], Vector2(label_x - 24, cy), 21)
	text(label_x, cy + 7, row, 18, tint)
	if editable:
		var field_x := label_x + label_width + 12
		game.nick_field.position = Vector2(field_x, y + 6)
		game.nick_field.size = Vector2(x + w - 24 - field_x, h - 12)
	elif val in ["开", "关"]:
		var on: bool = val == "开"
		box(x + w - 98, cy - 12, 70, 24, INK if on else SLOT, 9, GOLD if active else EDGE)
		text(x + w - (73 if on else 51), cy + 5, val, 14, GILT if on else DIM, true)
		icon(47 if on else 45, Vector2(x + w - (43 if on else 82), cy), 9)
	elif val:
		text(x + w - VALUE_CENTER, cy + 6, val, 16, GILT if active else BLUE, true)
		if has_arrows(row, val):
			for side in [-1, 1]:
				var p := Vector2(x + w - VALUE_CENTER + side * ARROW_OFFSET, cy)
				var offset := Vector2(side * 5, 0)
				draw_polyline([p - offset - Vector2(0, 6), p + offset, p - offset + Vector2(0, 6)], GILT if active else AMBER, 2, true)


func _draw():
	buttons.clear()
	hover_areas.clear()
	track_marker.visible = game.page in ["setup", "practice"]
	tooltip = ""
	if game.page == "drive":
		driving()
	elif game.page == "replay":
		var g = game
		var replay = g.race.replay
		var heading: String = g.race.track.title() + "  ·  " + (replay.labels[g.watch] if replay.labels else g.Session.NAMES[g.watch])
		var start: float = replay.times[0]
		var end: float = replay.duration()
		var montage: bool = replay.clip_index >= 0
		if montage:
			var clip: Dictionary = replay.clips[replay.clip_index]
			start = clip.start
			end = clip.end
			heading = "%d/%d   %s" % [replay.clip_index + 1, replay.clips.size(), replay.clip_title()]
		var w := maxf(text_width(heading, 18) + 84, text_width("00:00.000 / 00:00.000", 18) + 134)
		frame(24, 22, w, 108)
		icon(11, Vector2(58, 56), 30, "比赛回放")
		text(88, 63, heading, 18, AMBER)
		text(44, 94, "%s / %s" % [stamp(replay.time - start), stamp(end - start)], 18, BLUE)
		if replay.paused:
			pill(24 + w - 98, 74, 78, 24, "已结束" if replay.at_end() else "已暂停", AMBER, SLOT, 13)
		var ratio: float = (replay.time - start) / maxf(end - start, 0.001)
		progress_bar(44, 106, w - 40, 10, ratio, AMBER)
		var prog_x := 44 + (w - 40) * ratio
		draw_circle(Vector2(prog_x, 111), 6, BLUE)
		var keys := ["← →", "↑ ↓", "A", "B"] if g.controls.pad else ["← →", "↑ ↓", "Space", "Esc"]
		shortcut_strip(28, 664, keys, ["切换车手", "切换片段" if montage else "快进/退 5s", "重播" if replay.at_end() else "暂停/继续", "返回"], 15)
	elif game.ceremony:
		awards()
	elif game.page == "result":
		results()
	else:
		menus()
	if tooltip:
		var width := text_width(tooltip, 16) + 56
		var x := clampf(anchor.x, width * 0.5 + 8, 1272 - width * 0.5)
		var y := anchor.y - 58 if anchor.y > 72 else anchor.y + 24
		frame(x - width * 0.5, y, width, 36)
		text(x, y + 24, tooltip, 16, EMPHASIS, true)
	if game.waiting_to_quit or game.profile.error or game.notice_time > 0:
		var msg: String = "正在同步云存档，完成后退出…" if game.waiting_to_quit else (game.profile.error if game.profile.error else game.notice)
		var nw := text_width(msg, 17) + 68
		if reward_time > 0 and game.cfg.fx:
			var phase := 1.0 - reward_time / 1.4
			for j in 24:
				var offset := Vector2.from_angle(TAU * j / 24.0) * Vector2(nw * 0.45 + phase * 120, 32 + phase * 77)
				_diamond(Vector2(640, 629) + offset, (1.0 - phase) * (5 + j % 3), JADE if j % 2 else GILT)
		frame(640 - nw * 0.5, 606, nw, 46)
		text(640, 635, msg, 17, EMPHASIS, true)


func _draw_network_panel(g):
	var labels := {
		"address": "连接服务器",
		"connecting": "连接中",
		"retry": "自动重连",
		"chat": "房间聊天",
		"whisper": "好友私聊",
		"history": "比赛历史",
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
	var badge := "联机模式" if g.online.client else "未连接"
	if g.online.client and g.online.client.ping >= 0:
		badge = "%d 在线 · %d ms" % [g.online.client.population, g.online.client.ping]
	if g.online.view == "board":
		frame(564, 36, 684, 616)
		panel_header(564, 36, 684, labels.board, badge)
		draw_standings(g.online)
		return
	var net_lines: Array = g.online.lines()
	var y := 194 if g.online.field.visible else 128
	var count := net_lines.size()
	var step := 32 if count > 10 else 44
	var card_h := 28 if step < 40 else 38
	var social: bool = g.online.view in ["social", "team", "invite"]
	var card_w := 360.0 if g.online.field.visible else 320.0
	for i in count:
		card_w = maxf(card_w, text_width(net_lines[i], 18 if i == 0 else 17) + 36)
	var x := 1248 - card_w - 60
	var bottom := y + 56 + (count - 1) * step + 20
	frame(x, 36, card_w + 60, bottom - 36)
	panel_header(x, 36, card_w + 60, labels[g.online.view], badge)
	var card_x := x + 30
	if g.online.field.visible:
		g.online.field.position = Vector2(card_x, 128)
		g.online.field.size = Vector2(card_w, 44)
	for i in count:
		var line: String = net_lines[i]
		if line.is_empty():
			continue
		if i == 0:
			box(card_x, y, card_w, 44, PANEL, 6, EDGE)
			text(card_x + 18, y + 28, line, 18, BLUE)
			y += 56
			continue
		var selected := line.begins_with("◆")
		var chat := line.begins_with("▸")
		if social and i == count - 1:
			box(card_x, y, card_w, 42, CARD, 6, AMBER)
			text(card_x + 18, y + 27, line, 16, EMPHASIS)
		elif selected:
			table_row(Rect2(card_x, y, card_w, card_h), true, false)
			text(card_x + 24, y + card_h * 0.5 + 6, line.trim_prefix("◆  "), 16 if step < 40 else 17, EMPHASIS)
			y += step
		elif chat:
			box(card_x, y, card_w, card_h, SLOT, 5)
			text(card_x + 18, y + card_h * 0.5 + 6, line, 15, BLUE)
			y += step
		elif line.begins_with("邀请"):
			box(card_x, y + 4, card_w, card_h, PANEL, 6, EDGE)
			text(card_x + 18, y + 4 + card_h * 0.5 + 6, line, 15, AMBER)
			y += step + 4
		else:
			table_row(Rect2(card_x, y, card_w, card_h), false, i % 2 == 1)
			text(card_x + 18, y + card_h * 0.5 + 6, line, 15 if step < 40 else 17, INK)
			y += step


func _draw_guide(g):
	var keys: Array = g.controls.keys.map(func(code): return OS.get_keycode_string(code))
	for i in g.controls.pad_buttons.size():
		keys.append(g.controls.pad_label(i))
	var kb_rows := [
		[keys[0] + " " + keys[1] + " " + keys[2] + " " + keys[3] + " / WASD", "油门 · 刹车 · 转向"],
		["速度 > 47 km/h + 方向 + " + keys[4], "触发漂移"],
		["反打回正或松 " + keys[4] + " 后再按油门", "触发小喷"],
		[keys[5] + " / " + keys[9] + " / " + keys[8] + " / R", "氮气 · 后视 · 复位 · 重开"],
		[keys[6] + " 使用   " + keys[7] + " 切换", "道具赛碰灵灯拾取"],
		["Esc / F1 / F11 / M", "暂停 · 调校 · 全屏 · 静音"]
	]
	var pad_rows := [
		["RT / LT  ·  左摇杆", "油门刹车 · 转向"],
		[keys[14] + "  ·  " + keys[15], "漂移 · 氮气"],
		[keys[16] + " / " + keys[17] + " / " + keys[18] + " / " + keys[19], "道具 · 换槽 · 复位 · 后视"]
	]
	var w := 0.0
	for row in kb_rows + pad_rows:
		w = maxf(w, keycap_width(row[0], 13) + 16 + text_width(row[1], 16) + 84)
	var x := 1248 - w
	frame(x, 102, w, 514)
	panel_header(x, 102, w, "按键与操控指南")
	box(x + 24, 188, w - 48, 260, PANEL, 7)
	text(x + 42, 214, "键盘操控", 16, AMBER)
	for i in kb_rows.size():
		var ry := 230 + i * 35
		var kw := keycap(x + 42, ry, 26, kb_rows[i][0], BLUE if i % 2 == 0 else AMBER, 13)
		text(x + 42 + kw + 16, ry + 19, kb_rows[i][1], 16, INK)
	box(x + 24, 462, w - 48, 132, PANEL, 7)
	text(x + 42, 488, "手柄操控", 16, AMBER)
	for i in pad_rows.size():
		var ry := 502 + i * 29
		var kw := keycap(x + 42, ry, 24, pad_rows[i][0], AMBER, 13)
		text(x + 42 + kw + 16, ry + 17, pad_rows[i][1], 15, INK)


func _draw_profile(g, c):
	frame(564, 102, 684, 554)
	box(588, 124, 636, 114, PANEL, 7, EDGE)
	icon(c.avatar, Vector2(636, 174), 56, "车手头像")
	var lv: int = g.profile.rank_level()
	var xp: int = c.xp % 100
	var nameplate := "%s  ·  %s" % [c.nickname, g.Profile.DRIVERS[c.driver]]
	var name_size := 22
	while text_width(nameplate, name_size) > 320:
		name_size -= 1
	var level_x := maxf(950, 688 + text_width(nameplate, name_size) + 14)
	text(688, 158, nameplate, name_size, AMBER)
	pill(level_x, 138, 66, 24, "Lv.%d" % lv, EMPHASIS, SLOT, 14)
	progress_bar(level_x + 78, 144, 1146 - level_x - 78, 12, xp / 100.0, BLUE)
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


func dialog_note() -> String:
	if game.page in ["library", "erase_recording"]:
		var library = game.recordings
		if library.files.is_empty():
			return "暂无录像，请在联机结算后选择「保存录像」"
		return library.files[library.index].get_basename().rsplit("  ", true, 1)[0]
	if game.page == "leave":
		return "本局进度和奖励将丢失"
	if game.page != "buy":
		return ""
	var items := PackedStringArray()
	if game.paint not in game.cfg.owned:
		items.append(game.Profile.PAINTS[game.paint] + "涂装")
	if game.driver_sel not in game.cfg.owned_drivers:
		items.append(game.Profile.DRIVERS[game.driver_sel])
	if game.helmet_sel not in game.cfg.owned_helmets:
		items.append(["青玉簪", "鎏金冠"][game.helmet_sel])
	return "花费 %d 金币购买%s" % [game.garage_cost(), "、".join(items)]


func dialog_width(heading: String, note: String) -> int:
	var width := maxf(336, 98 + text_width(heading, 32, title_font))
	if note:
		width = maxf(width, text_width(note, 16) + 44)
	for row in game.rows:
		var label := text_width(row, 18)
		var value: String = game.value(row)
		var row_width := 66 + label + 18
		if value:
			row_width += 102 if value in ["开", "关"] else 200
		if has_arrows(row, value):
			# Keep the center of the row clear of the previous-value control.
			row_width = maxi(row_width, 2 * (LEFT_ARROW + ARROW_RADIUS + 6))
		width = maxf(width, 44 + row_width)
	return ceili(width * 0.5) * 2


func menus():
	var g = game
	var c = g.cfg
	var page: String = g.page
	if page == "account":
		var area := Rect2(-position / scale, get_viewport_rect().size / scale)
		var extent := Vector2(1280, 720) * maxf(area.size.x / 1280, area.size.y / 720)
		draw_texture_rect(HOME, Rect2(area.get_center() - extent * 0.5, extent), false)
		var h: int = 134 + g.rows.size() * 54
		var y := (826 - h) / 2
		draw_texture_rect(LOGO, Rect2(110, y - 116, 330, 110), false)
		frame(40, y, 470, h)
		panel_header(40, y, 470, "账号与云存档", g.account.username if g.account.token else "选择游玩方式")
		for i in g.rows.size():
			button(i, 62, y + 86 + i * 54, 426)
		text(275, y + h - 24, g.account.hint(), 15, BLUE, true)
		return
	var right := (
		page in ["onboard", "guide", "profile", "setup", "garage", "home", "school", "practice", "report", "network"]
	)
	if not right:
		draw_rect(Rect2(-position / scale, get_viewport_rect().size / scale), Color("092d3499"))
	var heading: String = "" if page == "home" else TITLES[page]
	if page == "pause" and g.online.client:
		heading = "联机中 · 计时继续"
	var note := dialog_note()
	var width := 356 if page == "home" else dialog_width(heading, note)
	var x := 48 if right else 640 - width / 2
	var step_y := 50 if g.rows.size() > 8 else 54
	var btn_h := 44 if g.rows.size() > 8 else 46
	var height: int = 114 + g.rows.size() * step_y
	if note:
		height = maxi(278, height + 42)
	var top := (666 - height) / 2 if not right else 36
	if page == "home":
		frame(28, 22, width, 626)
		draw_texture_rect(LOGO, Rect2(54, 32, 304, 101), false)
		divider(52, 360, 137)
		divider(52, 360, 454)
		var model: String = g.Motor.MODELS[c.model].title
		var nameplate: String = g.Profile.DRIVERS[c.driver]
		var w := text_width(model, 18) + text_width(nameplate, 27, title_font) + 88
		ribbon(Rect2(1232 - w, 586, w + 32, 62), Ribbon.INK)
		text(1270 - w, 626, nameplate, 27, GILT, false, 0, title_font)
		_diamond(Vector2(1206 - text_width(model, 18), 617), 4, GILT)
		text(1226 - text_width(model, 18), 624, model, 18, Color.WHITE)
	else:
		frame(x, top, width, height)
		panel_header(x, top, width, heading)
	for i in g.rows.size():
		if page == "home":
			home_button(i)
		else:
			button(i, x + 22, top + 92 + step_y * i, width - 44, btn_h)
	if note:
		text(640, top + height - 34, note, 16, AMBER if page == "buy" else DIM, true)
	if right and page != "network":
		var split := 1248 - text_width(str(c.wins), 17) - 72
		var wallet_x := split - text_width(str(c.coins), 17) - 72
		box(wallet_x, 36, 1248 - wallet_x, 48, NIGHT, 10, RULE)
		icon(10, Vector2(wallet_x + 30, 60), 24, "金币")
		text(wallet_x + 52, 66, str(c.coins), 17, GILT)
		draw_line(Vector2(split, 46), Vector2(split, 74), RULE, 1)
		icon(3, Vector2(split + 30, 60), 24, "胜场")
		text(split + 52, 66, str(c.wins), 17, GILT)
		if page == "home":
			_draw_level(wallet_x - 14, g)
	match page:
		"network":
			_draw_network_panel(g)
		"practice", "setup":
			_draw_track_panel(g, page == "practice")
		"school", "report":
			var a = g.Academy.new(g.lesson) if page == "school" else g.course
			var hint: String = a.hint(g.controls)
			var w := maxf(468, text_width(hint, 18) + 88)
			if page == "report":
				w = maxf(w, text_width(a.feedback, 19) + 226)
			var sx := 1248 - w
			frame(sx, 102, w, 386)
			var tag := (
				"生涯 %d / 3" % [a.route + 1]
				if g.lesson >= a.CAREER
				else "课程 %02d / %02d" % [g.lesson + 1, a.CAREER]
			)
			panel_header(sx, 102, w, a.LESSONS[g.lesson], tag)
			box(sx + 24, 190, w - 48, 60, PANEL, 6)
			text(sx + 44, 226, hint, 18, INK)
			box(sx + 24, 264, w - 48, 138, PANEL, 6)
			if page == "report":
				pill(sx + 44, 280, 120, 28, "挑战通过" if a.grade else "未达目标", BLUE if a.grade else AMBER, SLOT, 14)
				text(sx + 182, 300, a.feedback, 19, BLUE if a.grade else AMBER)
				text(sx + 44, 344, "本次用时   " + stamp(g.race.drivers[0].finish if g.race.drivers[0].finish else g.race.elapsed), 18, INK)
				pill(sx + 44, 362, 134, 26, "经验 +%d" % g.profile.last_xp, BLUE, SLOT, 14)
				pill(sx + 190, 362, 134, 26, "金币 +%d" % g.profile.last_reward, AMBER, SLOT, 14)
			elif g.lesson < a.EXAM:
				var passed: bool = g.lesson in c.lessons
				pill(sx + 44, 282, 130, 28, "已通过" if passed else "未完成", BLUE if passed else AMBER, SLOT, 14)
				text(sx + 190, 302, "可重复练习巩固技巧" if passed else "首次通过可获 +15 经验", 18, BLUE if passed else INK)
				text(sx + 44, 356, "基础课程完成进度    %d / %d" % [c.lessons.size(), a.EXAM], 17, DIM)
				progress_bar(sx + 262, 343, w - 306, 12, float(c.lessons.size()) / a.EXAM, AMBER)
			else:
				pill(sx + 44, 282, 148, 28, "最佳评级  " + a.GRADES[c.licenses[a.route]], BLUE, SLOT, 14)
				text(sx + 208, 302, "最佳用时  " + stamp(c.exam_times[a.route]), 19, INK)
				text(sx + 44, 356, "驾照每提升一档，奖励 +30 经验 · +40 金币", 16, AMBER)
			text(sx + 26, 448, "车手等级 Lv.%d" % g.profile.rank_level(), 16, AMBER)
			progress_bar(sx + 156, 436, w - 264, 12, (c.xp % 100) / 100.0, BLUE)
			text(1152, 448, "%d / 100" % (c.xp % 100), 15, DIM)
			if page == "school":
				frame(sx, 502, w, 114)
				var chapter = g.Academy.new(g.Academy.CAREER + mini(2, c.career))
				text(sx + 26, 538, "车手生涯  %d / 3  ·  %s" % [c.career, chapter.LESSONS[chapter.index]], 20, AMBER)
				pill(1110, 518, 114, 26, "首通 +100 金", AMBER, SLOT, 13)
				text(sx + 26, 578, chapter.hint(g.controls), 16, INK)
		"home":
			var state := "单机 · 本地存档" if g.account.offline else "云端已同步"
			if g.account.request or g.account.dirty:
				state = "正在同步" if g.account.request else "未同步"
			if g.account.username:
				state = g.account.username + " · " + state
			var account_w := text_width(state, 15) + 46
			box(1248 - account_w, 94, account_w, 34, NIGHT, 8, RULE)
			draw_circle(Vector2(1266 - account_w, 111), 4, GILT if g.account.dirty else JADE)
			text(1278 - account_w, 117, state, 15, Color.WHITE)
			var cup: bool = c.mode == g.Session.CUP
			var trial: bool = c.mode == g.Session.TRIAL
			var saved: bool = cup and not c.cup.is_empty()
			var route: int = c.cup.route if saved else (0 if cup else c.route)
			var track: String = g.Circuit.NAMES[route] + ("（反向）" if c.reverse and not cup else "")
			var count: int = 8 if cup else (1 if trial else c.count)
			var level: String = "个人纪录挑战" if trial else g.Profile.LEVELS[c.cup.level if saved else c.level]
			hover_areas.append(COURSE_CARD)
			var hovered := mouse_mode and COURSE_CARD.has_point(pointer)
			panel(COURSE_CARD, true)
			course_art(route, Rect2(59, 477, 90, 60))
			text(161, 491, track, 18, GILT, false, 0, title_font)
			text(161, 514, "%s · %d 车 · %d 圈" % [g.Session.MODES[c.mode], count, c.cup.laps if saved else c.laps], 14, CLOUD)
			if not trial:
				text(161, 535, level, 13, MIST)
			text(260, 535, "切换模式  ›" if cup else "更换赛道  ›", 14, Color.WHITE if hovered else JADE)
			if hovered:
				draw_rect(COURSE_CARD, GILT, false, 2)
		"onboard":
			var spec = g.Motor.MODELS[c.model]
			var title := "%s  ·  %s" % [g.Profile.DRIVERS[c.driver], spec.title]
			var hint := "点击上方输入框输入车手昵称，挑选初始搭档后选择完成创建"
			var w := maxf(text_width(hint, 14), maxf(text_width(title, 20), text_width(spec.description(), 16))) + 60
			frame(1248 - w, 526, w, 128)
			text(1278 - w, 562, title, 20, AMBER)
			text(1278 - w, 594, spec.description(), 16, BLUE)
			text(1278 - w, 628, hint, 14, DIM)
		"garage":
			frame(564, 468, 684, 186)
			var spec = g.Motor.MODELS[g.model_sel]
			var cost: int = g.garage_cost()
			text(590, 502, spec.title.get_slice(" · ", 0), 24, INK, false, 0, title_font)
			text(660, 500, spec.description(), 16, BLUE)
			pill(1108, 480, 114, 26, "已拥有" if cost == 0 else "需 %d 金币" % cost, BLUE if cost == 0 else AMBER, SLOT, 14)
			divider(590, 1222, 514)
			for i in g.Profile.PAINTS.size():
				var pos := paint_center(i)
				if g.paint == i:
					_diamond(pos, 32, GOLD)
					draw_arc(pos, 25, 0, TAU, 48, EMPHASIS, 2, true)
				var tint := Color(g.Session.COLORS[i])
				dial(pos, 22)
				draw_circle(pos, 18, tint.darkened(0.45), true, -1, true)
				draw_circle(pos + Vector2(0, -1), 16, tint, true, -1, true)
				draw_arc(pos, 13, 3.6, 4.8, 16, tint.lightened(0.55), 3, true)
			stat_bar(590, 590, 210, "加速", clampf((spec.acceleration - 0.75) / 0.5, 0.2, 1.0), BLUE)
			stat_bar(822, 590, 210, "转向", clampf((spec.steering - 0.75) / 0.5, 0.2, 1.0), AMBER)
			pill(1054, 586, 168, 24, "涂装 · " + g.Profile.PAINTS[g.paint], AMBER, SLOT, 13)
			text(590, 636, "当前为预览 · 确认装备后保存整套搭配，返回大厅放弃更改 · 组队赛使用队色", 14, INK)
		"guide":
			_draw_guide(g)
		"profile":
			_draw_profile(g, c)
	var footer := roundi((get_viewport_rect().size.y - position.y - 52 * scale.y) / scale.y)
	if g.controls.waiting >= 0:
		var prompt := "按键盘或手柄按键，Esc 或 B 取消"
		var w := text_width(prompt, 16) + 44
		frame(640 - w * 0.5, footer, w, 40)
		text(640, footer + 26, prompt, 16, EMPHASIS, true)
	else:
		var left := roundi(32 - position.x / scale.x)
		var confirm := "A" if g.controls.pad else "Enter"
		var cancel := "B" if g.controls.pad else "Esc"
		if page == "home" or page == "bindings":
			shortcut_strip(left, footer, ["十字键" if g.controls.pad else "↑↓←→", confirm, cancel], ["选择", "确认", "返回"], 14)
		else:
			shortcut_strip(left, footer, ["↑↓", "←→", confirm, cancel], ["选择", "调整", "确认", "返回"], 14)


func _draw_level(end_x: float, g):
	var level := "Lv.%d" % g.profile.rank_level()
	var courses := "%d / 7" % g.cfg.lessons.size()
	var split := end_x - text_width(courses, 16) - 72
	var bar_x := split - 160
	var x := bar_x - text_width(level, 16) - 66
	box(x, 36, end_x - x, 48, NIGHT, 10, RULE)
	icon(6, Vector2(x + 30, 60), 24, "车手等级")
	text(x + 52, 66, level, 16, GILT)
	progress_bar(bar_x, 55, 142, 10, (g.cfg.xp % 100) / 100.0, JADE)
	var bar := Rect2(bar_x, 44, 142, 32)
	hover_areas.append(bar)
	if mouse_mode and bar.has_point(pointer):
		tooltip = "经验 %d / 100" % (g.cfg.xp % 100)
		anchor = Vector2(bar_x + 71, 68)
	draw_line(Vector2(split, 46), Vector2(split, 74), RULE, 1)
	icon(2, Vector2(split + 30, 60), 24, "课程进度")
	text(split + 52, 66, courses, 16, Color.WHITE)


func move_track_marker(track, distance: float):
	var key := Vector2i(track.index, 0)
	if maps.has(key):
		track_marker.position = maps[key][0] * track.sample_at(distance)


func _draw_track_panel(g, practice: bool):
	var c = g.cfg
	var track = g.world.track
	var x := 880
	var center := Vector2(1064, 464)
	panel(Rect2(x, 146, 368, 508), true)
	course_art(track.index, Rect2(x + 10, 156, 348, 144))
	text(x + 22, 343, track.title(), 30, Color.WHITE, false, 0, title_font)
	text(x + 256, 341, "%.2f km" % (track.length_m / 1000), 17, GILT)
	divider(x + 22, 1226, 358)
	for i in range(-6, 7):
		for j in range(-3, 4):
			draw_circle(center + Vector2(i, j) * 24, 1.2, Color(MIST, 0.20))
	var projection := minimap(track, center, false)
	track_marker.position = projection * track.sample_at(g.preview_distance)
	if practice:
		var gate_pos: Vector2 = projection * track.sample_at(g.training_start())
		draw_circle(gate_pos, 10, BLUE)
		draw_circle(gate_pos, 6, JADE)
		text(1064, 594, g.Academy.DRILLS[g.drill] + "  ·  " + ("手动油门" if g.drill else "不限圈数，完整圈计时"), 16, JADE, true)
		text(1064, 628, "F2 记录起点     R 重跑     F1 调校", 15, Color.WHITE, true)
	else:
		var rules := [
			"竞速集气，率先冲线获胜",
			"拾取灵灯，使用道具争夺第一",
			"红队对蓝队，按完赛名次累计积分",
			"最先冲线的车手所在队获胜",
			"个人最佳   " + stamp(g.profile.best()),
			("继续杯赛" if c.cup else "巡回杯") + "   /   第 %d 站，共 3 站" % [track.index + 1]
		]
		text(1064, 582, track.DIFFICULTY[track.index] + "  ·  " + track.FEATURES[track.index], 17, JADE, true)
		text(1064, 607, "橙色窄弯 %d 处    最窄 %d 米" % [track.bends.size(), track.MIN_WIDTH[track.index]], 15, Color("ffb670"), true)
		text(1064, 633, rules[c.mode], 16, Color.WHITE, true)


func _loading_status(client) -> String:
	return "赛道加载 %d / %d" % [client.loaded, client.users.size() - client.rules.bots]


func _race_intro(r, g):
	var mode: String = r.MODES[r.mode]
	if g.online.client and g.online.client.ranked:
		mode += " · 排位"
	var area := Rect2(-position / scale, get_viewport_rect().size / scale)
	panel(Rect2(area.position, Vector2(area.size.x, 42 - area.position.y)), true)
	panel(Rect2(area.position.x, 616, area.size.x, area.end.y - 616), true)
	course_art(r.track.index, Rect2(474, 625, 332, 86))
	icon(0, Vector2(37, 665), 29)
	text(68, 665, r.track.title(), 34, Color.WHITE, false, 0, title_font)
	text(68, 695, "%s    /    %d 圈    /    %.2f km" % [mode, r.goal, r.track.length_m / 1000], 16, JADE)
	var loading: bool = g.online.client != null and g.online.client.frame < 0
	text(640, 28, _loading_status(g.online.client) if loading else "距离发车    %d" % ceili(g.countdown), 17, GILT, true)
	text(1146, 675, "按 A 跳过镜头" if g.controls.pad else "按 Enter 跳过镜头", 16, Color.WHITE, true)


func spray_meter(m):
	var second: bool = m.follow_up > 0
	var total: float = m.FOLLOW_TIME if second else m.spray_window()
	var window: float = m.DOUBLE_WINDOW if second else total
	var left: float = m.follow_up if second else m.mini_window
	var start := 556.0 + 168.0 * (1.0 - window / total)
	var width: float = 168.0 * m.PERFECT_TIME / total
	var cursor_x := 556.0 + 168.0 * clampf(1.0 - left / total, 0, 1)
	box(550, 641, 180, 17, NIGHT, 8)
	draw_rect(Rect2(556, 647, 168, 5), RULE)
	draw_rect(Rect2(start, 647, 724 - start, 5), JADE)
	draw_rect(Rect2(start, 645, width, 9), GILT)
	draw_line(Vector2(cursor_x, 642), Vector2(cursor_x, 657), Color.WHITE, 3)


func driving():
	var g = game
	var r = g.race
	var d = r.drivers[g.watch]
	var m = d.car
	if g.intro and g.countdown > g.INTRO_END:
		_race_intro(r, g)
		return
	if g.cfg.fx and g.quality > 0 and (m.nitro or m.mini or m.pad or m.speed > 48):
		var rush := smoothstep(18, 60, m.speed) if m.nitro or m.mini or m.pad else smoothstep(48, 63, m.speed)
		if speed_dirs.is_empty():
			for i in 24:
				speed_dirs.append(Vector2.from_angle(TAU * i / 24) * Vector2(640, 360))
		for i in 24:
			var dir := speed_dirs[i]
			var phase := fposmod(r.elapsed * (1.7 + rush * 1.4) + i * 0.37, 1)
			var start := Vector2(640 + m.slip * 68, 340) + dir * (0.72 + phase * 0.38)
			draw_line(start, start + dir * (0.05 + rush * 0.15), Color(0.84, 0.96, 1, sin(PI * phase) * rush * 0.68), 1.7, true)
	if g.flash_time > 0:
		var hue := Color("924400") if g.cfg.colorblind and g.flash in ["来袭", "碰撞"] else (EMPHASIS if g.flash in ["来袭", "碰撞"] else BLUE)
		centered_pill(578, 32, g.flash, 17, Color(hue, minf(1, g.flash_time * 4)))
	var lap := str(d.laps.size() + 1) if r.mode == r.PRACTICE else "%d/%d" % [mini(r.goal, d.gates / 4 + 1), r.goal]
	var ranked: bool = r.drivers.size() > 1
	var left := 120 if ranked else 36
	panel(Rect2(28, 20, left + 108, 66), true)
	if ranked:
		dial(Vector2(60, 53), 46)
		text(59, 60, str(r.order.find(d) + 1), 39, GILT, true)
		text(60, 78,"/ %d" % r.drivers.size(), 13, MIST, true)
	text(left, 44,"圈数   " + lap, 15, JADE)
	text(left, 73, stamp(r.elapsed) if r.elapsed else "00:00.000", 20, Color.WHITE)
	if g.countdown > 0:
		var mode: String = "驾驶学院" if g.course else r.MODES[r.mode]
		if g.online.client and g.online.client.ranked:
			mode += " · 排位"
		var banner: String = r.track.title() + " · " + mode
		pill(18, 96, text_width(banner, 14) + 28, 28, banner, MIST, NIGHT, 14)
	if g.online.client and g.online.client.age > 0.5 and g.countdown <= 0:
		centered_pill(68, 30, "同步延迟，等待更新", 15)
	elif g.online.client and g.online.client.ping >= 0:
		pill(266, 18, 94, 32, "%d ms" % g.online.client.ping, BLUE, CLOUD, 15)
	if r.mode == r.PRACTICE:
		box(18, 96, 248, 130, NIGHT, 10, RULE)
		text(34, 114, "区段 %d    滑角 %+.1f°" % [d.gates % 4 + 1, rad_to_deg(m.slip)], 15, JADE)
		text(34, 138, "漂移 %.2f 秒   集气 %d%%" % [m.drift_age if m.drift else 0, m.charge * 100], 15, Color.WHITE)
		text(34, 162, "小喷 %d 次   窗口 %.2f 秒" % [r.minis, m.mini_window], 15, GILT)
		text(34, 186, "完整圈最佳   " + stamp(d.fastest), 15, Color.WHITE)
		text(34, 210, "F2 设起点 · R 重跑 · F1 调校", 13, MIST)
		if g.drill:
			box(440, 18, 400, 68, NIGHT, 10, RULE)
			text(640, 44, "%s   ·   成功 %d 次" % [g.Academy.DRILLS[g.drill], g.drill_hits], 17, GILT, true)
			text(640, 69, g.Academy.coach(g.drill, m, g.controls), 15, Color.WHITE, true)
	elif g.course:
		var lesson: String = g.Academy.LESSONS[g.lesson]
		var instruction: String = g.course.hint(g.controls)
		var w := maxf(text_width(lesson, 17), text_width(instruction, 15)) + 40
		box(640 - w * 0.5, 18, w, 58, NIGHT, 10, RULE)
		text(640, 42, lesson, 17, GILT, true)
		text(640, 64, instruction, 15, Color.WHITE, true)
	elif r.teams and g.countdown <= 0:
		pill(18, 96, 92, 28, ["◆ 红队", "● 蓝队"][d.id % 2], Color("ffb79e") if d.id % 2 == 0 else Color("9bddff"), NIGHT, 14)
	elif r.mode == r.TRIAL and g.countdown <= 0:
		box(18, 96, 214, 70 if not r.ranked or (d.gates > 0 and d.gates <= r.comparison.size()) else 48, NIGHT, 10, RULE)
		text(32, 114, "个人最佳  " + stamp(g.profile.best()), 14, JADE)
		text(32, 135, "最快单圈  " + stamp(d.fastest), 14, Color.WHITE)
		if not r.ranked:
			text(32, 156, "已改调校，重开后计纪录", 13, GILT)
		elif d.gates > 0 and d.gates <= r.comparison.size():
			var delta: float = d.splits.back() - r.comparison[d.gates - 1]
			text(32, 156, "分段 %d    %+.3f 秒" % [(d.gates - 1) % 4 + 1, delta], 14, JADE if delta <= 0 else GILT)
	var angle: bool = g.cfg.angle_hud and r.mode != r.PRACTICE
	dial(Vector2(1177, 96), 85)
	minimap(r.track, Vector2(1177, 96), true)
	if angle:
		pill(1103, 174, 148, 30,"滑角   %+.1f°" % rad_to_deg(m.slip), JADE, NIGHT, 15)
	if g.cfg.streak_hud:
		pill(1103, 205 if angle else 174, 148, 30,"连续喷射  × %d" % d.stats.streak, GILT, NIGHT, 15)
	if r.deadline - r.elapsed <= 20:
		pill(540, 86 if g.course else 34, 200, 32, "比赛结束还剩 %.1f" % [r.deadline - r.elapsed], EMPHASIS, CLOUD, 16)
	if r.items:
		for i in d.inventory.size():
			var pos := Vector2(46 + i * 96, 672)
			dial(pos, 31)
			var item: int = d.inventory[i]
			icon(16 + item, pos, 28, r.ITEMS[item])
			keycap(pos.x + 28, 660, 24, g.controls.label(6 + i), BLUE, 13)
	else:
		panel(Rect2(36, 636, 214, 63), true)
		dial(Vector2(53, 668), 39)
		icon(16, Vector2(53, 668), 39,"氮气")
		keycap(97, 645, 23, g.controls.label(5), BLUE, 12)
		for i in 2:
			var gem := Vector2(189 + i * 32, 657)
			if i < m.tanks:
				icon(47, gem, 18)
			else:
				_diamond(gem, 13, GOLD)
				_diamond(gem, 11, INK)
				_diamond(gem, 6, Color("35655e"))
		progress_bar(98, 676, 135, 11, m.charge, JADE)
	var speed := roundi(absf(m.speed) * 3.6)
	var hub := Vector2(1169, 618)
	var sweep := PI * 1.19
	var start_angle := PI * 0.905
	var ratio := clampf(speed / 240.0, 0.0, 1.0)
	dial(hub, 94)
	draw_arc(hub, 71, start_angle, start_angle + sweep, 64, RULE, 6, true)
	if ratio > 0.0:
		draw_arc(hub, 71, start_angle, start_angle + sweep * ratio, 64, GILT if m.nitro else JADE, 5, true)
	for j in 25:
		var ray := Vector2.from_angle(start_angle + sweep * j / 24.0)
		draw_line(hub + ray * 72, hub + ray * (61 if j % 4 == 0 else 67), GILT if j >= 18 else MIST, 2, true)
	icon(47, hub + Vector2.from_angle(start_angle + sweep * ratio) * 71, 5)
	text(hub.x, hub.y + 16, "%03d" % speed, 46, JADE if m.nitro else Color.WHITE, true)
	text(hub.x, hub.y + 42, "km/h", 15, GILT, true)
	var hint := ""
	if g.countdown > 0:
		hint = "最后 0.32 秒按住油门起步 · 最后 0.14 秒完美起步"
		if g.online.client and g.online.client.slot < 0:
			hint = "观战 · 等待统一发车"
		elif g.countdown <= 0.32:
			hint = "现在按住油门 · 完美起步" if g.countdown <= 0.14 else "现在按住油门 · 起步加速"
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
		hint = "断位喷 · 松油门" if m.follow_up > m.DOUBLE_WINDOW else "双喷 · 再按油门"
	elif m.airborne:
		hint = "空喷 · 松开再按油门" if m.mini_window else ("空喷！" if m.mini and m.spray == m.Spray.AIR else "腾空中")
	elif m.landing > 0:
		hint = "落地喷 · 松开再按油门" if m.mini_window else "落地！"
	elif m.mini_window > 0:
		hint = "拖漂喷 · 松开再按油门" if m.drag_hold >= m.DRAG_TIME and not m.cut else "松开再按油门！"
	elif m.double_boost():
		hint = "完美氮气双喷！" if m.perfect else "氮气双喷！"
	elif m.drift and m.drag_hold >= m.DRAG_TIME:
		hint = "拖漂就绪 · 松开漂移键"
	elif m.drift and m.drift_quality() > 0.8:
		hint = "最佳滑角 · 保持漂移"
	elif m.mini:
		hint = ("完美" if m.perfect else "") + m.SPRAY_NAMES[m.spray] + "！"
	elif m.pad > 0:
		hint = "加速带！"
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
		var width := text_width(hint, 16) + 44
		pill(640 - width * 0.5, 664, width, 38, hint, GILT, NIGHT, 16)
	if m.drift and m.drag_hold > 0:
		progress_bar(558, 650, 164, 10, m.drag_hold / m.DRAG_TIME, JADE)
	elif m.follow_up or m.mini_window:
		spray_meter(m)
	if g.online.client and g.online.client.frame < 0:
		centered_pill(88, 34, _loading_status(g.online.client), 16)
	elif g.countdown > 0 or (r.elapsed < 0.65 and r.mode != r.PRACTICE):
		var start := str(ceili(g.countdown)) if g.countdown > 0 else "GO"
		var center := Vector2(640, 170)
		var tone := JADE if g.countdown <= 0.32 else GILT
		dial(center, 58)
		draw_arc(center, 43, 0, TAU, 72, RULE, 4, true)
		var fraction: float = 1.0 - (ceilf(g.countdown) - g.countdown) if g.countdown > 0 else 1.0
		draw_arc(center, 43, -PI / 2, TAU * fraction - PI / 2, 72, tone, 4, true)
		var burst := smoothstep(0.62, 1.0, fraction) if g.countdown > 0 else 1.0 - smoothstep(0, 0.54, r.elapsed)
		draw_arc(center, 51 + 15 * burst, 0, TAU, 64, Color(tone, 0.78 - 0.65 * burst), 2, true)
		for side in [-1, 1]:
			_diamond(center + Vector2(side * (79 + burst * 25), 0), 7, tone)
		text(640, 185 + burst * 3, start, 39 + roundi(burst * 8), tone, true)


func awards():
	var scene = game.ceremony
	var title_w := text_width(scene.title, 28, title_font) + 104
	ribbon(Rect2(640 - title_w * 0.5, 26, title_w, 72), Ribbon.GOLD)
	icon(3, Vector2(684 - title_w * 0.5, 62), 44)
	text(668, 72, scene.title, 28, EMPHASIS, true, 0, title_font)
	for i in scene.places.size():
		if i and scene.elapsed < 2.6:
			continue
		var place = scene.places[i]
		var x: float = [640, 330, 950][i]
		var label_w := minf(text_width(place.label, 19), 184)
		var left := x - (label_w + 76) * 0.5
		var rise := 21.0 * (1.0 - smoothstep(0, 0.37, scene.elapsed - (2.6 if i else 0.0))) if game.cfg.fx else 0.0
		draw_set_transform(Vector2(0, rise))
		ribbon(Rect2(left - 10, 536, label_w + 96, 54), Ribbon.GOLD if place.rank == 1 else Ribbon.PEARL)
		var rcol: Color = [EMPHASIS, Color("455c77"), Color("90452e")][mini(2, place.rank - 1)]
		pill(left + 14, 548, 36, 30, str(place.rank), rcol, SLOT, 17, rcol)
		draw_string(font, Vector2(left + 62, 570), place.label, HORIZONTAL_ALIGNMENT_LEFT, 184, 19, INK)
		draw_set_transform(Vector2.ZERO)
	var key := "A" if game.controls.pad else "Enter"
	var hint_w := keycap_width(key, 14) + text_width("查看比赛成绩", 16) + 54
	var hint_x := 640 - hint_w * 0.5
	frame(hint_x, 636, hint_w, 46)
	var kw := keycap(hint_x + 20, 646, 26, key)
	text(hint_x + 34 + kw, 666, "查看比赛成绩", 16, INK)


func driver_name(x: int, y: int, label: String, width: int, tint: Color):
	var sz := 16
	while sz > 13 and text_width(label, sz) > width:
		sz -= 1
	if text_width(label, sz) > width:
		while text_width(label + "…", sz) > width:
			label = label.left(-1)
		label += "…"
	text(x, y, label, sz, tint)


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
	if celebrate and g.cfg.fx:
		for i in 48:
			var p := Vector2((i * 173) % 1280, fposmod(i * 93 + Time.get_ticks_msec() * 0.12, 720))
			_diamond(p, 2.0+i%5, GILT if i%2 else JADE)
	var stats := "漂移 %d     小喷 %d     道具 %d" % [r.drift_count, r.minis, r.uses]
	var xp := "经验 +%d     Lv.%d   %d / 100" % [g.profile.last_xp, g.profile.rank_level(), g.cfg.xp % 100]
	var card_w := 328
	var table_w := 672
	var summary := ""
	if r.mode == r.TRIAL:
		summary = "总成绩   " + stamp(me.finish) + "        个人最佳   " + stamp(g.profile.best())
		table_w = ceili(text_width(summary, 20)) + 40
	var table_x := (1280 - (table_w + 56 + 20 + card_w + 48)) / 2 + 28
	var stats_x := table_x + table_w + 28 + 20
	draw_rect(Rect2(-position / scale, get_viewport_rect().size / scale), Color("092a319e"))
	frame(table_x - 28, 50, table_w + 56, 608)
	icon(38, Vector2(table_x + 28, 102), 47)
	text(table_x + 70, 106, title, 34, EMPHASIS, false, 0, title_font)
	text(table_x + 70, 140, r.track.title() + "   ·   " + r.MODES[r.mode] + "   ·   %d 圈" % r.goal, 16, BLUE)
	divider(table_x, table_x + table_w, 162)
	if r.mode == r.TRIAL:
		for i in me.laps.size():
			var ly: int = 192 + i * 54
			box(table_x, ly, table_w, 44, PANEL, 6)
			text(table_x + 20, ly + 28, "第 %d 圈" % [i + 1], 17, AMBER)
			text(table_x + 154, ly + 28, stamp(me.laps[i] - (me.laps[i - 1] if i else 0)), 20, INK)
		box(table_x, 540, table_w, 54, CARD, 6, EDGE)
		text(table_x + 20, 574, summary, 20, EMPHASIS)
	elif r.mode == r.CUP:
		icon(3, Vector2(table_x + 640, 104), 60, "巡回杯")
		box(table_x, 178, table_w, 34, SLOT, 5)
		for i in 6:
			text(table_x + [16, 104, 286, 386, 516, 606][i], 200, ["总排名", "车手", "本站名次", "本站用时", "得分", "总分"][i], 14, DIM)
		for i in g.profile.cup_table.size():
			var row = g.profile.cup_table[i]
			var d = r.drivers[row.id]
			var y: int = 250 + 44 * i
			var tint := EMPHASIS if row.id == 0 else INK
			table_row(Rect2(table_x, y - 28, table_w, 38), row.id == 0, i % 2 == 0)
			var nickname: String = g.cfg.nickname if row.id == 0 and g.cfg.nickname else r.NAMES[row.id]
			text(table_x + 16, y, (("并列 " if row.tied else "") + str(row.rank)) if row.rank else "—", 16, tint)
			driver_name(table_x + 104, y, nickname, 168, tint)
			text(table_x + 316, y, str(row.place) if d.finish else "—", 16, tint, true)
			text(table_x + 386, y, stamp(d.finish) if d.finish else "DNF", 16, tint)
			text(table_x + 532, y, "+%d" % row.points, 16, BLUE if row.id == 0 else tint, true)
			text(table_x + 622, y, str(row.total), 18, EMPHASIS if row.rank == 1 else tint, true)
		pill(table_x, 606, 224, 28, "三站累计积分 · 同分并列", BLUE, SLOT, 14)
	else:
		box(table_x, 178, table_w, 34, NIGHT, 6)
		var columns := [44, 106, 408, 580]
		for i in columns.size():
			text(table_x + columns[i], 201, ["名次", "车手", "总用时", "最快圈"][i], 14, Color.WHITE, i != 1)
		for i in r.order.size():
			var d = r.order[i]
			var y: int = 248 + 46 * i
			table_row(Rect2(table_x, y - 27, table_w, 41), not d.id, i % 2 == 0)
			var tint := EMPHASIS if d.id == 0 else INK
			if i < 3 and d.finish:
				_diamond(Vector2(table_x + columns[0], y - 6), 19, [Color("ffd36f"), Color("c4d4e3"), Color("e9b38c")][i])
			text(table_x + columns[0], y, str(i + 1) if d.finish else "—", 16, tint, true)
			var nickname: String = g.cfg.nickname if not d.id and g.cfg.nickname else r.NAMES[d.id]
			var team := ("◆ " if d.id % 2 == 0 else "● ") if r.teams else ""
			var name_x: int = table_x + columns[1]
			driver_name(name_x, y, team + nickname, 202, tint)
			if d.id:
				text(name_x + 86, y, d.ai.NAMES[d.ai.style], 14, DIM)
			text(table_x + columns[2], y, stamp(d.finish) if d.finish else "DNF", 17, tint, true)
			text(table_x + columns[3], y, stamp(d.fastest), 17, tint, true)
		if r.mode == 2:
			pill(table_x, 606, 240, 28, "红队 %d 分   ·   蓝队 %d 分" % r.scores(), BLUE, SLOT, 14)
	frame(stats_x, 50, card_w + 48, 608)
	panel_header(stats_x, 50, card_w + 48, "本局统计")
	box(stats_x + 24, 132, card_w, 152, NIGHT, 10)
	var values := [stamp(me.fastest), "%.1f km/h" % me.stats.top_speed, "%d 次" % me.stats.passes, "%.2f 秒" % me.stats.best_drift]
	for i in 4:
		var cx: int = stats_x + 24 + (i % 2) * 164 + 82
		var cy: int = 154 + (i / 2) * 56
		text(cx, cy, ["最快单圈", "最高速度", "超车次数", "最佳漂移"][i], 14, MIST, true)
		text(cx, cy + 26, values[i], 20, GILT if not i else Color.WHITE, true)
	draw_line(Vector2(stats_x + 188, 148), Vector2(stats_x + 188, 236), RULE, 1)
	text(stats_x + 188, 271, stats, 15, JADE, true)
	box(stats_x + 24, 294, card_w, 86, ACTIVE_FILL if celebrate else PANEL, 6, GOLD if celebrate else EDGE)
	if celebrate:
		icon(38, Vector2(stats_x + 315, 333), 37)
	icon(10, Vector2(stats_x + 56, 314), 24, "金币")
	text(stats_x + 80, 322, "金币  +%d" % g.profile.last_reward, 20, EMPHASIS)
	text(stats_x + 44, 348, xp, 16, BLUE)
	progress_bar(stats_x + 44, 359, card_w - 40, 9, (g.cfg.xp % 100) / 100.0, BLUE)
	for i in g.rows.size():
		button(i, stats_x + 24, 392 + i * 51, card_w, 43)
