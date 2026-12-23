extends RefCounted

# Track coordinates are (world x, world z). Positive angles turn right.
const WIDTH := 9.0
const KART_RADIUS := preload("res://src/kart/motor.gd").RADIUS
const TAPER := 48.0
const NAMES := ["风车谷", "落霞湾", "极光岭", "桃源渡", "九霄宫", "寒月渊"]
const FEATURES := ["风车连环 S 弯", "海湾折返弯", "飞跃雪岭发卡弯", "花瓣环线", "云端阶梯弯", "月牙连环急弯"]
# Apex distance and signed lane offset, in metres. Positive offsets move right.
const BENDS := [
	[Vector2(406, -0.8), Vector2(848, 1.2)],
	[Vector2(310, 1.5), Vector2(645, -2), Vector2(1060, 2)],
	[Vector2(329, 2.5), Vector2(515, -2), Vector2(1045, -3), Vector2(1388, 3)],
	[Vector2(490, -2), Vector2(1050, -2.5), Vector2(1155, 2.5), Vector2(1710, -2)],
	[Vector2(211, -3), Vector2(488, 3.5), Vector2(1042, -3), Vector2(1370, 3), Vector2(1615, 3.5), Vector2(1715, -3.5)],
	[Vector2(255, 3), Vector2(440, 4), Vector2(585, -4), Vector2(843, 3.5), Vector2(1102, -4), Vector2(1484, 4), Vector2(1980, -4)]
]
const MIN_WIDTH := [15.0, 14.0, 12.0, 13.0, 11.0, 10.0]
const DIFFICULTY := ["入门", "进阶", "困难", "进阶", "专家", "极限"]
const ROUTES := [
	[
		Vector2(0, 0),
		Vector2(0, -53),
		Vector2(74, -95),
		Vector2(35, -179),
		Vector2(94, -230),
		Vector2(169, -188),
		Vector2(186, -101),
		Vector2(262, -110),
		Vector2(349, -70),
		Vector2(335, 28),
		Vector2(251, 61),
		Vector2(165, 11),
		Vector2(118, 77),
		Vector2(204, 134),
		Vector2(171, 224),
		Vector2(65, 219),
		Vector2(53, 151),
		Vector2(-20, 114),
		Vector2(0, 53)
	],
	[
		Vector2(0, 0),
		Vector2(0, -53),
		Vector2(-74, -115),
		Vector2(-38, -205),
		Vector2(72, -203),
		Vector2(102, -76),
		Vector2(192, -65),
		Vector2(195, -166),
		Vector2(263, -230),
		Vector2(333, -167),
		Vector2(289, -47),
		Vector2(349, 18),
		Vector2(421, 47),
		Vector2(412, 140),
		Vector2(308, 167),
		Vector2(272, 63),
		Vector2(179, 18),
		Vector2(131, 96),
		Vector2(192, 178),
		Vector2(143, 262),
		Vector2(28, 236),
		Vector2(39, 129),
		Vector2(0, 53)
	],
	[
		Vector2(0, 0),
		Vector2(0, -63),
		Vector2(-25, -137),
		Vector2(79, -209),
		Vector2(195, -206),
		Vector2(117, -76),
		Vector2(230, -29),
		Vector2(255, -171),
		Vector2(350, -212),
		Vector2(380, -110),
		Vector2(465, -53),
		Vector2(402, 9),
		Vector2(294, 55),
		Vector2(412, 149),
		Vector2(339, 211),
		Vector2(232, 178),
		Vector2(153, 190),
		Vector2(170, 82),
		Vector2(82, 68),
		Vector2(64, 202),
		Vector2(-45, 179),
		Vector2(0, 63)
	],
	[
		Vector2(0, 0),
		Vector2(0, -52),
		Vector2(-94, -90),
		Vector2(-76, -192),
		Vector2(18, -230),
		Vector2(103, -151),
		Vector2(114, -58),
		Vector2(198, -65),
		Vector2(213, -194),
		Vector2(316, -202),
		Vector2(364, -118),
		Vector2(305, -37),
		Vector2(235, -19),
		Vector2(262, 67),
		Vector2(366, 100),
		Vector2(331, 200),
		Vector2(242, 224),
		Vector2(184, 140),
		Vector2(90, 108),
		Vector2(44, 184),
		Vector2(-16, 227),
		Vector2(-96, 152),
		Vector2(0, 52)
	],
	[
		Vector2(0, 0),
		Vector2(0, -78),
		Vector2(38, -155),
		Vector2(112, -147),
		Vector2(97, -246),
		Vector2(182, -294),
		Vector2(267, -243),
		Vector2(259, -146),
		Vector2(370, -145),
		Vector2(397, -43),
		Vector2(316, 34),
		Vector2(189, -64),
		Vector2(79, -11),
		Vector2(112, 76),
		Vector2(222, 60),
		Vector2(313, 122),
		Vector2(277, 215),
		Vector2(188, 145),
		Vector2(102, 247),
		Vector2(13, 207),
		Vector2(80, 122),
		Vector2(0, 78)
	],
	[
		Vector2(0, 0),
		Vector2(0, -67),
		Vector2(-52, -132),
		Vector2(24, -260),
		Vector2(120, -194),
		Vector2(225, -271),
		Vector2(249, -104),
		Vector2(371, -196),
		Vector2(433, -73),
		Vector2(377, 21),
		Vector2(265, -14),
		Vector2(207, -114),
		Vector2(127, -85),
		Vector2(170, 13),
		Vector2(88, 57),
		Vector2(153, 146),
		Vector2(236, 78),
		Vector2(302, 45),
		Vector2(330, 157),
		Vector2(250, 250),
		Vector2(161, 254),
		Vector2(78, 158),
		Vector2(-29, 142),
		Vector2(0, 67)
	]
]
const PROFILES := [
	preload("res://src/track/valley.tres"),
	preload("res://src/track/bay.tres"),
	preload("res://src/track/ridge.tres"),
	preload("res://src/track/peach.tres"),
	preload("res://src/track/palace.tres"),
	preload("res://src/track/moon.tres")
]
const SHORTCUTS := [
	{"start": 184.0, "end": 270.0, "side": 1, "extra": 7.5},
	{"start": 1280.0, "end": 1370.0, "side": -1, "extra": 7.5},
	{"start": 660.0, "end": 756.0, "side": 1, "extra": 7.5},
	{"start": 1440.0, "end": 1526.0, "side": -1, "extra": 8.0},
	{"start": 574.0, "end": 666.0, "side": 1, "extra": 9.0},
	{"start": 1212.0, "end": 1306.0, "side": -1, "extra": 8.5}
]
var terrain: Resource
var reversed := false
var lip := 0.0
var pads := PackedFloat32Array()
var towers: Array[Vector3] = []
var shortcut := {}
var heights := PackedFloat32Array()
var index: int
var points := PackedVector2Array()
var sides := PackedVector2Array()
var bends := PackedVector2Array()
var sections := PackedVector2Array()
var length_m := 0.0
var step := 0.0
var inv_step := 0.0
var count := 0


func _init(id := 0, rev := false):
	index = id
	reversed = rev
	var anchors: Array = ROUTES[id]
	var curve := Curve2D.new()
	# Convert the closed cubic B-spline to Bezier segments with continuous curvature.
	for i in anchors.size() + 1:
		var prev: Vector2 = anchors[i - 1]
		var next: Vector2 = anchors[(i + 1) % anchors.size()]
		var point: Vector2 = (prev + 4 * anchors[i % anchors.size()] + next) / 6.0
		var handle := (next - prev) / 6.0
		curve.add_point(point, -handle, handle)
	curve.bake_interval = 0.5
	length_m = curve.get_baked_length()
	var n := roundi(length_m / 16) * 8
	count = n
	step = length_m / n
	inv_step = 1.0 / step
	for i in n:
		points.append(curve.sample_baked(i * step))
	terrain = PROFILES[id]
	lip = roundf(terrain.crest * inv_step) * step
	for i in n:
		heights.append(terrain.altitude(i * step, lip))
	var base_sc: Dictionary = SHORTCUTS[id]
	if reversed:
		var rev_points := PackedVector2Array()
		var rev_heights := PackedFloat32Array()
		rev_points.append(points[0])
		rev_heights.append(heights[0])
		for i in range(n - 1, 0, -1):
			rev_points.append(points[i])
			rev_heights.append(heights[i])
		points = rev_points
		heights = rev_heights
		if lip > 0:
			lip = fposmod(length_m - lip, length_m)
		for p in terrain.pads:
			pads.append(fposmod(length_m - p, length_m))
		for site: Vector3 in terrain.towers:
			towers.append(Vector3(fposmod(length_m - site.x, length_m), -site.y, site.z))
		shortcut = {
			"start": length_m - base_sc.end,
			"end": length_m - base_sc.start,
			"side": -base_sc.side,
			"extra": base_sc.extra
		}
	else:
		pads = terrain.pads.duplicate()
		towers = terrain.towers.duplicate()
		shortcut = base_sc.duplicate()
	var sc_mid: float = (shortcut.start + shortcut.end) * 0.5
	shortcut["pad"] = sc_mid
	for bend: Vector2 in BENDS[id]:
		bends.append(Vector2(length_m - bend.x, -bend.y) if reversed else bend)
	if reversed:
		bends.reverse()
	for i in n:
		sides.append((points[(i + 1) % n] - points[i - 1]).normalized().rotated(PI / 2))
		var section := Vector2(0, WIDTH)
		for bend in bends:
			var gap := absf(i * step - bend.x)
			if gap < TAPER:
				section = section.lerp(Vector2(bend.y, MIN_WIDTH[id] * 0.5), 1.0 - smoothstep(12, TAPER, gap))
				break
		sections.append(section)


func title() -> String:
	return NAMES[index] + ("（反向）" if reversed else "")


func in_shortcut(s: float) -> bool:
	var u := fposmod(s, length_m)
	return u >= shortcut.start and u <= shortcut.end


# Main road centre offset and half-width, interpolated between mesh vertices.
func road_at(s: float) -> Vector2:
	var u := fposmod(s, length_m) * inv_step
	var i := floori(u)
	return sections[i % count].lerp(sections[(i + 1) % count], u - i)


func lateral_limits(s: float) -> Vector2:
	var road := road_at(s)
	var low := road.x - road.y + KART_RADIUS
	var high := road.x + road.y - KART_RADIUS
	var u := fposmod(s, length_m)
	if u >= shortcut.start and u <= shortcut.end:
		var t: float = (u - shortcut.start) / (shortcut.end - shortcut.start)
		var extra: float = shortcut.extra * sin(PI * t)
		if shortcut.side < 0:
			low -= extra
		else:
			high += extra
	return Vector2(low, high)


# Outward displacement beyond the legal driving surface, including widened lanes.
func wall_excess(p: Vector2, s: float) -> Vector2:
	var delta := p - sample_at(s)
	var limits := lateral_limits(s)
	if limits.x == -limits.y:
		return delta - delta.limit_length(limits.y)
	var axis := tangent(s).rotated(PI / 2)
	var offset := delta.dot(axis)
	return axis * (offset - clampf(offset, limits.x, limits.y))


func sample_at(s: float, offset := 0.0) -> Vector2:
	var k := fposmod(s, length_m) * inv_step
	var f := floorf(k)
	var i := int(f) % count
	var j := (i + 1) % count
	var w := k - f
	if offset == 0.0:
		return points[i].lerp(points[j], w)
	return (points[i] + sides[i] * offset).lerp(points[j] + sides[j] * offset, w)


func tangent(s: float) -> Vector2:
	return (sample_at(s + 2) - sample_at(s - 2)).normalized()


# Track the unwrapped distance, including reversing through the finish.
func project(p: Vector2, previous: float) -> float:
	var nearest := INF
	var result := previous
	var base := floori(previous * inv_step)
	for k in range(base - 3, base + 4):
		var i := posmod(k, count)
		var a := points[i]
		var v := points[(i + 1) % count] - a
		var t := clampf((p - a).dot(v) / v.length_squared(), 0, 1)
		var d := p.distance_squared_to(a + v * t)
		if d < nearest:
			nearest = d
			result = (k + t) * step
	return result


func height(s: float) -> float:
	var u := fposmod(s, length_m) * inv_step
	var f := floorf(u)
	var i := int(f) % count
	return lerpf(heights[i], heights[(i + 1) % count], u - f)


func grade(s: float) -> float:
	return (height(s + 1) - height(s - 1)) * 0.5


func crossed(previous: float, current: float, marker: float) -> bool:
	return floori((current - marker) / length_m) > floori((previous - marker) / length_m)
