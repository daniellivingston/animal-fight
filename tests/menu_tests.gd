extends Node
## Plays through the menus of the real game with input events: choosing fighters,
## a stage and rules, fighting, the results and what comes after. A scene, because
## the game needs its autoloads, which run_tests.gd doesn't have:
## [code]Godot --headless --path . --fixed-fps 60 res://tests/menu_tests.tscn[/code]

const _SETTINGS := "user://menu_tests.cfg"

var _match: Match
var _checks := 0
var _failures := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Match.settings_path = _SETTINGS
	for test: Callable in [_test_title, _test_one_player, _test_rules, _test_results, _test_training, _test_two_players,
			_test_touch, _test_online_choices, _test_settings]:
		DirAccess.remove_absolute(_SETTINGS)
		_match = (load("res://match/match.tscn") as PackedScene).instantiate() as Match
		add_child(_match)
		await _frames(3)
		print("%s" % test.get_method())
		if test != _test_title:
			await _start_game()
		await test.call()
		_match.queue_free()
		get_tree().paused = false
		GameInput.device = GameInput.Device.KEYBOARD_MOUSE
		await _frames(2)
	DirAccess.remove_absolute(_SETTINGS)
	print("%d checks, %d failed" % [_checks, _failures])
	get_tree().quit(1 if _failures > 0 else 0)


#region Tests

func _test_title() -> void:
	var title := _match._title
	_check(title != null and title.is_playing() and not _match._select.visible, "the game starts with the title's intro")
	_check(_match.simulation == null and get_tree().paused, "nothing runs behind it")
	await _press(&"pause")
	_check(not _match._pause_menu.visible, "nothing to pause either")
	_check(_match._title == title and not title.is_playing(), "the first button only skips the intro")
	await _press(&"toggle_hitboxes")
	_check(_match._title == null and _match._select.visible, "the next one starts the game")
	_check(_focused() == _match._select._fighter_tiles[0] and _match._select.page == SelectScreen.Page.FIGHTERS, "and does nothing else there")
	await _until(func() -> bool: return _title_count() == 0, 1.0)
	_check(_title_count() == 0, "then the title is gone")
	await _press(&"p1_special")
	_check(_match._title != null and not _match._title.is_playing() and not _match._select.visible, "back leads to it again, without the intro")
	await _click(Vector2(40.0, 40.0), false)
	_check(_match._title == null and _match._select.visible, "a click starts too")
	_match.open_title(true)
	await _frames(2)
	await _click(Vector2(40.0, 40.0), true)
	_check(_match._title.is_playing(), "the click that comes with a touch doesn't count twice")
	await _until(func() -> bool: return not _match._title.is_playing(), 6.0)
	_check(not _match._title.is_playing() and _match._title._prompt.visible, "the intro ends by itself")
	var notice := _match._title._notice
	_check(notice.visible and get_viewport().get_visible_rect().encloses(notice.get_global_rect()), "with the small print at the bottom")
	_check(notice.get_global_rect().position.y > _match._title._prompt.get_global_rect().position.y + 26.0, "below the prompt")
	# A round begins while this player is still here.
	_match.online.characters.assign([4, 11])
	_match.online._begin_round(1)
	await _frames(2)
	_check(_match._title == null and _match.is_online() and not get_tree().paused, "an online round closes it")
	_match.online.leave()
	await _frames(2)


func _test_one_player() -> void:
	var select := _match._select
	_check(select.visible and _match.simulation == null, "choosing comes first, without loading a stage")
	_check(get_tree().paused, "nothing runs behind it")
	# From fighter 0: right, right, down is fighter 6.
	await _press(&"p1_right")
	await _press(&"ui_right")
	await _press(&"p1_down")
	_check(select._cards[0]._shown == _match.roster[6], "the card shows the fighter under the cursor")
	_check(_match.slots[0].character == 0, "which isn't chosen yet")
	await _press(&"p1_attack")
	_check(_match.slots[0].character == 6, "attack chooses it")
	await _press(&"p1_left")
	_check(select._cards[0]._shown == _match.roster[6] and select._cards[1]._shown == _match.roster[5], "then it's player 2's turn")
	await _press(&"ui_accept")
	_check(_match.slots[1].character == 5, "Enter chooses too")
	_check(_focused() == select._next, "the button that goes on is next")
	await _press(&"p1_attack")
	_check(select.page == SelectScreen.Page.STAGE, "it leads to the stages")
	await _press(&"p1_special")
	_check(select.page == SelectScreen.Page.FIGHTERS, "special goes back")
	select._go_on()
	await _press(&"p1_right")
	await _press(&"p1_attack")
	_check(_match.stage_index == 1, "chooses a stage")
	await _press(&"p1_attack")
	_check(_focused() == select._next, "choosing it again goes on")
	await _press(&"p1_attack")
	_check(_match._versus.visible and not select.visible, "the versus card covers the loading")
	await _until(func() -> bool: return not _match._loading, 5.0)
	_check(_match.stage != null and _match._stage_data == _match.stages[1], "on the chosen stage")
	_check(_match.fighters[0].data == _match.roster[6] and _match.fighters[1].data == _match.roster[5], "the chosen fighters")
	_check(_match.simulation.phase == FightSimulation.Phase.COUNTDOWN and not get_tree().paused, "start with a countdown")
	_check(_match.fighters[0].controller is PlayerController and _match.fighters[1].controller is CpuController, "a human against a CPU")
	_check((_match.fighters[1].controller as CpuController).mode == CpuController.Mode.FIGHT, "which fights, whatever it does in training")

	await _press(&"pause")
	_check(_match._pause_menu.visible and get_tree().paused, "Escape pauses")
	await _press(&"pause")
	_check(not _match._pause_menu.visible and not get_tree().paused, "and goes on")
	var before := _match.simulation.phase_frame
	await _press(&"reset_match")
	_check(_match.simulation.phase_frame > before or _match.simulation.phase == FightSimulation.Phase.FIGHT, "the reset key is for training only")
	_match.open_select()
	await _frames(2)
	_check(select.visible and get_tree().paused and not _match._hud.visible, "quitting leads back to the select screen")


func _test_rules() -> void:
	var select := _match._select
	select._go_on()
	await _frames(1)
	_match.rules = MatchRules.new(1, 0)
	select._step_stocks(-1)
	_check(_match.rules.stocks == 0 and _match.rules.minutes > 0, "without stocks there's a clock")
	select._step_minutes(-_match.rules.minutes)
	_check(_match.rules.minutes == 0 and _match.rules.stocks > 0, "without a clock there are stocks")
	select._step_minutes(-1)
	_check(_match.rules.minutes == MatchRules.MAX_MINUTES, "the steppers go around")
	var hazards := _match.hazards
	select._hazard.pressed.emit()
	_check(_match.hazards != hazards, "the hazard has a switch")
	select._on_tab(SelectScreen.Mode.TRAINING)
	_check(not select._stocks.visible and select._hazard.visible, "training has no rules")


func _test_results() -> void:
	_match.rules = MatchRules.new(1, 0)
	await _start()
	var simulation := _match.simulation
	await _until(func() -> bool: return simulation.phase == FightSimulation.Phase.FIGHT, 5.0)
	_match.fighters[1].global_position = Vector3(0.0, _match.stage.blast_zone.position.y - 1.0, 0.0)
	await _until(func() -> bool: return simulation.is_over(), 1.0)
	_check(simulation.winner == 0 and not _match._results.visible, "the last knockout can be watched")
	await _until(func() -> bool: return _match._results.visible, 5.0)
	await _frames(2)
	_check(_match._results.visible and get_tree().paused and not _match._hud.visible, "then the results come")
	_check(_match._results._name.text == "%s wins" % _match.roster[_match.slots[0].character].display_name, "with the winner's name")
	_check(_match._results._table.get_child_count() == 3 * 6, "and a table that counts the self-destruct (%d)" % _match._results._table.get_child_count())
	_check(_focused() == _match._results._rematch, "a rematch is one press away")
	await _press(&"p1_attack")
	_check(not _match._results.visible and simulation.phase == FightSimulation.Phase.COUNTDOWN, "it starts at once")
	_check(_match.fighters[1].falls == 0 and simulation.winner == -1 and not get_tree().paused, "from nothing")
	simulation.phase = FightSimulation.Phase.OVER
	simulation.winner = 1
	await _until(func() -> bool: return _match._results.visible, 5.0)
	await _frames(2)
	await _press(&"p1_down")
	await _press(&"ui_right")
	_match.change_choice(SelectScreen.Page.STAGE)
	await _frames(2)
	_check(_match._select.visible and _match._select.page == SelectScreen.Page.STAGE and not _match._results.visible, "or another stage")
	await _press(&"ui_cancel")
	_check(_match._select.page == SelectScreen.Page.FIGHTERS, "and from there other fighters")


func _test_training() -> void:
	var select := _match._select
	select._on_tab(SelectScreen.Mode.TRAINING)
	_match.slots[1].kind = PlayerSlot.Kind.CPU
	_match.slots[1].cpu_mode = CpuController.Mode.STAND
	select._refresh()
	_check(select._cards[1]._kind.text == "Dummy", "training offers a dummy")
	select._next_kind(1)
	_check(_match.slots[1].kind == PlayerSlot.Kind.HUMAN, "or a human")
	select._next_kind(1)
	_check(select._cards[1]._kind.text == "CPU", "or a CPU that fights")
	select._next_kind(1)
	select._go_on()
	select._go_on()
	_check(_match.training, "it starts training")
	await _until(func() -> bool: return not _match._loading, 5.0)
	_check(_match.simulation.phase == FightSimulation.Phase.FIGHT, "without a countdown")
	_check((_match.fighters[1].controller as CpuController).mode == CpuController.Mode.STAND, "against the dummy")
	_match.fighters[1].percent = 50.0
	await _press(&"reset_match")
	_check(_match.fighters[1].percent == 0.0, "the reset key starts over")
	await _press(&"pause")
	_check(_match._pause_menu._control_select.visible, "the pause menu has the dummy's settings")
	_match._pause_menu.close()


func _test_two_players() -> void:
	var select := _match._select
	_match.slots[1].kind = PlayerSlot.Kind.HUMAN
	_match.slots[0].character = 0
	_match.slots[1].character = 1
	select.open(SelectScreen.Mode.FIGHT)
	await _frames(2)
	await _press(&"p2_right")
	await _press(&"p2_down")
	_check(select._second_cursor == 6 and _focused() == select._fighter_tiles[0], "player 2 has a cursor of their own")
	await _press(&"p1_down")
	_check(select._second_cursor == 6 and _focused() == select._fighter_tiles[4], "and so does player 1")
	await _press(&"p2_attack")
	_check(_match.slots[1].character == 6 and _match.slots[0].character == 0, "each chooses for themselves")
	await _press(&"p2_right")
	_check(select._second_cursor == 6, "whoever has chosen stands still")
	await _press(&"p2_special")
	await _press(&"p2_right")
	_check(select._second_cursor == 7, "until they take it back")
	await _press(&"p2_attack")
	await _press(&"p1_attack")
	_check(_match.slots[0].character == 4 and _match.slots[1].character == 7 and _focused() == select._next, "then they go on")
	await _start()
	_check(_match.fighters[0].controller is PlayerController and _match.fighters[1].controller is PlayerController, "two humans fight")


func _test_touch() -> void:
	GameInput.device = GameInput.Device.TOUCH
	var select := _match._select
	_match.slots[1].kind = PlayerSlot.Kind.HUMAN
	select.open(SelectScreen.Mode.FIGHT)
	await _frames(3)
	_check(_focused() == null, "a finger needs no cursor")
	_check(_match.slots[1].is_cpu(), "one touch screen, one human")
	await _tap(select._fighter_tiles[9])
	await _tap(select._fighter_tiles[15])
	_check(_match.slots[0].character == 9 and _match.slots[1].character == 15, "two taps choose both fighters")
	await _tap(select._cards[0]._stand)
	await _tap(select._fighter_tiles[2])
	_check(_match.slots[0].character == 2 and _match.slots[1].character == 15, "tapping a fighter's card changes that one")
	await _tap(select._cards[1]._level.get_child(2) as Control)
	_check(_match.slots[1].cpu_level == CpuController.DEFAULT_LEVEL + 1, "the level can be raised")
	await _tap(select._next)
	await _tap(select._stage_tiles[3])
	_check(_match.stage_index == 3, "another tap chooses the stage")
	_check(not _match._touch_controls._root.visible, "no fighting buttons on the select screen")
	await _tap(select._next)
	await _until(func() -> bool: return not _match._loading, 5.0)
	await _frames(2)
	_check(_match._touch_controls._root.visible, "but in the fight")


func _test_online_choices() -> void:
	var select := _match._select
	_match.open_online_menu()
	await _frames(2)
	var hint := _match._online_menu
	_check(hint.visible and select.visible and not select.is_active(), "the online menu opens on top")
	_match.open_online_select(SelectScreen.Page.FIGHTERS)
	await _frames(2)
	_check(not hint.visible and select.is_active() and not select._cards[1].visible, "one fighter to choose")
	select._pick(0, 11)
	select._go_on()
	await _frames(2)
	_check(hint.visible and _match.slots[0].character == 11 and select.mode == SelectScreen.Mode.FIGHT, "then it's back")
	_match.open_online_select(SelectScreen.Page.STAGE)
	await _frames(2)
	_check(select.page == SelectScreen.Page.STAGE, "or the stage")
	await _press(&"ui_cancel")
	_check(hint.visible and select.page == SelectScreen.Page.FIGHTERS, "going back works too")
	hint.close()
	await _frames(2)
	_check(select.is_active(), "closing the online menu wakes the select screen")

	# A round begins while this player is somewhere else.
	select._go_on()
	_match.online.is_host = false
	_match.online.stage = 2
	_match.online.rules = MatchRules.new(2, 4)
	_match.online.characters.assign([4, 11])
	_match.online._begin_round(1)
	await _frames(2)
	_check(not select.visible and not get_tree().paused and _match.is_online(), "an online round closes every menu")
	_check(_match.simulation.rules.stocks == 2 and _match._stage_data == _match.stages[2], "with the host's rules and stage")
	_check(_match.fighters[1].controller is NetController and _match._hud.tag(1) == "You", "as the guest")
	_match.simulation.phase = FightSimulation.Phase.OVER
	_match.simulation.phase_frame = Match.RESULTS_AFTER
	_match.simulation.winner = 1
	_match._watch_end()
	_match.simulation.phase_frame += 1
	_match._watch_end()
	_check(_match._results.visible and not get_tree().paused, "the results don't stop the connection")
	_match.rematch()
	_check(_match.online.wants_round and _match._results.visible, "a rematch waits for the other player")
	_match.change_choice(SelectScreen.Page.FIGHTERS)
	_check(not _match.online.wants_round and select.visible and not _match._results.visible, "another fighter first")
	select._pick(0, 3)
	select._go_on()
	_check(_match.online.wants_round and _match.online._character == 3 and _match._results.visible and not select.visible, "then it waits again")
	_match.online.leave()
	await _frames(2)
	_check(not _match.is_online() and select.visible and not _match._results.visible, "leaving ends at the select screen")


func _test_settings() -> void:
	_match.slots[0].character = 13
	_match.slots[1].character = 8
	_match.rules = MatchRules.new(5, 0)
	_match.stage_index = 6
	_match.training = true
	_match.save_settings()
	_match._default_slots()
	_match.rules = MatchRules.new()
	_match.stage_index = 0
	_match.training = false
	_match.load_settings()
	_check(_match.slots[0].character == 13 and _match.slots[1].character == 8, "remembers the fighters")
	_check(_match.rules.stocks == 5 and _match.rules.minutes == 0 and _match.stage_index == 6 and _match.training, "the rules, the stage and training")

#endregion


#region Helpers

func _check(passed: bool, what: String) -> void:
	_checks += 1
	if not passed:
		_failures += 1
		print("  FAIL: %s" % what)


func _focused() -> Control:
	return get_viewport().gui_get_focus_owner()


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame


func _until(done: Callable, seconds: float) -> void:
	for i in int(seconds * Units.FRAMES_PER_SECOND):
		if done.call():
			return
		await get_tree().process_frame


func _start() -> void:
	_match.start()
	await _until(func() -> bool: return not _match._loading, 5.0)


## A short press of an action's button.
func _press(action: StringName) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = pressed
		event.strength = 1.0 if pressed else 0.0
		Input.parse_input_event(event)
		await _frames(2)


## Past the title screen.
func _start_game() -> void:
	_match._title.finish_intro()
	await _press(&"p1_attack")
	await _until(func() -> bool: return _title_count() == 0, 1.0)


## Title screens that are there, also those fading out.
func _title_count() -> int:
	return _match.find_children("*", "TitleScreen", false, false).size()


## A tap in the middle of [param control].
func _tap(control: Control) -> void:
	await _click(control.get_global_rect().get_center(), true)


## A click at [param at] on the canvas, or the one that Godot makes [param from_touch].
func _click(at: Vector2, from_touch: bool) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.device = InputEvent.DEVICE_ID_EMULATION if from_touch else 0
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		event.position = get_viewport().get_screen_transform() * at
		event.global_position = event.position
		Input.parse_input_event(event)
		await _frames(2)

#endregion
