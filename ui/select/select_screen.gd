class_name SelectScreen
extends CanvasLayer
## Where a fight is put together: first both fighters (and who plays them), then
## the stage, its hazard and the rules. What's chosen goes straight into
## [Match]'s settings; [signal confirmed] starts the fight.
##
## One person chooses both fighters, one after the other, with a finger, mouse,
## keyboard or gamepad. Two people on one device each have their own cursor.
##
## Like the [MainMenu] it's made of slanted cuts: the animals stand face to face
## above a strip with the roster, or the stage fills the screen above cuts of all stages.

## Everything is chosen.
signal confirmed
## Back to where it was opened from.
signal cancelled

## For an online match, a player chooses only their own fighter, or as its host the stage and rules.
enum Mode { FIGHT, TRAINING, ONLINE_FIGHTER, ONLINE_STAGE }
enum Page { FIGHTERS, STAGE }

const _COLUMNS := 8
const _PHONE_COLUMNS := 4
const _STAGE_COLUMNS := 5
const _PHONE_STAGE_COLUMNS := 3
const _MARGIN := 24.0
const _TOP := 14.0
const _BAR := 58.0
## Height of the strip with everything to choose from, as a share of the screen's.
const _STRIP := 0.295
## Between the slanted sides of the strip's parts.
const _GAP := 14.0
const _STAGE_NAME_SIZE := 74
## The stage's picture is moved up by this share of the screen, out from behind the strip.
const _RAISED := 0.13
const _KEYS_HINT := "%s to choose, %s to go back"
## Behaviours of the second player to go through in training.
const _DUMMY := CpuController.Mode.STAND

var mode := Mode.FIGHT
var page := Page.FIGHTERS
## Whether there's something to go back to.
var can_go_back := false

var _match: Match
var _ratings: Array[PackedFloat32Array] = []
var _backdrop := PaintBackdrop.new()
## The stage's picture, and the one before it while they change.
var _scenery := TextureRect.new()
var _scenery_before := TextureRect.new()
var _scenery_tween: Tween
var _ground_shade := ColorRect.new()
var _head_shade := TextureRect.new()
var _foot_shade := TextureRect.new()
var _area := SafeArea.new()
var _bar := HBoxContainer.new()
var _heading: Label
var _hint: Label
var _fighter_grid := LeanGrid.new(_COLUMNS)
var _stage_grid := LeanGrid.new(_STAGE_COLUMNS)
var _cards: Array[FighterCard] = [FighterCard.new(0), FighterCard.new(1)]
var _fighter_tiles: Array[ChoiceTile] = []
var _stage_tiles: Array[ChoiceTile] = []
var _stage_words: LeanBox
var _stage_name: Label
## Who is going to fight there, beside the stage's name.
var _pair := LeanGrid.new(2)
var _pair_tiles: Array[ChoiceTile] = []
var _rules := BoxContainer.new()
var _limits := HBoxContainer.new()
var _hazard: Button
var _stocks := Stepper.new(136.0, 50.0)
var _minutes := Stepper.new(136.0, 50.0)
var _back: Button
var _random: SlantButton
var _next: SlantButton

## The side the next fighter is for, while one person chooses both.
var _active := 0
var _chosen: Array[bool] = [false, false]
var _second_cursor := 1
var _inputs: Array[MenuInput] = [MenuInput.new(1), MenuInput.new(2)]
## The fighter each side is looking at before choosing, or -1.
var _preview: Array[int] = [-1, -1]
## The same for the stage.
var _stage_preview := -1
## Whether it was taking input a frame ago.
var _awake := false
var _time := 0.0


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
	_stage_preview = -1
	_active = 0
	_second_cursor = _match.slots[1].character
	if mode == Mode.FIGHT:
		_match.slots[0].kind = PlayerSlot.Kind.HUMAN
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
				Sounds.back()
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
			Sounds.back()
			_step_back()


func _process(delta: float) -> void:
	if visible and page == Page.STAGE:
		_time += delta
		_place_scenery()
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
	var columns := _fighter_grid.columns
	var rows := ceili(float(_fighter_tiles.size()) / columns)
	var column := posmod(_second_cursor % columns + direction.x, columns)
	var row := posmod(_second_cursor / columns + direction.y, rows)
	_second_cursor = mini(row * columns + column, _fighter_tiles.size() - 1)
	Sounds.move()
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
	if not _match.progress.is_unlocked(_match.roster[index]):
		_look_at(side, index)
		return
	_match.slots[side].character = index
	_chosen[side] = true
	_preview[side] = -1
	_fighter_tiles[index].pop()
	Sounds.choose(_match.roster[index])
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
	_backdrop.flash(side)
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
	_repaint()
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
		_repaint()
		_refresh()


func _choose_random() -> void:
	if page == Page.STAGE:
		var others := range(_match.stages.size()).filter(func(i: int) -> bool: return i != _match.stage_index)
		_choose_stage(others.pick_random())
	else:
		var choices := _match.roster.filter(_match.progress.is_unlocked)
		_pick(0 if _has_two_cursors() else _active, _match.roster.find(choices.pick_random()))


## Shows stage [param index] without choosing it.
func _on_stage_looked_at(index: int, looking: bool) -> void:
	if looking:
		_stage_preview = index
	elif _stage_preview == index:
		_stage_preview = -1
	_refresh()


func _choose_stage(index: int) -> void:
	_match.stage_index = index
	_stage_preview = -1
	_stage_tiles[index].pop()
	_refresh()


## Pressing the chosen stage again goes on, like a double click.
func _on_stage_pressed(index: int) -> void:
	if index == _match.stage_index and _stage_tiles[index].has_focus() and GameInput.device != GameInput.Device.TOUCH:
		_next.grab_focus()
	_choose_stage(index)


## Who plays a side: humans need controls of their own, so on a touch screen the
## second player is a CPU unless there's a gamepad.
func _step_kind(by: int, side: int) -> void:
	if not _can_choose_kind(side):
		return
	var slot := _match.slots[side]
	var options: Array[Array] = [[PlayerSlot.Kind.HUMAN, CpuController.Mode.FIGHT], [PlayerSlot.Kind.CPU, CpuController.Mode.FIGHT]]
	if mode == Mode.TRAINING and side == 1:
		options.append([PlayerSlot.Kind.CPU, _DUMMY])
	if side == 1 and not _can_be_two():
		options.pop_front()
	if options.size() == 1 and slot.is_cpu():
		return
	var now := -1
	for i in options.size():
		if options[i][0] == slot.kind and (slot.kind == PlayerSlot.Kind.HUMAN or options[i][1] == slot.mode(mode == Mode.TRAINING) \
				or options[i][1] == _DUMMY and slot.mode(mode == Mode.TRAINING) != CpuController.Mode.FIGHT):
			now = i
	var next := options[posmod(now + by if now >= 0 else (0 if by > 0 else -1), options.size())]
	slot.kind = next[0]
	if mode == Mode.TRAINING:
		slot.cpu_mode = next[1]
	_active = 0
	_chosen = [false, false]
	_match.refresh_keyboard()
	_reset_inputs()
	_refresh()
	_link_tiles()


func _can_choose_kind(side: int) -> bool:
	return mode == Mode.TRAINING or (mode == Mode.FIGHT and side == 1)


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

#endregion


#region Showing

func _show_page(which: Page) -> void:
	page = which
	var fighters := page == Page.FIGHTERS
	for control: CanvasItem in [_backdrop, _fighter_grid]:
		control.visible = fighters
	for control: CanvasItem in [_ground_shade, _scenery, _scenery_before, _head_shade, _stage_grid, _stage_words]:
		control.visible = not fighters
	_foot_shade.modulate.a = 0.7 if fighters else 1.0
	_pair.visible = not fighters and _sides() == 2
	var grid := _fighter_grid if fighters else _stage_grid
	_refresh()
	_lay_out()
	_wake()
	grid.enter()
	if not fighters:
		var slide := create_tween().set_parallel().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		slide.tween_property(_stage_words, ^"position:x", _MARGIN, 0.3).from(_MARGIN - 90.0)
		slide.tween_property(_stage_words, ^"modulate:a", 1.0, 0.2).from(0.0)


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
	_back.visible = can_go_back or page == Page.STAGE and _has_page(Page.FIGHTERS)
	_next.text = _next_text()
	_hint.text = _hint_text()

	var two := _has_two_cursors()
	_backdrop.light(two or _active == 0 or _chosen[0], two or _active == 1 or _chosen[1])
	for side in 2:
		var slot := _match.slots[side]
		var card := _cards[side]
		card.visible = page == Page.FIGHTERS and side < _sides()
		var shown := _shown(side)
		var data := _match.roster[shown]
		var hint := "" if _match.progress.is_unlocked(data) else JourneyProgress.DATA.stop_for(data).stage.display_name
		card.show_fighter(data, _ratings[shown], hint)
		var all := _chosen[0] and _chosen[1] or _sides() == 1
		card.show_turn(not _chosen[side] if two else side == _active and not all, not two and not all and side > _active)
		var kind := "Human"
		if slot.is_cpu():
			kind = "CPU" if slot.mode(training) == CpuController.Mode.FIGHT else "Dummy"
		var choose_kind := _can_choose_kind(side)
		var can_step := training or _can_be_two() or not slot.is_cpu()
		card.show_player(_player_name(side), kind if choose_kind else "",
				slot.cpu_level if kind == "CPU" and choose_kind else 0, can_step)
		_pair_tiles[side].show_picture(_match.roster[slot.character].head, _match.roster[slot.character].color)
		_pair_tiles[side].tags[side] = _player_name(side) if kind == "Human" else kind
		_pair_tiles[side].refresh()
	for i in _fighter_tiles.size():
		var tile := _fighter_tiles[i]
		tile.locked = not _match.progress.is_unlocked(_match.roster[i])
		for side in 2:
			tile.tags[side] = _player_name(side) if side < _sides() and _match.slots[side].character == i else ""
		tile.second_cursor = two and _second_cursor == i and not _chosen[1]
		tile.refresh()

	var stage := _match.stages[_stage_preview if _stage_preview >= 0 else _match.stage_index]
	_show_scenery(stage.picture)
	_stage_name.text = stage.display_name
	for i in _stage_tiles.size():
		_stage_tiles[i].marked = i == _match.stage_index
		_stage_tiles[i].refresh()
	_hazard.visible = not stage.hazard_name.is_empty()
	_hazard.text = "%s: %s" % [stage.hazard_name, "on" if _match.hazards else "off"]
	_limits.visible = not training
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
	if mode == Mode.TRAINING:
		return "Pick your sparring partners"
	return "Pick your animals" if _sides() == 2 else "Pick your animal"


func _next_text() -> String:
	if page == Page.FIGHTERS and _has_page(Page.STAGE):
		return "Stage"
	return "Fight!" if mode == Mode.FIGHT else "Train" if mode == Mode.TRAINING else "Done"


func _hint_text() -> String:
	match GameInput.device:
		GameInput.Device.GAMEPAD:
			return _KEYS_HINT % ["A", "B"]
		GameInput.Device.KEYBOARD_MOUSE:
			return "P1: WASD, J, K     P2: arrows, comma, period (or Num 4, 5)" if _has_two_cursors() else _KEYS_HINT % ["Enter", "Esc"]
	return ""


## The colours on the wall: those of the fighters on the cards.
func _ground(side: int) -> Color:
	return _match.roster[_shown(side if side < _sides() else 0)].color


## The fighter on [param side]'s card: the one under the cursor, or else the chosen one.
func _shown(side: int) -> int:
	return _preview[side] if _preview[side] >= 0 else _match.slots[side].character


func _split() -> float:
	return 0.5 if _sides() == 2 else 1.0


func _repaint() -> void:
	_backdrop.paint(_ground(0), _ground(1), _split())


## Fades over to [param picture].
func _show_scenery(picture: Texture2D) -> void:
	if _scenery.texture == picture:
		return
	_scenery_before.texture = _scenery.texture
	_scenery.texture = picture
	if _scenery_tween:
		_scenery_tween.kill()
	_scenery_tween = create_tween()
	_scenery_tween.tween_property(_scenery, ^"modulate:a", 1.0, 0.25).from(0.0)


## The picture drifts a little, like those of the main menu.
func _place_scenery() -> void:
	var screen := get_viewport().get_visible_rect().size
	for picture: TextureRect in [_scenery, _scenery_before]:
		if screen.y > screen.x:
			# Keep the stage in view above the rules instead of cropping it to a sliver.
			picture.size = Vector2(screen.x * 1.02, _area.position.y + _stage_words.position.y + 104.0)
			picture.position = Vector2(screen.x * 0.01 * (sin(_time * 0.21) - 1.0), 0.0)
			continue
		picture.size = screen * 1.02
		picture.position = Vector2(screen.x * 0.01 * (sin(_time * 0.21) - 1.0), -screen.y * _RAISED)

#endregion


#region Building

func _build() -> void:
	_ratings = FighterRating.of_all(_match.roster)
	add_child(_backdrop)
	_ground_shade.color = Look.INK
	add_child(Look.fill(_ground_shade))
	for picture: TextureRect in [_scenery_before, _scenery]:
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(picture)
	_paint_shade(_head_shade, 0.0, 0.2, 0.62, 0.0)
	_paint_shade(_foot_shade, 0.4, 1.0 - _RAISED - 0.03, 0.0, 1.0)

	add_child(_area)
	_area.resized.connect(_lay_out)
	_build_fighters()
	_build_stages()
	_build_strip()
	_build_bar()
	GameInput.device_changed.connect(func(_device: GameInput.Device) -> void:
		if visible:
			_refresh()
			_link_tiles())


## Darkens the screen between two heights, where text stands.
func _paint_shade(shade: TextureRect, from: float, to: float, alpha_from: float, alpha_to: float) -> void:
	var paint := GradientTexture2D.new()
	paint.width = 4
	paint.height = 256
	paint.fill_from = Vector2(0.0, from)
	paint.fill_to = Vector2(0.0, to)
	paint.gradient = Gradient.new()
	paint.gradient.set_color(0, Color(Look.INK, alpha_from))
	paint.gradient.set_color(1, Color(Look.INK, alpha_to))
	paint.gradient.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CUBIC
	shade.texture = paint
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(Look.fill(shade))


func _build_bar() -> void:
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.add_theme_constant_override(&"separation", 18)
	_back = Look.back_button(_step_out)
	_bar.add_child(_back)
	_heading = Look.title("", 38, Look.CREAM, 12)
	_heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_heading.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_bar.add_child(_heading)
	_hint = Look.title("", 18, Look.SAND, 8)
	_hint.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_bar.add_child(_hint)
	_area.add_child(_bar)


func _build_fighters() -> void:
	for side in 2:
		var card := _cards[side]
		card.picked.connect(_activate.bind(side))
		card.kind_stepped.connect(_step_kind.bind(side))
		card.level_stepped.connect(_step_level.bind(side))
		_area.add_child(card)
	for i in _match.roster.size():
		var data := _match.roster[i]
		var tile := ChoiceTile.new(data.head, data.color, Look.LEAN)
		tile.pressed.connect(_on_tile_pressed.bind(i))
		_connect_looks(tile, _on_tile_looked_at, i)
		_fighter_grid.add_child(tile)
		_fighter_tiles.append(tile)
	_area.add_child(_fighter_grid)


func _build_stages() -> void:
	for i in _match.stages.size():
		var data := _match.stages[i]
		var tile := ChoiceTile.new(data.picture, Color.WHITE, Look.LEAN, Vector2(data.glimpse, 0.5))
		tile.pressed.connect(_on_stage_pressed.bind(i))
		_connect_looks(tile, _on_stage_looked_at, i)
		_stage_grid.add_child(tile)
		_stage_tiles.append(tile)
	_area.add_child(_stage_grid)

	var words := VBoxContainer.new()
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.add_theme_constant_override(&"separation", 6)
	_stage_name = Look.title("", _STAGE_NAME_SIZE, Look.CREAM, 20)
	words.add_child(_stage_name)
	_rules.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_limits.add_theme_constant_override(&"separation", 20)
	_limits.alignment = BoxContainer.ALIGNMENT_CENTER
	_hazard = Look.button("", func() -> void:
		_match.hazards = not _match.hazards
		_refresh(), false, 23)
	_hazard.custom_minimum_size.x = 236.0
	_stocks.stepped.connect(_step_stocks)
	_minutes.stepped.connect(_step_minutes)
	_limits.add_child(_stocks)
	_limits.add_child(_minutes)
	_rules.add_child(_hazard)
	_rules.add_child(_limits)
	words.add_child(_rules)
	_stage_words = LeanBox.new(words)
	_area.add_child(_stage_words)
	words.minimum_size_changed.connect(_fit_stage_words)

	for side in 2:
		var tile := ChoiceTile.new(null, Color.WHITE, Look.LEAN)
		tile.focus_mode = Control.FOCUS_NONE
		tile.pressed.connect(func() -> void:
			_show_page(Page.FIGHTERS)
			_activate(side))
		_pair.add_child(tile)
		_pair_tiles.append(tile)
	_area.add_child(_pair)


## The two large buttons beside the strip, and the way through it with a stick.
func _build_strip() -> void:
	_random = SlantButton.new(SlantButton.Sign.DICE, _choose_random)
	_random.text = "Random"
	_next = SlantButton.new(SlantButton.Sign.FORWARD, _go_on, true, 36)
	_area.add_child(_random)
	_area.add_child(_next)


## Reconnect the focus paths on rotation, including the now exposed row edges.
func _link_tiles() -> void:
	var grid := _fighter_grid if page == Page.FIGHTERS else _stage_grid
	_link(_random, SIDE_RIGHT, grid.get_child(0) as Control)
	_link(_next, SIDE_LEFT, grid.get_child(mini(grid.columns, grid.get_child_count()) - 1) as Control)
	for tiles: Array[ChoiceTile] in [_fighter_tiles, _stage_tiles]:
		var columns := (_fighter_grid if tiles == _fighter_tiles else _stage_grid).columns
		for i in tiles.size():
			var column := i % columns
			tiles[i].focus_neighbor_top = NodePath()
			tiles[i].focus_neighbor_bottom = NodePath()
			_link(tiles[i], SIDE_LEFT, tiles[i - 1] if column > 0 else _random)
			_link(tiles[i], SIDE_RIGHT, tiles[i + 1] if column < columns - 1 and i + 1 < tiles.size() else _next)
			if i >= columns:
				_link(tiles[i], SIDE_TOP, tiles[i - columns])
			elif tiles == _fighter_tiles:
				var side := 0 if _sides() == 1 or column < columns / 2 else 1
				_link(tiles[i], SIDE_TOP, _cards[side].first_button())
			if i + columns < tiles.size():
				_link(tiles[i], SIDE_BOTTOM, tiles[i + columns])


func _connect_looks(tile: ChoiceTile, look: Callable, index: int) -> void:
	for looking: Signal in [tile.focus_entered, tile.mouse_entered]:
		looking.connect(look.bind(index, true))
	for leaving: Signal in [tile.focus_exited, tile.mouse_exited]:
		leaving.connect(look.bind(index, false))


## Leaning tiles overlap, so the way from one to the next can't be found by measuring.
func _link(from: Control, side: Side, to: Control) -> void:
	from.set_focus_neighbor(side, from.get_path_to(to))


## The button always leaves the page; undoing single choices is for keys.
func _step_out() -> void:
	if page == Page.STAGE and _has_page(Page.FIGHTERS):
		_show_page(Page.FIGHTERS)
	else:
		cancelled.emit()


func _lay_out() -> void:
	var screen := _area.size
	var portrait := _area.is_portrait()
	_fighter_grid.columns = _PHONE_COLUMNS if portrait else _COLUMNS
	_stage_grid.columns = _PHONE_STAGE_COLUMNS if portrait else _STAGE_COLUMNS
	for grid: LeanGrid in [_fighter_grid, _stage_grid]:
		grid.queue_sort()
	_link_tiles()
	_hint.visible = not portrait
	_random.add_theme_font_size_override(&"font_size", 28 if portrait else 22)
	_back.custom_minimum_size.y = 64.0 if portrait else 54.0
	_heading.add_theme_font_size_override(&"font_size", 32 if portrait else 38)
	_rules.vertical = portrait
	for control: Control in [_hazard, _stocks, _minutes]:
		control.custom_minimum_size.y = 68.0 if portrait else 54.0
	_rules.add_theme_constant_override(&"separation", 10 if portrait else 20)
	_stage_name.add_theme_font_size_override(&"font_size", 52 if portrait else _STAGE_NAME_SIZE)
	_stage_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if portrait else HORIZONTAL_ALIGNMENT_LEFT
	(_backdrop.material as ShaderMaterial).set_shader_parameter(&"lean", 0.06 if portrait else Look.LEAN)
	_bar.position = Vector2(_MARGIN, _TOP)
	_bar.size = Vector2(screen.x - 2.0 * _MARGIN, _BAR)

	if portrait:
		_lay_out_phone(screen)
		return

	var tall := floorf(clampf(screen.y * _STRIP, 180.0, 300.0))
	var top := screen.y - _TOP - 4.0 - tall
	var lean := Look.LEAN * tall
	# Between the slanted sides.
	var random_wide := clampf(screen.x * 0.078, 96.0, 150.0)
	var next_wide := clampf(screen.x * 0.135, 170.0, 250.0)
	_random.position = Vector2(_MARGIN, top)
	_random.size = Vector2(random_wide + lean, tall)
	_next.position = Vector2(screen.x - _MARGIN - next_wide - lean, top)
	_next.size = Vector2(next_wide + lean, tall)
	var from := _MARGIN + random_wide + _GAP
	for grid: LeanGrid in [_fighter_grid, _stage_grid]:
		grid.position = Vector2(from, top)
		grid.size = Vector2(screen.x - _MARGIN - next_wide - _GAP - from, tall)

	var card_top := _TOP + _BAR + 6.0
	var card_wide := (screen.x - 2.0 * _MARGIN) / _sides()
	for side in _sides():
		_cards[side].position = Vector2(_MARGIN + side * card_wide, card_top)
		_cards[side].size = Vector2(card_wide, top - 16.0 - card_top)

	var pair_tall := 104.0
	_pair.size = Vector2(2.0 * 104.0 + 8.0 + Look.LEAN * pair_tall, pair_tall)
	_pair.position = Vector2(screen.x - _MARGIN - _pair.size.x, top - 20.0 - pair_tall)
	_fit_stage_words()


## The roster or the places fill the width, with both actions in reach below them.
func _lay_out_phone(screen: Vector2) -> void:
	var width := screen.x - 2.0 * _MARGIN
	var action_height := 120.0
	var action_top := screen.y - _TOP - action_height
	var dice_width := width * 0.38
	_random.position = Vector2(_MARGIN, action_top)
	_random.size = Vector2(dice_width, action_height)
	_next.position = Vector2(_MARGIN + dice_width, action_top)
	_next.size = Vector2(width - dice_width, action_height)
	var row := clampf(screen.y * 0.087, 78.0, 126.0)
	for grid: LeanGrid in [_fighter_grid, _stage_grid]:
		var height := row * ceili(float(grid.get_child_count()) / grid.columns)
		if grid == _stage_grid:
			height *= 1.25
		grid.size = Vector2(width, height)
		grid.position = Vector2(_MARGIN, action_top - _GAP - height)

	var card_top := _TOP + _BAR + 12.0
	var card_wide := width / _sides()
	for side in _sides():
		_cards[side].position = Vector2(_MARGIN + side * card_wide, card_top)
		_cards[side].size = Vector2(card_wide, _fighter_grid.position.y - _GAP - card_top)
	_pair.size = Vector2(212.0, 88.0)
	_pair.position = Vector2(screen.x - _MARGIN - _pair.size.x, card_top)
	_fit_stage_words()


func _fit_stage_words() -> void:
	if page != Page.STAGE:
		return
	var screen := _area.size
	var top := _stage_grid.position.y
	if screen.x <= 2.0 * _MARGIN:
		return
	if _area.is_portrait():
		var width := screen.x - 2.0 * _MARGIN
		var needed := _stage_words.needed() / _stage_words.zoom
		_stage_words.zoom = minf(1.1, width / maxf(needed.x, 1.0))
		_stage_words.size = Vector2(width, needed.y * _stage_words.zoom)
		_stage_words.position = Vector2(_MARGIN, top - _GAP - _stage_words.size.y)
		return
	# Small, wide screens are phones, which need larger words.
	_stage_words.zoom = 1.0
	_stage_words.zoom = clampf((_pair.position.x - 2.0 * _MARGIN) / _stage_words.needed().x, 1.0, 1.25)
	_stage_words.size = _stage_words.needed()
	_stage_words.position = Vector2(_MARGIN, top - 20.0 - _stage_words.size.y)

#endregion
