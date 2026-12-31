class_name ControlNames
## What keys and gamepad buttons are called. Keys are named by what this keyboard has
## printed on them, buttons by the brand of the gamepad.

enum Brand { XBOX, PLAYSTATION, NINTENDO }

## By [enum Brand].
const _PAD_BUTTONS: Dictionary[int, Array] = {
	JOY_BUTTON_A: ["A", "Cross", "B"], JOY_BUTTON_B: ["B", "Circle", "A"], JOY_BUTTON_X: ["X", "Square", "Y"], JOY_BUTTON_Y: ["Y", "Triangle", "X"],
	JOY_BUTTON_LEFT_SHOULDER: ["LB", "L1", "L"], JOY_BUTTON_RIGHT_SHOULDER: ["RB", "R1", "R"],
	JOY_BUTTON_DPAD_UP: ["D-pad", "D-pad", "D-pad"], JOY_BUTTON_DPAD_DOWN: ["D-pad", "D-pad", "D-pad"],
	JOY_BUTTON_DPAD_LEFT: ["D-pad", "D-pad", "D-pad"], JOY_BUTTON_DPAD_RIGHT: ["D-pad", "D-pad", "D-pad"],
}
const _PAD_AXES: Dictionary[int, Array] = {
	JOY_AXIS_LEFT_X: ["Left stick", "Left stick", "Left stick"], JOY_AXIS_LEFT_Y: ["Left stick", "Left stick", "Left stick"],
	JOY_AXIS_RIGHT_X: ["Right stick", "Right stick", "Right stick"], JOY_AXIS_RIGHT_Y: ["Right stick", "Right stick", "Right stick"],
	JOY_AXIS_TRIGGER_LEFT: ["LT", "L2", "ZL"], JOY_AXIS_TRIGGER_RIGHT: ["RT", "R2", "ZR"],
}
const _ARROWS: Array[Key] = [KEY_UP, KEY_LEFT, KEY_DOWN, KEY_RIGHT]


## The keys of [param actions] as they are now, for a sentence.
static func keys(actions: Array[StringName]) -> String:
	var events: Array[InputEventKey] = []
	for action in actions:
		for event in InputMap.action_get_events(action):
			if event is InputEventKey:
				events.append(event)
	return " or ".join(chips(events))


## The names of [param events], one each, but the arrow keys together. [param grouped]:
## four letters are one name as well.
static func chips(events: Array[InputEventKey], grouped: bool = false) -> PackedStringArray:
	var names := PackedStringArray()
	for event in events:
		if event.physical_keycode in _ARROWS:
			if not "Arrows" in names:
				names.append("Arrows")
			continue
		var name := short_name(event.physical_keycode)
		names.append("Num " + name if _is_keypad(event.physical_keycode) else name)
	if grouped and names.size() == 4:
		return ["".join(names)]
	return names


## What's printed on a key.
static func short_name(code: Key) -> String:
	if _is_keypad(code):
		match code:
			KEY_KP_ADD: return "+"
			KEY_KP_SUBTRACT: return "-"
			KEY_KP_MULTIPLY: return "*"
			KEY_KP_DIVIDE: return "/"
			KEY_KP_PERIOD: return "."
		return str(code - KEY_KP_0)
	if code < KEY_SPECIAL and DisplayServer.get_name() != "headless" and not OS.has_feature("web") and not OS.has_feature("mobile"):
		var printed := DisplayServer.keyboard_get_keycode_from_physical(code)
		if printed > KEY_SPACE and printed < KEY_SPECIAL:
			code = printed
	return char(code) if code > KEY_SPACE and code < KEY_SPECIAL else OS.get_keycode_string(code)


## The buttons and sticks of [param actions] on a gamepad.
static func pad_chips(actions: Array[StringName]) -> PackedStringArray:
	var names := PackedStringArray()
	for wants_axis: bool in [true, false]:
		for action in actions:
			for event in InputMap.action_get_events(action):
				var name := ""
				if wants_axis and event is InputEventJoypadMotion:
					name = axis_name((event as InputEventJoypadMotion).axis)
				elif not wants_axis and event is InputEventJoypadButton:
					name = button_name((event as InputEventJoypadButton).button_index)
				if not name.is_empty() and not name in names:
					names.append(name)
	return names


static func button_name(button: int) -> String:
	return _PAD_BUTTONS[button][brand()] if button in _PAD_BUTTONS else ""


static func axis_name(axis: int) -> String:
	return _PAD_AXES[axis][brand()] if axis in _PAD_AXES else ""


## Whose gamepad is plugged in. Without one, it's an Xbox gamepad.
static func brand() -> Brand:
	var pads := Input.get_connected_joypads()
	if pads.is_empty():
		return Brand.XBOX
	var name := Input.get_joy_name(pads[0]).to_lower()
	for word: String in ["playstation", "ps3", "ps4", "ps5", "dualshock", "dualsense", "sony"]:
		if word in name:
			return Brand.PLAYSTATION
	for word: String in ["nintendo", "switch", "joy-con"]:
		if word in name:
			return Brand.NINTENDO
	return Brand.XBOX


static func _is_keypad(code: Key) -> bool:
	return code >= KEY_KP_MULTIPLY and code <= KEY_KP_9
