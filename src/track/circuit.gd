extends RefCounted

# Track coordinates are (world x, world z). Positive angles turn right.
const WIDTH := 9.0
const NAMES := ["风车谷", "落霞湾", "极光岭"]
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
	]
]
const PROFILES := [
	preload("res://src/track/valley.tres"),
	preload("res://src/track/bay.tres"),
	preload("res://src/track/ridge.tres")
]
var terrain: Resource
var lip := 0.0
var heights := PackedFloat32Array()
var index: int
var points := PackedVector2Array()
var sides := PackedVector2Array()
var length_m := 0.0
var step := 0.0


func _init(id := 0):
	index = id
	var anchors: Array = ROUTES[id]
	var curve := Curve2D.new()
	for i in anchors.size() + 1:
		var handle: Vector2 = (anchors[(i + 1) % anchors.size()] - anchors[i - 1]) / 6.0
		if i == 0 or i == anchors.size():
			handle = Vector2(0, -24)
		curve.add_point(anchors[i % anchors.size()], -handle, handle)
	curve.bake_interval = 0.5
	length_m = curve.get_baked_length()
	var count := roundi(length_m / 16) * 8
	step = length_m / count
	for i in count:
		points.append(curve.sample_baked(i * step))
	terrain = PROFILES[id]
	lip = roundf(terrain.crest / step) * step
	for i in count:
		heights.append(terrain.altitude(i * step, lip))
	for i in count:
		sides.append((points[(i + 1) % count] - points[i - 1]).normalized().rotated(PI / 2))


func sample_at(s: float, offset := 0.0) -> Vector2:
	var k := fposmod(s, length_m) / step
	var i := floori(k) % points.size()
	var j := (i + 1) % points.size()
	return (points[i] + sides[i] * offset).lerp(points[j] + sides[j] * offset, k - floor(k))


func tangent(s: float) -> Vector2:
	return (sample_at(s + 2) - sample_at(s - 2)).normalized()


# Track the unwrapped distance, including reversing through the finish.
func project(p: Vector2, previous: float) -> float:
	var nearest := INF
	var result := previous
	var base := floori(previous / step)
	for k in range(base - 3, base + 4):
		var i := posmod(k, points.size())
		var a := points[i]
		var v := points[(i + 1) % points.size()] - a
		var t := clampf((p - a).dot(v) / v.length_squared(), 0, 1)
		var d := p.distance_squared_to(a + v * t)
		if d < nearest:
			nearest = d
			result = (k + t) * step
	return result


func height(s: float) -> float:
	var u := fposmod(s, length_m) / step
	var i := floori(u) % heights.size()
	return lerpf(heights[i], heights[(i + 1) % heights.size()], u - floorf(u))


func grade(s: float) -> float:
	return (height(s + 1) - height(s - 1)) * 0.5


func crossed(previous: float, current: float, marker: float) -> bool:
	return floori((current - marker) / length_m) > floori((previous - marker) / length_m)
