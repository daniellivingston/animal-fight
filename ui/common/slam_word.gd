class_name SlamWord
extends Control
## One line of large, leaning letters, like the logo's. It hits the screen when it's
## told to, and shrinks to fit its width.

## It has hit the screen.
signal hit

const _TIME := 0.15
const _OUTLINE := 0.21

var text := "":
	set(value):
		text = value
		_refit()
var points := 78:
	set(value):
		points = value
		_refit()
var centered := false:
	set(value):
		centered = value
		queue_redraw()
var color := Look.CREAM

var _pixels := 78
var _zoom := 1.0
var _from := Vector2.ZERO
var _flash := 0.0
var _tween: Tween


func _init(p_points: int, p_color := Look.CREAM) -> void:
	points = p_points
	color = p_color
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(_refit)


func _get_minimum_size() -> Vector2:
	return Vector2(0.0, _pixels * 1.12)


## Flies in from [param from], in pixels, after [param wait] seconds.
func slam(wait: float = 0.0, from := Vector2.ZERO) -> void:
	_stop()
	visible = true
	modulate.a = 0.0
	_from = from
	_tween = create_tween()
	_tween.tween_interval(maxf(wait, 0.001))
	_tween.tween_method(_fly, 0.0, 1.0, _TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tween.tween_callback(hit.emit)
	_tween.tween_method(_glow, 1.0, 0.0, 0.3)


## Is simply there, without [signal hit].
func settle() -> void:
	_stop()
	visible = true
	_fly(1.0)
	_glow(0.0)


func _stop() -> void:
	if _tween:
		_tween.kill()
	_glow(0.0)


func _fly(t: float) -> void:
	modulate.a = minf(t * 1.6, 1.0)
	_zoom = lerpf(2.6, 1.0, t)
	queue_redraw()


func _glow(strength: float) -> void:
	_flash = strength
	queue_redraw()


func _refit() -> void:
	var fits := points
	if size.x > 1.0 and not text.is_empty():
		# The outline and the lean need room too.
		var wide := Look.FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x + points * (Look.LEAN + _OUTLINE)
		fits = mini(points, floori(points * size.x / wide))
	if fits != _pixels:
		_pixels = maxi(fits, 8)
		update_minimum_size()
	queue_redraw()


func _draw() -> void:
	if text.is_empty():
		return
	var font := Look.FONT
	var span := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, _pixels).x
	var middle := Vector2(size.x * 0.5 if centered else span * 0.5 + _pixels * 0.08, size.y * 0.5)
	var at := Vector2(-span * 0.5, (font.get_ascent(_pixels) - font.get_descent(_pixels)) * 0.5)
	draw_set_transform_matrix(Transform2D(Vector2(_zoom, 0.0), Vector2(-Look.LEAN, 1.0) * _zoom, middle + _from * (_zoom - 1.0) / 1.6))
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, _pixels, roundi(_pixels * _OUTLINE), Look.INK)
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, _pixels, color.lerp(Color.WHITE, _flash))
