class_name ControlCard
extends Button
## One thing a player can do: its colour, its name, its buttons and what to know about it.

const _MARGIN := 14.0

var what: StringName
var _chips := HBoxContainer.new()
var _tip: Label


func _init(p_what: StringName) -> void:
	what = p_what
	custom_minimum_size = Vector2(270.0, 94.0)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var color := ControlGuide.COLORS[what]
	for state: StringName in [&"normal", &"hover", &"pressed", &"focus"]:
		var style := Look.box(Color(0.165, 0.125, 0.098, 0.97), 12)
		style.border_color = color
		style.border_width_left = 7
		style.corner_radius_top_left = 4
		style.corner_radius_bottom_left = 4
		if state == &"hover" or state == &"pressed":
			style.bg_color = Color(0.25, 0.19, 0.148)
		elif state == &"focus":
			style.draw_center = false
			style.set_border_width_all(4)
			style.set_corner_radius_all(14)
			style.set_expand_margin_all(3.0)
			style.border_color = Look.CREAM
		add_theme_stylebox_override(state, style)
	var rows := VBoxContainer.new()
	rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rows.add_theme_constant_override(&"separation", 3)
	add_child(Look.fill(rows))
	rows.offset_left = _MARGIN + 7.0
	rows.offset_right = -_MARGIN + 2.0
	rows.offset_top = 9.0
	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.custom_minimum_size.y = 28.0
	rows.add_child(top)
	var title := Look.title(ControlGuide.NAMES[what], 22, color)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	_chips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_chips.add_theme_constant_override(&"separation", 5)
	top.add_child(_chips)
	_tip = Look.body("", 15, Look.SAND)
	_tip.add_theme_constant_override(&"line_spacing", -1)
	rows.add_child(_tip)


## [param buttons] are the names of its buttons, and [param colors] what to paint them.
func explain(tip: String, buttons: PackedStringArray, colors: PackedColorArray) -> void:
	_tip.text = tip
	for chip in _chips.get_children():
		_chips.remove_child(chip)
		chip.queue_free()
	for i in buttons.size():
		var chip := PanelContainer.new()
		chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		chip.custom_minimum_size.x = 27.0
		var style := Look.box(colors[i], 6)
		style.border_color = colors[i].darkened(0.4)
		style.border_width_bottom = 3
		style.content_margin_left = 7.0
		style.content_margin_right = 7.0
		style.content_margin_top = 1.0
		style.content_margin_bottom = 4.0
		chip.add_theme_stylebox_override(&"panel", style)
		var label := Look.title(buttons[i], 16, Look.INK)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		chip.add_child(label)
		_chips.add_child(chip)


## The names of its buttons.
func buttons() -> PackedStringArray:
	var names := PackedStringArray()
	for chip in _chips.get_children():
		names.append((chip.get_child(0) as Label).text)
	return names
