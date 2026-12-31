class_name MenuInput
extends RefCounted
## Turns the fighting controls into menu controls, so nobody has to change
## hands: a player's stick moves (repeating while it's held), attack chooses,
## special goes back. While only one person plays, the arrow keys, Enter, Escape
## and every gamepad belong to them too.

const _DELAY := 0.36
const _REPEAT := 0.11
const _TILT := 0.5
const _MENU_ACTIONS: Array[StringName] = [&"ui_left", &"ui_right", &"ui_up", &"ui_down", &"ui_accept", &"ui_cancel", &"ui_select"]
const _KEYS_THAT_DONT_COUNT: Array[Key] = [KEY_ESCAPE, KEY_SHIFT, KEY_CTRL, KEY_ALT, KEY_META, KEY_CAPSLOCK, KEY_NUMLOCK, KEY_PRINT,
		KEY_VOLUMEUP, KEY_VOLUMEDOWN, KEY_VOLUMEMUTE]

enum Press { NONE, CHOOSE, BACK }

var _actions: PlayerActions
## Whether this player also gets the general menu actions.
var _alone := true
var _direction := Vector2i.ZERO
var _wait := 0.0


func _init(slot: int) -> void:
	_actions = PlayerActions.new(slot)


## Forgets what's held. [param alone]: nobody else is choosing.
func reset(alone: bool) -> void:
	_alone = alone
	_direction = read_direction()
	_wait = INF


## The direction to move in this frame, y down, or zero.
func poll(delta: float) -> Vector2i:
	var direction := read_direction()
	if direction != _direction:
		_direction = direction
		_wait = _DELAY
		return direction
	_wait -= delta
	if direction == Vector2i.ZERO or _wait > 0.0:
		return Vector2i.ZERO
	_wait = _REPEAT
	return direction


func read_direction() -> Vector2i:
	var stick := _actions.read_stick()
	if _alone:
		stick += Input.get_vector(&"ui_left", &"ui_right", &"ui_down", &"ui_up")
	if stick.length() < _TILT:
		return Vector2i.ZERO
	if absf(stick.x) >= absf(stick.y):
		return Vector2i(int(signf(stick.x)), 0)
	return Vector2i(0, -int(signf(stick.y)))


## What [param event] means to this player.
func press(event: InputEvent) -> Press:
	if event.is_action_pressed(_actions.attack) or event.is_action_pressed(_actions.jump) \
			or _alone and event.is_action_pressed(&"ui_accept"):
		return Press.CHOOSE
	if event.is_action_pressed(_actions.special) or _alone and event.is_action_pressed(&"ui_cancel"):
		return Press.BACK
	return Press.NONE


## Whether [param event] is one of the menu's or a player's controls, which the GUI
## must not handle once more by itself.
static func is_control(event: InputEvent) -> bool:
	if event is InputEventMouse or event is InputEventScreenTouch or event is InputEventScreenDrag:
		return false
	for action in _MENU_ACTIONS:
		if event.is_action(action):
			return true
	for slot in [1, 2]:
		for action in PlayerActions.new(slot).all():
			if event.is_action(action):
				return true
	return false


## Whether [param event] is somebody pressing a button, a key or the screen: any of them.
static func is_press(event: InputEvent) -> bool:
	# A touch also arrives as a click made from it.
	if event.device == InputEvent.DEVICE_ID_EMULATION or not event.is_pressed() or event.is_echo():
		return false
	if event is InputEventKey:
		var key := (event as InputEventKey).physical_keycode
		return not key in _KEYS_THAT_DONT_COUNT and (key < KEY_F1 or key > KEY_F35)
	if event is InputEventMouseButton:
		return (event as InputEventMouseButton).button_index <= MOUSE_BUTTON_MIDDLE
	return event is InputEventJoypadButton or event is InputEventScreenTouch or event is InputEventAction
