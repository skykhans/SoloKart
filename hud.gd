extends Control
const INK := Color("0c1932ee")
const GOLD := Color("ffda43")
const CYAN := Color("4bebff")
const WHITE := Color.WHITE
var font := SystemFont.new()
var route := PackedVector2Array()
@onready var game = get_parent()

func _ready():
	font.font_names = ["Microsoft YaHei UI", "Microsoft YaHei"]
	font.font_weight = 700
	for i in range(0,game.track.points.size(),3): route.append(map_point(game.track.points[i]))
	route.append(route[0])

func map_point(p: Vector2): return Vector2(1068,113)+p*0.42

func box(x,y,w,h,color=INK):
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(10)
	draw_style_box(style,Rect2(x,y,w,h))

func text(x,y,s,size:=20,c:=WHITE,center:=false):
	var p := Vector2(x,y)
	if center: p.x -= font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x/2
	draw_string(font,p,s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,c)

func time_str(t):
	var ms := int(t*1000)
	return "%02d:%02d.%03d"%[ms/60000,(ms/1000)%60,ms%1000]

func _draw():
	var g = game
	var m = g.motor
	box(26,26,240,111)
	text(43,57,"风车谷   /   计时赛",18,CYAN)
	text(43,106,time_str(g.elapsed),36)
	box(275,26,85,111,GOLD)
	text(318,57,"LAP",18,INK,true)
	text(318,106,"%d/3"%mini(3,g.laps.size()+1),30,INK,true)
	if g.laps.size():
		box(26,144,240,42)
		text(43,172,"上圈   "+time_str(g.laps[-1]-(g.laps[-2] if g.laps.size()>1 else 0.0)),18)
	box(1032,26,222,216,Color("0c1932b8"))
	draw_polyline(route,INK,10,true)
	draw_polyline(route,WHITE,5,true)
	draw_line(Vector2(1059,113),Vector2(1077,113),GOLD,4)
	var p: Vector2 = map_point(m.pos)
	var f: Vector2 = m.forward()
	draw_circle(p,10,INK)
	draw_colored_polygon([p+f*10,p+f.rotated(2.25)*9,p+f.rotated(-2.25)*9],CYAN)
	box(26,605,272,89)
	text(44,639,"N₂O   /   CTRL",18,CYAN)
	for i in 2: box(193+i*44,620,37,23,CYAN if i<m.tanks else Color("405470"))
	box(44,657,235,16,Color("405470"))
	if m.charge>0: box(44,657,235*m.charge,16,CYAN)
	box(1032,605,222,89)
	text(1052,673,"%03d"%roundi(absf(m.speed)*3.6),57,CYAN if m.nitro else WHITE)
	text(1175,669,"km/h",21,GOLD)
	if g.paused or g.laps.size()==3:
		draw_rect(Rect2(0,0,1280,720),Color("09142888"))
		box(395,130,490,460)
		if g.paused:
			text(640,188,"驾驶调校",32,GOLD,true)
			for i in m.tune.size():
				var y: int = 246+49*i
				if i == g.selected: box(428,y-32,424,44,Color("26547a"))
				text(460,y,m.LABELS[i],21)
				text(703,y,"<   %3d%%   >"%roundi(m.tune[i]*100),21,CYAN)
			text(640,510,"↑ ↓ 选择     ← → 调整     退格 恢复默认",18,WHITE,true)
			text(640,550,"自动保存    /    Esc 继续    /    R 重开",18,GOLD,true)
		else:
			text(640,191,"冲线！",36,GOLD,true)
			text(640,255,time_str(g.elapsed),44,WHITE,true)
			for i in 3: text(640,316+i*43,"LAP  %d      "%[i+1]+time_str(g.laps[i]-(g.laps[i-1] if i else 0)),22,WHITE,true)
			text(640,469,"最佳总成绩    "+time_str(g.best),22,CYAN,true)
			text(640,544,"R   再跑一局",25,GOLD,true)
	elif not g.running:
		box(335,573,610,121)
		text(640,611,"按 ↑ 或 W 起跑   ·   ← → 转向   ·   ↓ 刹车",23,GOLD,true)
		text(640,646,"方向 + Shift 漂移    /    松开 Shift 再轻点油门小喷",19,WHITE,true)
		text(640,677,"F1 调手感     空格 复位     R 重开     M 声音     F11 全屏",16,CYAN,true)
	else:
		var hint := "F1 调校     空格 复位     R 重开"
		if m.forward().dot(g.track.tangent(m.distance))*signf(m.speed) < -0.4: hint = "逆行    /    空格复位"
		elif m.wall > 0: hint = "擦碰"
		elif m.mini_window > 0: hint = "松开再按油门！"
		elif m.drift: hint = "漂移中    /    反打回正"
		elif m.mini: hint = "小喷！"
		elif m.nitro: hint = "氮气加速！"
		elif m.tanks: hint = "Ctrl   氮气加速"
		box(476,649,328,45)
		text(640,679,hint,19,GOLD,true)
