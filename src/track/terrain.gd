extends Resource

## Distance and elevation are metres. The ramp crest is snapped to a road vertex.
@export var towers: Array[Vector3] = []  # distance, lateral offset, storeys
@export var hills: Array[Vector3] = []  # start, length, rise
@export var crest := 0.0
@export var incline := 0.16
@export var ramp_length := 20.0
@export var pads := PackedFloat32Array()


func altitude(s: float, lip: float) -> float:
	var y := 0.0
	for hill in hills:
		var t := clampf((s - hill.x) / hill.y, 0, 1)
		y += hill.z * (1.0 - cos(TAU * t)) * 0.5
	if lip > 0:
		y += maxf(0, ramp_length - absf(s - lip)) * incline
	return y
