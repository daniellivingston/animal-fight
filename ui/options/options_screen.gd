class_name OptionsScreen
extends MenuPage
## The options: a list of settings, a view to arrange the touch buttons in, and one
## that explains the controls. Everything counts at once and is saved on leaving.

enum _View { LIST, CONTROLS, TOUCH }

const _TAP_JUMP: Array[String] = ["Auto", "On", "Off"]
const _LAYOUTS: Array[String] = ["WASD", "Arrows"]

var _view := _View.LIST
var _views: Array[Control] = [null, null, null]
const SettingsButton := preload("res://ui/options/settings_button.gd")

var _shake := SettingsButton.new("Screen shake when hit heavy")
var _music := SettingsButton.new("Music")
var _effects := SettingsButton.new("Sound effects")
var _tap_jump := SettingsButton.new("Tap to jump (touchscreen only)")
var _layout := SettingsButton.new("Keyboard, when alone")
var _fullscreen := SettingsButton.new("Fullscreen")
var _touch := SettingsButton.new("Touch buttons", true)
var _controls := SettingsButton.new("Controls", true)
var _hitboxes := SettingsButton.new("Hitboxes")
var _info := SettingsButton.new("Training info")
var _debug := SettingsButton.new("AI debug")
var _header: HBoxContainer
var _header_parent: Container
var _list_panel: PanelContainer
var _list_contents: VBoxContainer
var _list_columns: BoxContainer
var _guide: ControlsView
## The view that arranging the touch buttons goes back to.
var _arranging_from := _View.LIST
var _size := Stepper.new(110.0)
var _touch_controls: TouchControls


func _build() -> void:
	_touch_controls = _match.touch_controls()
	_header = _back.get_parent()
	_header_parent = _header.get_parent()
	for view: Control in [_build_list(), _build_controls(), _build_touch()]:
		_body.add_child(view)
		_views[_body.get_child_count() - 1] = view
	_show_view(_View.LIST)


func _fit_header(portrait: bool) -> void:
	var listing := _view == _View.LIST
	_back.custom_minimum_size = Vector2(114 if listing else 56, 60 if listing else (72 if portrait else 54))
	_heading.add_theme_font_size_override(&"font_size", 56 if listing else 38)


func _shade_over_menu() -> float:
	return 0.76


func _first() -> Control:
	match _view:
		_View.LIST:
			return _shake
		_View.CONTROLS:
			return _guide.first()
	return _back


func go_back() -> void:
	if _view == _View.LIST:
		leave()
	elif _view == _View.TOUCH and _arranging_from == _View.CONTROLS:
		_show_view(_View.CONTROLS)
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
	var row := focused as SettingsButton
	if row and direction.y:
		var rows: Array[Control] = []
		for option in [_shake, _music, _effects, _tap_jump, _layout, _fullscreen, _touch, _controls, _hitboxes, _info, _debug]:
			if option.visible:
				rows.append(option)
		var next := rows.find(row) + direction.y
		(_back if next < 0 else rows[next % rows.size()]).grab_focus()
		return true
	if direction.x == 0 or not row or row == _touch or row == _controls:
		return false
	row.stepped.emit(direction.x)
	Sounds.move()
	return true


func _show_view(view: _View) -> void:
	_view = view
	_arranging_from = _View.LIST
	var header_parent: Container = _list_contents if view == _View.LIST else _header_parent
	if _header.get_parent() != header_parent:
		_header.reparent(header_parent, false)
		header_parent.move_child(_header, 0)
	var portrait := get_viewport().get_visible_rect().size.aspect() < 1.0
	_fit_header(portrait)
	_place_tabs(portrait)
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
	_layout.show_value(_LAYOUTS[GameOptions.keyboard_layout])
	var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	_fullscreen.show_value("On" if full else "Off", full)
	_touch.show_value("Arrange")
	_controls.show_value("Show")
	var keys := GameInput.device == GameInput.Device.KEYBOARD_MOUSE
	_hitboxes.set_title("Hitboxes (F1)" if keys else "Hitboxes")
	_info.set_title("Training info (F2)" if keys else "Training info")
	_debug.set_title("AI debug (F3)" if keys else "AI debug")
	_hitboxes.show_value("On" if DebugSettings.show_hitboxes else "Off", DebugSettings.show_hitboxes)
	_info.show_value("On" if DebugSettings.show_training_info else "Off", DebugSettings.show_training_info)
	_debug.show_value("On" if DebugSettings.show_ai_debug else "Off", DebugSettings.show_ai_debug)
	_size.show_value("%d%%" % roundi(GameOptions.touch_scale * 100.0))


static func _percent(volume: float) -> String:
	return "%d%%" % roundi(volume * 100.0) if volume > 0.0 else "Off"


func _unhandled_input(event: InputEvent) -> void:
	if not _leaving and DebugSettings.handle_shortcut(event):
		get_viewport().set_input_as_handled()
		_refresh()


func _toggle(_by: int, action: StringName) -> void:
	DebugSettings.toggle(action)
	_refresh()


func _notification(what: int) -> void:
	# Browsers and window managers take their time to change to fullscreen.
	if what == NOTIFICATION_WM_SIZE_CHANGED and is_node_ready() and _match:
		_refresh()


#region Building

func _build_list() -> Control:
	var area := Control.new()
	area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_list_panel = PanelContainer.new()
	_list_panel.oversampling_with_scale = CanvasItem.OVERSAMPLING_WITH_SCALE_ENABLED
	var background := Look.box(Color(0.125, 0.094, 0.073, 0.96), 24, 26)
	background.border_color = Color(0.40, 0.28, 0.15)
	background.set_border_width_all(2)
	_list_panel.add_theme_stylebox_override(&"panel", background)
	area.add_child(_list_panel)

	_list_contents = VBoxContainer.new()
	_list_contents.add_theme_constant_override(&"separation", 19)
	_list_panel.add_child(_list_contents)
	var divider := ColorRect.new()
	divider.color = Look.AMBER.darkened(0.28)
	divider.custom_minimum_size.y = 2
	divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_list_contents.add_child(divider)
	_list_columns = BoxContainer.new()
	_list_columns.add_theme_constant_override(&"separation", 24)
	_list_contents.add_child(_list_columns)
	for group in [[_shake, _music, _effects, _tap_jump, _layout, _fullscreen], [_touch, _controls, _hitboxes, _info, _debug]]:
		var column := VBoxContainer.new()
		column.custom_minimum_size.x = 516
		column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		column.add_theme_constant_override(&"separation", 10)
		_list_columns.add_child(column)
		for option in group:
			column.add_child(option)

	area.resized.connect(_fit_list.bind(area))
	_list_panel.minimum_size_changed.connect(_fit_list.bind(area))
	_layout.visible = not OS.has_feature("mobile")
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
	_layout.stepped.connect(func(by: int) -> void:
		GameOptions.keyboard_layout = posmod(GameOptions.keyboard_layout + by, _LAYOUTS.size()) as KeyboardLayout.Layout
		_match.refresh_keyboard()
		_refresh())
	_fullscreen.stepped.connect(func(_by: int) -> void:
		Match.toggle_fullscreen()
		_refresh())
	_touch.pressed.connect(_show_view.bind(_View.TOUCH))
	_controls.pressed.connect(func() -> void:
		_guide.open(_match.is_keyboard_shared())
		_show_view(_View.CONTROLS))
	_hitboxes.stepped.connect(_toggle.bind(InputActions.TOGGLE_HITBOXES))
	_info.stepped.connect(_toggle.bind(InputActions.TOGGLE_TRAINING_INFO))
	_debug.stepped.connect(_toggle.bind(InputActions.TOGGLE_AI_DEBUG))
	return area


func _fit_list(area: Control) -> void:
	if area.size.x <= 0 or area.size.y <= 0:
		return
	_list_columns.vertical = get_viewport().get_visible_rect().size.aspect() < 1.0
	var extent := _list_panel.get_combined_minimum_size()
	if extent.x <= 0 or extent.y <= 0:
		return
	var zoom := minf(area.size.x * 0.95 / extent.x, area.size.y * 0.94 / extent.y)
	_list_panel.size = extent
	_list_panel.scale = Vector2.ONE * zoom
	_list_panel.position = (area.size - extent * zoom) * 0.5


func _build_controls() -> Control:
	_guide = ControlsView.new(_touch_controls, _match.stages[_match.stage_index].picture)
	_guide.layout_chosen.connect(func(layout: KeyboardLayout.Layout) -> void:
		GameOptions.keyboard_layout = layout
		_match.refresh_keyboard())
	_guide.arrange_pressed.connect(func() -> void:
		_show_view(_View.TOUCH)
		_arranging_from = _View.CONTROLS)
	return _guide


func _layout_page(portrait: bool) -> void:
	_fit_header(portrait)
	_fit_list(_views[_View.LIST])
	_place_tabs(portrait)


func _place_tabs(portrait: bool) -> void:
	_guide.layout(portrait, _header if _view == _View.CONTROLS else null)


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
