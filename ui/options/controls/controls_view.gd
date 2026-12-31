class_name ControlsView
extends VBoxContainer
## The part of the options about the controls: a picture of the keyboard, the gamepad
## or the phone, and a card for everything a player can do. Whatever is pointed at or
## has the focus is shown on the picture.

## The player wants other keys while alone.
signal layout_chosen(layout: KeyboardLayout.Layout)
signal arrange_pressed

enum Keys { WASD, ARROWS, TWO }

const _DEVICES: Array[String] = ["Keyboard", "Gamepad", "Touch"]
const _KEYS: Array[String] = ["WASD", "Arrows", "Two players"]

var device := ControlGuide.Device.KEYBOARD
var _two := false
## The tabs, which stand beside the heading when there's room.
var _tab_row := HBoxContainer.new()
## On the picture: what it shows, and the choices there are.
var _bar := BoxContainer.new()
var _tabs: Array[Button] = []
var _choices: Array[Button] = []
var _choice_row := HBoxContainer.new()
var _arrange: Button
var _note: Label
var _keyboard := KeyboardPicture.new()
var _gamepad := GamepadPicture.new()
var _touch: TouchPicture
var _cards: Array[ControlCard] = []
var _grid := GridContainer.new()
var _pointed := &""
## Chosen with a finger, which has no focus.
var _tapped := &""


func _init(touch_controls: TouchControls, scene: Texture2D) -> void:
	_touch = TouchPicture.new(touch_controls, scene)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override(&"separation", 10)
	_build_tabs()
	_build_pictures()
	_grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_grid.add_theme_constant_override(&"h_separation", 10)
	_grid.add_theme_constant_override(&"v_separation", 10)
	add_child(_grid)
	for what in ControlGuide.CARDS:
		var card := ControlCard.new(what)
		_grid.add_child(card)
		_cards.append(card)
		card.mouse_entered.connect(_point.bind(what))
		card.mouse_exited.connect(_point.bind(&""))
		card.pressed.connect(func() -> void: _tapped = &"" if _tapped == what else what)


func _ready() -> void:
	Input.joy_connection_changed.connect(refresh.unbind(2))


## Starts with what the player has in their hands. [param two]: two people are playing.
func open(two: bool) -> void:
	_two = two
	match GameInput.device:
		GameInput.Device.GAMEPAD:
			device = ControlGuide.Device.GAMEPAD
		GameInput.Device.TOUCH:
			device = ControlGuide.Device.TOUCH
		_:
			device = ControlGuide.Device.KEYBOARD
	refresh()


## Where a keyboard or gamepad starts.
func first() -> Control:
	return _tabs[device]


## [param header] is the row with the heading, or null while something else needs it.
func layout(portrait: bool, header: Container) -> void:
	var parent: Container = header if header and not portrait else self
	if _tab_row.get_parent() != parent:
		_tab_row.reparent(parent, false)
		if parent == self:
			move_child(_tab_row, 0)
	_bar.vertical = portrait
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if portrait else HORIZONTAL_ALIGNMENT_LEFT
	_grid.columns = 2 if portrait else 4


func refresh() -> void:
	_tapped = &""
	for i in _tabs.size():
		_tabs[i].theme_type_variation = &"PrimaryButton" if i == device else &""
	var chosen := Keys.TWO if _two else int(GameOptions.keyboard_layout)
	for i in _choices.size():
		_choices[i].theme_type_variation = &"PrimaryButton" if i == chosen else &""
	_choice_row.visible = device == ControlGuide.Device.KEYBOARD
	_arrange.visible = device == ControlGuide.Device.TOUCH
	_keyboard.visible = device == ControlGuide.Device.KEYBOARD
	_gamepad.visible = device == ControlGuide.Device.GAMEPAD
	_touch.visible = device == ControlGuide.Device.TOUCH
	_keyboard.show_layout(GameOptions.keyboard_layout, _two)
	match device:
		ControlGuide.Device.KEYBOARD:
			_note.text = "Player 1 is orange, player 2 is blue" if _two else "Your keys when you play alone"
		ControlGuide.Device.GAMEPAD:
			_note.text = "The first gamepad is player 1, the second is player 2"
		ControlGuide.Device.TOUCH:
			_note.text = "The stick comes to wherever your left thumb lands"
	for card in _cards:
		_explain(card)


func _process(_delta: float) -> void:
	if not is_visible_in_tree():
		return
	var shown := _pointed
	if shown.is_empty():
		var focused := get_viewport().gui_get_focus_owner() as ControlCard
		shown = focused.what if focused else _tapped
	for picture: DevicePicture in [_keyboard, _gamepad, _touch]:
		picture.shown = shown


func _point(what: StringName) -> void:
	_pointed = what


func _show_device(index: int) -> void:
	device = index as ControlGuide.Device
	refresh()


func _choose_keys(index: int) -> void:
	_two = index == Keys.TWO
	if not _two:
		layout_chosen.emit(index as KeyboardLayout.Layout)
	refresh()


func _explain(card: ControlCard) -> void:
	var names := PackedStringArray()
	var colors := PackedColorArray()
	var color := ControlGuide.COLORS[card.what]
	match device:
		ControlGuide.Device.KEYBOARD:
			for slot in ([1, 2] if _two else [1]):
				var events: Array[InputEventKey] = []
				for action in ControlGuide.actions(card.what, PlayerActions.new(slot)):
					events.append_array(KeyboardLayout.keys(action, KeyboardLayout.Layout.WASD if _two else GameOptions.keyboard_layout))
				for text in ControlNames.chips(events, _two):
					names.append(text)
					colors.append(Look.PLAYERS[slot - 1] if _two else color)
		ControlGuide.Device.GAMEPAD:
			names = ControlNames.pad_chips(ControlGuide.actions(ControlGuide.MOVE if card.what == ControlGuide.WALK else card.what, PlayerActions.new(1)))
			if card.what == ControlGuide.WALK:
				names = names.slice(0, 1)
		ControlGuide.Device.TOUCH:
			match card.what:
				ControlGuide.MOVE, ControlGuide.WALK:
					names = ["Stick"]
				ControlGuide.SMASH:
					names = ["Stick", "Attack"]
					colors = [ControlGuide.COLORS[ControlGuide.MOVE], ControlGuide.COLORS[ControlGuide.ATTACK]]
				ControlGuide.JUMP:
					names = ["Jump", "Flick up"] if GameInput.tap_jump != GameInput.TapJump.OFF else ["Jump"]
				_:
					names = [ControlGuide.NAMES[card.what]]
	while colors.size() < names.size():
		colors.append(color)
	card.explain(ControlGuide.tip(card.what, device), names, colors)


func _build_tabs() -> void:
	_tab_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tab_row.add_theme_constant_override(&"separation", 8)
	add_child(_tab_row)
	for text in _DEVICES:
		var tab := Look.button(text, _show_device.bind(_tabs.size()), false, 23)
		tab.custom_minimum_size.x = 138.0
		_tab_row.add_child(tab)
		_tabs.append(tab)


func _build_bar(parent: Container) -> void:
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.add_theme_constant_override(&"separation", 6)
	parent.add_child(_bar)
	_note = Look.title("", 19, Look.SAND)
	_note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_note.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_bar.add_child(_note)
	var right := HBoxContainer.new()
	right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right.custom_minimum_size.y = 46.0
	right.alignment = BoxContainer.ALIGNMENT_CENTER
	_bar.add_child(right)
	_choice_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_choice_row.add_theme_constant_override(&"separation", 6)
	right.add_child(_choice_row)
	for text in _KEYS:
		var choice := Look.button(text, _choose_keys.bind(_choices.size()), false, 19)
		choice.custom_minimum_size = Vector2(100.0, 46.0)
		choice.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_choice_row.add_child(choice)
		_choices.append(choice)
	_arrange = Look.button("Move the buttons", arrange_pressed.emit, false, 19)
	_arrange.custom_minimum_size.y = 46.0
	_arrange.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	right.add_child(_arrange)


func _build_pictures() -> void:
	var panel := PanelContainer.new()
	var style := Look.box(Color(Look.INK, 0.8), 20, 12)
	style.border_color = Color(0.40, 0.28, 0.15)
	style.set_border_width_all(2)
	panel.add_theme_stylebox_override(&"panel", style)
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(panel)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override(&"separation", 2)
	panel.add_child(rows)
	_build_bar(rows)
	for picture: DevicePicture in [_keyboard, _gamepad, _touch]:
		picture.size_flags_vertical = Control.SIZE_EXPAND_FILL
		picture.custom_minimum_size.y = 170.0
		picture.pointed.connect(_point)
		rows.add_child(picture)
