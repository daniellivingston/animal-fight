class_name CodeEntry
extends VBoxContainer
## Six places for a room code, and its letters to tap. They work without a phone's
## keyboard, which doesn't open for the game's text fields in a browser. Typing and
## pasting work too: [OnlineMenu] passes them on.

## The last letter is in place.
signal completed(code: String)

const _TILE := Vector2(76.0, 92.0)
const _GAP := 10.0
const _DASH := 34.0
const _COLUMNS := 8
const _PHONE_COLUMNS := 6

var code := "":
	set(value):
		code = value
		_places.queue_redraw()
## Whether letters can be changed. Not while the room is being looked for.
var editable := true:
	set(value):
		editable = value
		_keys.visible = value
		_tools.visible = value
		_places.queue_redraw()

var _places := Control.new()
var _status: Label
var _keys := GridContainer.new()
var _tools := HBoxContainer.new()


func _init() -> void:
	alignment = BoxContainer.ALIGNMENT_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override(&"separation", 14)
	_places.custom_minimum_size = Vector2(_TILE.x * RoomCode.LENGTH + _GAP * (RoomCode.LENGTH - 2) + _DASH, _TILE.y)
	_places.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_places.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_places.draw.connect(_draw_places)
	add_child(_places)
	_status = Look.body("", 22, Look.SAND)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_status.custom_minimum_size.y = 40.0
	add_child(_status)
	_keys.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_keys.add_theme_constant_override(&"h_separation", 8)
	_keys.add_theme_constant_override(&"v_separation", 8)
	add_child(_keys)
	for letter in RoomCode.LETTERS:
		_keys.add_child(Look.button(letter, type.bind(letter), false, 30))
	_tools.alignment = BoxContainer.ALIGNMENT_CENTER
	_tools.add_theme_constant_override(&"separation", 12)
	add_child(_tools)
	for tool: Button in [Look.button("Paste", paste), Look.button("Delete", erase)]:
		tool.custom_minimum_size.x = 190.0
		_tools.add_child(tool)


func first() -> Control:
	return _keys.get_child(0) as Control


func show_status(text: String, alert: bool) -> void:
	_status.text = text
	_status.add_theme_color_override(&"font_color", Look.AMBER if alert else Look.SAND)


func type(letters: String) -> void:
	if not editable or code.length() >= RoomCode.LENGTH:
		return
	code = (code + RoomCode.clean(letters)).left(RoomCode.LENGTH)
	if code.length() == RoomCode.LENGTH:
		completed.emit(code)


## Takes the last letter back. Returns whether there was one.
func erase() -> bool:
	if not editable or code.is_empty():
		return false
	code = code.left(-1)
	return true


## A browser only gives the text away in a dialog of its own.
func paste() -> void:
	replace(WebPage.prompt("Paste the room code:") if WebPage.is_web() else DisplayServer.clipboard_get())


func replace(text: String) -> void:
	var found := RoomCode.find(text)
	if editable and not found.is_empty():
		code = ""
		type(found)


func lay_out(portrait: bool) -> void:
	_keys.columns = _PHONE_COLUMNS if portrait else _COLUMNS
	for key: Button in _keys.get_children():
		key.custom_minimum_size = Vector2(88.0, 84.0) if portrait else Vector2(92.0, 62.0)
	for tool: Button in _tools.get_children():
		tool.custom_minimum_size.y = 76.0 if portrait else 56.0


func _draw_places() -> void:
	for i in RoomCode.LENGTH:
		var half := RoomCode.LENGTH / 2
		var left := i * (_TILE.x + _GAP) + (_DASH - _GAP if i >= half else 0.0)
		var place := Rect2(Vector2(left, 0.0), _TILE)
		var style := Look.box(Color(Look.INK, 0.86), 14)
		style.set_border_width_all(4)
		style.border_color = Look.AMBER if editable and i == code.length() else Color(Look.SAND, 0.35)
		_places.draw_style_box(style, place)
		if i == half:
			_places.draw_rect(Rect2(left - _DASH + 8.0, _TILE.y * 0.5 - 3.0, _DASH - 16.0, 6.0), Look.SAND)
		if i < code.length():
			_places.draw_string(Look.FONT, place.position + Vector2(0.0, 68.0), code[i], HORIZONTAL_ALIGNMENT_CENTER, _TILE.x, 60, Look.CREAM)
