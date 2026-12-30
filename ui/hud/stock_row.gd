class_name StockRow
extends Control
## The lives a fighter has left, as a row of its own little heads. More than
## [constant _ROW] are one head and a number.

const _ROW := 4
const _SIZE := 27.0

var head: Texture2D
## The colour behind the heads.
var ground := Color.WHITE

var _left := -1


func _init() -> void:
	custom_minimum_size = Vector2((_SIZE + 1.0) * _ROW, _SIZE + 4.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


## [param left] is -1 when nobody counts lives.
func show_stocks(left: int) -> void:
	if left != _left:
		_left = left
		visible = left >= 0
		queue_redraw()


func _draw() -> void:
	for i in mini(_left, 1 if _left > _ROW else _ROW):
		var at := Vector2(i * (_SIZE + 1.0), 3.0)
		draw_circle(at + Vector2.ONE * _SIZE * 0.5, _SIZE * 0.5 + 0.5, Look.INK, true, -1.0, true)
		draw_circle(at + Vector2.ONE * _SIZE * 0.5, _SIZE * 0.5 - 1.5, ground, true, -1.0, true)
		draw_texture_rect(head, Rect2(at + Vector2.ONE * 2.0, Vector2.ONE * (_SIZE - 4.0)), false)
	if _left > _ROW:
		draw_string(Look.FONT, Vector2(_SIZE + 5.0, 24.0), "× %d" % _left, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Look.CREAM)
