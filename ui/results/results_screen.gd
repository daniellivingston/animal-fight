class_name ResultsScreen
extends CanvasLayer
## After a fight: the winner, who dances to the victory music, with the last word, what
## both of them did, and what comes next. Online, the next round starts when both want it.
## A new teammate in the campaign has a screen of its own after this one ([RecruitScreen]).

signal rematch_pressed
signal fighters_pressed
signal stage_pressed
signal leave_pressed

## The name lands with the first beat: until then, the music before fades out.
const _FIRST_BEAT := 0.4

var _match: Match
var _backdrop := PaintBackdrop.new()
## Everything that shakes when the name hits the screen.
var _sheet := Control.new()
var _area := SafeArea.new()
var _words := VBoxContainer.new()
var _side := VBoxContainer.new()
var _winner := LivingAnimal.new()
var _data: FighterData
var _name := SlamWord.new(88)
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
var _turn := 0.0
var _shake := 0.0
## The last beat that brought confetti.
var _beat := -1
var _tween: Tween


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
	_data = winner.data
	_name.text = "%s wins!" % winner.data.display_name
	_quip.text = winner.data.win_line
	var seconds := simulation.clock / Units.FRAMES_PER_SECOND
	_fight.text = "%s, %d:%02d%s" % [place, seconds / 60, seconds % 60, ", sudden death" if simulation.sudden_death else ""]
	_fill_table(simulation, tags)
	var online := _match.is_online()
	_leave.visible = online
	_stage.visible = not online and not _match.first_win
	_fighters.text = "Back to room" if online else "New fighters"
	_rematch.text = "Rematch"
	_stage.text = "New stage"
	_fighters.visible = true
	if _match.setup and _match.setup.stop:
		_fighters.visible = simulation.winner != 0
		_fighters.text = "Change animal"
		_stage.text = "Map"
		_rematch.text = "Try again"
		if _match.first_win:
			_rematch.text = "Continue"
		elif simulation.winner == 0:
			_rematch.text = "Map"
			_stage.text = "Fight again"
	_refresh_status()
	_configure()
	_awake = false
	_celebrate()


func close() -> void:
	visible = false
	if _tween:
		_tween.kill()
	_winner.sprites().clear()


## The winner hops in, the name hits the screen, and the party starts.
func _celebrate() -> void:
	_winner.show_animal(_data)
	_winner.hop_in()
	_winner.dance()
	_winner.sprites().clear()
	_beat = -1
	_name.slam(_FIRST_BEAT - 0.15, Vector2(-260.0, 60.0))
	if _tween:
		_tween.kill()
	_tween = create_tween().set_parallel()
	for label: Label in [_quip, _fight]:
		label.modulate.a = 0.0
		_tween.tween_property(label, ^"modulate:a", 1.0, 0.2).set_delay(_FIRST_BEAT + 0.25)


func _on_name_hit() -> void:
	if GameOptions.screen_shake:
		_shake = 9.0
	_backdrop.flash(0)
	Sounds.play(&"hit_heavy", -6.0)
	Confetti.burst(_winner, _data, _stand())


## Confetti with every beat, and the light behind the winner turns.
func _party(delta: float) -> void:
	_turn += delta * 0.25
	_shake *= exp(-delta * 9.0)
	var screen := _backdrop.size.max(Vector2.ONE)
	var middle := _winner.middle() + _area.position
	var pulse := pow(1.0 - fposmod(_winner.beat, 1.0), 2.0) if _winner.beat >= 0.0 else 0.0
	_backdrop.shine(0.26 + 0.12 * pulse, middle / screen, _turn)
	_sheet.position = (Vector2(sin(_turn * 332.0), cos(_turn * 268.0)) * _shake).round()
	if floori(_winner.beat) != _beat and _winner.beat >= 0.0:
		_beat = floori(_winner.beat)
		Confetti.rain(_winner, _data, _stand(), 4)


func _process(delta: float) -> void:
	if visible:
		_party(delta)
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
	_status.visible = not _area.is_portrait() or not _status.text.is_empty()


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
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_table.add_child(label)


func _build() -> void:
	add_child(_backdrop)
	_winner.turned = 0.7
	_winner.is_dancer = true
	_winner.sharpen(2048)
	_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(Look.fill(_sheet))
	_sheet.add_child(_area)
	_area.add_child(_winner)
	_name.hit.connect(_on_name_hit)
	_words.add_theme_constant_override(&"separation", 0)
	_area.add_child(_words)
	_quip = Look.title("", 32, Look.AMBER, 12)
	_fight = Look.title("", 20, Look.SAND, 8)
	for words: Control in [_name, _quip, _fight]:
		_words.add_child(words)

	_side.alignment = BoxContainer.ALIGNMENT_END
	_side.add_theme_constant_override(&"separation", 14)
	_area.add_child(_side)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override(&"panel", Look.box(Color(Look.INK, 0.86), 18, 20.0))
	_side.add_child(Look.gap())
	_side.add_child(panel)
	_side.add_child(Look.gap())
	_table.columns = 3
	_table.add_theme_constant_override(&"v_separation", 6)
	panel.add_child(_table)
	_status = Look.title("", 23, Look.AMBER, 10)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_side.add_child(_status)
	_rematch = Look.button("Rematch", func() -> void: rematch_pressed.emit(), true, 34)
	_rematch.custom_minimum_size.y = 72.0
	_side.add_child(_rematch)
	_buttons.add_theme_constant_override(&"separation", 10)
	_side.add_child(_buttons)
	_fighters = Look.button("New fighters", func() -> void: fighters_pressed.emit())
	_stage = Look.button("New stage", func() -> void: stage_pressed.emit())
	_leave = Look.button("Leave", func() -> void: leave_pressed.emit())
	for button: Button in [_fighters, _stage, _leave]:
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_buttons.add_child(button)
	_area.resized.connect(_configure)
	_words.minimum_size_changed.connect(_lay_out)
	_side.minimum_size_changed.connect(_lay_out)
	_configure()


func _configure() -> void:
	var screen := _area.size
	if screen.x < 80.0:
		return
	var portrait := _area.is_portrait()
	_name.centered = portrait
	for label: Label in [_quip, _fight]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if portrait else HORIZONTAL_ALIGNMENT_LEFT
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if portrait else TextServer.AUTOWRAP_OFF
	_quip.add_theme_font_size_override(&"font_size", 28 if portrait else 32)
	_status.visible = not portrait or not _status.text.is_empty()
	for button: Button in [_fighters, _stage, _leave]:
		button.custom_minimum_size.y = 70.0 if portrait else 54.0
	_rematch.custom_minimum_size.y = 86.0 if portrait else 72.0
	_lay_out()


## Where the winner has room to dance.
func _hero_place() -> Rect2:
	var screen := _area.size
	if _area.is_portrait():
		return Rect2(screen.x * 0.12, 26.0, screen.x * 0.76, maxf(_words.position.y - 34.0, 0.0))
	return Rect2(screen.x * 0.04, screen.y * 0.10, screen.x * 0.5, screen.y * 0.59)


## The winner's side of the screen, where the confetti falls.
func _stand() -> Rect2:
	var place := _hero_place()
	return Rect2(place.position.x - 20.0, -_area.position.y, place.size.x + 40.0, place.end.y + 60.0)


## Let the table and any wrapped text set their height, then give the winner the rest.
func _lay_out() -> void:
	var screen := _area.size
	if _area.is_portrait():
		var width := screen.x - 40.0
		_side.size = Vector2(width, _side.get_combined_minimum_size().y)
		_side.position = Vector2(20.0, screen.y - 18.0 - _side.size.y)
		_words.size = Vector2(width, _words.get_combined_minimum_size().y)
		_words.position = Vector2(20.0, _side.position.y - _words.size.y - 14.0)
	else:
		_side.size = Vector2(496.0, screen.y - 38.0)
		_side.position = Vector2(screen.x - 520.0, 20.0)
		_words.size = Vector2(screen.x * 0.6 - 28.0, _words.get_combined_minimum_size().y)
		_words.position = Vector2(28.0, screen.y - 18.0 - _words.size.y)
	_winner.stand_in(_hero_place(), Rect2(-_area.position, _backdrop.size))
