class_name StatBar
extends Control
## One of a fighter's strengths (see [FighterRating]) as a bar of ten slanted pieces,
## which fill up when somebody else is shown.

const _PIECES := 10
const _GAP := 3.0
const _TALL := 13.0
const _EMPTY := Color(1.0, 0.92, 0.8, 0.14)
## Even the weakest have something to show.
const _LEAST := 0.1

## Fills from right to left, with its name on the right.
var mirrored := false
## Lean of the pieces: 0 where the bar itself is drawn leaning.
var lean := Look.LEAN
## Width of the name beside the bar.
var name_width := 74.0

var _title := ""
var _color := Look.AMBER
var _value := 0.0
var _tween: Tween


func _init(title: String) -> void:
	_title = title
	custom_minimum_size.y = 22.0
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Moves to [param share] (0 to 1), painted in [param color], after [param delay] seconds.
func show_value(share: float, color: Color, delay: float = 0.0) -> void:
	_color = color
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_interval(delay)
	_tween.tween_method(_set_value, _value, filled(share), 0.32).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


## How much of the bar [param share] fills.
static func filled(share: float) -> float:
	return lerpf(_LEAST, 1.0, share)


func _set_value(value: float) -> void:
	_value = value
	queue_redraw()


func _draw() -> void:
	var middle := size.y * 0.5
	var align := HORIZONTAL_ALIGNMENT_RIGHT if mirrored else HORIZONTAL_ALIGNMENT_LEFT
	draw_string(Look.FONT, Vector2(size.x - name_width if mirrored else 0.0, middle + 6.5), _title, align, name_width, 18, Look.SAND)
	var room := size.x - name_width - 10.0
	var wide := (room - _GAP * (_PIECES - 1)) / _PIECES
	for i in _PIECES:
		var at := i * (wide + _GAP)
		_draw_piece(at, wide, middle, _EMPTY)
		var full := clampf(_value * _PIECES - i, 0.0, 1.0)
		# Less than this looks like a stray line.
		if full > 0.15:
			_draw_piece(at, wide * full, middle, _color.lerp(_color.lightened(0.35), float(i) / _PIECES))


## [param at] counts from the end where the name is.
func _draw_piece(at: float, wide: float, middle: float, color: Color) -> void:
	var piece := Look.slanted(color, 2, lean)
	var x := size.x - name_width - 10.0 - at - wide if mirrored else name_width + 10.0 + at
	draw_style_box(piece, Rect2(x, middle - _TALL * 0.5, wide, _TALL))
