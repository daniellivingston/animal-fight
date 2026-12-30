class_name FighterCard
extends VBoxContainer
## One side of the select screen: who plays (human, CPU, dummy, and how strong),
## and the chosen fighter, large, with its name and how it plays.

## Clicked or tapped: this side wants to choose.
signal picked
signal kind_pressed
signal level_stepped(by: int)

var side := 0
## Whether the next fighter chosen is for this side.
var active := false:
	set(value):
		active = value
		_refresh_tag()

var _tag := Button.new()
var _kind: Button
var _level := Stepper.new(50.0, 50.0)
var _hero := TextureRect.new()
var _stand := Control.new()
var _name: Label
var _animal: Label
var _style: Label
var _shown: FighterData
var _player_name := ""
var _tween: Tween


func _init(p_side: int) -> void:
	side = p_side
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	custom_minimum_size.x = 300.0
	add_theme_constant_override(&"separation", 2)

	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 6)
	add_child(row)
	_tag.add_theme_font_size_override(&"font_size", 24)
	_tag.custom_minimum_size = Vector2(58.0, 54.0)
	_tag.pressed.connect(func() -> void: picked.emit())
	_kind = Look.button("", func() -> void: kind_pressed.emit())
	_level.stepped.connect(func(by: int) -> void: level_stepped.emit(by))
	var parts: Array[Control] = [_tag, _kind, _level]
	if side == 1:
		parts.reverse()
		row.alignment = BoxContainer.ALIGNMENT_END
	for part in parts:
		row.add_child(part)

	_stand.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_stand.mouse_filter = Control.MOUSE_FILTER_STOP
	_stand.gui_input.connect(_on_stand_input)
	add_child(_stand)
	_hero.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_hero.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_hero.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_hero.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stand.add_child(_hero)
	_stand.resized.connect(func() -> void: _hero.size = _stand.size)

	var align := HORIZONTAL_ALIGNMENT_LEFT if side == 0 else HORIZONTAL_ALIGNMENT_RIGHT
	_name = Look.title("", 46, Look.CREAM, 12)
	_animal = Look.title("", 21, Look.SAND, 8)
	_style = Look.body("", 17)
	_style.custom_minimum_size.y = 112.0
	_style.add_theme_color_override(&"font_outline_color", Look.INK)
	_style.add_theme_constant_override(&"outline_size", 7)
	for label: Label in [_name, _animal, _style]:
		label.horizontal_alignment = align
		add_child(label)
	resized.connect(_fit_text)


## Shows [param data]. A new fighter walks in from the side.
func show_fighter(data: FighterData) -> void:
	if data == _shown:
		return
	_shown = data
	_name.text = data.display_name
	_animal.text = data.kind()
	_style.text = data.style()
	_hero.texture = data.hero
	_hero.flip_h = side == 1 and data.hero_mirrors
	if _tween:
		_tween.kill()
	_tween = create_tween().set_parallel().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	_tween.tween_property(_hero, ^"position:x", 0.0, 0.22).from(-90.0 if side == 0 else 90.0)
	_tween.tween_property(_hero, ^"modulate:a", 1.0, 0.16).from(0.0)


## Who plays this side: "Human", "CPU" or "Dummy", and the CPU's level (0 hides it).
func show_player(player_name: String, kind: String, level: int) -> void:
	_player_name = player_name
	_kind.text = kind
	_kind.visible = not kind.is_empty()
	_level.visible = level > 0
	_level.show_value("Lv %d" % level, PlayerSlot.level_color(level).lightened(0.45))
	_refresh_tag()


## Phones have wide, small screens: there, larger text fits and is needed.
func _fit_text() -> void:
	_style.add_theme_font_size_override(&"font_size", 21 if size.x > 420.0 else 17)


func _refresh_tag() -> void:
	_tag.text = _player_name
	var color := Look.PLAYERS[side]
	for state: StringName in [&"normal", &"hover", &"pressed"]:
		var style := Look.box(color if active else color.darkened(0.55), 12, 8.0)
		style.border_width_bottom = 5
		style.border_color = style.bg_color.darkened(0.45)
		_tag.add_theme_stylebox_override(state, style)
	for item: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_focus_color"]:
		_tag.add_theme_color_override(item, Look.INK if active else Look.CREAM)


func _on_stand_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		picked.emit()
