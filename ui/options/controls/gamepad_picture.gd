class_name GamepadPicture
extends DevicePicture
## A gamepad, with a line from each button to what it does. The buttons are called
## what they are on the gamepad that's plugged in.

## The right half of the body from the top: points, and the handles before and after them.
const _BODY: Array[Array] = [
	[Vector2(0, -96), Vector2.ZERO, Vector2(30, 0)],
	[Vector2(112, -108), Vector2(-34, 0), Vector2(58, 0)],
	[Vector2(208, -40), Vector2(-16, -42), Vector2(20, 54)],
	[Vector2(226, 128), Vector2(18, -50), Vector2(-14, 38)],
	[Vector2(158, 122), Vector2(20, 26), Vector2(-24, -32)],
	[Vector2(92, 74), Vector2(26, 0), Vector2(-30, 0)],
	[Vector2(0, 74), Vector2(30, 0), Vector2.ZERO],
]
const _LEFT_STICK := Vector2(-130, -42)
const _RIGHT_STICK := Vector2(64, 24)
const _DPAD := Vector2(-64, 24)
const _FACE := Vector2(130, -42)
const _FACES: Dictionary[int, Vector2] = {
	JOY_BUTTON_A: Vector2(0, 30), JOY_BUTTON_B: Vector2(30, 0), JOY_BUTTON_X: Vector2(-30, 0), JOY_BUTTON_Y: Vector2(0, -30),
}
const _FACE_RADIUS := 17.0
const _STICK_RADIUS := 33.0
const _SHOULDERS: Dictionary[int, Rect2] = {
	JOY_BUTTON_LEFT_SHOULDER: Rect2(-180, -137, 96, 40), JOY_BUTTON_RIGHT_SHOULDER: Rect2(84, -137, 96, 40),
}
const _TRIGGERS: Dictionary[int, Rect2] = {
	JOY_AXIS_TRIGGER_LEFT: Rect2(-164, -178, 62, 46), JOY_AXIS_TRIGGER_RIGHT: Rect2(102, -178, 62, 46),
}
const _START := Vector2(26, -56)
const _BACK := Vector2(-26, -56)
## From the top of the triggers to the bottom of the grips, and from side to side.
const _EXTENT := Vector2(470, 342)
const _MIDDLE_Y := -14.0
const _LABEL := Vector2(94, 32)

var _outline := PackedVector2Array()
var _buttons: Dictionary[int, StringName] = {}
var _axes: Dictionary[int, StringName] = {}
var _zoom := 1.0
var _origin := Vector2.ZERO
var _pad := 0


func _init() -> void:
	super()
	var curve := Curve2D.new()
	for point in _BODY:
		curve.add_point(point[0], point[1], point[2])
	var half := curve.tessellate(5, 3.0)
	_outline = half.duplicate()
	half.reverse()
	for point in half.slice(1, half.size() - 1):
		_outline.append(Vector2(-point.x, point.y))
	var by := PlayerActions.new(1)
	for what in ControlGuide.NAMES:
		for action in ControlGuide.actions(what, by):
			for event in InputMap.action_get_events(action):
				if event is InputEventJoypadButton:
					_buttons[(event as InputEventJoypadButton).button_index] = what
				elif event is InputEventJoypadMotion:
					_axes[(event as InputEventJoypadMotion).axis] = what


func _find(point: Vector2) -> StringName:
	var at := (point - _origin) / _zoom
	for button in _FACES:
		if at.distance_to(_FACE + _FACES[button]) < _FACE_RADIUS:
			return _buttons.get(button, &"")
	for button in _SHOULDERS:
		if _SHOULDERS[button].has_point(at):
			return _buttons.get(button, &"")
	for axis in _TRIGGERS:
		if _TRIGGERS[axis].has_point(at):
			return _axes.get(axis, &"")
	if at.distance_to(_LEFT_STICK) < _STICK_RADIUS or at.distance_to(_DPAD) < _STICK_RADIUS:
		return ControlGuide.MOVE
	if at.distance_to(_RIGHT_STICK) < _STICK_RADIUS:
		return _axes.get(JOY_AXIS_RIGHT_X, &"")
	return ControlGuide.PAUSE if at.distance_to(_START) < 14.0 else &""


func _draw() -> void:
	var pads := Input.get_connected_joypads()
	_pad = pads[0] if not pads.is_empty() else -1
	_zoom = minf((size.x - 2.0 * _LABEL.x - 30.0) / _EXTENT.x, (size.y - 14.0) / _EXTENT.y)
	_origin = Vector2(size.x * 0.5, size.y * 0.5 - _MIDDLE_Y * _zoom)
	draw_set_transform(_origin, 0.0, Vector2.ONE * _zoom)
	for axis in _TRIGGERS:
		_draw_shoulder(_TRIGGERS[axis], _axes.get(axis, &""), ControlNames.axis_name(axis), Input.get_joy_axis(_pad, axis) if _pad >= 0 else 0.0, 16)
	for button in _SHOULDERS:
		_draw_shoulder(_SHOULDERS[button], _buttons.get(button, &""), ControlNames.button_name(button), 1.0 if _is_down(button) else 0.0, 11)
	var shadow := PackedVector2Array()
	for point in _outline:
		shadow.append(point + Vector2(0.0, 7.0))
	draw_colored_polygon(shadow, Color(0.075, 0.056, 0.045))
	draw_colored_polygon(_outline, Color(0.29, 0.225, 0.175))
	var rim := _outline.duplicate()
	rim.append(rim[0])
	draw_polyline(rim, Color(0.42, 0.33, 0.255), 2.5, true)

	_draw_dpad()
	_draw_stick(_LEFT_STICK, [ControlGuide.MOVE, ControlGuide.WALK], JOY_AXIS_LEFT_X)
	_draw_stick(_RIGHT_STICK, [_axes.get(JOY_AXIS_RIGHT_X, &"")], JOY_AXIS_RIGHT_X)
	draw_circle(_FACE, 54.0, Color(0.235, 0.18, 0.14), true, -1.0, true)
	for button in _FACES:
		_draw_face(button)
	draw_circle(_BACK, 8.0, _DARK, true, -1.0, true)
	var start := _color(ControlGuide.PAUSE)
	draw_circle(_START, 9.0, start, true, -1.0, true)
	for y: float in [-3.5, 0.0, 3.5]:
		draw_line(_START + Vector2(-4.0, y), _START + Vector2(4.0, y), Look.INK, 1.6)
	draw_set_transform(Vector2.ZERO)
	_draw_labels()


func _draw_shoulder(place: Rect2, what: StringName, text: String, down: float, radius: int) -> void:
	var color := _color(what)
	if shown == what:
		down = maxf(down, _press())
	place.position.y += down * 5.0
	draw_style_box(Look.box(color.darkened(0.35), radius), Rect2(place.position + Vector2(0.0, 3.0), place.size))
	draw_style_box(Look.box(color.lightened(0.15 * down), radius), place)
	_write(text, Vector2(place.get_center().x, place.position.y + 13.0), 14, _ink(what))


func _draw_face(button: int) -> void:
	var what: StringName = _buttons.get(button, &"")
	var color := _color(what)
	var down := 1.0 if _is_down(button) else _press() if shown == what else 0.0
	var middle := _FACE + _FACES[button]
	draw_circle(middle + Vector2(0.0, 3.0), _FACE_RADIUS, color.darkened(0.42), true, -1.0, true)
	middle.y += down * 2.5
	draw_circle(middle, _FACE_RADIUS, color.lightened(0.15 * down), true, -1.0, true)
	var ink := _ink(what)
	if ControlNames.brand() != ControlNames.Brand.PLAYSTATION:
		_write(ControlNames.button_name(button), middle, 19, ink)
		return
	match button:
		JOY_BUTTON_A:
			for side: float in [-1.0, 1.0]:
				draw_line(middle + Vector2(-6.5 * side, -6.5), middle + Vector2(6.5 * side, 6.5), ink, 2.8, true)
		JOY_BUTTON_B:
			draw_circle(middle, 7.5, ink, false, 2.8, true)
		JOY_BUTTON_X:
			draw_rect(Rect2(middle - Vector2(6.5, 6.5), Vector2(13.0, 13.0)), ink, false, 2.8)
		JOY_BUTTON_Y:
			var top := middle + Vector2(0.0, -8.5)
			draw_polyline(PackedVector2Array([top, middle + Vector2(8.0, 5.5), middle + Vector2(-8.0, 5.5), top, middle + Vector2(8.0, 5.5)]), ink, 2.8, true)


func _draw_stick(middle: Vector2, does: Array[StringName], axis: JoyAxis) -> void:
	var what := shown if shown in does else does[0]
	var color := _color(what)
	var lean := Vector2.ZERO
	if _pad >= 0:
		lean = Vector2(Input.get_joy_axis(_pad, axis), Input.get_joy_axis(_pad, (axis + 1) as JoyAxis))
	if lean.length() < 0.2:
		lean = Vector2.ZERO
		if shown == ControlGuide.WALK and shown in does:
			lean = Vector2(sin(_time * 2.2) * 0.45, 0.0)
		elif shown in does:
			lean = Vector2.RIGHT.rotated(-PI * 0.5 * (int(_time / 1.1) % 4)) * _flick()
	draw_circle(middle, _STICK_RADIUS, Color(0.135, 0.103, 0.082), true, -1.0, true)
	draw_circle(middle, _STICK_RADIUS, Color(color, 0.55), false, 2.5, true)
	var top := middle + lean.limit_length() * 12.0
	draw_circle(top + Vector2(0.0, 3.0), 22.0, color.darkened(0.45), true, -1.0, true)
	draw_circle(top, 22.0, color, true, -1.0, true)
	draw_circle(top, 14.0, color.darkened(0.16), true, -1.0, true)


func _draw_dpad() -> void:
	var color := _color(ControlGuide.MOVE)
	for drop: float in [3.0, 0.0]:
		var paint := color.darkened(0.42) if drop > 0.0 else color
		for arm: Vector2 in [Vector2(62.0, 21.0), Vector2(21.0, 62.0)]:
			draw_style_box(Look.box(paint, 5), Rect2(_DPAD - arm * 0.5 + Vector2(0.0, drop), arm))
	var ways: Dictionary[int, Vector2] = {JOY_BUTTON_DPAD_UP: Vector2.UP, JOY_BUTTON_DPAD_DOWN: Vector2.DOWN, JOY_BUTTON_DPAD_LEFT: Vector2.LEFT, JOY_BUTTON_DPAD_RIGHT: Vector2.RIGHT}
	for button in ways:
		_arrow(_DPAD + ways[button] * 21.0, ways[button], 5.5, Look.AMBER if _is_down(button) else Color(_ink(ControlGuide.MOVE), 0.7))


## What each button does, at the sides where there's room.
func _draw_labels() -> void:
	var out := minf(size.x * 0.5 - _LABEL.x * 0.5 - 4.0, (_EXTENT.x * 0.5 + 75.0) * _zoom + _LABEL.x * 0.5)
	for side: int in [-1, 1]:
		var shoulder := JOY_BUTTON_LEFT_SHOULDER if side < 0 else JOY_BUTTON_RIGHT_SHOULDER
		var trigger := JOY_AXIS_TRIGGER_LEFT if side < 0 else JOY_AXIS_TRIGGER_RIGHT
		var above: StringName = _axes.get(trigger, &"")
		var below: StringName = _buttons.get(shoulder, &"")
		var trigger_edge := _TRIGGERS[trigger].get_center() + Vector2(31.0 * side, -7.0)
		var shoulder_edge := _SHOULDERS[shoulder].get_center() + Vector2(48.0 * side, -8.0)
		if above == below:
			_draw_label(above, Vector2(out * side, -144.0), [trigger_edge, shoulder_edge])
		else:
			_draw_label(above, Vector2(out * side, -162.0), [trigger_edge])
			_draw_label(below, Vector2(out * side, -116.0), [shoulder_edge])
	var stick := ControlGuide.WALK if shown == ControlGuide.WALK else ControlGuide.MOVE
	_draw_label(stick, Vector2(-out, -24.0), [_LEFT_STICK + Vector2(-_STICK_RADIUS, 0.0), _DPAD + Vector2(-31.0, 0.0)])
	_draw_label(_buttons.get(JOY_BUTTON_Y, &""), Vector2(out, -70.0), [_FACE + _FACES[JOY_BUTTON_Y] + Vector2(_FACE_RADIUS, 0.0)])
	_draw_label(_buttons.get(JOY_BUTTON_B, &""), Vector2(out, -24.0), [_FACE + _FACES[JOY_BUTTON_B] + Vector2(_FACE_RADIUS, 0.0)])
	_draw_label(_buttons.get(JOY_BUTTON_A, &""), Vector2(out, 22.0), [_FACE + _FACES[JOY_BUTTON_A] + Vector2(_FACE_RADIUS, 0.0)])
	_draw_label(_axes.get(JOY_AXIS_RIGHT_X, &""), Vector2(out, 68.0), [_RIGHT_STICK + Vector2(_STICK_RADIUS, 0.0)])
	var pause := _origin + Vector2(_START.x, -140.0) * _zoom
	draw_line(_origin + (_START + Vector2(0.0, -10.0)) * _zoom, pause + Vector2(0.0, 10.0), Color(_color(ControlGuide.PAUSE), 0.8), 2.0, true)
	_write(ControlGuide.NAMES[ControlGuide.PAUSE], pause, 17, _color(ControlGuide.PAUSE) if shown.is_empty() else Color(ControlGuide.COLORS[ControlGuide.PAUSE], 0.4))


## [param at]: across in pixels, down in the units of the drawing, like [param ends].
func _draw_label(what: StringName, at: Vector2, ends: Array[Vector2]) -> void:
	if what.is_empty():
		return
	var color := _color(what)
	var middle := _origin + Vector2(at.x, at.y * _zoom)
	var inner := middle - Vector2(signf(at.x) * _LABEL.x * 0.5, 0.0)
	for end in ends:
		var from := _origin + end * _zoom
		var bend := Vector2(inner.x - signf(at.x) * 18.0, inner.y)
		draw_polyline(PackedVector2Array([from, bend, inner]), Color(color, 0.85), 2.0, true)
		draw_circle(from, 3.5, color, true, -1.0, true)
	var style := Look.slanted(color, 7)
	var extent := Vector2(_LABEL.x, minf(_LABEL.y, 38.0 * _zoom))
	draw_style_box(style, Rect2(middle - extent * 0.5, extent).grow_individual(-3.0, 0.0, -3.0, 0.0))
	_write(ControlGuide.NAMES[what], middle, 18 if _zoom > 0.8 else 17, _ink(what))


func _ink(what: StringName) -> Color:
	return Look.INK if shown.is_empty() or shown == what else Color(Look.SAND, 0.6)


func _is_down(button: int) -> bool:
	return _pad >= 0 and Input.is_joy_button_pressed(_pad, button as JoyButton)
