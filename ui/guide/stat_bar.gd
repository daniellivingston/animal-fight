class_name StatBar
extends HBoxContainer
## One of a fighter's numbers as a bar, from the least to the most in the roster.

var _fill := ProgressBar.new()
var _tween: Tween


func _init(title: String) -> void:
	add_theme_constant_override(&"separation", 12)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var label := Look.title(title, 19, Look.SAND)
	label.custom_minimum_size.x = 92.0
	add_child(label)
	_fill.show_percentage = false
	_fill.max_value = 1.0
	_fill.step = 0.0
	_fill.custom_minimum_size.y = 14.0
	_fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_fill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fill.add_theme_stylebox_override(&"background", Look.box(Color(1.0, 0.9, 0.75, 0.13), 7))
	add_child(_fill)


## Moves to [param share] (0 to 1), painted in [param color].
func show_value(share: float, color: Color) -> void:
	_fill.add_theme_stylebox_override(&"fill", Look.box(color, 7))
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_fill, ^"value", lerpf(0.08, 1.0, share), 0.25).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
