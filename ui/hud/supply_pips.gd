class_name SupplyPips
extends Control
## What's left of a limited supply, as a row of dots: full ones for what's left,
## rings for what's used up. Drawn, because the built-in font has no dots and a
## browser has no other font to borrow them from.

const _RADIUS := 4.0
const _STEP := 14.0

var _left := -1
var _supply := 0


func _init() -> void:
	custom_minimum_size = Vector2(0.0, 18.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_supply(left: int, supply: int) -> void:
	if left == _left and supply == _supply:
		return
	_left = left
	_supply = supply
	queue_redraw()


func _draw() -> void:
	var first := size * 0.5 - Vector2((_supply - 1) * _STEP * 0.5, 0.0)
	for i in _supply:
		var center := first + Vector2(i * _STEP, 0.0)
		if i < _left:
			draw_circle(center, _RADIUS, Color.WHITE, true, -1.0, true)
		else:
			draw_circle(center, _RADIUS - 0.75, Color(1.0, 1.0, 1.0, 0.6), false, 1.5, true)
