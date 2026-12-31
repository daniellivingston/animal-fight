class_name ControlNames
## What the keys and gamepad buttons of an action are called, read from the Input
## Map, so the page about the controls is never out of date. Keys are named by what
## this keyboard has printed on them.

const _PAD_BUTTONS: Dictionary[int, String] = {
	JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y", JOY_BUTTON_BACK: "Back", JOY_BUTTON_START: "Start",
	JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB",
	JOY_BUTTON_DPAD_UP: "d-pad", JOY_BUTTON_DPAD_DOWN: "d-pad", JOY_BUTTON_DPAD_LEFT: "d-pad", JOY_BUTTON_DPAD_RIGHT: "d-pad",
}
const _PAD_AXES: Dictionary[int, String] = {
	JOY_AXIS_LEFT_X: "left stick", JOY_AXIS_LEFT_Y: "left stick", JOY_AXIS_RIGHT_X: "right stick", JOY_AXIS_RIGHT_Y: "right stick",
	JOY_AXIS_TRIGGER_LEFT: "LT", JOY_AXIS_TRIGGER_RIGHT: "RT",
}
const _ARROWS: Array[Key] = [KEY_UP, KEY_LEFT, KEY_DOWN, KEY_RIGHT]


## The keys of [param actions], in their order: "W A S D", "Arrow keys", or
## ", or Num 4" with the keypad.
static func keys(actions: Array[StringName]) -> String:
	var names := PackedStringArray()
	var keypad := PackedStringArray()
	var arrows := 0
	for action in actions:
		for event in InputMap.action_get_events(action):
			var key := event as InputEventKey
			if not key:
				continue
			if key.physical_keycode >= KEY_KP_MULTIPLY and key.physical_keycode <= KEY_KP_9:
				keypad.append(_keypad_name(key.physical_keycode))
				continue
			if key.physical_keycode in _ARROWS:
				arrows += 1
			var name := _key_name(key)
			if not name in names:
				names.append(name)
	var text := "Arrow keys" if arrows == _ARROWS.size() else " ".join(names)
	return text if keypad.is_empty() else "%s or %s" % [text, " ".join(keypad)]


## The gamepad buttons and sticks of [param actions]: "Left stick, d-pad".
static func pad(actions: Array[StringName]) -> String:
	var names := PackedStringArray()
	for action in actions:
		for event in InputMap.action_get_events(action):
			var name := ""
			if event is InputEventJoypadButton:
				name = _PAD_BUTTONS.get((event as InputEventJoypadButton).button_index, "")
			elif event is InputEventJoypadMotion:
				name = _PAD_AXES.get((event as InputEventJoypadMotion).axis, "")
			if not name.is_empty() and not name in names:
				names.append(name)
	var text := ", ".join(names)
	return text.left(1).to_upper() + text.substr(1)


static func _keypad_name(code: Key) -> String:
	return "Num +" if code == KEY_KP_ADD else OS.get_keycode_string(code).replace("Kp", "Num")


static func _key_name(key: InputEventKey) -> String:
	var code := key.physical_keycode
	if code == KEY_SHIFT:
		return "Right Shift" if key.location == KEY_LOCATION_RIGHT else "Left Shift"
	if DisplayServer.get_name() != "headless" and not OS.has_feature("web") and not OS.has_feature("mobile"):
		var printed := DisplayServer.keyboard_get_keycode_from_physical(code)
		# Only for what's printed: some systems take a comma for the one on the keypad.
		if printed > KEY_SPACE and printed < KEY_SPECIAL:
			code = printed
	# Accented letters have long names, and the others none that are better.
	return char(code) if code > 127 and code < KEY_SPECIAL else OS.get_keycode_string(code)
