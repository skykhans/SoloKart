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
const PAD_NAMES := {
	JOY_BUTTON_A: "A",
	JOY_BUTTON_B: "B",
	JOY_BUTTON_X: "X",
	JOY_BUTTON_Y: "Y",
	JOY_BUTTON_LEFT_SHOULDER: "LB",
	JOY_BUTTON_RIGHT_SHOULDER: "RB",
	JOY_BUTTON_LEFT_STICK: "LS",
	JOY_BUTTON_RIGHT_STICK: "RS"
}
const RESERVED := [KEY_ESCAPE, KEY_R, KEY_F1, KEY_F2, KEY_F11, KEY_M, KEY_ENTER, KEY_KP_ENTER]
var keys := DEFAULTS.duplicate()
var pad_buttons := PAD.duplicate()
var pad := false
var pad_device := 0
var waiting := -1


func configure(bindings: Array, joy_bindings: Array = PAD):
	keys = bindings.duplicate()
	pad_buttons = joy_bindings.duplicate()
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
		if pad_buttons[i] >= 0:
			var button := InputEventJoypadButton.new()
			button.button_index = pad_buttons[i]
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
	configure(keys, pad_buttons)
	return ""


static func pad_conflict(buttons: Array, index: int, btn: int) -> int:
	for i in range(4, buttons.size()):
		if i != index and buttons[i] == btn and not (i in [5, 6] and index in [5, 6]):
			return i
	return -1


static func valid_pad(buttons: Array) -> bool:
	if buttons.size() != PAD.size():
		return false
	for i in buttons.size():
		var btn = buttons[i]
		if btn is not int:
			return false
		if i < 4:
			if btn != -1:
				return false
		elif btn not in PAD_NAMES or btn == JOY_BUTTON_B:
			return false
	return true


func bind_pad(btn: int) -> String:
	if waiting < 4:
		return "油门、刹车与转向固定使用扳机和左摇杆"
	if not PAD_NAMES.has(btn) or btn == JOY_BUTTON_B:
		return "该手柄按键用于菜单或系统"
	var conflict := pad_conflict(pad_buttons, waiting, btn)
	if conflict >= 0:
		return "该按键已用于" + LABELS[conflict]
	pad_buttons[waiting] = btn
	waiting = -1
	configure(keys, pad_buttons)
	return ""


func pad_label(i: int) -> String:
	return BUTTONS[i] if i < 4 else PAD_NAMES[pad_buttons[i]]


func label(i: int) -> String:
	if pad:
		return pad_label(i)
	return OS.get_keycode_string(keys[i])


static func stick_turn(axis: float, sensitivity: int, deadzone: int) -> float:
	var threshold := deadzone * 0.01
	var travel := maxf(0, absf(axis) - threshold) / (1.0 - threshold)
	# Soften small corrections near the deadzone without delaying full countersteer.
	var response := pow(travel, 10.0 / sensitivity)
	return signf(axis) * response * lerpf(0.68, 1.0, smoothstep(0, 0.45, travel))


func steering(sensitivity: int, deadzone: int) -> float:
	var keyboard := Input.get_axis("left", "right")
	return keyboard if keyboard else stick_turn(Input.get_joy_axis(pad_device, JOY_AXIS_LEFT_X), sensitivity, deadzone)
