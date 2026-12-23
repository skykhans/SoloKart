extends RefCounted

# Track coordinates are (world x, world z). Positive angles turn right.
const WIDTH := 9.0
const NAMES := ["风车谷", "落霞湾", "极光岭", "桃源渡", "九霄宫", "寒月渊"]
const ROUTES := [
	[
		Vector2(0, 0),
		Vector2(0, -85),
		Vector2(22, -145),
		Vector2(95, -175),
		Vector2(171, -142),
		Vector2(210, -85),
		Vector2(285, -72),
		Vector2(335, -25),
		Vector2(300, 37),
		Vector2(217, 44),
		Vector2(174, 80),
		Vector2(193, 130),
		Vector2(265, 154),
		Vector2(279, 210),
		Vector2(230, 248),
		Vector2(130, 235),
		Vector2(66, 190),
		Vector2(7, 125),
		Vector2(0, 65)
	],
	[
		Vector2(0, 0),
		Vector2(0, -96),
		Vector2(43, -154),
		Vector2(162, -164),
		Vector2(301, -155),
		Vector2(349, -94),
		Vector2(288, -40),
		Vector2(145, -54),
		Vector2(102, 0),
		Vector2(152, 56),
		Vector2(293, 57),
		Vector2(350, 110),
		Vector2(302, 204),
		Vector2(173, 236),
		Vector2(50, 204),
		Vector2(0, 130)
	],
	[
		Vector2(0, 0),
		Vector2(0, -85),
		Vector2(52, -160),
		Vector2(115, -145),
		Vector2(162, -76),
		Vector2(221, -98),
		Vector2(284, -164),
		Vector2(347, -130),
		Vector2(313, -6),
		Vector2(240, 4),
		Vector2(189, 40),
		Vector2(243, 93),
		Vector2(324, 126),
		Vector2(303, 216),
		Vector2(197, 214),
		Vector2(124, 121),
		Vector2(62, 208),
		Vector2(-6, 190),
		Vector2(0, 89)
	],
	[
		Vector2(0, 0),
		Vector2(0, -100),
		Vector2(45, -155),
		Vector2(134, -134),
		Vector2(180, -70),
		Vector2(244, -88),
		Vector2(310, -140),
		Vector2(352, -60),
		Vector2(296, 10),
		Vector2(202, 14),
		Vector2(142, 66),
		Vector2(155, 132),
		Vector2(243, 119),
		Vector2(320, 105),
		Vector2(349, 177),
		Vector2(270, 228),
		Vector2(145, 225),
		Vector2(50, 183),
		Vector2(0, 98)
	],
	[
		Vector2(0, 0),
		Vector2(0, -116),
		Vector2(72, -157),
		Vector2(150, -113),
		Vector2(245, -154),
		Vector2(339, -114),
		Vector2(342, -33),
		Vector2(274, 16),
		Vector2(188, -5),
		Vector2(111, 5),
		Vector2(92, 70),
		Vector2(157, 107),
		Vector2(248, 80),
		Vector2(324, 130),
		Vector2(291, 210),
		Vector2(166, 226),
		Vector2(70, 202),
		Vector2(0, 112)
	],
	[
		Vector2(0, 0),
		Vector2(0, -104),
		Vector2(61, -152),
		Vector2(144, -170),
		Vector2(217, -113),
		Vector2(288, -118),
		Vector2(351, -62),
		Vector2(319, 8),
		Vector2(228, 10),
		Vector2(156, -42),
		Vector2(102, 5),
		Vector2(135, 66),
		Vector2(218, 78),
		Vector2(322, 116),
		Vector2(338, 187),
		Vector2(267, 225),
		Vector2(184, 174),
		Vector2(114, 186),
		Vector2(55, 235),
		Vector2(0, 166),
		Vector2(0, 87)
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
	{"start": 180.0, "end": 265.0, "side": 1, "extra": 7.5},
	{"start": 220.0, "end": 310.0, "side": -1, "extra": 7.5},
	{"start": 300.0, "end": 390.0, "side": 1, "extra": 7.5},
	{"start": 345.0, "end": 423.0, "side": -1, "extra": 8.0},
	{"start": 520.0, "end": 620.0, "side": 1, "extra": 9.0},
	{"start": 830.0, "end": 914.0, "side": -1, "extra": 8.5}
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
var length_m := 0.0
var step := 0.0
var inv_step := 0.0
var count := 0


func _init(id := 0, rev := false):
	index = id
	reversed = rev
	var anchors: Array = ROUTES[id]
	var curve := Curve2D.new()
	for i in anchors.size() + 1:
		var handle: Vector2 = (anchors[(i + 1) % anchors.size()] - anchors[i - 1]) / 6.0
		if i == 0 or i == anchors.size():
			handle = Vector2(0, -24)
		curve.add_point(anchors[i % anchors.size()], -handle, handle)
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
	for i in n:
		sides.append((points[(i + 1) % n] - points[i - 1]).normalized().rotated(PI / 2))


func title() -> String:
	return NAMES[index] + ("（反向）" if reversed else "")


func in_shortcut(s: float) -> bool:
	var u := fposmod(s, length_m)
	return u >= shortcut.start and u <= shortcut.end


func lateral_limits(s: float) -> Vector2:
	var base := WIDTH - 1.16
	var low := -base
	var high := base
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
	if not in_shortcut(s):
		return delta - delta.limit_length(WIDTH - 1.16)
	var axis := tangent(s).rotated(PI / 2)
	var offset := delta.dot(axis)
	var limits := lateral_limits(s)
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
