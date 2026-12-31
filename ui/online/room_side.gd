class_name RoomSide
extends Control
## One of the two players in a room: their animal, and whether they're ready. Or
## that the place is still empty.

signal change_pressed

const _NAME_SIZE := 40

var _stand := Control.new()
var _animal := LivingAnimal.new()
var _column := VBoxContainer.new()
var _tag: Label
var _name: Label
var _state: Label
var _change: Button
var _ready_before := false


func _init(side: int) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stand.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_stand)
	_animal.to_left = side == 1
	_stand.add_child(_animal)
	_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_column.add_theme_constant_override(&"separation", 2)
	add_child(Look.fill(_column))
	_tag = Look.title("", 26, Look.PLAYERS[side].lightened(0.25), 10)
	_name = Look.title("", _NAME_SIZE, Look.CREAM, 14)
	_state = Look.title("", 24, Look.SAND, 10)
	_state.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_change = Look.button("Change animal", func() -> void: change_pressed.emit())
	_change.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var space := Look.gap()
	var gap := Control.new()
	gap.custom_minimum_size.y = 4.0
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for part: Control in [_tag, space, _name, _state, gap, _change]:
		_column.add_child(part)
	for label: Label in [_tag, _name, _state]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	space.item_rect_changed.connect(func() -> void:
		_stand.position = space.position
		_stand.size = space.size
		_animal.stand_in(Rect2(Vector2.ZERO, space.size)))
	resized.connect(_fit_name)


## Shows a player with the animal [param data].
func show_player(tag: String, data: FighterData, is_ready: bool, is_own: bool) -> void:
	_tag.text = tag
	_stand.visible = true
	_animal.show_animal(data)
	_name.text = data.display_name
	_fit_name()
	_write_state("Ready!" if is_ready else "Not ready yet", is_ready)
	_show_change(is_own)
	if is_ready and not _ready_before:
		_animal.cheer()
	_ready_before = is_ready


## Shows an empty place. [param alert]: [param text] is about something that went wrong.
func show_empty(tag: String, title: String, text: String, alert: bool) -> void:
	_tag.text = tag
	_stand.visible = false
	_name.text = title
	_fit_name()
	_write_state(text, alert)
	_show_change(false)
	_ready_before = false


func lay_out(portrait: bool) -> void:
	_change.custom_minimum_size.y = 72.0 if portrait else 54.0


func _write_state(text: String, bright: bool) -> void:
	_state.text = text
	_state.add_theme_color_override(&"font_color", Look.AMBER if bright else Look.SAND)


## It keeps its place, so that both animals stand at the same height.
func _show_change(shown: bool) -> void:
	_change.modulate.a = 1.0 if shown else 0.0
	_change.disabled = not shown
	_change.focus_mode = Control.FOCUS_ALL if shown else Control.FOCUS_NONE
	_change.mouse_filter = Control.MOUSE_FILTER_STOP if shown else Control.MOUSE_FILTER_IGNORE


func _fit_name() -> void:
	var wide := Look.FONT.get_string_size(_name.text, HORIZONTAL_ALIGNMENT_LEFT, -1, _NAME_SIZE).x + 20.0
	_name.add_theme_font_size_override(&"font_size", floori(_NAME_SIZE * minf(1.0, size.x / wide)) if size.x > 80.0 else _NAME_SIZE)
