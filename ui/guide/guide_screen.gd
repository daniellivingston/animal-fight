class_name GuideScreen
extends MenuPage
## The field guide: every animal up close ([GuideStage]), who it is, where it lives
## and what's true about it, and its moves to watch.

const _COLUMNS := 2
const _PANEL := 442.0
const _PADDING := 20.0
const _MOVES: Array[Array] = [
	[&"jab", "Jab"], [&"forward_tilt", "Forward tilt"], [&"up_tilt", "Up tilt"], [&"down_tilt", "Down tilt"],
	[&"dash_attack", "Dash attack"], [&"grab", "Grab"], [&"forward_smash", "Forward smash"], [&"up_smash", "Up smash"], [&"down_smash", "Down smash"],
	[&"neutral_special", "Special"], [&"side_special", "Side special"], [&"up_special", "Up special"], [&"down_special", "Down special"],
	[&"neutral_air", "Neutral air"], [&"forward_air", "Forward air"], [&"back_air", "Back air"], [&"up_air", "Up air"], [&"down_air", "Down air"],
	[&"forward_throw", "Forward throw"], [&"back_throw", "Back throw"], [&"up_throw", "Up throw"], [&"down_throw", "Down throw"],
]

## The animal it opens on, an index in the roster. It remembers the last one.
static var _shown := 0

var _row := BoxContainer.new()
var _heads := GridContainer.new()
var _details: Control
var _stage: GuideStage
var _tiles: Array[ChoiceTile] = []
var _name: Label
var _kind: Label
var _latin: Label
var _style: Label
var _home: Label
var _note: Label
var _bars: Array[StatBar] = []
var _ratings: Array[PackedFloat32Array] = []
var _tabs: Array[Button] = []
var _pages: Array[Control] = []
var _tab := 0
var _moves := GridContainer.new()
var _move_buttons: Dictionary[StringName, Button] = {}
var _hint: Label
var _actions := PlayerActions.new(1)


func _build() -> void:
	_heading.text = "Field guide"
	_ratings = FighterRating.of_all(_match.roster)
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_row.add_theme_constant_override(&"separation", 16)
	_body.add_child(_row)
	_row.add_child(_build_heads())
	_stage = GuideStage.new(_match.fighter_scene)
	_stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_row.add_child(_stage)
	_hint = Look.title("", 17, Look.SAND, 8)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stage.add_child(_hint)
	_hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_hint.offset_top = -26.0
	_hint.offset_bottom = -2.0
	_details = _build_panel()
	_details.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_row.add_child(_details)
	_show_tab(0)
	_show(clampi(_shown, 0, _match.roster.size() - 1))
	GameInput.device_changed.connect(_on_device_changed)
	_on_device_changed(GameInput.device)


## Keep the animal in sight while the facts or moves scroll underneath it.
func _layout_page(portrait: bool) -> void:
	_row.vertical = portrait
	_heads.columns = 8 if portrait else _COLUMNS
	var side := clampf(floorf((_root.size.x - 112.0) / 8.0), 56.0, 76.0) if portrait else 68.0
	for tile in _tiles:
		tile.custom_minimum_size = Vector2.ONE * side
	_details.size_flags_stretch_ratio = 1.35 if portrait else 1.0
	for tab in _tabs:
		tab.custom_minimum_size.y = 70.0 if portrait else 54.0
	_home.add_theme_font_size_override(&"font_size", 20 if portrait else 16)
	for label: Label in [_style, _note]:
		label.add_theme_font_size_override(&"font_size", 22 if portrait else 17)
	for button: Button in _move_buttons.values():
		button.custom_minimum_size.y = 76.0 if portrait else 62.0


func _shade_over_menu() -> float:
	return 0.66


func _first() -> Control:
	return _tiles[_shown]


func _process(delta: float) -> void:
	super(delta)
	_stage.turning = 0.0 if _leaving else Input.get_axis(_actions.shield, _actions.grab)


## The two tabs also change with the buttons for smash attacks.
func _input(event: InputEvent) -> void:
	if not _leaving and (event.is_action_pressed(_actions.smash) or event.is_action_pressed(_actions.cstick_left) or event.is_action_pressed(_actions.cstick_right)):
		_show_tab(1 - _tab)
	super(event)


func _show(index: int) -> void:
	_shown = index
	(_pages[0] as ScrollContainer).scroll_vertical = 0
	var data := _match.roster[index]
	for i in _tiles.size():
		_tiles[i].marked = i == index
		_tiles[i].refresh()
	_stage.show_fighter(data, _match.roster[(index + 1) % _match.roster.size()])
	_name.text = data.display_name
	_kind.text = data.kind() + " · " if data.is_guest() else ""
	_kind.visible = data.is_guest()
	_latin.text = data.latin_name
	var width := 0.0
	for label: Label in [_kind, _latin]:
		width += label.get_theme_font(&"font").get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
	var font_size := floori(18.0 * minf(1.0, (_PANEL - 2.0 * _PADDING - 4.0) / maxf(width, 1.0)))
	for label: Label in [_kind, _latin]:
		label.add_theme_font_size_override(&"font_size", font_size)
	_style.text = ("" if _match.progress.is_unlocked(data) else "Recruit in Campaign\n") + data.style()
	_home.text = data.home
	_note.text = data.wild_note
	for i in _bars.size():
		_bars[i].show_value(_ratings[index][i], data.color)
	for move in _MOVES:
		var slot: StringName = move[0]
		var has := data.moveset.get_move(slot)
		_move_buttons[slot].visible = has != null
		if has:
			(_move_buttons[slot].get_meta(&"name") as Label).text = has.display_name


func _show_tab(tab: int) -> void:
	_tab = tab
	for i in _tabs.size():
		_tabs[i].theme_type_variation = &"PrimaryButton" if i == tab else &""
		_pages[i].visible = i == tab
	var focused := get_viewport().gui_get_focus_owner()
	if focused and not focused.is_visible_in_tree():
		_tabs[tab].grab_focus()


func _on_device_changed(device: GameInput.Device) -> void:
	match device:
		GameInput.Device.TOUCH:
			_hint.text = "Tap to rile it up, drag to turn"
		GameInput.Device.GAMEPAD:
			_hint.text = "LB and RB to turn"
		_:
			_hint.text = "Click to rile it up, drag to turn (or %s and %s)" % [ControlNames.keys([_actions.shield]), ControlNames.keys([_actions.grab])]


#region Building

func _build_heads() -> Control:
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_heads.columns = _COLUMNS
	_heads.add_theme_constant_override(&"h_separation", 8)
	_heads.add_theme_constant_override(&"v_separation", 8)
	center.add_child(_heads)
	for i in _match.roster.size():
		var data := _match.roster[i]
		var tile := ChoiceTile.new(data.head, data.color)
		tile.custom_minimum_size = Vector2(68.0, 68.0)
		tile.tooltip_text = data.display_name
		tile.pressed.connect(_show.bind(i))
		tile.pressed.connect(func() -> void: Sounds.choose(_match.roster[i]))
		# Walking over the heads turns the pages.
		tile.focus_entered.connect(func() -> void:
			if _shown != i:
				_show(i))
		_heads.add_child(tile)
		_tiles.append(tile)
	return center


func _build_panel() -> Control:
	var panel := _panel(_PADDING)
	panel.custom_minimum_size.x = _PANEL
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 8)
	panel.add_child(column)
	_name = Look.title("", 42)
	column.add_child(_name)
	var names := HBoxContainer.new()
	names.add_theme_constant_override(&"separation", 0)
	column.add_child(names)
	_kind = Look.body("", 18, Look.AMBER)
	_latin = Look.body("", 18, Look.AMBER)
	_latin.add_theme_font_override(&"font", Look.italic())
	for label: Label in [_kind, _latin]:
		label.autowrap_mode = TextServer.AUTOWRAP_OFF
		names.add_child(label)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override(&"separation", 8)
	column.add_child(tabs)
	for title: String in ["Animal", "Moves"]:
		var tab := Look.button(title, _show_tab.bind(_tabs.size()), false, 22)
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tabs.add_child(tab)
		_tabs.append(tab)
	for page: Control in [_build_animal(), _build_moves()]:
		page.size_flags_vertical = Control.SIZE_EXPAND_FILL
		column.add_child(page)
		_pages.append(page)
	return panel


func _build_animal() -> Control:
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 5)
	column.add_child(Look.gap(0.3))
	column.add_child(Look.title("In the wild", 24, Look.AMBER))
	_home = Look.body("", 16, Look.SAND)
	column.add_child(_home)
	_note = Look.body("", 17)
	column.add_child(_note)
	column.add_child(Look.gap())
	column.add_child(Look.title("In the ring", 24, Look.AMBER))
	_style = Look.body("", 17)
	column.add_child(_style)
	for text: Label in [_note, _style]:
		text.add_theme_constant_override(&"line_spacing", 0)
	column.add_child(Look.gap(0.4))
	for title in FighterRating.TITLES:
		var bar := StatBar.new(title)
		column.add_child(bar)
		_bars.append(bar)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.add_child(column)
	return scroll


func _build_moves() -> Control:
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	_moves.columns = 2
	_moves.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_moves.add_theme_constant_override(&"h_separation", 6)
	_moves.add_theme_constant_override(&"v_separation", 6)
	# Room for the focus frame.
	var margins := MarginContainer.new()
	margins.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side: StringName in [&"margin_left", &"margin_top", &"margin_bottom"]:
		margins.add_theme_constant_override(side, 5)
	margins.add_theme_constant_override(&"margin_right", 12)
	margins.add_child(_moves)
	scroll.add_child(margins)
	for move in _MOVES:
		var button := Look.button("", _on_move_pressed.bind(move[0]))
		button.custom_minimum_size.y = 62.0
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.clip_contents = true
		button.mouse_filter = Control.MOUSE_FILTER_PASS
		var words := VBoxContainer.new()
		words.mouse_filter = Control.MOUSE_FILTER_IGNORE
		words.alignment = BoxContainer.ALIGNMENT_CENTER
		words.add_theme_constant_override(&"separation", -2)
		button.add_child(words)
		words.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		words.offset_left = 12.0
		words.offset_right = -6.0
		words.offset_bottom = -5.0
		var name := Look.title("", 18)
		name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		words.add_child(name)
		words.add_child(Look.body(move[1], 14, Look.SAND))
		button.set_meta(&"name", name)
		_moves.add_child(button)
		_move_buttons[move[0]] = button
	return scroll


func _on_move_pressed(slot: StringName) -> void:
	_stage.watch(slot)

#endregion
