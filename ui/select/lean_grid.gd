class_name LeanGrid
extends Container
## Lays out tiles in rows that lean like the logo, so their gaps run on from row to
## row. The tiles fill it, and touch its sides.

const _GAP := 8.0
const _CASCADE := 0.018

var columns := 8
var lean := Look.LEAN


func _init(p_columns: int) -> void:
	columns = p_columns
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## The tiles come in, one after the other.
func enter() -> void:
	for i in get_child_count():
		var tile := get_child(i) as Control
		tile.modulate.a = 0.0
		tile.scale = Vector2.ONE * 0.82
		var tween := tile.create_tween().set_parallel()
		var delay := (i % columns + i / columns) * _CASCADE
		tween.tween_property(tile, ^"modulate:a", 1.0, 0.12).set_delay(delay)
		tween.tween_property(tile, ^"scale", Vector2.ONE, 0.22).set_delay(delay).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)


## The width between the slanted sides of a tile, when the grid is this large.
func inner_width(whole: Vector2) -> float:
	return (whole.x - lean * whole.y - _GAP * (columns - 1)) / columns


func _notification(what: int) -> void:
	if what != NOTIFICATION_SORT_CHILDREN:
		return
	var rows := maxi(ceili(float(get_child_count()) / columns), 1)
	var tall := (size.y - _GAP * (rows - 1)) / rows
	var wide := inner_width(size)
	for i in get_child_count():
		var top := (i / columns) * (tall + _GAP)
		var left := lean * (size.y - top - tall) + (i % columns) * (wide + _GAP)
		fit_child_in_rect(get_child(i) as Control, Rect2(left, top, wide + lean * tall, tall))
