class_name StockRow
extends Control
## The lives a fighter has left, as a row of its own little heads. More than
## [constant _ROW] are one head and a number. A lost one tumbles out of the picture.

const _ROW := 4
const _SIZE := 27.0
## Seconds that a lost life takes to drop out of the row.
const _DROP := 0.7

var head: Texture2D
## The colour behind the heads.
var ground := Color.WHITE

var _left := -1
var _lost := _DROP


func _init() -> void:
	custom_minimum_size = Vector2((_SIZE + 1.0) * _ROW, _SIZE + 4.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


## [param left] is -1 when nobody counts lives.
func show_stocks(left: int) -> void:
	if left != _left:
		_lost = 0.0 if left >= 0 and left == _left - 1 and left < _ROW else _DROP
		_left = left
		visible = left >= 0
		queue_redraw()


func _process(delta: float) -> void:
	if _lost < _DROP:
		_lost += delta
		queue_redraw()


func _draw() -> void:
	for i in mini(_left, 1 if _left > _ROW else _ROW):
		_draw_head()
		draw_set_transform(Vector2((i + 1) * (_SIZE + 1.0), 0.0))
	if _lost < _DROP:
		var middle := Vector2(_left * (_SIZE + 1.0) + _SIZE * 0.5, 3.0 + _SIZE * 0.5)
		var fallen := Vector2(26.0 * _lost, -190.0 * _lost + 620.0 * _lost * _lost)
		var turn := 7.0 * _lost
		draw_set_transform(middle + fallen - (Vector2.ONE * _SIZE * 0.5 + Vector2(0.0, 3.0)).rotated(turn), turn)
		_draw_head()
	draw_set_transform(Vector2.ZERO)
	if _left > _ROW:
		draw_string(Look.FONT, Vector2(_SIZE + 5.0, 24.0), "× %d" % _left, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Look.CREAM)


func _draw_head() -> void:
	var at := Vector2(0.0, 3.0)
	draw_circle(at + Vector2.ONE * _SIZE * 0.5, _SIZE * 0.5 + 0.5, Look.INK, true, -1.0, true)
	draw_circle(at + Vector2.ONE * _SIZE * 0.5, _SIZE * 0.5 - 1.5, ground, true, -1.0, true)
	draw_texture_rect(head, Rect2(at + Vector2.ONE * 2.0, Vector2.ONE * (_SIZE - 4.0)), false)
