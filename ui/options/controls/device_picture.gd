class_name DevicePicture
extends Control
## A drawing of something to play with, whose buttons have the colours of what they
## do. One action at a time can be [member shown]: its buttons move, the others fade.

## The mouse is on a button for [param what], or on none.
signal pointed(what: StringName)

const _DARK := Color(0.31, 0.24, 0.187)
const _FADED := 0.22

## What to show, or empty for everything.
var shown := &"":
	set(value):
		if value != shown:
			shown = value
			_time = 0.0

var _time := 0.0
var _pointed := &""


func _init() -> void:
	clip_contents = true
	mouse_exited.connect(_point.bind(&""))


func _process(delta: float) -> void:
	if is_visible_in_tree():
		_time += delta
		queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouse:
		_point(_find((event as InputEventMouse).position))


func _point(what: StringName) -> void:
	if what != _pointed:
		_pointed = what
		pointed.emit(what)


## What the button at [param _at] does, or empty.
func _find(_at: Vector2) -> StringName:
	return &""


## The colour of something that does [param what].
func _color(what: StringName) -> Color:
	return _fade(ControlGuide.COLORS[what], what)


func _fade(color: Color, what: StringName) -> Color:
	return color if shown.is_empty() or shown == what else _DARK.lerp(color, _FADED)


## How far a button of the action that's shown is pressed, 0 to 1: a press about every second.
func _press() -> float:
	var t := fposmod(_time, 1.1)
	return smoothstep(0.0, 0.09, t) - smoothstep(0.3, 0.45, t)


## A thumb that flicks and comes back.
func _flick() -> float:
	var t := fposmod(_time, 1.1)
	return smoothstep(0.0, 0.07, t) - smoothstep(0.42, 0.62, t)


func _write(text: String, middle: Vector2, font_size: int, color: Color, outline: int = 0) -> void:
	var font := Look.FONT
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var at := middle + Vector2(-width * 0.5, (font.get_ascent(font_size) - font.get_descent(font_size)) * 0.5)
	if outline > 0:
		draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, outline, Look.INK)
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


## A triangle that points in [param direction], y down.
func _arrow(middle: Vector2, direction: Vector2, extent: float, color: Color) -> void:
	var side := direction.orthogonal() * extent
	draw_colored_polygon(PackedVector2Array([middle + direction * extent * 0.75, middle - direction * extent * 0.65 + side, middle - direction * extent * 0.65 - side]), color)
