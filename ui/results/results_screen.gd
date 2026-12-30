class_name ResultsScreen
extends CanvasLayer
## After a fight: the winner, large, with the last word, what both of them did,
## and what comes next. Online, the next round starts when both want it.

signal rematch_pressed
signal fighters_pressed
signal stage_pressed
signal leave_pressed

var _match: Match
var _backdrop := PaintBackdrop.new()
var _hero := TextureRect.new()
var _name: Label
var _quip: Label
var _fight: Label
var _status: Label
var _table := GridContainer.new()
var _buttons := HBoxContainer.new()
var _rematch: Button
var _fighters: Button
var _stage: Button
var _leave: Button
var _input_device := MenuInput.new(1)
## Whether it was taking input a frame ago.
var _awake := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 8
	visible = false
	_build()


func setup(match_node: Match) -> void:
	_match = match_node


## Shows the result of [param simulation], which is over. [param tags] says who's who ("P1", "CPU 5", "You").
func open(simulation: FightSimulation, tags: Array[String], place: String) -> void:
	var winner := simulation.fighters[simulation.winner]
	var loser := simulation.fighters[1 - simulation.winner]
	visible = true
	_backdrop.paint(winner.data.color, loser.data.color.darkened(0.45), 0.6, 0.0)
	_hero.texture = winner.data.hero
	_name.text = "%s wins" % winner.data.display_name
	# Long names have to fit beside the table.
	_name.add_theme_font_size_override(&"font_size", 78 if _name.text.length() <= 15 else 60)
	_quip.text = winner.data.win_line
	var seconds := simulation.clock / Units.FRAMES_PER_SECOND
	_fight.text = "%s, %d:%02d%s" % [place, seconds / 60, seconds % 60, ", sudden death" if simulation.sudden_death else ""]
	_fill_table(simulation, tags)
	var online := _match.is_online()
	_leave.visible = online
	_stage.visible = not online or _match.online.is_host
	_fighters.text = "New fighter" if online else "New fighters"
	_refresh_status()
	_awake = false
	_hero.modulate.a = 0.0
	var tween := create_tween().set_parallel().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(_hero, ^"modulate:a", 1.0, 0.2)
	tween.tween_property(_hero, ^"position:x", _hero.position.x, 0.35).from(_hero.position.x - 160.0)


func close() -> void:
	visible = false


func _process(delta: float) -> void:
	var awake := visible and not _match.is_menu_above()
	if awake and not _awake:
		_input_device.reset(true)
		if GameInput.device == GameInput.Device.TOUCH:
			get_viewport().gui_release_focus()
		else:
			_rematch.grab_focus()
	_awake = awake
	if not awake:
		return
	_refresh_status()
	var direction := _input_device.poll(delta)
	if direction.x == 0:
		return
	var focused := get_viewport().gui_get_focus_owner()
	var next := focused.find_valid_focus_neighbor(SIDE_LEFT if direction.x < 0 else SIDE_RIGHT) \
			if focused and focused.is_visible_in_tree() else _rematch
	if next:
		next.grab_focus()


func _input(event: InputEvent) -> void:
	if not visible or _match.is_menu_above() or not MenuInput.is_control(event):
		return
	get_viewport().set_input_as_handled()
	if _input_device.press(event) == MenuInput.Press.CHOOSE:
		var focused := get_viewport().gui_get_focus_owner() as Button
		if focused and focused.is_visible_in_tree():
			focused.pressed.emit()
		else:
			_rematch.grab_focus()


## Online: who is waiting for whom.
func _refresh_status() -> void:
	if not _match.is_online():
		_status.text = ""
		_rematch.disabled = false
		return
	var online := _match.online
	_rematch.disabled = online.wants_round
	if online.wants_round:
		_status.text = "Waiting for the other player…"
	elif online.other_wants_round():
		_status.text = "The other player wants another round"
	else:
		_status.text = ""


func _fill_table(simulation: FightSimulation, tags: Array[String]) -> void:
	for child in _table.get_children():
		_table.remove_child(child)
		child.queue_free()
	var order: Array[int] = [simulation.winner, 1 - simulation.winner]
	_add_cell("")
	for i in order:
		_table.add_child(_head(simulation.fighters[i], tags[i]))
	var rows: Array[Array] = [
		["Falls", func(i: int) -> String: return str(simulation.fighters[i].falls)],
		["Knockouts", func(i: int) -> String: return str(simulation.fighters[i].kos)],
		["Self-destructs", func(i: int) -> String: return str(_self_destructs(simulation, i))],
		["Damage done", func(i: int) -> String: return "%d%%" % roundi(simulation.fighters[i].damage_dealt())],
		["Best move", func(i: int) -> String:
			var move := simulation.fighters[i].best_move()
			return move.display_name if move else "None"],
	]
	for row in rows:
		if row[0] == "Self-destructs" and _self_destructs(simulation, 0) + _self_destructs(simulation, 1) == 0:
			continue
		_add_cell(row[0], Look.SAND, HORIZONTAL_ALIGNMENT_LEFT)
		for i in order:
			_add_cell((row[1] as Callable).call(i))


## Falls that nobody gets the credit for.
static func _self_destructs(simulation: FightSimulation, index: int) -> int:
	return maxi(simulation.fighters[index].falls - simulation.fighters[1 - index].kos, 0)


func _head(fighter: Fighter, tag: String) -> Control:
	var column := VBoxContainer.new()
	var picture := TilePicture.new(fighter.data.head, fighter.data.color)
	picture.custom_minimum_size = Vector2(104.0, 104.0)
	picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(picture)
	var label := Look.title(tag, 20, Look.PLAYERS[fighter.player_slot - 1].lightened(0.25))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(label)
	return column


func _add_cell(text: String, color: Color = Look.CREAM, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER) -> void:
	var label := Look.title(text, 23, color)
	label.horizontal_alignment = align
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.custom_minimum_size = Vector2(150.0, 34.0)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_table.add_child(label)


func _build() -> void:
	add_child(_backdrop)
	_hero.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_hero.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_hero.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_hero.anchor_left = 0.02
	_hero.anchor_right = 0.56
	_hero.anchor_top = 0.03
	_hero.anchor_bottom = 0.7
	add_child(_hero)

	var area := SafeArea.new()
	add_child(area)
	var words := VBoxContainer.new()
	words.anchor_right = 0.6
	words.anchor_top = 1.0
	words.anchor_bottom = 1.0
	words.offset_left = 28.0
	words.offset_bottom = -18.0
	words.grow_vertical = Control.GROW_DIRECTION_BEGIN
	words.add_theme_constant_override(&"separation", 0)
	area.add_child(words)
	_name = Look.title("", 78, Look.CREAM, 18)
	_quip = Look.title("", 32, Look.AMBER, 12)
	_fight = Look.title("", 20, Look.SAND, 8)
	for label: Label in [_name, _quip, _fight]:
		words.add_child(label)

	var side := VBoxContainer.new()
	side.anchor_left = 1.0
	side.anchor_right = 1.0
	side.anchor_bottom = 1.0
	side.offset_left = -520.0
	side.offset_right = -24.0
	side.offset_top = 20.0
	side.offset_bottom = -18.0
	side.alignment = BoxContainer.ALIGNMENT_END
	side.add_theme_constant_override(&"separation", 14)
	area.add_child(side)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override(&"panel", Look.box(Color(Look.INK, 0.86), 18, 20.0))
	side.add_child(Look.gap())
	side.add_child(panel)
	side.add_child(Look.gap())
	_table.columns = 3
	_table.add_theme_constant_override(&"v_separation", 6)
	panel.add_child(_table)
	_status = Look.title("", 23, Look.AMBER, 10)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	side.add_child(_status)
	_rematch = Look.button("Rematch", func() -> void: rematch_pressed.emit(), true, 34)
	_rematch.custom_minimum_size.y = 72.0
	side.add_child(_rematch)
	_buttons.add_theme_constant_override(&"separation", 10)
	side.add_child(_buttons)
	_fighters = Look.button("New fighters", func() -> void: fighters_pressed.emit())
	_stage = Look.button("New stage", func() -> void: stage_pressed.emit())
	_leave = Look.button("Leave", func() -> void: leave_pressed.emit())
	for button: Button in [_fighters, _stage, _leave]:
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_buttons.add_child(button)
