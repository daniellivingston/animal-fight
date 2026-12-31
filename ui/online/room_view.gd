class_name RoomView
extends Control
## The room where both players get ready: its code, their animals, and the stage and
## rules the host has picked. The host stands on the left, as in the fight.

signal ready_pressed
signal fighter_pressed
signal stage_pressed

const _UNREACHABLE := "Can't open the room. Check your internet connection."
const BLOCKED := "You found each other, but can't connect. Some mobile networks block it: try Wi-Fi on one of the devices."
const _MIDDLE := 372.0
const _GAP := 14.0
const _CODE_SIZE := 48
const _CODE_WIDTH := 212.0

var _match: Match
var _online: OnlineSession
var _sides: Array[RoomSide] = [RoomSide.new(0), RoomSide.new(1)]
var _code_box := PanelContainer.new()
var _code: Label
var _copy: Button
var _stage_box := PanelContainer.new()
var _picture := TilePicture.new(null, Color.WHITE, 12.0)
var _stage_name: Label
var _rules: Label
var _change_stage: Button
var _ready_button: SlantButton
var _unready_button: SlantButton
## What's shown, to see when it changes.
var _shown: Array = []
var _copied := 0.0


func _init(match_node: Match) -> void:
	_match = match_node
	_online = match_node.online
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_code()
	_build_stage()
	# In front, because long animals reach over the panels between them.
	for side in _sides:
		side.change_pressed.connect(func() -> void: fighter_pressed.emit())
		add_child(side)
	_ready_button = SlantButton.new(SlantButton.Sign.NONE, func() -> void: ready_pressed.emit(), true, 36)
	_ready_button.text = "Ready"
	_unready_button = SlantButton.new(SlantButton.Sign.NONE, func() -> void: ready_pressed.emit(), false, 28)
	_unready_button.text = "Cancel"
	for button: SlantButton in [_ready_button, _unready_button]:
		add_child(button)
	resized.connect(_lay_out)
	# Words that wrap only know their height once they have a width.
	for box: Control in [_code_box, _stage_box]:
		box.minimum_size_changed.connect(_lay_out, CONNECT_DEFERRED)


## Where a keyboard or gamepad starts.
func first() -> Control:
	if _unready_button.visible:
		return _unready_button
	return _copy if _ready_button.disabled else _ready_button


## Whether the other player is here.
func is_full() -> bool:
	return _online.rollback != null or _online.status == OnlineSession.Status.ROOM


## Shows what has changed. [param message] says what happened to the other player, and
## [param backdrop] is painted in the colours of both. Returns whether the buttons did.
func refresh(message: String, backdrop: PaintBackdrop, delta: float) -> bool:
	_copied = maxf(_copied - delta, 0.0)
	_copy.text = "Copied!" if _copied > 0.0 else "Copy"
	var full := is_full()
	var other_ready := full and _online.other_wants_round()
	var own := _match.slots[0].character
	var joining := _online.status == OnlineSession.Status.CONNECTING
	var now := [full, _online.wants_round, other_ready, own, _online.other_character, joining, message, _online.room_code,
			_online.is_host, _online.stage, _online.hazards, _online.rules.to_byte(), _online.is_room_unreachable(), _online.failed_attempts >= 2]
	if now == _shown:
		return false
	var buttons_changed: bool = _shown.is_empty() or _shown[0] != now[0] or _shown[1] != now[1]
	_shown = now
	var own_side := 0 if _online.is_host else 1
	var own_data := _match.roster[own]
	var other_data := _match.roster[clampi(_online.other_character, 0, _match.roster.size() - 1)]
	_sides[own_side].show_player("You", own_data, _online.wants_round, true)
	if full:
		_sides[1 - own_side].show_player("Opponent", other_data, other_ready, false)
	elif _online.is_room_unreachable():
		_sides[1 - own_side].show_empty("Opponent", "No connection", _UNREACHABLE, true)
	elif _online.failed_attempts >= 2:
		_sides[1 - own_side].show_empty("Opponent", "Can't connect", BLOCKED, true)
	elif joining:
		_sides[1 - own_side].show_empty("Opponent", "Joining…", "Someone has your code", false)
	else:
		var text := "Send them the room code"
		_sides[1 - own_side].show_empty("Opponent", "Waiting…", text if message.is_empty() else "%s\n%s" % [message, text], not message.is_empty())
	var colors: Array[Color] = [own_data.color, own_data.color]
	colors[1 - own_side] = other_data.color if full else Color(0.3, 0.24, 0.2)
	backdrop.paint(colors[0], colors[1])
	backdrop.light(full or own_side == 0, full or own_side == 1)

	_code.text = RoomCode.format(_online.room_code)
	# Some letters are much wider than others.
	var wide := Look.FONT.get_string_size(_code.text, HORIZONTAL_ALIGNMENT_LEFT, -1, _CODE_SIZE).x
	_code.add_theme_font_size_override(&"font_size", floori(_CODE_SIZE * minf(1.0, _CODE_WIDTH / maxf(wide, 1.0))))
	var stage := _match.stages[clampi(_online.stage, 0, _match.stages.size() - 1)]
	_picture.texture = stage.picture
	_stage_name.text = stage.display_name
	_rules.text = _online.rules.summary()
	if not stage.hazard_name.is_empty() and not _online.hazards:
		_rules.text += "\n%s: off" % stage.hazard_name
	# The guest sees the stage once there's a host to pick it.
	_change_stage.visible = _online.is_host
	_ready_button.visible = not _online.wants_round
	_ready_button.disabled = not full
	_unready_button.visible = _online.wants_round
	return buttons_changed


func _build_code() -> void:
	_code_box.add_theme_stylebox_override(&"panel", Look.box(Color(Look.INK, 0.86), 18, 14.0))
	add_child(_code_box)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 14)
	_code_box.add_child(row)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override(&"separation", -4)
	row.add_child(words)
	words.add_child(Look.title("Room code", 20, Look.SAND))
	_code = Look.title("", _CODE_SIZE, Look.AMBER)
	words.add_child(_code)
	_copy = Look.button("Copy", func() -> void:
		var text := RoomCode.format(_online.room_code)
		if WebPage.is_web():
			WebPage.copy(text)
		else:
			DisplayServer.clipboard_set(text)
		_copied = 1.6)
	_copy.custom_minimum_size.x = 112.0
	_copy.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_copy)


func _build_stage() -> void:
	_stage_box.add_theme_stylebox_override(&"panel", Look.box(Color(Look.INK, 0.86), 18, 14.0))
	add_child(_stage_box)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override(&"separation", 10)
	_stage_box.add_child(rows)
	_picture.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rows.add_child(_picture)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 14)
	rows.add_child(row)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	words.add_theme_constant_override(&"separation", 0)
	row.add_child(words)
	_stage_name = Look.title("", 26)
	_stage_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_rules = Look.body("", 18, Look.SAND)
	words.add_child(_stage_name)
	words.add_child(_rules)
	_change_stage = Look.button("Change", func() -> void: stage_pressed.emit())
	_change_stage.custom_minimum_size.x = 112.0
	_change_stage.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_change_stage)


func _lay_out() -> void:
	if size.x < 80.0:
		return
	var portrait := size.y > size.x
	for button: Button in [_copy, _change_stage]:
		button.custom_minimum_size.y = 72.0 if portrait else 54.0
	for side in _sides:
		side.lay_out(portrait)
	var code_tall := _code_box.get_combined_minimum_size().y
	var ready_tall := 104.0 if portrait else 84.0
	var middle := size.x if portrait else _MIDDLE
	var left := (size.x - middle) * 0.5
	_code_box.position = Vector2(left, 0.0)
	_code_box.size = Vector2(middle, code_tall)
	for button: SlantButton in [_ready_button, _unready_button]:
		button.position = Vector2(left, size.y - ready_tall - 8.0)
		button.size = Vector2(middle, ready_tall)
	var foot := size.y - ready_tall - 8.0 - _GAP
	var top := code_tall + _GAP
	if portrait:
		var stage_tall := clampf(size.y * 0.24, 190.0, 260.0)
		_stage_box.position = Vector2(0.0, foot - stage_tall)
		_stage_box.size = Vector2(size.x, stage_tall)
		for i in 2:
			_sides[i].position = Vector2(i * (size.x + _GAP) * 0.5, top)
			_sides[i].size = Vector2((size.x - _GAP) * 0.5, foot - stage_tall - _GAP - top)
	else:
		_stage_box.position = Vector2(left, top)
		_stage_box.size = Vector2(middle, foot - top)
		for i in 2:
			_sides[i].position = Vector2(i * (left + middle + _GAP), 0.0)
			_sides[i].size = Vector2(left - _GAP, size.y - 8.0)
