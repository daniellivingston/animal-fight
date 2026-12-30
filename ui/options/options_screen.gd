class_name OptionsScreen
extends MenuPage
## The options: a list of settings, a view to arrange the touch buttons in, and one
## that explains the controls. Everything counts at once and is saved on leaving.

enum _View { LIST, CONTROLS, TOUCH }

const _TAP_JUMP: Array[String] = ["Auto", "On", "Off"]
## What touch players do, by row of the table of controls.
const _TIPS: Array[Array] = [
	["Smash attack", "Flick and attack at once. Hold attack to charge it."],
	["Fast fall", "Flick down in the air. On a platform, that drops through it."],
	["Dodge", "Shield and flick sideways to roll, down to sidestep. In the air, shield alone."],
	["Grab", "Goes through shields. Attack to pummel, a direction to throw."],
	["Tech", "Shield just before landing, when you've been sent flying."],
	["Way home", "Jump again, then special and up. Ledges catch you if you face them."],
]

var _view := _View.LIST
var _views: Array[Control] = [null, null, null]
var _shake := OptionRow.new("Screen shake", "When somebody is hit hard, or knocked out")
var _music := OptionRow.new("Music", "In the menus and in fights")
var _effects := OptionRow.new("Sound effects", "Hits, buttons and animals")
var _tap_jump := OptionRow.new("Tap jump", "Flicking the stick up jumps. Auto: not on keyboards")
var _fullscreen := OptionRow.new("Fullscreen", "Nothing but animals")
var _touch := OptionRow.new("Touch buttons", "How big they are, and where", true)
var _controls := OptionRow.new("Controls", "Every button on every device", true)
var _list_gap := Look.gap(0.62)
var _device := OptionButton.new()
var _table := GridContainer.new()
var _tips := GridContainer.new()
var _controls_scroll := ScrollContainer.new()
var _size := Stepper.new(110.0)
var _touch_controls: TouchControls


func _build() -> void:
	_touch_controls = _match.touch_controls()
	for view: Control in [_build_list(), _build_controls(), _build_touch()]:
		_body.add_child(view)
		_views[_body.get_child_count() - 1] = view
	_show_view(_View.LIST)


func _first() -> Control:
	return _shake if _view == _View.LIST else _back


func go_back() -> void:
	if _view == _View.LIST:
		leave()
	else:
		var from := _touch if _view == _View.TOUCH else _controls
		_show_view(_View.LIST)
		if GameInput.device != GameInput.Device.TOUCH:
			from.grab_focus.call_deferred()


func leave() -> void:
	_touch_controls.arranging = false
	_match.save_settings()
	super()


func _exit_tree() -> void:
	# An online round can close the page from any view.
	if _touch_controls:
		_touch_controls.arranging = false


func _adjust(focused: Control, direction: Vector2i) -> bool:
	var row := focused as OptionRow
	if direction.x == 0 or not row or row == _touch or row == _controls:
		return false
	row.stepped.emit(direction.x)
	Sounds.move()
	return true


func _show_view(view: _View) -> void:
	_view = view
	for i in _views.size():
		_views[i].visible = i == view
	_heading.text = ["Options", "Controls", "Touch buttons"][view]
	_touch_controls.arranging = view == _View.TOUCH
	_refresh()
	_wake()


func _refresh() -> void:
	_shake.show_value("On" if GameOptions.screen_shake else "Off", GameOptions.screen_shake)
	_music.show_value(_percent(GameOptions.music_volume), GameOptions.music_volume > 0.0)
	_effects.show_value(_percent(GameOptions.effects_volume), GameOptions.effects_volume > 0.0)
	_tap_jump.show_value(_TAP_JUMP[GameInput.tap_jump], GameInput.tap_jump != GameInput.TapJump.OFF)
	var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	_fullscreen.show_value("On" if full else "Off", full)
	_touch.show_value("Arrange")
	_controls.show_value("Show")
	_size.show_value("%d%%" % roundi(GameOptions.touch_scale * 100.0))


static func _percent(volume: float) -> String:
	return "%d%%" % roundi(volume * 100.0) if volume > 0.0 else "Off"


func _rows() -> Array[OptionRow]:
	return [_shake, _music, _effects, _tap_jump, _fullscreen, _touch, _controls]


func _notification(what: int) -> void:
	# Browsers and window managers take their time to change to fullscreen.
	if what == NOTIFICATION_WM_SIZE_CHANGED and is_node_ready() and _match:
		_refresh()


#region Building

func _build_list() -> Control:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# The animal of the main menu keeps its place on the left.
	row.add_child(_list_gap)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override(&"separation", 10)
	row.add_child(column)
	for option: OptionRow in _rows():
		column.add_child(option)
	# A phone's app always fills the screen.
	_fullscreen.visible = not OS.has_feature("mobile")
	_touch.visible = OS.has_feature("mobile") or DisplayServer.is_touchscreen_available() or GameInput.device == GameInput.Device.TOUCH
	_shake.stepped.connect(func(_by: int) -> void:
		GameOptions.screen_shake = not GameOptions.screen_shake
		_refresh())
	_music.stepped.connect(func(by: int) -> void:
		GameOptions.music_volume = GameOptions.step_volume(GameOptions.music_volume, by)
		Sounds.apply_volumes()
		_refresh())
	_effects.stepped.connect(func(by: int) -> void:
		GameOptions.effects_volume = GameOptions.step_volume(GameOptions.effects_volume, by)
		Sounds.apply_volumes()
		_refresh())
	_tap_jump.stepped.connect(func(by: int) -> void:
		GameInput.tap_jump = posmod(GameInput.tap_jump + by, _TAP_JUMP.size()) as GameInput.TapJump
		_refresh())
	_fullscreen.stepped.connect(func(_by: int) -> void:
		Match.toggle_fullscreen()
		_refresh())
	_touch.pressed.connect(_show_view.bind(_View.TOUCH))
	_controls.pressed.connect(_show_view.bind(_View.CONTROLS))
	return row


func _build_controls() -> Control:
	_controls_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_controls_scroll.follow_focus = true
	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_controls_scroll.add_child(center)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var panel := _panel(20.0)
	center.add_child(panel)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override(&"separation", 14)
	panel.add_child(rows)
	_device.custom_minimum_size.y = 72.0
	_device.item_selected.connect(func(index: int) -> void:
		_show_device(index)
		_controls_scroll.scroll_vertical = 0)
	rows.add_child(_device)
	var table := _table
	table.add_theme_constant_override(&"h_separation", 30)
	table.add_theme_constant_override(&"v_separation", 5)
	rows.add_child(table)
	for heading: String in ["", "Keyboard, player 1", "Keyboard, player 2", "Gamepad", "Touch"]:
		if not heading.is_empty():
			_device.add_item(heading)
		table.add_child(Look.title(heading, 21, Look.AMBER))
	_device.select(3)
	var one := PlayerActions.new(1)
	var two := PlayerActions.new(2)
	var move := func(by: PlayerActions) -> Array[StringName]: return [by.up, by.left, by.down, by.right]
	var strong := func(by: PlayerActions) -> Array[StringName]: return [by.smash, by.cstick_up, by.cstick_left]
	_add_control(table, "Move", move.call(one), move.call(two), "Stick, anywhere on the left")
	_add_control(table, "Attack", [one.attack], [two.attack], "Attack")
	_add_control(table, "Special", [one.special], [two.special], "Special")
	_add_control(table, "Jump", [one.jump], [two.jump], "Jump, or flick up")
	_add_control(table, "Shield, dodge", [one.shield], [two.shield], "Shield")
	_add_control(table, "Grab", [one.grab], [two.grab], "Grab")
	_add_control(table, "Smash attack", strong.call(one), strong.call(two), "Flick and attack")
	_add_control(table, "Walk", [one.walk], [two.walk], "Tilt the stick a little")
	_add_control(table, "Pause", [InputActions.PAUSE], [], "II, at the top")
	var tips := _tips
	tips.add_theme_constant_override(&"h_separation", 28)
	tips.add_theme_constant_override(&"v_separation", 6)
	rows.add_child(tips)
	for tip in _TIPS:
		var words := VBoxContainer.new()
		words.add_theme_constant_override(&"separation", -2)
		words.custom_minimum_size.x = 500.0
		words.add_child(Look.title(tip[0], 19, Look.AMBER))
		words.add_child(Look.body(tip[1], 17, Look.SAND))
		tips.add_child(words)
	return _controls_scroll


func _layout_page(portrait: bool) -> void:
	_list_gap.visible = not portrait
	for row: OptionRow in _rows():
		row.custom_minimum_size.y = 108.0 if portrait else 72.0
	_device.visible = portrait
	_tips.columns = 1 if portrait else 2
	_show_device(_device.selected)


## Keep every mapping available without requiring horizontal scrolling.
func _show_device(index: int) -> void:
	var portrait := _device.visible
	_table.columns = 2 if portrait else 5
	for i in _table.get_child_count():
		var cell := _table.get_child(i) as Label
		cell.visible = not portrait or (i >= 5 and i % 5 in [0, index + 1])
		if i >= 5 and i % 5 != 0:
			cell.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if portrait else TextServer.AUTOWRAP_OFF
			cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL if portrait else Control.SIZE_FILL


func _add_control(table: GridContainer, what: String, one: Array[StringName], two: Array[StringName], touch: String) -> void:
	table.add_child(Look.title(what, 21))
	for text: String in [ControlNames.keys(one), ControlNames.keys(two), ControlNames.pad(one), touch]:
		var label := Look.body(text, 19)
		label.autowrap_mode = TextServer.AUTOWRAP_OFF
		label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		table.add_child(label)


## The buttons themselves are the real ones: [TouchControls] lets them be moved meanwhile.
func _build_touch() -> Control:
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override(&"separation", 12)
	var bar := HBoxContainer.new()
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_theme_constant_override(&"separation", 14)
	column.add_child(bar)
	bar.add_child(Look.title("Size", 24, Look.CREAM, 8))
	bar.add_child(_size)
	bar.add_child(Look.button("Reset", func() -> void:
		GameOptions.reset_touch()
		_touch_controls.arrange()
		_refresh()))
	_size.stepped.connect(func(by: int) -> void:
		GameOptions.step_touch_scale(by)
		_touch_controls.arrange()
		_refresh())
	var note := Look.title("Drag the buttons to where your thumb likes them.\nThe stick comes to wherever the other one lands.", 21, Look.SAND, 8)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(note)
	return column

#endregion
