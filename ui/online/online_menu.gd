class_name OnlineMenu
extends CanvasLayer
## Everything to start and run an online match: open or join a room by its code, or
## swap invite codes when no room server can be reached. The fighter, stage and rules
## are chosen on the select screen. During a match it offers leaving, without pausing
## (the other player's fight goes on). The page shown follows [member OnlineSession.status].

## Pages while offline. The others follow from the session's status.
enum _Page { HOME, JOIN, INVITE }

const _WIDTH := 620.0
const _HINT := Look.SAND
const _ALERT := Look.AMBER
const _UNREACHABLE := "No room server answers. Check your connection, or use invite codes instead."
const _BLOCKED := "You found each other, but the direct connection keeps failing. Some mobile networks block it: try Wi-Fi on one of the devices."

var _match: Match
var _online: OnlineSession
var _page := _Page.HOME
## Why the last match ended or an entry was refused.
var _message := ""
var _was_playing := false
## What the shown page was built for.
var _built: Array = []

var _content := VBoxContainer.new()
var _hint: Label
var _choice_rows: Array[BoxContainer] = []
var _entries: Array[BoxContainer] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 30
	visible = false
	get_viewport().size_changed.connect(_layout)
	_layout()
	_content.add_theme_constant_override(&"separation", 14)
	MenuPanel.add_to(self).add_child(_content)


func setup(match_node: Match) -> void:
	_match = match_node
	_online = match_node.online
	_online.status_changed.connect(_on_status_changed)
	_online.ended.connect(_on_ended)


## Opens the page for the current status.
func open() -> void:
	if visible:
		return
	visible = true
	_match.refresh_menus()
	_built = []


func close() -> void:
	visible = false
	_match.refresh_menus()
	_message = ""


## Goes to the room in the page's address: from a shared link, or because the
## browser reloaded the page during a match.
## Returns whether there is one.
func open_room_link() -> bool:
	var code := WebPage.room_code()
	if not RoomCode.is_valid(code) or not RtcLink.is_supported():
		return false
	if WebPage.hosted_room():
		_match.offer_match()
		_online.host_room(_fighter(), code)
	else:
		_page = _Page.JOIN
	open()
	return true


func _unhandled_input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed(InputActions.PAUSE) or event.is_action_pressed(&"ui_cancel")):
		Sounds.back()
		close()
		get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	if not visible:
		return
	# Codes appear a moment after their page.
	var wanted := [_online.status, _page, _online.get_code(), _message]
	if wanted != _built:
		_built = wanted
		_build()
	if _hint:
		_hint.text = _UNREACHABLE if _online.is_room_unreachable() else _BLOCKED if _online.failed_attempts >= 2 else ""
		_hint.visible = not _hint.text.is_empty()


func _on_status_changed() -> void:
	var playing := _online.rollback != null
	if playing and not _was_playing:
		close()
	_was_playing = playing
	if not _online.room_code.is_empty():
		WebPage.remember_room(_online.room_code, _online.is_host)


func _on_ended(reason: String) -> void:
	WebPage.remember_room("", false)
	_was_playing = false
	_page = _Page.HOME
	_message = reason
	if not reason.is_empty():
		open()
	_match.refresh_menus()


#region Pages

func _build() -> void:
	for child in _content.get_children():
		child.queue_free()
	_hint = null
	_choice_rows.clear()
	_entries.clear()
	match _online.status:
		OnlineSession.Status.OFFLINE:
			match _page:
				_Page.JOIN:
					_build_join()
				_Page.INVITE:
					_build_invite()
				_:
					_build_home()
		OnlineSession.Status.WAITING:
			_build_room()
		OnlineSession.Status.EXCHANGING:
			_build_exchange()
		OnlineSession.Status.PLAYING, OnlineSession.Status.RECONNECTING:
			_build_match()
		_:
			_build_progress()
	_layout()


func _build_home() -> void:
	_add_title("Play online")
	_add_message()
	if not RtcLink.is_supported():
		_add_text("This build can't connect to other players: it was made without the WebRTC extension (tools/get_webrtc_native.sh). The Web version can.", _ALERT)
		_focus(_add_buttons([["Back", close]]))
		return
	_add_choice("Your fighter", _match.roster[_fighter()].head, _match.roster[_fighter()].display_name, SelectScreen.Page.FIGHTERS)
	_add_choice("If you host", _match.stages[_match.stage_index].picture, "%s\n%s" % [_match.stages[_match.stage_index].display_name,
			_match.rules.summary()], SelectScreen.Page.STAGE)
	_focus(_add_buttons([["Open a room", _host_room], ["Join a room", _open_page.bind(_Page.JOIN)]]))
	_add_text("Share the room's code or link with one other player. The fight runs directly between your two devices, so they learn each other's network address.")
	_add_buttons([["Use invite codes", _open_page.bind(_Page.INVITE)], ["Back", close]])


func _build_join() -> void:
	_add_title("Join a room")
	_add_message()
	var linked := WebPage.room_code()
	if RoomCode.is_valid(linked):
		_add_code(RoomCode.format(linked))
		_focus(_add_buttons([["Join", _join_room.bind(linked)], ["Other room", func() -> void:
			WebPage.remember_room("", false)
			_built = []], ["Back", _leave_link]]))
		return
	var field := _add_entry("Room code", "Enter the 8 letters and digits", _join_room, "Join")
	if field:
		field.grab_focus.call_deferred()
	_add_buttons([["Back", _open_page.bind(_Page.HOME)]])


func _build_invite() -> void:
	_add_title("Invite codes")
	_add_message()
	_add_text("Works without a room server. One player makes an invite code and sends it in any chat, the other answers with a reply code. Keep the game open while you wait.")
	_focus(_add_buttons([["Make an invite code", _host_by_invite]]))
	_add_entry("Got one?", "Paste the invite code", _join_by_invite, "Use invite code")
	_add_buttons([["Back", _open_page.bind(_Page.HOME)]])


func _build_room() -> void:
	_add_title("Your room")
	_add_code(RoomCode.format(_online.room_code))
	_add_text("Waiting for the other player. The fight starts as soon as they join; until then you can fight a CPU.")
	var link := WebPage.room_link(_online.room_code)
	var buttons: Array[Array] = [["Copy link", _copy.bind(link)] if not link.is_empty() \
			else ["Copy code", _copy.bind(RoomCode.format(_online.room_code))]]
	if WebPage.can_share():
		buttons.push_front(["Share", WebPage.share.bind("Fight me in Animal Fight 2: " + link)])
	_focus(_add_buttons(buttons))
	_add_hint()
	_add_buttons([["Play while waiting", _match.play_while_waiting], ["Close room", _online.leave]])


func _build_exchange() -> void:
	var code := _online.get_code()
	_add_title("Your invite code" if _online.is_host else "Your reply code")
	_add_message()
	if code.is_empty():
		_add_text("Making the code…")
	else:
		_add_code(code, 16)
		_add_text("1. Send this code to the other player." if _online.is_host
				else "Send this code back. The fight starts when the other player has entered it.")
		var name := "invite" if _online.is_host else "reply"
		var buttons: Array[Array] = [["Copy %s code" % name, _copy.bind(code)]]
		if WebPage.can_share():
			buttons.push_front(["Share", WebPage.share.bind(code)])
		_focus(_add_buttons(buttons))
		if _online.is_host:
			_add_entry("2. Their reply", "Paste the reply code", _accept_reply, "Connect")
	_add_buttons([["Cancel", _online.leave]])


func _build_progress() -> void:
	var searching := _online.status == OnlineSession.Status.SEARCHING
	_add_title("Looking for the room…" if searching else "Connecting…")
	if searching:
		_add_code(RoomCode.format(_online.room_code))
		_add_text("The other player has to have the room open.")
	_add_hint()
	_focus(_add_buttons([["Cancel", _online.leave]]))


func _build_match() -> void:
	_add_title("Online match")
	_add_text("The fight goes on while this menu is open.")
	_focus(_add_buttons([["Resume", close], ["Leave match", _online.leave]]))

#endregion


#region Actions

func _open_page(page: _Page) -> void:
	_page = page
	_message = ""


func _leave_link() -> void:
	WebPage.remember_room("", false)
	_open_page(_Page.HOME)


## This player's fighter, an index in the roster.
func _fighter() -> int:
	return _match.slots[0].character


func _host_room() -> void:
	_message = ""
	_match.offer_match()
	_online.host_room(_fighter())


func _host_by_invite() -> void:
	_match.offer_match()
	_online.host_by_invite(_fighter())


func _join_room(code: String) -> void:
	if RoomCode.is_valid(code):
		_message = ""
		_online.join_room(code, _fighter())
	else:
		_message = "A room code has 8 letters and digits. \"%s\" isn't one." % code.left(20)


func _join_by_invite(code: String) -> void:
	_message = "" if _online.join_by_invite(code, _fighter()) \
			else "That isn't a complete invite code. Copy all of it and try again."


func _accept_reply(code: String) -> void:
	_message = "" if _online.accept_reply(code) \
			else "That isn't a complete reply code. Copy all of it and try again."


func _copy(text: String) -> void:
	if WebPage.is_web():
		WebPage.copy(text)
	else:
		DisplayServer.clipboard_set(text)

#endregion


#region Building blocks

func _add_title(text: String) -> void:
	_content.add_child(Look.title(text, 44))


func _add_text(text: String, color: Color = _HINT) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override(&"font_size", 19)
	label.add_theme_color_override(&"font_color", color)
	_content.add_child(label)
	return label


func _add_message() -> void:
	if not _message.is_empty():
		_add_text(_message, _ALERT)


## A line about connection problems, shown while there are any.
func _add_hint() -> void:
	_hint = _add_text("", _ALERT)
	_hint.visible = false


func _add_code(code: String, font_size: int = 60) -> void:
	# The plain font: in a code, 0 and O or 1 and l must not look alike.
	var label := Look.body(code, font_size)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	_content.add_child(label)


## What's chosen, with a picture, and a button that opens the select screen's [param page].
func _add_choice(title: String, picture: Texture2D, text: String, page: SelectScreen.Page) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 16)
	var label := Look.body(title, 19, _HINT)
	label.custom_minimum_size.x = 120.0
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var description := BoxContainer.new()
	description.add_theme_constant_override(&"separation", 6)
	description.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_choice_rows.append(description)
	description.add_child(label)
	var tint := _match.roster[_fighter()].color if page == SelectScreen.Page.FIGHTERS else Color.WHITE
	var tile := TilePicture.new(picture, tint, 12.0)
	tile.custom_minimum_size = Vector2(72.0 * picture.get_width() / picture.get_height(), 72.0)
	var holder := HBoxContainer.new()
	holder.custom_minimum_size.x = 128.0
	holder.add_child(tile)
	row.add_child(holder)
	var chosen := Look.title(text, 24)
	chosen.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chosen.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	chosen.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.add_child(chosen)
	row.add_child(description)
	row.add_child(Look.button("Change", _match.open_online_select.bind(page)))
	_content.add_child(row)


## A row of buttons from [text, action] pairs. Returns the first.
func _add_buttons(buttons: Array[Array]) -> Button:
	var row := BoxContainer.new()
	_entries.append(row)
	row.add_theme_constant_override(&"separation", 12)
	_content.add_child(row)
	for entry in buttons:
		var button := Look.button(entry[0], entry[1])
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(button)
	return row.get_child(0) as Button


## A text field with a button that calls [param action] with the text. In the
## browser, the game's fields get no keyboard on touch screens, and pasting gives
## them the text of the time before. So there, pasting (or the button, while the
## field is empty) opens a dialog of the browser, and touch screens get only the
## button; returns null then.
func _add_entry(title: String, placeholder: String, action: Callable, button_text: String) -> LineEdit:
	var submit := func(text: String) -> void:
		if not text.strip_edges().is_empty():
			action.call(text)
	var ask := func() -> void: submit.call(WebPage.prompt(placeholder + ":"))
	if WebPage.is_web() and GameInput.device == GameInput.Device.TOUCH:
		_add_buttons([["%s…" % button_text, ask]])
		return null
	var row := BoxContainer.new()
	_entries.append(row)
	row.add_theme_constant_override(&"separation", 12)
	_content.add_child(row)
	var label := Label.new()
	label.text = title
	row.add_child(label)
	var field := LineEdit.new()
	field.placeholder_text = placeholder
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	field.custom_minimum_size = Vector2(0.0, 56.0)
	field.text_submitted.connect(submit)
	row.add_child(field)
	var button := Button.new()
	button.text = button_text
	button.pressed.connect(func() -> void:
		if WebPage.is_web() and field.text.is_empty():
			ask.call()
		else:
			submit.call(field.text))
	if WebPage.is_web():
		field.gui_input.connect(func(event: InputEvent) -> void:
			if event.is_action_pressed(&"ui_paste"):
				field.accept_event()
				ask.call())
	row.add_child(button)
	return field


func _layout() -> void:
	var screen := get_viewport().get_visible_rect().size
	var portrait := screen.y > screen.x
	_content.custom_minimum_size.x = 536.0 if portrait else _WIDTH
	for row in _choice_rows:
		row.vertical = portrait
	for row in _entries:
		row.vertical = portrait
	for row in _content.get_children():
		if row is BoxContainer:
			for child in row.get_children():
				if child is Button:
					child.custom_minimum_size.y = 72.0 if portrait else 54.0


func _focus(button: Button) -> void:
	button.grab_focus.call_deferred()

#endregion
