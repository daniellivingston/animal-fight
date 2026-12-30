class_name SelectScreen
extends CanvasLayer
## Where a fight is put together: first both fighters (and who plays them), then
## the stage, its hazard and the rules. What's chosen goes straight into
## [Match]'s settings; [signal confirmed] starts the fight.
##
## One person chooses both fighters, one after the other, with a finger, mouse,
## keyboard or gamepad. Two people on one device each have their own cursor.

## Everything is chosen.
signal confirmed
## Back to where it was opened from.
signal cancelled
signal online_pressed

## For an online match, a player chooses only their own fighter, or as its host the stage and rules.
enum Mode { FIGHT, TRAINING, ONLINE_FIGHTER, ONLINE_STAGE }
enum Page { FIGHTERS, STAGE }

const _COLUMNS := 4
const _TILE_GAP := 9
const _MARGIN := 24
const _STAGE_GAP := 14
## Height of everything on the stage page but the pictures.
const _STAGE_REST := 270.0
## Behaviours of the second player to go through in training.
const _DUMMY := CpuController.Mode.STAND

var mode := Mode.FIGHT
var page := Page.FIGHTERS
## Whether there's something to go back to.
var can_go_back := false

var _match: Match
var _backdrop := PaintBackdrop.new()
var _scenery := TextureRect.new()
var _shade := ColorRect.new()
var _area := SafeArea.new()
var _heading: Label
var _tabs: Array[Button] = []
var _tab_row := HBoxContainer.new()
var _fighters_page := HBoxContainer.new()
var _stage_page := VBoxContainer.new()
var _grid := GridContainer.new()
## Gives the grid its room without growing with it.
var _grid_area := Control.new()
var _cards: Array[FighterCard] = [FighterCard.new(0), FighterCard.new(1)]
var _fighter_tiles: Array[ChoiceTile] = []
var _stage_tiles: Array[ChoiceTile] = []
var _hazard: Button
var _stocks := Stepper.new(150.0)
var _minutes := Stepper.new(150.0)
var _back: Button
var _random: Button
var _next: Button
var _hint: Label

## The side the next fighter is for, while one person chooses both.
var _active := 0
var _chosen: Array[bool] = [false, false]
var _second_cursor := 1
var _inputs: Array[MenuInput] = [MenuInput.new(1), MenuInput.new(2)]
## The fighter each side is looking at before choosing, or -1.
var _preview: Array[int] = [-1, -1]
## Whether it was taking input a frame ago.
var _awake := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 8
	visible = false


func setup(match_node: Match) -> void:
	_match = match_node
	_build()


## Opens it for [param p_mode]. With [param p_can_go_back], "Back" on the first page leaves it.
func open(p_mode: Mode, p_page: Page = Page.FIGHTERS, p_can_go_back: bool = false) -> void:
	mode = p_mode
	can_go_back = p_can_go_back
	visible = true
	_chosen = [false, false]
	_preview = [-1, -1]
	_active = 0
	_second_cursor = _match.slots[1].character
	if _match.slots[1].kind == PlayerSlot.Kind.HUMAN and not _can_be_two():
		_match.slots[1].kind = PlayerSlot.Kind.CPU
	_backdrop.paint(_ground(0), _ground(1), _split(), 0.0)
	_show_page(p_page)
	for card in _cards:
		card.greet()


func close() -> void:
	visible = false


## Whether it takes input: the online menu opens on top of it.
func is_active() -> bool:
	return visible and not _match.is_menu_above()


#region Input

func _input(event: InputEvent) -> void:
	if not is_active() or not MenuInput.is_control(event):
		return
	get_viewport().set_input_as_handled()
	var two := _has_two_cursors()
	if two:
		match _inputs[1].press(event):
			MenuInput.Press.CHOOSE:
				_pick(1, _second_cursor)
				return
			MenuInput.Press.BACK:
				_chosen[1] = false
				_refresh()
				return
	match _inputs[0].press(event):
		MenuInput.Press.CHOOSE:
			var focused := get_viewport().gui_get_focus_owner() as Button
			if focused and focused.is_visible_in_tree():
				if not focused.disabled:
					focused.pressed.emit()
			else:
				_focus_start()
		MenuInput.Press.BACK:
			_step_back()


func _process(delta: float) -> void:
	if is_active() != _awake:
		_awake = not _awake
		if _awake:
			_wake()
	if not _awake:
		return
	if _has_two_cursors():
		var second := _inputs[1].poll(delta)
		if second != Vector2i.ZERO and not _chosen[1]:
			_move_second(second)
	var direction := _inputs[0].poll(delta)
	if direction == Vector2i.ZERO:
		return
	var focused := get_viewport().gui_get_focus_owner()
	if not focused or not focused.is_visible_in_tree():
		_focus_start()
		return
	var side: Side = SIDE_LEFT if direction.x < 0 else SIDE_RIGHT if direction.x > 0 else SIDE_TOP if direction.y < 0 else SIDE_BOTTOM
	var next := focused.find_valid_focus_neighbor(side)
	if next:
		next.grab_focus()


func _has_two_cursors() -> bool:
	return page == Page.FIGHTERS and mode <= Mode.TRAINING and _match.slots[0].kind == PlayerSlot.Kind.HUMAN \
			and _match.slots[1].kind == PlayerSlot.Kind.HUMAN


func _move_second(direction: Vector2i) -> void:
	var rows := ceili(float(_fighter_tiles.size()) / _COLUMNS)
	var column := posmod(_second_cursor % _COLUMNS + direction.x, _COLUMNS)
	var row := posmod(_second_cursor / _COLUMNS + direction.y, rows)
	_second_cursor = mini(row * _COLUMNS + column, _fighter_tiles.size() - 1)
	_look_at(1, _second_cursor)


## Puts the focus where a keyboard or gamepad starts. Fingers need none.
func _focus_start() -> void:
	var start: Control = _next
	if page == Page.FIGHTERS:
		start = _fighter_tiles[_match.slots[_active].character]
	elif page == Page.STAGE:
		start = _stage_tiles[_match.stage_index]
	start.grab_focus()


## Undoes the last choice, or leaves.
func _step_back() -> void:
	if page == Page.STAGE and _has_page(Page.FIGHTERS):
		_show_page(Page.FIGHTERS)
	elif not _has_two_cursors() and _active == 1:
		if not _chosen[1]:
			_activate(0)
		_chosen = [false, false]
		_focus_start()
	elif _has_two_cursors() and _chosen[0]:
		_chosen[0] = false
		_refresh()
		_focus_start()
	elif can_go_back:
		cancelled.emit()

#endregion


#region Choosing

## How many fighters are chosen here.
func _sides() -> int:
	return 2 if mode <= Mode.TRAINING else 1


func _has_page(which: Page) -> bool:
	return mode <= Mode.TRAINING or which == (Page.STAGE if mode == Mode.ONLINE_STAGE else Page.FIGHTERS)


## [param index] is the fighter for [param side].
func _pick(side: int, index: int) -> void:
	_match.slots[side].character = index
	_chosen[side] = true
	_preview[side] = -1
	_fighter_tiles[index].pop()
	if side == 1:
		_second_cursor = index
	if _has_two_cursors():
		if _chosen[0] and _chosen[1]:
			_next.grab_focus()
	elif _sides() == 2 and side == 0:
		_active = 1
	else:
		_go_on_from_grid()
	_repaint()
	_refresh()
	_cards[side].cheer()


## Both are chosen: a keyboard or gamepad continues with the button that goes on.
func _go_on_from_grid() -> void:
	if GameInput.device != GameInput.Device.TOUCH:
		_next.grab_focus()


func _on_tile_pressed(index: int) -> void:
	_pick(0 if _has_two_cursors() else _active, index)


## Shows fighter [param index] on [param side]'s card without choosing it.
func _look_at(side: int, index: int) -> void:
	if _preview[side] == index:
		return
	_preview[side] = index
	_refresh()


func _on_tile_looked_at(index: int, looking: bool) -> void:
	var side := 0 if _has_two_cursors() else _active
	if looking:
		_look_at(side, index)
	elif _preview[side] == index:
		_look_at(side, -1)


## The next fighter chosen is for [param side].
func _activate(side: int) -> void:
	if _sides() == 2 and not _has_two_cursors():
		_preview = [-1, -1]
		_active = side
		_refresh()


func _choose_random() -> void:
	if page == Page.STAGE:
		var others := range(_match.stages.size()).filter(func(i: int) -> bool: return i != _match.stage_index)
		_choose_stage(others.pick_random())
	else:
		_pick(0 if _has_two_cursors() else _active, randi() % _match.roster.size())


func _choose_stage(index: int) -> void:
	_match.stage_index = index
	_stage_tiles[index].pop()
	_refresh()


## Pressing the chosen stage again goes on, like a double click.
func _on_stage_pressed(index: int) -> void:
	if index == _match.stage_index and _stage_tiles[index].has_focus() and GameInput.device != GameInput.Device.TOUCH:
		_next.grab_focus()
	_choose_stage(index)


## Who plays a side: humans need controls of their own, so on a touch screen the
## second player is a CPU unless there's a gamepad.
func _next_kind(side: int) -> void:
	var slot := _match.slots[side]
	var options: Array[Array] = [[PlayerSlot.Kind.HUMAN, CpuController.Mode.FIGHT], [PlayerSlot.Kind.CPU, CpuController.Mode.FIGHT]]
	if mode == Mode.TRAINING and side == 1:
		options.append([PlayerSlot.Kind.CPU, _DUMMY])
	if side == 1 and not _can_be_two():
		options.pop_front()
	var now := -1
	for i in options.size():
		if options[i][0] == slot.kind and (slot.kind == PlayerSlot.Kind.HUMAN or options[i][1] == slot.mode(mode == Mode.TRAINING) \
				or options[i][1] == _DUMMY and slot.mode(mode == Mode.TRAINING) != CpuController.Mode.FIGHT):
			now = i
	var next := options[(now + 1) % options.size()]
	slot.kind = next[0]
	if mode == Mode.TRAINING:
		slot.cpu_mode = next[1]
	_active = 0
	_chosen = [false, false]
	_reset_inputs()
	_refresh()


static func _can_be_two() -> bool:
	return GameInput.device != GameInput.Device.TOUCH or not Input.get_connected_joypads().is_empty()


func _step_level(by: int, side: int) -> void:
	_match.slots[side].step_level(by)
	_refresh()


func _step_stocks(by: int) -> void:
	var rules := _match.rules
	rules.stocks = posmod(rules.stocks + by, MatchRules.MAX_STOCKS + 1)
	if rules.is_endless():
		rules.minutes = 3
	_refresh()


func _step_minutes(by: int) -> void:
	var rules := _match.rules
	rules.minutes = posmod(rules.minutes + by, MatchRules.MAX_MINUTES + 1)
	if rules.is_endless():
		rules.stocks = MatchRules.DEFAULT_STOCKS
	_refresh()


func _go_on() -> void:
	if page == Page.FIGHTERS and _has_page(Page.STAGE):
		_show_page(Page.STAGE)
	else:
		confirmed.emit()


func _on_tab(p_mode: Mode) -> void:
	mode = p_mode
	_active = 0
	_chosen = [false, false]
	_show_page(page)

#endregion


#region Showing

func _show_page(which: Page) -> void:
	page = which
	_fighters_page.visible = page == Page.FIGHTERS
	_stage_page.visible = page == Page.STAGE
	_backdrop.visible = page == Page.FIGHTERS
	_scenery.visible = page == Page.STAGE
	_shade.visible = page == Page.STAGE
	_refresh()
	_wake()


## Takes the focus, when a page opens or a menu above it has closed.
func _wake() -> void:
	_reset_inputs()
	if GameInput.device == GameInput.Device.TOUCH:
		get_viewport().gui_release_focus()
	elif is_active():
		_focus_start()


func _reset_inputs() -> void:
	var two := _has_two_cursors()
	for input in _inputs:
		input.reset(not two)


func _refresh() -> void:
	var training := mode == Mode.TRAINING
	_heading.text = _title()
	_tab_row.visible = mode <= Mode.TRAINING
	for i in 2:
		_tabs[i].theme_type_variation = &"PrimaryButton" if i == mode else &""
	_back.visible = can_go_back or page == Page.STAGE and _has_page(Page.FIGHTERS)
	_next.text = _next_text()
	_hint.text = _hint_text()

	var two := _has_two_cursors()
	for side in 2:
		var slot := _match.slots[side]
		var card := _cards[side]
		card.visible = side < _sides()
		card.show_fighter(_match.roster[_preview[side] if _preview[side] >= 0 else slot.character])
		card.active = not _chosen[side] if two else side == _active
		var kind := "Human"
		if slot.is_cpu():
			kind = "CPU" if slot.mode(training) == CpuController.Mode.FIGHT else "Dummy"
		card.show_player(_player_name(side), kind if _sides() == 2 else "",
				slot.cpu_level if kind == "CPU" and _sides() == 2 else 0)
	for i in _fighter_tiles.size():
		var tile := _fighter_tiles[i]
		for side in 2:
			tile.tags[side] = _player_name(side) if side < _sides() and _match.slots[side].character == i else ""
		tile.second_cursor = two and _second_cursor == i and not _chosen[1]
		tile.refresh()

	var stage := _match.stages[_match.stage_index]
	_scenery.texture = stage.picture
	for i in _stage_tiles.size():
		_stage_tiles[i].tags[0] = "Stage" if i == _match.stage_index else ""
		_stage_tiles[i].refresh()
	_hazard.visible = not stage.hazard_name.is_empty()
	_hazard.text = "%s: %s" % [stage.hazard_name, "on" if _match.hazards else "off"]
	_stocks.visible = not training
	_minutes.visible = not training
	var rules := _match.rules
	_stocks.show_value("Fewest falls" if rules.stocks == 0 else "%d stock%s" % [rules.stocks, "" if rules.stocks == 1 else "s"])
	_minutes.show_value("No clock" if rules.minutes == 0 else "%d minute%s" % [rules.minutes, "" if rules.minutes == 1 else "s"])


func _player_name(side: int) -> String:
	return "P%d" % (side + 1) if _sides() == 2 else "You"


func _title() -> String:
	if page == Page.STAGE:
		return "Pick your turf"
	return "Pick your animals" if _sides() == 2 else "Pick your animal"


func _next_text() -> String:
	if page == Page.FIGHTERS and _has_page(Page.STAGE):
		return "Stage"
	return "Fight!" if mode == Mode.FIGHT else "Train" if mode == Mode.TRAINING else "Done"


func _hint_text() -> String:
	match GameInput.device:
		GameInput.Device.GAMEPAD:
			return "A choose, B back"
		GameInput.Device.KEYBOARD_MOUSE:
			return "P1: WASD, J, K     P2: arrows, comma, period" if _has_two_cursors() else ""
	return ""


## The colours on the wall: each fighter's own.
func _ground(side: int) -> Color:
	var shown := _match.slots[side].character if side < _sides() else _match.slots[0].character
	return _match.roster[shown].color


func _split() -> float:
	return 0.5 if _sides() == 2 else 1.0


func _repaint() -> void:
	_backdrop.paint(_ground(0), _ground(1), _split())

#endregion


#region Building

func _build() -> void:
	add_child(_backdrop)
	_scenery.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_scenery.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	add_child(Look.fill(_scenery))
	_shade.color = Color(Look.INK, 0.62)
	add_child(Look.fill(_shade))

	add_child(_area)
	_area.resized.connect(_fit_tiles)
	var margins := MarginContainer.new()
	for side: StringName in [&"margin_left", &"margin_right"]:
		margins.add_theme_constant_override(side, _MARGIN)
	margins.add_theme_constant_override(&"margin_top", 14)
	margins.add_theme_constant_override(&"margin_bottom", 14)
	_area.add_child(Look.fill(margins))
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override(&"separation", 10)
	margins.add_child(rows)
	rows.add_child(_build_top())
	rows.add_child(_build_fighters())
	rows.add_child(_build_stages())
	rows.add_child(_build_bottom())
	GameInput.device_changed.connect(func(_device: GameInput.Device) -> void:
		if visible:
			_refresh())


func _build_top() -> Control:
	var bar := HBoxContainer.new()
	bar.custom_minimum_size.y = 58.0
	bar.z_index = 1
	_heading = Look.title("", 38, Look.CREAM, 12)
	_heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_heading.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.add_child(_heading)
	_tab_row.add_theme_constant_override(&"separation", 8)
	bar.add_child(_tab_row)
	for entry: Array in [["Fight", Mode.FIGHT], ["Training", Mode.TRAINING]]:
		var tab := Look.button(entry[0], _on_tab.bind(entry[1]))
		_tabs.append(tab)
		_tab_row.add_child(tab)
	_tab_row.add_child(Look.button("Online", func() -> void: online_pressed.emit()))
	if OS.has_feature("web") or OS.has_feature("mobile"):
		_tab_row.add_child(Look.button("Fullscreen", Match.toggle_fullscreen))
	return bar


func _build_fighters() -> Control:
	_fighters_page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_fighters_page.add_theme_constant_override(&"separation", 22)
	_grid.columns = _COLUMNS
	_grid.add_theme_constant_override(&"h_separation", _TILE_GAP)
	_grid.add_theme_constant_override(&"v_separation", _TILE_GAP)
	_grid.set_anchors_preset(Control.PRESET_CENTER)
	_grid.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_grid.grow_vertical = Control.GROW_DIRECTION_BOTH
	_grid_area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_grid_area.add_child(_grid)
	for i in _match.roster.size():
		var data := _match.roster[i]
		var tile := ChoiceTile.new(data.head, data.color)
		tile.tooltip_text = data.menu_name()
		tile.pressed.connect(_on_tile_pressed.bind(i))
		for looking: Signal in [tile.focus_entered, tile.mouse_entered]:
			looking.connect(_on_tile_looked_at.bind(i, true))
		for leaving: Signal in [tile.focus_exited, tile.mouse_exited]:
			leaving.connect(_on_tile_looked_at.bind(i, false))
		_grid.add_child(tile)
		_fighter_tiles.append(tile)
	_fighters_page.add_child(_cards[0])
	_fighters_page.add_child(_grid_area)
	_fighters_page.add_child(_cards[1])
	for side in 2:
		_cards[side].picked.connect(_activate.bind(side))
		_cards[side].kind_pressed.connect(_next_kind.bind(side))
		_cards[side].level_stepped.connect(_step_level.bind(side))
	_fighters_page.resized.connect(_fit_tiles)
	return _fighters_page


func _build_stages() -> Control:
	_stage_page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_stage_page.alignment = BoxContainer.ALIGNMENT_CENTER
	_stage_page.add_theme_constant_override(&"separation", 22)
	var grid := GridContainer.new()
	grid.columns = _COLUMNS
	grid.add_theme_constant_override(&"h_separation", _STAGE_GAP)
	grid.add_theme_constant_override(&"v_separation", _STAGE_GAP)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	for i in _match.stages.size():
		var data := _match.stages[i]
		var tile := ChoiceTile.new(data.picture, Color.WHITE, data.display_name)
		tile.pressed.connect(_on_stage_pressed.bind(i))
		grid.add_child(tile)
		_stage_tiles.append(tile)
	_stage_page.add_child(grid)
	var rules := HBoxContainer.new()
	rules.alignment = BoxContainer.ALIGNMENT_CENTER
	rules.add_theme_constant_override(&"separation", 34)
	_hazard = Look.button("", func() -> void:
		_match.hazards = not _match.hazards
		_refresh())
	_hazard.custom_minimum_size.x = 270.0
	_stocks.stepped.connect(_step_stocks)
	_minutes.stepped.connect(_step_minutes)
	for control: Control in [_hazard, _stocks, _minutes]:
		rules.add_child(control)
	_stage_page.add_child(rules)
	return _stage_page


func _build_bottom() -> Control:
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override(&"separation", 12)
	_back = Look.button("Back", _step_out)
	bar.add_child(_back)
	_random = Look.button("Random", _choose_random)
	bar.add_child(_random)
	_hint = Look.title("", 19, Look.SAND, 8)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hint.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.add_child(_hint)
	_next = Look.button("", _go_on, true, 32)
	_next.custom_minimum_size.x = 220.0
	bar.add_child(_next)
	return bar


## The button always leaves the page; undoing single choices is for keys.
func _step_out() -> void:
	if page == Page.STAGE and _has_page(Page.FIGHTERS):
		_show_page(Page.FIGHTERS)
	else:
		cancelled.emit()


## Tiles are as large as the screen allows, and leave the cards some room.
func _fit_tiles() -> void:
	var stage_wide := minf((_area.size.x - 2.0 * _MARGIN - 3.0 * _STAGE_GAP) / _COLUMNS,
			(_area.size.y - _STAGE_REST) * 0.5 * 16.0 / 9.0)
	stage_wide = floorf(clampf(stage_wide, 200.0, 400.0))
	for tile in _stage_tiles:
		tile.custom_minimum_size = Vector2(stage_wide, floorf(stage_wide * 9.0 / 16.0))
	var rows := ceili(float(_fighter_tiles.size()) / _COLUMNS)
	var tall := (_fighters_page.size.y - _TILE_GAP * (rows - 1)) / rows
	# From the screen's width: the page can be wider while its tiles are too large.
	var wide := (_area.size.x - 2.0 * (_MARGIN + 322.0) - _TILE_GAP * (_COLUMNS - 1)) / _COLUMNS
	var side := floorf(clampf(minf(tall, wide), 80.0, 190.0))
	for tile in _fighter_tiles:
		tile.custom_minimum_size = Vector2(side, side)
	_grid_area.custom_minimum_size.x = side * _COLUMNS + _TILE_GAP * (_COLUMNS - 1)

#endregion
