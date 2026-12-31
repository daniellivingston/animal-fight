class_name KeyboardLayout
## Which keys player 1 has. The Input Map holds the usual ones (WASD and the keys
## around J); the other layout is for whoever likes the arrow keys, with the attacks
## on the left in the same shape. Player 2 has the arrow keys as well, so it only
## counts while one person plays: see [method Match.refresh_keyboard].

enum Layout { WASD, ARROWS }

## Jump and walk stay on Space and Shift.
const _ARROWS: Dictionary[StringName, Key] = {
	&"p1_left": KEY_LEFT, &"p1_right": KEY_RIGHT, &"p1_up": KEY_UP, &"p1_down": KEY_DOWN,
	&"p1_attack": KEY_Z, &"p1_special": KEY_X, &"p1_shield": KEY_C, &"p1_grab": KEY_A, &"p1_smash": KEY_S,
}

static var _in_use := Layout.WASD


## Changes the keys in the Input Map. Gamepad buttons stay, and keys that are held are let go.
static func use(layout: Layout) -> void:
	if layout == _in_use:
		return
	_in_use = layout
	for action in _ARROWS:
		for event in InputMap.action_get_events(action):
			if event is InputEventKey:
				InputMap.action_erase_event(action, event)
		for key in keys(action, layout):
			InputMap.action_add_event(action, key)


## The keys of [param action] with [param layout], whether it's in use or not.
static func keys(action: StringName, layout: Layout) -> Array[InputEventKey]:
	var found: Array[InputEventKey] = []
	if layout == Layout.ARROWS and action in _ARROWS:
		var key := InputEventKey.new()
		key.device = -1
		key.physical_keycode = _ARROWS[action]
		found.append(key)
		return found
	var usual: Dictionary = ProjectSettings.get_setting("input/%s" % action)
	for event: InputEvent in usual["events"]:
		if event is InputEventKey:
			found.append(event)
	return found
