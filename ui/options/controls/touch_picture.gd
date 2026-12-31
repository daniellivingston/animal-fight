class_name TouchPicture
extends DevicePicture
## A phone with the touch buttons where this player has them ([TouchControls]), and a
## thumb that shows what to do.

const _BUTTONS: Dictionary[StringName, StringName] = {
	&"Attack": ControlGuide.ATTACK, &"Special": ControlGuide.SPECIAL, &"Jump": ControlGuide.JUMP,
	&"Shield": ControlGuide.SHIELD, &"Grab": ControlGuide.GRAB, &"Pause": ControlGuide.PAUSE,
}
const _STICK_USERS: Array[StringName] = [ControlGuide.MOVE, ControlGuide.WALK, ControlGuide.SMASH]

var _controls: TouchControls
var _scene: Texture2D
var _screen := Rect2()
var _zoom := 1.0


func _init(controls: TouchControls, scene: Texture2D) -> void:
	super()
	_controls = controls
	_scene = scene


func _find(point: Vector2) -> StringName:
	var at := (point - _screen.position) / _zoom
	var places := _places()
	for button in _BUTTONS:
		var place := places[button]
		if at.distance_to(place.get_center()) < place.size.x * 0.5:
			return _BUTTONS[button]
	return ControlGuide.MOVE if places[&"Stick"].has_point(at) else &""


## An upright phone is drawn shorter than it is, without some of the empty middle, so
## the buttons are larger. This is how much is left out.
func _cut() -> float:
	var whole := _controls.extent()
	var highest := whole.y
	var places := _controls.places()
	for button in _BUTTONS:
		if button != &"Pause":
			highest = minf(highest, places[button].position.y)
	return clampf(whole.y - whole.x * 1.05, 0.0, maxf(highest - 110.0, 0.0))


func _places() -> Dictionary[StringName, Rect2]:
	var places := _controls.places()
	var cut := _cut()
	for button in _BUTTONS:
		if button != &"Pause":
			places[button].position.y -= cut
	var zone := places[&"Stick"]
	if cut > 0.0:
		zone = zone.grow_side(SIDE_TOP, 100.0)
	places[&"Stick"] = zone.grow_side(SIDE_BOTTOM, -cut)
	return places


func _draw() -> void:
	var cut := _cut()
	var whole := _controls.extent() - Vector2(0.0, cut)
	if whole.x <= 0.0 or whole.y <= 0.0:
		return
	var bezel := 13.0
	_zoom = minf((size.x - 60.0) / whole.x, (size.y - 2.0 * bezel - 10.0) / whole.y)
	_screen = Rect2((size - whole * _zoom) * 0.5, whole * _zoom)
	var phone := Look.box(Color(0.075, 0.056, 0.045), 30)
	phone.border_color = Color(0.4, 0.315, 0.245)
	phone.set_border_width_all(3)
	draw_style_box(phone, _screen.grow(bezel))
	_draw_scene()

	var places := _places()
	_draw_stick(places[&"Stick"], _controls.stick_middle() - Vector2(0.0, cut), _controls.stick_radius())
	for button in _BUTTONS:
		_draw_button(places[button], _BUTTONS[button])


## The stage behind the buttons, cut to the round corners of the screen.
func _draw_scene() -> void:
	var points := PackedVector2Array()
	var uvs := PackedVector2Array()
	var radius := 18.0
	var ratio := _scene.get_size().aspect() if _scene else 1.0
	var part := Vector2(minf(_screen.size.aspect() / ratio, 1.0), minf(ratio / _screen.size.aspect(), 1.0))
	for corner in 4:
		var side := Vector2(1.0 if corner in [0, 3] else -1.0, 1.0 if corner < 2 else -1.0)
		var middle := _screen.get_center() + side * (_screen.size * 0.5 - Vector2.ONE * radius)
		for step in 7:
			var point := middle + Vector2.from_angle(PI * 0.5 * (corner + step / 6.0)) * radius
			points.append(point)
			uvs.append(Vector2(0.5, 0.5) + ((point - _screen.position) / _screen.size - Vector2(0.5, 0.5)) * part)
	draw_colored_polygon(points, Color(0.5, 0.46, 0.43), uvs, _scene)


func _draw_button(place: Rect2, what: StringName) -> void:
	var middle := _screen.position + place.get_center() * _zoom
	var radius := place.size.x * 0.5 * _zoom
	var pressed := shown == what or shown == ControlGuide.SMASH and what == ControlGuide.ATTACK
	var lit := shown.is_empty() or pressed
	var down := (_flick() if shown == ControlGuide.SMASH else _press()) if pressed else 0.0
	var color := ControlGuide.COLORS[what]
	draw_circle(middle, radius * (1.0 - 0.07 * down), Color(color.lightened(0.2 * down), 0.92 if lit else 0.2), true, -1.0, true)
	draw_circle(middle, radius * (1.0 - 0.07 * down), Color(Look.CREAM, 0.8 if lit else 0.2), false, 2.0, true)
	var text: String = "II" if what == ControlGuide.PAUSE else ControlGuide.NAMES[what]
	_write(text, middle, clampi(roundi(radius * 0.52), 11, 22), Color(Look.INK if lit else Look.CREAM, 1.0 if lit else 0.35))
	if pressed:
		_draw_thumb(middle + Vector2(radius * 0.35, radius * 0.5), down)


func _draw_stick(area: Rect2, rest: Vector2, radius: float) -> void:
	var lit := shown.is_empty() or shown in _STICK_USERS
	var color := ControlGuide.COLORS[shown if shown in _STICK_USERS else ControlGuide.MOVE]
	var zone := Rect2(_screen.position + area.position * _zoom, area.size * _zoom).grow(-8.0)
	var style := Look.box(Color(color, 0.1 if lit else 0.03), 14)
	style.border_color = Color(color, 0.4 if lit else 0.12)
	style.set_border_width_all(2)
	draw_style_box(style, zone)
	var lines: Array[String] = ["Anywhere here"]
	if zone.size.x < 130.0:
		lines = ["Anywhere", "here"]
	for i in lines.size():
		_write(lines[i], Vector2(zone.get_center().x, zone.position.y + 18.0 + 18.0 * i), 15, Color(Look.CREAM, 0.95 if lit else 0.25), 5)
	var middle := _screen.position + rest * _zoom
	var reach := radius * _zoom
	var lean := Vector2.ZERO
	if shown == ControlGuide.WALK:
		lean = Vector2(sin(_time * 2.2) * 0.45, 0.0)
	elif shown == ControlGuide.SMASH:
		lean = Vector2.RIGHT * _flick()
	elif shown == ControlGuide.MOVE:
		lean = Vector2.RIGHT.rotated(-PI * 0.5 * (int(_time / 1.1) % 4)) * _flick()
	draw_circle(middle, reach, Color(color, 0.25 if lit else 0.08), true, -1.0, true)
	draw_circle(middle, reach, Color(color, 0.9 if lit else 0.2), false, 2.5, true)
	if shown.is_empty():
		for way: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
			_arrow(middle + way * reach * 0.74, way, reach * 0.11, Color(Look.CREAM, 0.9))
	elif lean != Vector2.ZERO:
		draw_line(middle, middle + lean * reach, Color(color, 0.7), reach * 0.3, true)
	draw_circle(middle + lean * reach, reach * 0.45, Color(color, 0.95 if lit else 0.2), true, -1.0, true)
	if shown in _STICK_USERS:
		_draw_thumb(middle + lean * reach, 1.0)


func _draw_thumb(at: Vector2, down: float) -> void:
	var radius := 17.0 - 4.0 * down
	draw_circle(at, radius, Color(1.0, 1.0, 1.0, 0.4 + 0.3 * down), true, -1.0, true)
	draw_circle(at, radius + 6.0 * down, Color(1.0, 1.0, 1.0, 0.75), false, 2.0, true)
