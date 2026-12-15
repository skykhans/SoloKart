extends RefCounted

# Track coordinates are (world x, world z). Positive angles turn right.
const WIDTH := 9.0
const ANCHORS := [Vector2(0,0),Vector2(0,-85),Vector2(22,-145),Vector2(95,-175),
	Vector2(171,-142),Vector2(210,-85),Vector2(285,-72),Vector2(335,-25),
	Vector2(300,37),Vector2(217,44),Vector2(174,80),Vector2(193,130),
	Vector2(265,154),Vector2(279,210),Vector2(230,248),Vector2(130,235),
	Vector2(66,190),Vector2(7,125),Vector2(0,65)]
var points := PackedVector2Array()
var sides := PackedVector2Array()
var length_m := 0.0
var step := 0.0

func _init():
	var curve := Curve2D.new()
	for i in ANCHORS.size()+1:
		var handle: Vector2 = (ANCHORS[(i+1)%ANCHORS.size()] - ANCHORS[i-1])/6.0
		if i == 0 or i == ANCHORS.size(): handle = Vector2(0,-24)
		curve.add_point(ANCHORS[i%ANCHORS.size()],-handle,handle)
	curve.bake_interval = 0.5
	length_m = curve.get_baked_length()
	var count := roundi(length_m/16)*8
	step = length_m/count
	for i in count:
		points.append(curve.sample_baked(i*step))
	for i in count:
		sides.append((points[(i+1)%count]-points[i-1]).normalized().rotated(PI/2))

func sample_at(s: float, offset:=0.0) -> Vector2:
	var k := fposmod(s,length_m)/step
	var i := floori(k)%points.size()
	var j := (i+1)%points.size()
	return (points[i]+sides[i]*offset).lerp(points[j]+sides[j]*offset,k-floor(k))

func tangent(s: float) -> Vector2:
	return (sample_at(s+2)-sample_at(s-2)).normalized()

# Track the unwrapped distance, including reversing through the finish.
func project(p: Vector2, previous: float) -> float:
	var nearest := INF
	var result := previous
	var base := floori(previous/step)
	for k in range(base-3,base+4):
		var i := posmod(k,points.size())
		var a := points[i]
		var v := points[(i+1)%points.size()]-a
		var t := clampf((p-a).dot(v)/v.length_squared(),0,1)
		var d := p.distance_squared_to(a+v*t)
		if d < nearest:
			nearest = d
			result = (k+t)*step
	return result
