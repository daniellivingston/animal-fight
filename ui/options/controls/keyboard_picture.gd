class_name KeyboardPicture
extends DevicePicture
## A keyboard with the keys of one player in the colours of what they do, or those of
## two players in the colours of the players.

const _ROWS: Array[Array] = [
	[[KEY_ESCAPE, 1.0], KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9, KEY_0, KEY_MINUS, KEY_EQUAL, [KEY_BACKSPACE, 2.0]],
	[[KEY_TAB, 1.5], KEY_Q, KEY_W, KEY_E, KEY_R, KEY_T, KEY_Y, KEY_U, KEY_I, KEY_O, KEY_P, KEY_BRACKETLEFT, KEY_BRACKETRIGHT, [KEY_BACKSLASH, 1.5]],
	[[KEY_CAPSLOCK, 1.75], KEY_A, KEY_S, KEY_D, KEY_F, KEY_G, KEY_H, KEY_J, KEY_K, KEY_L, KEY_SEMICOLON, KEY_APOSTROPHE, [KEY_ENTER, 2.25]],
	[[KEY_SHIFT, 2.25], KEY_Z, KEY_X, KEY_C, KEY_V, KEY_B, KEY_N, KEY_M, KEY_COMMA, KEY_PERIOD, KEY_SLASH, [KEY_SHIFT, 2.75]],
	[[KEY_CTRL, 1.25], [KEY_META, 1.25], [KEY_ALT, 1.25], [KEY_SPACE, 6.25], [KEY_ALT, 1.25], [KEY_META, 1.25], [KEY_MENU, 1.25], [KEY_CTRL, 1.25]],
]
const _ARROWS: Dictionary[Key, Rect2] = {
	KEY_UP: Rect2(16.35, 3, 1, 1), KEY_LEFT: Rect2(15.35, 4, 1, 1), KEY_DOWN: Rect2(16.35, 4, 1, 1), KEY_RIGHT: Rect2(17.35, 4, 1, 1),
}
const _KEYPAD: Dictionary[Key, Rect2] = {
	KEY_NUMLOCK: Rect2(18.7, 0, 1, 1), KEY_KP_DIVIDE: Rect2(19.7, 0, 1, 1), KEY_KP_MULTIPLY: Rect2(20.7, 0, 1, 1), KEY_KP_SUBTRACT: Rect2(21.7, 0, 1, 1),
	KEY_KP_7: Rect2(18.7, 1, 1, 1), KEY_KP_8: Rect2(19.7, 1, 1, 1), KEY_KP_9: Rect2(20.7, 1, 1, 1), KEY_KP_ADD: Rect2(21.7, 1, 1, 2),
	KEY_KP_4: Rect2(18.7, 2, 1, 1), KEY_KP_5: Rect2(19.7, 2, 1, 1), KEY_KP_6: Rect2(20.7, 2, 1, 1),
	KEY_KP_1: Rect2(18.7, 3, 1, 1), KEY_KP_2: Rect2(19.7, 3, 1, 1), KEY_KP_3: Rect2(20.7, 3, 1, 1), KEY_KP_ENTER: Rect2(21.7, 3, 1, 2),
	KEY_KP_0: Rect2(18.7, 4, 2, 1), KEY_KP_PERIOD: Rect2(20.7, 4, 1, 1),
}
const _DIRECTIONS: Array[Vector2] = [Vector2.UP, Vector2.LEFT, Vector2.DOWN, Vector2.RIGHT]
const _WIDTH := 18.35
const _WIDTH_WITH_KEYPAD := 22.7
## Below this size of a key, there's no room for words.
const _SMALL := 42.0

class KeyCap:
	var code: Key
	var location: KeyLocation
	## In key widths.
	var place: Rect2
	var text: String
	## What it does, or empty, and for whom.
	var what := &""
	var player := 0
	## Which way it goes, for the keys that move.
	var direction := Vector2.ZERO

var _keys: Array[KeyCap] = []
var _two := false
# Of a key, and where the first one is.
var _unit := 50.0
var _origin := Vector2.ZERO


## Shows the keys of whoever plays alone with [param layout], or of [param two] people.
func show_layout(layout: KeyboardLayout.Layout, two: bool) -> void:
	_two = two
	_keys.clear()
	for y in _ROWS.size():
		var x := 0.0
		for entry: Variant in _ROWS[y]:
			var code: Key = entry[0] if entry is Array else entry
			var width: float = entry[1] if entry is Array else 1.0
			_add_key(code, Rect2(x, y, width, 1.0), KEY_LOCATION_UNSPECIFIED if code != KEY_SHIFT else KEY_LOCATION_LEFT if x == 0.0 else KEY_LOCATION_RIGHT)
			x += width
	for code in _ARROWS:
		_add_key(code, _ARROWS[code])
	if two:
		for code in _KEYPAD:
			_add_key(code, _KEYPAD[code])
	for slot in ([1, 2] if two else [1]):
		var by := PlayerActions.new(slot)
		for what in ControlGuide.NAMES:
			var actions := ControlGuide.actions(what, by)
			for i in actions.size():
				for event in KeyboardLayout.keys(actions[i], KeyboardLayout.Layout.WASD if two else layout):
					_assign(event, what, slot, _DIRECTIONS[i] if what == ControlGuide.MOVE else Vector2.ZERO)


func _add_key(code: Key, place: Rect2, location: KeyLocation = KEY_LOCATION_UNSPECIFIED) -> void:
	var key := KeyCap.new()
	key.code = code
	key.place = place
	key.location = location
	match code:
		KEY_ESCAPE: key.text = "Esc"
		KEY_META, KEY_MENU, KEY_NUMLOCK, KEY_KP_ENTER, KEY_BACKSPACE, KEY_CAPSLOCK, KEY_TAB, KEY_CTRL, KEY_ALT: key.text = ""
		_: key.text = ControlNames.short_name(code)
	_keys.append(key)


func _assign(event: InputEventKey, what: StringName, slot: int, direction: Vector2) -> void:
	for key in _keys:
		if key.code == event.physical_keycode and (key.location == event.location or event.location == KEY_LOCATION_UNSPECIFIED):
			key.what = what
			# Pause is everybody's.
			key.player = 0 if what == ControlGuide.PAUSE else slot
			key.direction = direction


func _find(point: Vector2) -> StringName:
	for key in _keys:
		if Rect2(_origin + key.place.position * _unit, key.place.size * _unit).has_point(point):
			return key.what
	return &""


func _draw() -> void:
	var extent := Vector2(_WIDTH_WITH_KEYPAD if _two else _WIDTH, 5.0)
	_unit = floorf(minf((size.x - 24.0) / (extent.x + 0.5), (size.y - 16.0) / (extent.y + 0.6)))
	_origin = ((size - extent * _unit) * 0.5).round()
	var board := Rect2(_origin, extent * _unit).grow(_unit * 0.24)
	var body := Look.box(Color(0.205, 0.157, 0.122), roundi(_unit * 0.3))
	body.border_color = Color(0.1, 0.075, 0.058)
	body.border_width_bottom = roundi(_unit * 0.13)
	draw_style_box(body, board.grow_side(SIDE_BOTTOM, _unit * 0.13))
	for key in _keys:
		_draw_key(key)


func _draw_key(key: KeyCap) -> void:
	var used := not key.what.is_empty()
	var color := _DARK
	if used:
		color = _fade(Look.PLAYERS[key.player - 1], key.what) if _two and key.player > 0 else _color(key.what)
	var bright := used and (shown.is_empty() or shown == key.what)
	var down := _press() if used and shown == key.what and key.direction == Vector2.ZERO else 0.0
	if key.direction != Vector2.ZERO and shown == key.what:
		# One after the other.
		down = _press() if int(_time / 1.1) % 4 == _DIRECTIONS.find(key.direction) else 0.0
	if Input.is_physical_key_pressed(key.code) and key.location == KEY_LOCATION_UNSPECIFIED:
		down = 1.0
		color = color.lightened(0.25)
	var depth := _unit * 0.11
	var place := Rect2(_origin + key.place.position * _unit, key.place.size * _unit).grow(-_unit * 0.035)
	var radius := maxi(roundi(_unit * 0.17), 3)
	draw_style_box(Look.box(color.darkened(0.42), radius), place)
	var top := Rect2(place.position + Vector2(0.0, down * depth * 0.8), place.size - Vector2(0.0, depth))
	draw_style_box(Look.box(color.lightened(0.12 * down), radius), top)
	var ink := Look.INK if bright else Color(Look.SAND, 0.6 if used else 0.34)
	var middle := top.get_center()
	if key.code in _ARROWS:
		var direction := _DIRECTIONS[[KEY_UP, KEY_LEFT, KEY_DOWN, KEY_RIGHT].find(key.code)]
		_arrow(middle, direction, _unit * 0.19, ink)
		return
	var small := _unit < _SMALL
	var letter := roundi(_unit * (0.4 if small or not used else 0.36))
	if key.text.length() > 1:
		letter = roundi(_unit * 0.27)
	if not used or small:
		_write(key.text, middle, letter, ink)
	elif key.direction != Vector2.ZERO:
		_write(key.text, middle - Vector2(0.0, _unit * 0.13), letter, ink)
		_arrow(middle + Vector2(0.0, _unit * 0.23), key.direction, _unit * 0.1, Color(ink, ink.a * 0.75))
	else:
		_write(key.text, middle - Vector2(0.0, _unit * 0.15), letter, ink)
		_write(ControlGuide.NAMES[key.what], middle + Vector2(0.0, _unit * 0.21), roundi(_unit * 0.245), ink)
