class_name OnlineMenu
extends CanvasLayer
## Everything around an online fight. Two ways in: host a room, or join one by its
## code. Both lead to the room ([RoomView]), where each player chooses an animal, the
## host also the stage and the rules, and the fight starts when both are ready. During
## a fight it offers leaving, without pausing (the other player's fight goes on).
##
## What it shows follows from [member OnlineSession.status].

enum View { NONE, HOME, JOIN, ROOM, FIGHT }

const _UNSUPPORTED := "This build can't connect to other players: it was made without the WebRTC extension (tools/get_webrtc_native.sh). The Web version can."
const _UNREACHABLE := "Can't look for the room. Check your internet connection."
## Seconds until a room that isn't found is worth a word. The search goes on: the
## host's phone may be asleep while they send the code.
const _PATIENCE := 10.0
const _MARGIN := 24

var _match: Match
var _online: OnlineSession
var _view := View.NONE
## Whether somebody who isn't in a room is about to enter a code.
var _joining := false
## Why the last match ended, or what happened to the other player.
var _message := ""
## Whether this player has been in the room they're looking for.
var _was_inside := false
var _searched := 0.0
var _input_device := MenuInput.new(1)

var _shade := ColorRect.new()
var _backdrop := PaintBackdrop.new()
var _body := MarginContainer.new()
var _back: Button
var _heading: Label
var _home := VBoxContainer.new()
var _doors := BoxContainer.new()
var _host_button: SlantButton
var _join_button: SlantButton
var _notice: Label
var _entry := CodeEntry.new()
var _room: RoomView
var _fight := VBoxContainer.new()
var _resume: Button


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 30
	visible = false


func setup(match_node: Match) -> void:
	_match = match_node
	_online = match_node.online
	_online.status_changed.connect(_on_status_changed)
	_online.ended.connect(_on_ended)
	_online.interrupted.connect(_on_interrupted)
	_build()


func open() -> void:
	if visible:
		return
	visible = true
	_match.refresh_menus()
	_show_view()


func close() -> void:
	if not visible:
		return
	visible = false
	_view = View.NONE
	_message = ""
	_match.refresh_menus()


## Goes back to the room in the page's address, after the browser reloaded the page.
## Returns whether there is one.
func open_room_link() -> bool:
	var code := WebPage.room_code()
	if not RoomCode.is_valid(code) or not RtcLink.is_supported():
		return false
	if WebPage.hosted_room():
		_host(code)
	else:
		_joining = true
		_entry.code = RoomCode.clean(code)
		_join(code)
	open()
	return true


## What there is to show now.
func _wanted_view() -> View:
	if _online.rollback and not _match.has_results():
		return View.FIGHT
	if _online.rollback or _online.status == OnlineSession.Status.ROOM or _online.is_host and _online.status != OnlineSession.Status.OFFLINE:
		return View.ROOM
	if _joining or _online.status != OnlineSession.Status.OFFLINE:
		return View.JOIN
	return View.HOME


func _on_status_changed() -> void:
	_searched = 0.0
	if _online.status == OnlineSession.Status.ROOM:
		_was_inside = true
		_message = ""
		Sounds.confirm()
	if not _online.room_code.is_empty():
		WebPage.remember_room(_online.room_code, _online.is_host)


func _on_ended(reason: String) -> void:
	WebPage.remember_room("", false)
	# Somebody who never got in may have mistyped the code.
	_joining = _joining and not _was_inside
	_message = reason
	open()


func _on_interrupted(reason: String) -> void:
	# In the middle of choosing an animal, the room can wait.
	_message = reason
	if not _match.is_choosing():
		open()


func _process(delta: float) -> void:
	if not visible:
		return
	if _wanted_view() != _view:
		_show_view()
	match _view:
		View.HOME:
			_notice.text = _message if RtcLink.is_supported() else _UNSUPPORTED
			_notice.visible = not _notice.text.is_empty()
		View.JOIN:
			_searched += delta
			_refresh_join()
		View.ROOM:
			if _room.refresh(_message, _backdrop, delta):
				_wake()
	_move_focus(delta)


#region Actions

func _host(code: String = "") -> void:
	_message = ""
	_was_inside = false
	_joining = false
	_online.host_room(_match.slots[0].character, code)
	_match.offer_match()


func _join(code: String) -> void:
	_message = ""
	_was_inside = false
	_online.join_room(code, _match.slots[0].character)


func _start_joining() -> void:
	_message = ""
	_joining = true
	_entry.code = ""


func _toggle_ready() -> void:
	if _online.wants_round:
		_online.withdraw_round()
	elif _room.is_full():
		_match.offer_match()
		_online.request_round(_match.slots[0].character)


## The button in the corner.
func _go_back() -> void:
	match _view:
		View.JOIN:
			if _online.status == OnlineSession.Status.OFFLINE:
				_joining = false
				_message = ""
			else:
				_joining = not _was_inside
				_online.leave()
		View.ROOM:
			_online.leave()
		_:
			close()


## Special or Escape. Nobody should drop out of a room by accident.
func _step_back(event: InputEvent) -> void:
	Sounds.back()
	if _view == View.JOIN and not event is InputEventKey and _entry.erase():
		return
	if _view == View.ROOM:
		if _online.wants_round:
			_online.withdraw_round()
			return
		if not _back.has_focus():
			_back.grab_focus()
			return
	_go_back()

#endregion


#region Input

func _input(event: InputEvent) -> void:
	if not visible:
		return
	var key := event as InputEventKey
	if key and _view == View.JOIN and _type(key):
		get_viewport().set_input_as_handled()
		return
	if not MenuInput.is_control(event) and not event.is_action(InputActions.PAUSE):
		return
	get_viewport().set_input_as_handled()
	if event.is_action_pressed(InputActions.PAUSE):
		_step_back(event)
		return
	match _input_device.press(event):
		MenuInput.Press.CHOOSE:
			var focused := get_viewport().gui_get_focus_owner() as Button
			if focused and focused.is_visible_in_tree():
				if not focused.disabled:
					focused.pressed.emit()
			else:
				_first().grab_focus()
		MenuInput.Press.BACK:
			_step_back(event)


## Letters belong to the code here, also those that fight. Returns whether
## [param key] was for it.
func _type(key: InputEventKey) -> bool:
	if key.is_command_or_control_pressed():
		if key.pressed and not key.echo and key.keycode == KEY_V:
			_paste_soon()
		return key.keycode == KEY_V
	if key.keycode == KEY_BACKSPACE:
		if key.pressed:
			_entry.erase()
		return true
	if key.keycode == KEY_SPACE or key.keycode >= KEY_A and key.keycode <= KEY_Z:
		if key.pressed and not key.echo:
			_entry.type(OS.get_keycode_string(key.keycode) if key.keycode != KEY_SPACE else "")
		# Or W, A, S and D would also move the focus.
		_input_device.reset(true)
		return true
	return false


## In a browser, the text arrives a moment after the keys.
func _paste_soon() -> void:
	if WebPage.is_web():
		await get_tree().create_timer(0.1).timeout
	_entry.replace(DisplayServer.clipboard_get())


func _move_focus(delta: float) -> void:
	var direction := _input_device.poll(delta)
	if direction == Vector2i.ZERO:
		return
	var focused := get_viewport().gui_get_focus_owner()
	if not focused or not focused.is_visible_in_tree():
		_first().grab_focus()
		return
	var side: Side = SIDE_LEFT if direction.x < 0 else SIDE_RIGHT if direction.x > 0 else SIDE_TOP if direction.y < 0 else SIDE_BOTTOM
	var next := focused.find_valid_focus_neighbor(side)
	if next:
		next.grab_focus()


func _first() -> Control:
	match _view:
		View.HOME when RtcLink.is_supported():
			return _host_button
		View.JOIN when _entry.editable:
			return _entry.first()
		View.ROOM:
			return _room.first()
		View.FIGHT:
			return _resume
	return _back


## Puts the focus where a keyboard or gamepad starts. Fingers need none.
func _wake() -> void:
	_input_device.reset(true)
	if GameInput.device == GameInput.Device.TOUCH:
		get_viewport().gui_release_focus()
	else:
		_first().grab_focus.call_deferred()

#endregion


#region Showing

func _show_view() -> void:
	_view = _wanted_view()
	_home.visible = _view == View.HOME
	_entry.visible = _view == View.JOIN
	_room.visible = _view == View.ROOM
	_backdrop.visible = _room.visible
	_shade.visible = not _room.visible
	_fight.visible = _view == View.FIGHT
	_heading.text = ["", "Online PvP", "Join a room", "Room", "Online fight"][_view]
	_back.text = "Leave" if _view == View.ROOM else "Back"
	if _view == View.JOIN:
		_refresh_join()
	elif _view == View.ROOM:
		_room.refresh(_message, _backdrop, 0.0)
	_lay_out()
	_wake()


func _refresh_join() -> void:
	var offline := _online.status == OnlineSession.Status.OFFLINE
	if _entry.editable != offline:
		_entry.editable = offline
		_wake()
	if offline:
		_entry.show_status("Enter the code your opponent sent you" if _message.is_empty() else _message, not _message.is_empty())
	elif _online.is_room_unreachable():
		_entry.show_status(_UNREACHABLE, true)
	elif _online.failed_attempts >= 2:
		_entry.show_status(RoomView.BLOCKED, true)
	elif _online.status == OnlineSession.Status.CONNECTING:
		_entry.show_status("Found it! Connecting…", false)
	elif _was_inside:
		_entry.show_status("Lost the connection. Getting back to the room…", true)
	elif _searched > _PATIENCE:
		_entry.show_status("No room found yet. Check the code, and that your opponent still has the room open.", true)
	else:
		_entry.show_status("Looking for the room…", false)


func _build() -> void:
	_shade.color = Color(Look.INK, 0.72)
	add_child(Look.fill(_shade))
	add_child(_backdrop)
	var safe := SafeArea.new()
	add_child(safe)
	var margins := MarginContainer.new()
	for side: StringName in [&"margin_left", &"margin_right"]:
		margins.add_theme_constant_override(side, _MARGIN)
	for side: StringName in [&"margin_top", &"margin_bottom"]:
		margins.add_theme_constant_override(side, 14)
	safe.add_child(Look.fill(margins))
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override(&"separation", 10)
	margins.add_child(rows)
	var bar := HBoxContainer.new()
	bar.custom_minimum_size.y = 58.0
	bar.add_theme_constant_override(&"separation", 18)
	rows.add_child(bar)
	_back = Look.back_button(_go_back)
	bar.add_child(_back)
	_heading = Look.title("", 38, Look.CREAM, 12)
	bar.add_child(_heading)
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rows.add_child(_body)

	_build_home()
	_entry.completed.connect(_join)
	_room = RoomView.new(_match)
	_room.ready_pressed.connect(_toggle_ready)
	_room.fighter_pressed.connect(_match.open_online_select.bind(SelectScreen.Page.FIGHTERS))
	_room.stage_pressed.connect(_match.open_online_select.bind(SelectScreen.Page.STAGE))
	_build_fight()
	for view: Control in [_home, _entry, _room, _fight]:
		view.visible = false
		_body.add_child(view)
	get_viewport().size_changed.connect(_lay_out)
	_lay_out()


func _build_home() -> void:
	_home.alignment = BoxContainer.ALIGNMENT_CENTER
	_home.add_theme_constant_override(&"separation", 24)
	_notice = Look.body("", 24, Look.AMBER)
	_notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_home.add_child(_notice)
	_doors.alignment = BoxContainer.ALIGNMENT_CENTER
	_doors.add_theme_constant_override(&"separation", 12)
	_home.add_child(_doors)
	_host_button = _door("Host a room", "Get a code to send to a friend", _host, true)
	_join_button = _door("Join a room", "Enter the code a friend sent you", _start_joining, false)


func _door(title: String, text: String, action: Callable, primary: bool) -> SlantButton:
	var button := SlantButton.new(SlantButton.Sign.NONE, action, primary, 52)
	button.text = title
	for state: StringName in [&"normal", &"hover", &"pressed", &"disabled"]:
		button.get_theme_stylebox(state).content_margin_bottom = 44.0
	button.disabled = not RtcLink.is_supported()
	var label := Look.title(text, 23, Color(Look.INK, 0.8) if primary else Look.SAND)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.add_child(label)
	label.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	label.offset_top = 26.0
	_doors.add_child(button)
	return button


func _build_fight() -> void:
	_fight.alignment = BoxContainer.ALIGNMENT_CENTER
	_fight.add_theme_constant_override(&"separation", 16)
	var text := Look.title("The fight goes on while this menu is open", 26, Look.SAND, 8)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_fight.add_child(text)
	_resume = Look.button("Resume", close, true, 32)
	_fight.add_child(_resume)
	_fight.add_child(Look.button("Leave fight", _online.leave))


func _lay_out() -> void:
	var screen := get_viewport().get_visible_rect().size
	var portrait := screen.y > screen.x
	_back.custom_minimum_size.y = 72.0 if portrait else 54.0
	_doors.vertical = portrait
	for door: Button in _doors.get_children():
		door.custom_minimum_size = Vector2(540.0, 230.0) if portrait else Vector2(570.0, 280.0)
	_entry.lay_out(portrait)
	for button in _fight.get_children():
		if button is Button:
			button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			button.custom_minimum_size = Vector2(360.0, 84.0 if portrait else 66.0)

#endregion
