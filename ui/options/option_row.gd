class_name OptionRow
extends Button
## A setting: its name and what it does on the left, its value on the right. A
## press goes to the next value, and so does the stick, in both directions.

signal stepped(by: int)

var _title: Label
var _value: Label


## With [param opens], it leads to another view instead of having values.
func _init(title: String, note: String, opens: bool = false) -> void:
	custom_minimum_size.y = 82.0
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override(&"separation", 14)
	add_child(row)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 22.0
	row.offset_right = -20.0
	row.offset_bottom = -5.0
	var words := VBoxContainer.new()
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override(&"separation", 0)
	row.add_child(words)
	_title = Look.title(title, 26)
	words.add_child(_title)
	if not note.is_empty():
		var small := Look.body(note, 16, Look.SAND)
		small.autowrap_mode = TextServer.AUTOWRAP_OFF
		words.add_child(small)
	_value = Look.title("", 24, Look.AMBER)
	_value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_value.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_value)
	if not opens:
		pressed.connect(func() -> void: stepped.emit(1))


func set_title(title: String) -> void:
	_title.text = title


## For values that stop at either end, fingers need both directions.
func add_step_buttons() -> void:
	var row := _value.get_parent()
	for by in [-1, 1]:
		var step := Look.button("−" if by < 0 else "+", stepped.emit.bind(by), false, 28)
		step.focus_mode = Control.FOCUS_NONE
		step.custom_minimum_size.x = 66
		row.add_child(step)
		if by < 0:
			row.move_child(step, _value.get_index())


func show_value(text: String, on: bool = true) -> void:
	_value.text = text
	_value.add_theme_color_override(&"font_color", Look.AMBER if on else Look.SAND)
