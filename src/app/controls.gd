extends RefCounted

const LABELS := ["油门", "刹车", "左转", "右转", "漂移", "氮气", "使用道具", "切换道具", "复位", "后视"]
const ACTIONS := [
	&"gas", &"brake", &"left", &"right", &"drift", &"boost", &"item", &"swap", &"reset", &"rear"
]
const DEFAULTS := [KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_SHIFT, KEY_CTRL, KEY_E, KEY_Q, KEY_SPACE, KEY_C]
const ALTERNATES := [KEY_W, KEY_S, KEY_A, KEY_D, 0, 0, 0, KEY_TAB, 0, 0]
const PAD := [
	-1,
	-1,
	-1,
	-1,
	JOY_BUTTON_A,
	JOY_BUTTON_RIGHT_SHOULDER,
	JOY_BUTTON_RIGHT_SHOULDER,
	JOY_BUTTON_X,
	JOY_BUTTON_Y,
	JOY_BUTTON_LEFT_SHOULDER
]
const BUTTONS := ["RT", "LT", "摇杆左", "摇杆右", "A", "RB", "RB", "X", "Y", "LB"]
const RESERVED := [KEY_ESCAPE, KEY_R, KEY_F1, KEY_F2, KEY_F11, KEY_M, KEY_ENTER, KEY_KP_ENTER]
var keys := DEFAULTS.duplicate()
var pad := false
var waiting := -1


func configure(bindings: Array):
	keys = bindings.duplicate()
	for i in ACTIONS.size():
		var action: StringName = ACTIONS[i]
		if InputMap.has_action(action):
			InputMap.action_erase_events(action)
		else:
			InputMap.add_action(action, 0.2)
		for code in [keys[i], ALTERNATES[i]]:
			if not code:
				continue
			var key := InputEventKey.new()
			key.keycode = code
			InputMap.action_add_event(action, key)
		if PAD[i] >= 0:
			var button := InputEventJoypadButton.new()
			button.button_index = PAD[i]
			InputMap.action_add_event(action, button)
		elif i < 2:
			var trigger := InputEventJoypadMotion.new()
			trigger.axis = JOY_AXIS_TRIGGER_RIGHT if i == 0 else JOY_AXIS_TRIGGER_LEFT
			trigger.axis_value = 1.0
			InputMap.action_add_event(action, trigger)


func bind(code: int) -> String:
	if code in RESERVED or not code:
		return "该键用于系统或菜单"
	for i in keys.size():
		if i != waiting and code in [keys[i], ALTERNATES[i]]:
			return "该键已用于" + LABELS[i]
	keys[waiting] = code
	waiting = -1
	configure(keys)
	return ""


func label(i: int) -> String:
	if pad:
		return BUTTONS[i]
	return OS.get_keycode_string(keys[i])


func steering(sensitivity: int) -> float:
	var stick := Input.get_joy_axis(0, JOY_AXIS_LEFT_X)
	if absf(stick) > 0.16:
		return clampf(signf(stick) * (absf(stick) - 0.16) / 0.84 * sensitivity * 0.1, -1, 1)
	return Input.get_axis("left", "right")
