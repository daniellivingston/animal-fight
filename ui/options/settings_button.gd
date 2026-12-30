extends SlantButton
## An options row with a value or a link to another screen.

signal stepped(by: int)

var _title: Label
var _value: Label
var _badge := PanelContainer.new()
var _opens: bool


func _init(title: String, opens: bool = false) -> void:
	super(Sign.NONE, _activate, false)
	_opens = opens
	custom_minimum_size.y = 88
	var contents := HBoxContainer.new()
	contents.mouse_filter = Control.MOUSE_FILTER_IGNORE
	contents.add_theme_constant_override(&"separation", 12)
	add_child(Look.fill(contents))
	contents.offset_left = 31
	contents.offset_right = -31
	contents.offset_bottom = -5
	_title = Look.title(title, 26)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	contents.add_child(_title)

	_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_badge.custom_minimum_size.x = 85
	contents.add_child(_badge)
	_value = Look.title("", 23)
	_value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_badge.add_child(_value)


func set_title(title: String) -> void:
	_title.text = title


func show_value(value: String, selected: bool = true) -> void:
	_value.text = "%s  ›" % value if _opens else value
	var color := Look.AMBER if selected else Look.SAND
	_value.add_theme_color_override(&"font_color", color)
	var style := Look.slanted(Color(Look.INK, 0.64), 7, Look.LEAN)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	_badge.add_theme_stylebox_override(&"panel", style)


func _activate() -> void:
	if not _opens:
		stepped.emit(1)
