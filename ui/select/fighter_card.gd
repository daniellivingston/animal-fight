class_name FighterCard
extends Control
## One side of the select screen: who plays (human, CPU, dummy, and how strong),
## and the chosen fighter, large and alive, facing the other one, with its name and
## what it's good at.

## Clicked or tapped: this side wants to choose.
signal picked
signal kind_stepped(by: int)
signal level_stepped(by: int)

const _NAME_SIZE := 58
const _KIND_SIZE := 22
## Width of the words, and the most they may be enlarged where there's room.
const _WORDS := 300.0
const _LARGEST := 1.3
## The bars fill one after the other.
const _BAR_AFTER := 0.045

var side := 0
var _words: LeanBox
var _tag := Button.new()
var _kind_row := HBoxContainer.new()
var _kind_previous: Button
var _kind: Button
var _kind_next: Button
var _level := Stepper.new(46.0, 42.0)
var _animal_view := LivingAnimal.new()
var _stand := Control.new()
var _space := Look.gap()
var _portrait := false
var _name: Label
var _animal: Label
var _bars: Array[StatBar] = []
var _shown: FighterData
var _player_name := ""
var _in_turn := false
var _waiting := false


func _init(p_side: int) -> void:
	side = p_side
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stand.mouse_filter = Control.MOUSE_FILTER_STOP
	_stand.gui_input.connect(_on_stand_input)
	add_child(_stand)
	_animal_view.to_left = side == 1
	_stand.add_child(_animal_view)
	_stand.resized.connect(func() -> void: _animal_view.stand_in(Rect2(Vector2.ZERO, _stand.size)))
	_words = LeanBox.new(_build_words())
	add_child(_words)
	resized.connect(_lay_out)


## Shows [param data], who hops in if it's somebody else, and its [param rating] (see [FighterRating]).
func show_fighter(data: FighterData, rating: PackedFloat32Array, recruit_at := "") -> void:
	var note := "Beat it in Campaign: " + recruit_at if recruit_at else data.kind() if data.is_guest() else ""
	_write(_animal, note, _KIND_SIZE)
	_animal.visible = not note.is_empty()
	if data == _shown:
		return
	_shown = data
	_write(_name, data.display_name, 42 if _portrait else _NAME_SIZE)
	for i in _bars.size():
		_bars[i].show_value(rating[i], data.color.lightened(0.12), i * _BAR_AFTER)
	_animal_view.show_animal(data)


## Where a stick arrives from the roster.
func first_button() -> Control:
	return _kind if _kind_row.visible and not _kind.disabled else _tag


## The one shown was chosen, and it's flattered.
func cheer() -> void:
	_animal_view.cheer()


## Lets the one shown hop in once more, when the screen opens.
func greet() -> void:
	_animal_view.hop_in()
	_words.modulate.a = 0.0
	var tween := create_tween().set_parallel().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(_words, ^"modulate:a", 1.0, 0.2)
	tween.tween_method(func(aside: float) -> void: _place_words(aside), 90.0, 0.0, 0.32)


## Whether the next fighter chosen is for this side, or its turn is yet to come.
func show_turn(now: bool, later: bool) -> void:
	_in_turn = now
	_waiting = later
	_refresh_tag()


## Who plays this side: "Human", "CPU" or "Dummy". An empty kind hides the selector; level 0 hides the level.
func show_player(player_name: String, kind: String, level: int, can_step: bool) -> void:
	_player_name = player_name
	_kind.text = kind
	_kind_row.visible = not kind.is_empty()
	for button: Button in [_kind_previous, _kind, _kind_next]:
		button.disabled = not can_step
	_level.visible = level > 0
	_level.show_value("Lv %d" % level, PlayerSlot.level_color(level).lightened(0.45))
	_refresh_tag()


## Long words are written smaller, so that they fit.
func _write(label: Label, text: String, font_size: int) -> void:
	var wide := Look.FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	label.text = text
	label.add_theme_font_size_override(&"font_size", floori(font_size * minf(1.0, _WORDS / maxf(wide, 1.0))))


func _build_words() -> Control:
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override(&"separation", 2)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override(&"separation", 5)
	column.add_child(row)
	_tag.add_theme_font_size_override(&"font_size", 24)
	_tag.custom_minimum_size = Vector2(58.0, 52.0)
	_tag.pressed.connect(func() -> void: picked.emit())
	_kind_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_kind_row.add_theme_constant_override(&"separation", 3)
	_kind_previous = Look.button("<", func() -> void: kind_stepped.emit(-1))
	_kind = Look.button("", func() -> void: kind_stepped.emit(1), false, 22)
	_kind.custom_minimum_size.x = 106.0
	_kind_next = Look.button(">", func() -> void: kind_stepped.emit(1))
	for button: Button in [_kind_previous, _kind, _kind_next]:
		_kind_row.add_child(button)
	_kind.focus_neighbor_left = _kind.get_path_to(_kind_previous)
	_kind.focus_neighbor_right = _kind.get_path_to(_kind_next)
	_kind_previous.focus_neighbor_right = _kind_previous.get_path_to(_kind)
	_kind_next.focus_neighbor_left = _kind_next.get_path_to(_kind)
	_level.stepped.connect(func(by: int) -> void: level_stepped.emit(by))
	var parts: Array[Control] = [_tag, _kind_row]
	if side == 1:
		parts.reverse()
		row.alignment = BoxContainer.ALIGNMENT_END
	for part in parts:
		row.add_child(part)
	_level.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN if side == 0 else Control.SIZE_SHRINK_END
	column.add_child(_level)
	column.add_child(_space)
	_space.item_rect_changed.connect(_place_stand)
	_name = Look.title("", _NAME_SIZE, Look.CREAM, 14)
	_name.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_animal = Look.title("", _KIND_SIZE, Look.AMBER, 8)
	for label: Label in [_name, _animal]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if side == 0 else HORIZONTAL_ALIGNMENT_RIGHT
		column.add_child(label)
	var gap := Control.new()
	gap.custom_minimum_size.y = 6.0
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(gap)
	var plate := PanelContainer.new()
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.add_theme_stylebox_override(&"panel", Look.box(Color(Look.INK, 0.6), 12, 10.0))
	column.add_child(plate)
	var bars := VBoxContainer.new()
	bars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bars.add_theme_constant_override(&"separation", 1)
	plate.add_child(bars)
	for title in FighterRating.TITLES:
		var bar := StatBar.new(title)
		bar.mirrored = side == 1
		bar.lean = 0.0
		bar.name_width = 62.0
		bars.add_child(bar)
		_bars.append(bar)
	return column


## The words stand at the outer edge, the animal between them and the other one.
func _lay_out() -> void:
	var screen := get_viewport_rect().size
	_portrait = screen.y > screen.x
	_words.lean = 0.0 if _portrait else Look.LEAN
	for control: Control in [_tag, _kind_previous, _kind, _kind_next, _level]:
		control.custom_minimum_size.y = 70.0 if _portrait else 52.0
	for label: Label in [_name, _animal]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if _portrait else (HORIZONTAL_ALIGNMENT_LEFT if side == 0 else HORIZONTAL_ALIGNMENT_RIGHT)
	if _shown:
		_write(_name, _shown.display_name, 42 if _portrait else _NAME_SIZE)
	if _portrait:
		# Stack the live animal between the player controls and its stats.
		# On short screens leave space for the animal even with both browser bars.
		var fit_width := (size.x - 8.0) / _WORDS
		var fit_height := (size.y - 60.0) / 320.0
		_words.zoom = clampf(minf(fit_width, fit_height), 0.1, 1.0)
		_place_words(0.0)
		_place_stand()
		return
	var needed := _words.needed() / _words.zoom
	_words.zoom = clampf(minf(size.y / maxf(needed.y, 1.0), size.x * 0.58 / (_WORDS + Look.LEAN * needed.y)), 1.0, _LARGEST)
	_place_words(0.0)
	var foot := _WORDS * _words.zoom
	var from := foot * 0.92
	# Nose to nose, but not in each other's faces.
	var wide := size.x - from - 14.0
	var most := size.y * 1.35
	from += maxf(wide - most, 0.0) * 0.5
	wide = minf(wide, most)
	_stand.position = Vector2(from if side == 0 else size.x - from - wide, 0.0)
	_stand.size = Vector2(wide, size.y)


func _place_stand() -> void:
	if _portrait:
		_stand.position = Vector2(4.0, _space.position.y * _words.zoom)
		_stand.size = _space.size * _words.zoom


func _place_words(aside: float) -> void:
	if _portrait:
		_words.position = Vector2(4.0 + (-aside if side == 0 else aside), 0.0)
		_words.size = Vector2(size.x - 8.0, size.y)
		return
	var wide := _WORDS * _words.zoom + Look.LEAN * size.y
	_words.position = Vector2(-aside if side == 0 else size.x - wide + aside, 0.0)
	_words.size = Vector2(wide, size.y)


func _refresh_tag() -> void:
	_tag.text = _player_name
	var color := Look.PLAYERS[side]
	for state: StringName in [&"normal", &"hover", &"pressed"]:
		var style := Look.box(color.darkened(0.55) if _waiting else color, 12, 8.0)
		style.border_width_bottom = 5
		style.border_color = style.bg_color.darkened(0.45)
		if _in_turn:
			style.set_border_width_all(4)
			style.border_color = Look.CREAM
		_tag.add_theme_stylebox_override(state, style)
	for item: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_focus_color"]:
		_tag.add_theme_color_override(item, Look.CREAM if _waiting else Look.INK)


func _on_stand_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		_animal_view.poke()
		picked.emit()
