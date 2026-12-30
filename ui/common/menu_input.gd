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
