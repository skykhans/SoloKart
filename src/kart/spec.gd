extends Resource

@export var title: String
@export var acceleration := 1.0
@export var steering := 1.0
@export var nose_width := 0.62
@export var wing_height := 1.12
@export var hub_color := "ffbd23"


func description() -> String:
	if acceleration != 1.0:
		return "低速加速提升 %d%%" % roundi((acceleration - 1) * 100)
	if steering != 1.0:
		return "普通转向提升 %d%%" % roundi((steering - 1) * 100)
	return "均衡操控"
