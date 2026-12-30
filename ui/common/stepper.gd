class_name Stepper
extends HBoxContainer
## A value between a minus and a plus button.

signal stepped(by: int)

var _label: Label


## [param width] is that of the value, [param button_width] that of each button.
func _init(width: float = 150.0, button_width: float = 56.0) -> void:
	add_theme_constant_override(&"separation", 3)
	draw.connect(func() -> void: draw_style_box(Look.box(Color(Look.INK, 0.6), 12), Rect2(Vector2.ZERO, size)))
	_label = Look.title("", 23, Look.CREAM, 6)
	_label.custom_minimum_size.x = width
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var less := Look.button("−", func() -> void: stepped.emit(-1), false, 28)
	var more := Look.button("+", func() -> void: stepped.emit(1), false, 28)
	less.custom_minimum_size.x = button_width
	more.custom_minimum_size.x = button_width
	for part: Control in [less, _label, more]:
		add_child(part)


func show_value(text: String, color: Color = Look.CREAM) -> void:
	_label.text = text
	_label.add_theme_color_override(&"font_color", color)
