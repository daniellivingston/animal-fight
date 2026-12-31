extends Node
## Plays through the menus of the real game with input events: choosing fighters,
## a stage and rules, fighting, the results and what comes after. A scene, because
## the game needs its autoloads, which run_tests.gd doesn't have:
## [code]Godot --headless --path . --fixed-fps 60 res://tests/menu_tests.tscn[/code]
## ([code]-- --shard=1/4[/code] to [code]--shard=4/4[/code] split them over four processes).

## Each process has its own, because several may run at the same time.
var _settings := "user://menu_tests_%d.cfg" % OS.get_process_id()
var _match: Match
var _checks := 0
var _failures := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Match.settings_path = _settings
	var tests: Array[Callable] = [_test_title, _test_main_menu, _test_main_menu_by_touch, _test_guide, _test_options, _test_keyboard, _test_controls, _test_touch_buttons, _test_credits, _test_sounds, _test_music_files, _test_one_player, _test_rules, _test_results, _test_training, _test_two_players,
			_test_touch, _test_online_choices, _test_settings, _test_portrait, _test_journey, _test_locks]
	var shard := _shard()
	for i in tests.size():
		if i % shard.y != shard.x - 1:
			continue
		var test := tests[i]
		DirAccess.remove_absolute(_settings)
		_match = (load("res://match/match.tscn") as PackedScene).instantiate() as Match
		add_child(_match)
		if test not in [_test_journey, _test_locks]:
			for stop in JourneyProgress.DATA.fights:
				_match.progress.recruit(stop)
		await _frames(3)
		print("%s" % test.get_method())
		if test != _test_title and test != _test_portrait:
			await _start_game(not test.get_method() in ["_test_main_menu", "_test_main_menu_by_touch", "_test_guide", "_test_options", "_test_keyboard", "_test_controls", "_test_touch_buttons", "_test_credits", "_test_sounds", "_test_music_files", "_test_journey"])
		await test.call()
		_match.queue_free()
		get_tree().paused = false
		GameInput.device = GameInput.Device.KEYBOARD_MOUSE
		await _frames(2)
	DirAccess.remove_absolute(_settings)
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
	var sounds := Sounds._instance
	await _until(func() -> bool: return sounds._music.playing, 1.0)
	_check(sounds._track == Sounds.Track.TITLE and sounds._music.stream == Sounds.music_file("title") and not sounds._music.stream.get(&"loop"), "it has its own tune")
	var heard: Array[StringName] = []
	Sounds._instance.played.connect(func(sound: StringName) -> void: heard.append(sound))
	await _press(&"toggle_hitboxes")
	_check(heard == [&"start"], "starting is heard (%s)" % [heard])
	_check(sounds._track == Sounds.Track.MENU and sounds._music.playing and sounds._music.stream == Sounds.music_file("title"), "the tune goes on in the menu")
	sounds._music.finished.emit()
	_check(sounds._music.playing and sounds._music.stream == Sounds.music_file("menu") and sounds._music.stream.get(&"loop"), "until the menu's follows")
	_check(_match._title == null and _match._menu.is_active() and not _match._select.visible, "the next one leads to the main menu")
	_check(_match._menu.entry == MainMenu.Entry.CAMPAIGN, "and does nothing else there")
	await _until(func() -> bool: return _title_count() == 0, 1.0)
	_check(_title_count() == 0, "then the title is gone")
	await _press(&"p1_special")
	_check(_match._title != null and not _match._title.is_playing() and not _match._menu.is_open(), "back leads to it again, without the intro")
	await _click(Vector2(40.0, 40.0), false)
	_check(_match._title == null and _match._menu.is_active() and _match._menu.entry == MainMenu.Entry.CAMPAIGN, "a click starts too")
	_match.open_title(true)
	await _frames(2)
	await _click(Vector2(40.0, 40.0), true)
	_check(_match._title.is_playing(), "the click that comes with a touch doesn't count twice")
	await _until(func() -> bool: return not _match._title.is_playing(), 6.0)
	_check(not _match._title.is_playing() and _match._title._prompt.visible, "the intro ends by itself")
	var notice := _match._title._notice
	_check(notice.visible and get_viewport().get_visible_rect().encloses(notice.get_global_rect()), "with the small print at the bottom")
	_check(notice.get_global_rect().position.y > _match._title._prompt.get_global_rect().position.y + 26.0, "below the prompt")
	var version := _version_label(_match._title)
	_check(version != null and version.is_visible_in_tree() and get_viewport().get_visible_rect().encloses(version.get_global_rect()), "the build version is on the title screen")
	# A round begins while this player is still here.
	_match.online.characters.assign([4, 11])
	_match.online._begin_round(1)
	await _frames(2)
	_check(_match._title == null and _match.is_online() and not get_tree().paused, "an online round closes it")
	_match.online.leave()
	await _frames(2)


func _test_main_menu() -> void:
	var menu := _match._menu
	_check(menu.is_active() and get_tree().paused and _match.simulation == null, "the menu comes first, with nothing behind it")
	await _press(&"p1_left")
	_check(menu.entry == MainMenu.Entry.CREDITS, "it goes around")
	await _press(&"ui_right")
	_check(menu.entry == MainMenu.Entry.CAMPAIGN, "to the campaign, which comes first")
	await _press(&"p1_right")
	await _enter_fights()
	_check(menu.is_active() and menu.entry == MainMenu.Entry.QUICK_MATCH and not _match._select.visible, "fight offers a quick match first")
	_check(menu._back.is_visible_in_tree() and not menu._logo.visible, "with a way back")
	await _press(&"p1_left")
	_check(menu.entry == MainMenu.Entry.ONLINE, "these go around too")
	await _press(&"p1_special")
	await _until(menu.is_active, 1.0)
	_check(menu.is_active() and menu.entry == MainMenu.Entry.FIGHT and _match._title == null, "back leads to the main row")
	await _enter_fights()
	await _press(&"p1_right")
	_check(menu.entry == MainMenu.Entry.TRAINING, "with the stick and the arrow keys")
	await _press(&"p1_down")
	_check(menu.entry == MainMenu.Entry.TRAINING, "up and down do nothing")
	await _enter()
	_check(_match._select.is_active() and _match._select.mode == SelectScreen.Mode.TRAINING and not menu.visible, "training chooses fighters for training")
	await _press(&"p1_special")
	_check(menu.visible and not _match._select.visible, "back leads to the menu")
	await _until(menu.is_active, 1.0)
	_check(menu.entry == MainMenu.Entry.TRAINING, "where it was")
	await _press(&"p1_left")
	await _enter()
	_check(_match._select.is_active() and _match._select.mode == SelectScreen.Mode.FIGHT, "a quick match chooses them for a fight")
	await _press(&"ui_cancel")
	await _until(menu.is_active, 1.0)
	_check(menu.entry == MainMenu.Entry.QUICK_MATCH, "Escape leads back too")
	await _press(&"p1_right")
	await _press(&"p1_right")
	await _enter()
	_check(_match._online_menu.visible and menu.visible and not menu.is_active() and not _match._select.visible, "online opens on the picture")
	await _press(&"ui_cancel")
	await _until(menu.is_active, 1.0)
	_check(not _match._online_menu.visible and menu.is_active() and menu.entry == MainMenu.Entry.ONLINE, "and closes again")
	await _press(&"p1_special")
	await _until(menu.is_active, 1.0)
	await _press(&"p1_special")
	_check(_match._title != null and not menu.is_open(), "back once more leads to the title")
	await _start_game(false)
	# A round begins while this player reads.
	for i in 2:
		await _press(&"p1_right")
	await _enter()
	_check(_match._page is GuideScreen, "the field guide opens")
	_match.online.characters.assign([4, 11])
	_match.online._begin_round(1)
	await _frames(2)
	_check(not menu.is_open() and _match._page == null and _match.is_online() and not get_tree().paused, "an online round closes the page and the menu")
	_match.online.leave()
	await _frames(2)


func _test_main_menu_by_touch() -> void:
	var menu := _match._menu
	var screen := get_viewport().get_visible_rect().size
	await _until(func() -> bool: return menu._entered >= MainMenu._ENTRANCE, 2.0)
	for i in menu._row:
		_check(menu.entry_at(menu._slices[i].position + menu._slices[i].size * 0.5) == i, "slice %d is where it's drawn" % i)
	GameInput.device = GameInput.Device.TOUCH
	await _drag(Vector2(100.0, 400.0), Vector2(screen.x * 0.5, 400.0), true)
	_check(menu.entry == MainMenu.Entry.GUIDE and menu.is_active(), "a finger that moves on only looks around")
	await _frames(40)
	await _click(menu._slices[MainMenu.Entry.OPTIONS].position + menu._slices[MainMenu.Entry.OPTIONS].size * 0.5, true)
	await _until(func() -> bool: return _match._page != null, 1.0)
	_check(menu.entry == MainMenu.Entry.OPTIONS and _match._page is OptionsScreen, "one tap goes in")
	await _frames(2)
	_check(_focused() == null, "without a cursor")
	await _tap(_match._page._back)
	await _until(menu.is_active, 1.0)
	_check(menu.is_active() and _match._page == null, "Back leaves again")
	await _tap(menu._slices[MainMenu.Entry.FIGHT])
	await _until(func() -> bool: return menu._row == MainMenu._FIGHTS and menu._entered >= MainMenu._ENTRANCE, 2.0)
	for i in menu._row:
		_check(menu.entry_at(menu._slices[i].position + menu._slices[i].size * 0.5) == i, "way to fight %d is where it's drawn" % i)
	await _tap(menu._back)
	await _until(menu.is_active, 1.0)
	_check(menu.is_active() and menu.entry == MainMenu.Entry.FIGHT and not menu._back.is_visible_in_tree(), "a tap on Back leaves the ways to fight")


func _test_guide() -> void:
	var menu := _match._menu
	menu.open(MainMenu.Entry.GUIDE)
	await _frames(2)
	await _enter()
	var guide := _match._page as GuideScreen
	_check(_focused() == guide._tiles[0] and guide._name.text == _match.roster[0].display_name, "it opens on an animal")
	for i in _match.roster.size():
		var data := _match.roster[i]
		guide._show(i)
		_check(not data.latin_name.is_empty() and not data.wild_note.is_empty(), "%s has something written about it" % data.display_name)
		_check(data.home.is_empty() == data.is_guest() and guide._wild.visible != data.is_guest() and guide._home.visible != data.is_guest(), "%s: only animals of the wild have a place there" % data.display_name)
		await _frames(1)
		_check(guide._pages[0].get_combined_minimum_size().y <= guide._pages[0].size.y + 0.5 and guide._body.size.y + guide._body.global_position.y <= get_viewport().get_visible_rect().end.y, "%s fits on the page" % data.display_name)
	guide._show(0)
	await _press(&"p1_right")
	_check(guide._name.text == _match.roster[1].display_name, "the stick turns the pages")
	await _press(&"p1_smash")
	_check(guide._pages[1].visible and not guide._pages[0].visible, "and there are its moves")
	var stage := guide._stage
	var hurt := 0
	for move in GuideScreen._MOVES:
		var slot: StringName = move[0]
		if not guide._move_buttons[slot].visible:
			continue
		guide._move_buttons[slot].pressed.emit()
		await _frames(4)
		_check(stage.busy, "%s starts" % slot)
		await _until(func() -> bool: return stage._fighter.state is AttackState or stage._fighter.state is ThrowState, 1.0)
		_check(stage._fighter.state is AttackState or stage._fighter.state is ThrowState, "%s is shown" % slot)
		if slot in [&"forward_throw", &"back_throw", &"up_throw", &"down_throw"]:
			await _until(func() -> bool: return stage._volunteer.percent > 40.0, 2.0)
			hurt += 1 if stage._volunteer.percent > 40.0 else 0
	_check(hurt == 4, "the volunteer is thrown four times (%d)" % hurt)
	stage.watch(&"neutral_air")
	await _until(func() -> bool: return not stage.busy, 5.0)
	_check(not stage.busy and stage._fighter.grounded, "then it stands there again")
	var middle := stage.get_global_rect().get_center()
	await _drag(middle, middle + Vector2(80.0, 0.0), true)
	_check(not stage.is_showing_off(), "a drag only turns it")
	await _tap(stage)
	_check(stage.is_showing_off(), "a tap makes it show off")
	await _frames(20)
	_check((stage._fighter.model as KeyframedFighterModel)._player.assigned_animation == &"flourish", "with its own flourish")
	await _until(func() -> bool: return not stage.is_showing_off(), 3.0)
	_check(not stage.is_showing_off(), "once")
	await _tap(stage)
	stage.watch(&"jab")
	_check(not stage.is_showing_off() and stage.busy, "a move cuts it short")
	stage.watch(&"jab")
	await _frames(4)
	await _tap(stage)
	_check(stage.is_showing_off() and not stage.busy, "and a tap cuts a move short")
	for i in _match.roster.size():
		var move := _match.roster[i].show_off_move
		if not move:
			continue
		guide._show(i)
		_check(stage.busy and stage._slot == move, "%s shows off when its page opens" % _match.roster[i].display_name)
		await _until(func() -> bool: return not stage.busy, 5.0)
		_check(not stage.busy, "once")
		await _drag(middle, middle + Vector2(80.0, 0.0), true)
		await _tap(stage)
		_check(stage.busy and stage._slot == move and is_zero_approx(stage._goal), "and again when it's tapped, toward the camera")
		if _match.roster[i].display_name == "Gnocci":
			var mog := stage._fighter.model.get_node("Mog") as MoveVisual
			Input.action_press(&"p1_grab")
			await _until(func() -> bool: return mog.visible, 1.0)
			var to_camera := stage._camera.global_position - mog.global_position
			to_camera.y = 0.0
			_check(mog.visible and mog.global_basis.x.normalized().dot(to_camera.normalized()) > 0.99, "Gnocci faces the camera during the tap animation")
			await _until(func() -> bool: return not stage.busy, 5.0)
			_check(not is_zero_approx(stage._yaw), "the player can turn Gnocci again after the animation")
			Input.action_release(&"p1_grab")
	_check(_match.simulation == null and _match.fighters.is_empty(), "none of which is a fight")
	await _press(&"p1_special")
	await _until(menu.is_active, 1.0)
	_check(menu.is_active() and _match._page == null, "back leads to the menu")
	await _frames(20)
	_check(not is_instance_valid(guide), "and the page is gone")


## Menus are heard: one sound for each thing done, and the music belongs to the screen.
func _test_sounds() -> void:
	var sounds := Sounds._instance
	var heard: Array[StringName] = []
	sounds.played.connect(func(sound: StringName) -> void: heard.append(sound))
	_check(sounds._track == Sounds.Track.MENU, "the menu has its music")
	_match._menu.open(MainMenu.Entry.FIGHT)
	await _frames(10)
	_check(heard.is_empty(), "a menu that opens is quiet (%s)" % [heard])
	await _press(&"p1_right")
	await _frames(10)
	_check(heard == [&"menu_move"], "a step (%s)" % [heard])
	await _press(&"p1_left")
	await _enter_fights()
	await _frames(10)
	heard.clear()
	await _enter()
	await _until(_match._select.is_active, 2.0)
	await _frames(10)
	_check(heard == [&"menu_confirm"], "going in (%s)" % [heard])
	heard.clear()
	await _press(&"p1_right")
	await _frames(10)
	_check(heard == [&"menu_move"], "a step through the animals (%s)" % [heard])
	heard.clear()
	await _press(&"p1_attack")
	await _frames(10)
	var voice := StringName(Sounds.VOICE + _match.roster[_match.slots[0].character].resource_path.get_file().get_basename())
	_check(heard == [voice], "the chosen one answers (%s)" % [heard])
	heard.clear()
	await _press(&"p1_special")
	await _frames(10)
	_check(heard == [&"menu_confirm"], "back (%s)" % [heard])
	_check(sounds._track == Sounds.Track.MENU, "still the same music")
	_match.training = false
	heard.clear()
	await _start()
	_check(sounds._track == Sounds.Track.FIGHT and sounds._turn == 1, "a fight has its own, and it was never heard on the way (%d)" % sounds._turn)
	await _until(func() -> bool: return _match.simulation.phase == FightSimulation.Phase.FIGHT, 5.0)
	await _frames(3)
	_check(heard.count(&"countdown") == 3 and heard.count(&"go") == 1, "3, 2, 1, go (%s)" % [heard])
	await _press(&"pause")
	_check(sounds._track == Sounds.Track.FIGHT and get_tree().paused and sounds.can_process(), "a pause doesn't change it")
	await _until(func() -> bool: return sounds._music.playing and sounds._music.volume_db == 0.0, 2.0)
	var place := _match._stage_data.folder()
	var theme := Sounds.music_file("stage_" + place)
	_check(sounds._music.stream == theme and theme.get(&"loop"), "the stage's own theme, over and over")
	# Rematches there, and then another stage.
	var heard_there: Array[AudioStream] = []
	for i in 4:
		Sounds.music(Sounds.Track.VICTORY)
		_check(not sounds._next_stream(Sounds.Track.VICTORY).get(&"loop"), "the victory is heard once")
		Sounds.music(Sounds.Track.FIGHT, place)
		heard_there.append(sounds._next_stream(Sounds.Track.FIGHT))
	_check(heard_there == [Sounds.music_file("fight_a"), theme, Sounds.music_file("fight_b"), theme], "then it takes turns with the others")
	var other := "tokyo" if place != "tokyo" else "arctic"
	Sounds.music(Sounds.Track.FIGHT, other)
	_check(sounds._next_stream(Sounds.Track.FIGHT) == Sounds.music_file("stage_" + other), "another stage starts with its own")
	# The stage changes behind the versus card: the theme of the last one isn't heard again.
	await _press(&"pause")
	Sounds.music(Sounds.Track.MENU)
	_match.stage_index = (_match.stages.find(_match._stage_data) + 1) % _match.stages.size()
	_match.start()
	await _frames(1)
	_check(_match._loading and sounds._place == _match.stages[_match.stage_index].folder() and sounds._turn == 1, "the next stage's theme from the start (%s)" % sounds._place)
	await _until(func() -> bool: return not _match._loading, 5.0)
	_check(sounds._place == _match._stage_data.folder() and sounds._turn == 1, "and it goes on when the card is gone")


## Each stage has a theme, and the licence asks for the name of whoever wrote it.
func _test_music_files() -> void:
	var known: Array[String] = []
	for names: Array in Sounds._FILES.values():
		known.append_array(names)
	for stage in _match.stages:
		known.append(Sounds._THEME + stage.folder())
	var titles := RegEx.create_from_string("\\| `(\\w+)` \\| \\[(.+?)\\]")
	var credited: Dictionary[String, String] = {}
	for row in titles.search_all(FileAccess.get_file_as_string("res://audio/music/README.md")):
		credited[row.get_string(1)] = row.get_string(2)
	for file in known:
		var music := Sounds.music_file(file)
		_check(music != null and music.get_length() > 20.0, "there's music for %s" % file)
		_check(credited.get(file, "") in CreditsScreen._MUSIC, "and its composer is credited (%s)" % credited.get(file, "?"))
	for file in ResourceLoader.list_directory("res://audio/music/"):
		if not file.ends_with(".md"):
			_check(file.get_basename() in known, "%s is heard somewhere" % file)


func _test_options() -> void:
	_match._menu.open(MainMenu.Entry.OPTIONS)
	await _frames(2)
	await _enter()
	var options := _match._page as OptionsScreen
	_check(_focused() == options._shake and GameOptions.screen_shake, "the first option is chosen")
	await _press(&"p1_attack")
	_check(not GameOptions.screen_shake and options._shake._value.text == "Off", "a press changes it")
	await _press(&"p1_down")
	await _press(&"p1_left")
	_check(is_equal_approx(GameOptions.music_volume, 0.6) and options._music._value.text == "60%", "the music is turned down")
	await _press(&"p1_down")
	await _press(&"p1_attack")
	_check(options._effects._value.text == "Off" and AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Effects")), "and the effects off")
	await _press(&"p1_down")
	GameInput.tap_jump = GameInput.TapJump.AUTO
	await _press(&"p1_left")
	_check(GameInput.tap_jump == GameInput.TapJump.OFF, "left goes back a value")
	await _press(&"ui_right")
	await _press(&"ui_right")
	_check(GameInput.tap_jump == GameInput.TapJump.ON and _focused() == options._tap_jump, "right goes on")
	options._controls.pressed.emit()
	await _frames(2)
	_check(options._views[OptionsScreen._View.CONTROLS].visible and _focused() == options._guide._tabs[0], "the controls have a page")
	_check(get_viewport().get_visible_rect().encloses(options._guide._cards[7].get_global_rect()), "which fits")
	await _press(&"p1_special")
	_check(_match._page == options and options._views[OptionsScreen._View.LIST].visible, "back leads to the list")
	await _press(&"p1_special")
	_check(_match._page == null, "and then out")
	GameOptions.reset()
	GameInput.tap_jump = GameInput.TapJump.AUTO
	_match.load_settings()
	_check(not GameOptions.screen_shake and GameInput.tap_jump == GameInput.TapJump.ON, "they're remembered")
	GameInput.tap_jump = GameInput.TapJump.AUTO

	# From the pause menu.
	await _until(_match._menu.is_active, 1.0)
	await _start()
	await _press(&"pause")
	var buttons: Array[String] = []
	for child in _match._pause_menu._home.find_children("*", "Button", true, false):
		if child.is_visible_in_tree():
			buttons.append(child.text)
	_check(buttons == ["Resume", "Restart", "Options", "Fighter stats", "Quit"], "pause only shows match actions")
	await _press(&"p1_down")
	await _press(&"p1_down")
	await _press(&"p1_attack")
	await _frames(3)
	options = _match._page as OptionsScreen
	_check(options != null and _match._pause_menu.visible and get_tree().paused, "the pause menu has them too")
	_check(options._shake._value.text == "Off", "as they are")
	_check(get_viewport().get_visible_rect().encloses(options._debug.get_global_rect()), "the last option fits")
	var hitboxes := DebugSettings.show_hitboxes
	await _tap(options._hitboxes)
	_check(DebugSettings.show_hitboxes != hitboxes, "a tap switches hitboxes")
	await _press(&"toggle_hitboxes")
	_check(DebugSettings.show_hitboxes == hitboxes and options._hitboxes._value.text == ("On" if hitboxes else "Off"), "F1 keeps the list in sync")
	await _tap(options._debug)
	_check(DebugSettings.show_ai_debug and DebugSettings.show_training_info and options._info._value.text == "On", "AI debug turns training info on too")
	await _tap(options._debug)
	await _tap(options._info)
	_check(not DebugSettings.show_ai_debug and not DebugSettings.show_training_info, "both can be turned off")
	await _press(&"ui_cancel")
	_check(_match._page == null and _match._pause_menu.visible and get_tree().paused, "back leads to the pause menu")
	await _frames(2)
	_check(_focused() == _match._pause_menu._resume_button, "which has its cursor back")
	await _press(&"ui_cancel")
	_check(not _match._pause_menu.visible and not get_tree().paused, "and then to the fight")
	GameOptions.reset()


func _test_keyboard() -> void:
	_check(_does(KEY_A, &"p1_left") and _does(KEY_J, &"p1_attack") and not _does(KEY_LEFT, &"p1_left"), "player 1 has WASD")
	_match._menu.open_inside(MainMenu.Entry.OPTIONS)
	_match.open_page(OptionsScreen.new())
	await _frames(3)
	var options := _match._page as OptionsScreen
	options._layout.grab_focus()
	await _key(KEY_J)
	_check(GameOptions.keyboard_layout == KeyboardLayout.Layout.ARROWS and options._layout._value.text == "Arrows", "the options have another layout")
	_check(_does(KEY_LEFT, &"p1_left") and _does(KEY_Z, &"p1_attack") and _does(KEY_SPACE, &"p1_jump"), "with the arrow keys and Z")
	_check(not _does(KEY_J, &"p1_attack") and not _does(KEY_D, &"p1_right"), "instead of the usual ones")
	_check(InputMap.action_get_events(&"p1_attack").any(func(event: InputEvent) -> bool: return event is InputEventJoypadButton), "the gamepad stays")
	await _key(KEY_LEFT)
	_check(GameOptions.keyboard_layout == KeyboardLayout.Layout.WASD, "an arrow key goes back a value, once")
	await _key(KEY_D)
	_check(GameOptions.keyboard_layout == KeyboardLayout.Layout.ARROWS and not Input.is_action_pressed(&"p1_right"), "a key that loses its meaning isn't stuck")
	await _key(KEY_X)
	_check(_match._page == null, "X leads back")
	GameOptions.reset()
	_match.load_settings()
	_check(GameOptions.keyboard_layout == KeyboardLayout.Layout.ARROWS, "it's remembered")

	# The arrow keys belong to player 2 as soon as there is one.
	var select := _match._select
	_match.slots[0].kind = PlayerSlot.Kind.CPU
	_match.slots[1].kind = PlayerSlot.Kind.CPU
	_match.training = false
	_match.open_select()
	await _frames(2)
	_check(not _match.slots[0].is_cpu() and not select._cards[0]._kind_row.visible, "Quick Match keeps P1 human even after Training")
	_check(_does(KEY_LEFT, &"p1_left"), "alone against a CPU, they're player 1's")
	select._cards[1]._kind_previous.pressed.emit()
	_check(_match.slots[1].kind == PlayerSlot.Kind.HUMAN and _does(KEY_A, &"p1_left") and not _does(KEY_LEFT, &"p1_left"), "with two people, player 1 has WASD")
	_check_no_shared_keys()
	await _start()
	_check(_does(KEY_J, &"p1_attack") and not _does(KEY_LEFT, &"p1_left"), "in the fight too")
	for pair: Array in [[KEY_KP_4, &"p2_attack"], [KEY_KP_5, &"p2_special"], [KEY_KP_6, &"p2_shield"], [KEY_KP_7, &"p2_grab"],
			[KEY_KP_8, &"p2_smash"], [KEY_KP_0, &"p2_jump"], [KEY_KP_ADD, &"p2_walk"], [KEY_COMMA, &"p2_attack"]]:
		_check(_does(pair[0], pair[1]), "%s is %s" % [OS.get_keycode_string(pair[0]), pair[1]])
	_check(ControlNames.keys([&"p2_attack"]).ends_with(" or Num 4") and ControlNames.keys([&"p2_walk"]) == "Shift or Num +", "the keypad has names")
	_match.open_main_menu(MainMenu.Entry.FIGHT)
	_check(_does(KEY_LEFT, &"p1_left"), "back in the menu, the arrow keys return")
	GameOptions.reset()
	_match.refresh_keyboard()
	_check(_does(KEY_A, &"p1_left") and _does(KEY_J, &"p1_attack") and not _does(KEY_Z, &"p1_attack"), "and the usual keys, when they're chosen")


func _test_controls() -> void:
	_match._menu.open_inside(MainMenu.Entry.OPTIONS)
	_match.open_page(OptionsScreen.new())
	await _frames(3)
	var options := _match._page as OptionsScreen
	options._controls.pressed.emit()
	await _frames(20)
	var guide := options._guide
	_check(guide._keyboard.is_visible_in_tree() and _focused() == guide._tabs[0], "a keyboard sees a keyboard, and nothing moves by itself")
	_check(_key_for(guide, KEY_J) == ControlGuide.ATTACK and _key_for(guide, KEY_LEFT).is_empty(), "with the usual keys painted")
	guide._choices[ControlsView.Keys.ARROWS].pressed.emit()
	_check(GameOptions.keyboard_layout == KeyboardLayout.Layout.ARROWS and _does(KEY_Z, &"p1_attack"), "choosing the arrow keys uses them")
	_check(_key_for(guide, KEY_Z) == ControlGuide.ATTACK and _key_for(guide, KEY_J).is_empty(), "and paints them")
	_check(guide._cards[2].buttons() == PackedStringArray(["Z"]) and guide._cards[0].buttons() == PackedStringArray(["Arrows"]), "the cards say so too")
	guide._choices[ControlsView.Keys.TWO].pressed.emit()
	_check(GameOptions.keyboard_layout == KeyboardLayout.Layout.ARROWS, "looking at two players changes nothing")
	_check(_key_for(guide, KEY_J) == ControlGuide.ATTACK and _key_for(guide, KEY_KP_4) == ControlGuide.ATTACK, "both players' keys are there")
	_check(guide._cards[2].buttons() == PackedStringArray(["J", ",", "Num 4"]), "on the cards as well")
	await _frames(5)
	_check(guide.device == ControlGuide.Device.KEYBOARD and _focused() == guide._tabs[0], "the tab stays")
	await _press(&"p1_right")
	await _press(&"p1_attack")
	_check(guide._gamepad.is_visible_in_tree() and not guide._keyboard.visible, "the next tab has the gamepad")
	_check(guide._cards[5].buttons() == PackedStringArray(["RB"]), "with its buttons")
	await _press(&"p1_down")
	await _press(&"p1_down")
	var card := _focused() as ControlCard
	_check(card != null and guide._gamepad.shown == card.what, "a card with the focus is shown on the picture")
	guide._tabs[0].grab_focus()
	await _tap(guide._tabs[2])
	_check(guide._touch.is_visible_in_tree(), "and there's a phone")
	var places := guide._touch._places()
	for what: StringName in [&"Attack", &"Jump", &"Pause"]:
		var at := guide._touch._screen.position + places[what].get_center() * guide._touch._zoom
		_check(guide._touch._find(at) == TouchPicture._BUTTONS[what] or DisplayServer.get_name() == "headless" and guide._touch._screen.size == Vector2.ZERO, "%s is where it's drawn" % what)
	guide._arrange.pressed.emit()
	await _frames(2)
	_check(options._touch_controls.arranging, "the buttons can be moved from there")
	options.go_back()
	await _frames(2)
	_check(options._view == OptionsScreen._View.CONTROLS and not options._touch_controls.arranging, "and back leads to the picture")
	options.go_back()
	options.leave()
	GameOptions.reset()
	_match.refresh_keyboard()


## What the keyboard on the page about the controls says that [param code] does.
func _key_for(guide: ControlsView, code: Key) -> StringName:
	for key in guide._keyboard._keys:
		if key.code == code:
			return key.what
	return &""


func _check_no_shared_keys() -> void:
	var taken: Array[InputEvent] = []
	for slot in [1, 2]:
		for action in PlayerActions.new(slot).all():
			for event in InputMap.action_get_events(action):
				if event is InputEventKey:
					_check(not taken.any(event.is_match), "%s has a key of its own" % action)
					taken.append(event)


func _does(key: Key, action: StringName) -> bool:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.pressed = true
	return event.is_action(action)


func _test_touch_buttons() -> void:
	GameInput.device = GameInput.Device.TOUCH
	_match._menu.open_inside(MainMenu.Entry.OPTIONS)
	_match.open_page(OptionsScreen.new())
	await _frames(20)
	var options := _match._page as OptionsScreen
	var touch := _match._touch_controls
	var jump := touch._root.get_node(^"Jump") as VirtualButton
	_check(options._touch.visible and not touch._root.visible, "with a touch screen, the buttons can be arranged")
	await _tap(options._touch)
	_check(touch._root.visible and jump.movable and not touch._pause.visible, "they come to the front")
	var before := jump.get_global_rect().get_center()
	await _drag(before + Vector2(10.0, 5.0), before + Vector2(-190.0, -145.0), true)
	_check(jump.get_global_rect().get_center().is_equal_approx(before + Vector2(-200.0, -150.0)), "one follows the finger (%s)" % (jump.get_global_rect().get_center() - before))
	_check(not Input.is_action_pressed(&"p1_jump"), "without jumping")
	await _drag(jump.get_global_rect().get_center(), Vector2(5000.0, 5000.0), true)
	_check(touch._root.get_global_rect().grow(0.5).encloses(jump.get_global_rect()), "but stays on the screen")
	var width := jump.size.x
	await _tap(options._size.get_child(2) as Control)
	await _tap(options._size.get_child(2) as Control)
	_check(is_equal_approx(GameOptions.touch_scale, 1.2) and is_equal_approx(jump.size.x, width * 1.2), "they grow together")
	_check(touch._root.get_global_rect().grow(0.5).encloses(jump.get_global_rect()), "on the screen still")
	var place: Vector2 = GameOptions.touch_places[&"Jump"]
	await _tap(options._back)
	_check(not touch.arranging and not touch._root.visible and not jump.movable, "then they're gone again")
	await _tap(options._back)
	GameOptions.reset()
	_match.load_settings()
	_check(is_equal_approx(GameOptions.touch_scale, 1.2) and GameOptions.touch_places.get(&"Jump", Vector2.ZERO) == place, "size and places are remembered")
	GameOptions.reset_touch()
	touch.arrange()
	_check(jump.get_global_rect().get_center().is_equal_approx(before) and is_equal_approx(jump.size.x, width), "Reset puts them back")
	GameOptions.reset()


func _test_credits() -> void:
	_match._menu.open(MainMenu.Entry.CREDITS)
	await _frames(2)
	await _enter()
	var credits := _match._page as CreditsScreen
	var version := _version_label(credits._roll)
	_check(version != null and version.is_visible_in_tree() and credits._roll.get_global_rect().encloses(version.get_global_rect()), "the same build version is at the start of the credits")
	await _until(func() -> bool: return credits._roll.scroll_vertical > 20, 5.0)
	_check(credits._roll.scroll_vertical > 20, "they roll")
	await _press(&"p1_down")
	await _frames(12)
	var at := credits._roll.scroll_vertical
	await _frames(20)
	_check(at > 60 and credits._roll.scroll_vertical == at, "until somebody takes hold of them")
	credits._licenses_button.pressed.emit()
	await _frames(3)
	_check(credits._licenses.visible and (credits._licenses.get_child(0) as Label).text.contains("SIL OPEN FONT LICENSE"), "the licences are there")
	await _press(&"p1_special")
	_check(_match._page == credits and credits._roll.visible, "back leads to the credits")
	await _press(&"p1_special")
	_check(_match._page == null, "and then out")


func _version_label(screen: Node) -> Label:
	for label: Label in screen.find_children("*", "Label", true, false):
		if label.text == BuildVersion.label():
			return label
	return null


func _test_one_player() -> void:
	var select := _match._select
	_check(select.visible and _match.simulation == null, "choosing doesn't load a stage")
	_check(_focused() == select._fighter_tiles[0] and select.page == SelectScreen.Page.FIGHTERS, "it begins with the first fighter")
	_check(get_tree().paused, "nothing runs behind it")
	var words := select.find_children("*", "Button", true, false).map(func(button: Button) -> String: return button.text)
	_check(not words.has("Online") and not words.has("Fight") and not words.has("Training"), "nothing here belongs to the main menu")
	_check(not _match.roster.any(func(data: FighterData) -> bool: return not select.find_children("*", "Label", true, false).filter(func(label: Label) -> bool: return label.text == data.style()).is_empty()), "bars say how they fight, not texts")
	await _test_strip(select)
	# From fighter 0: right, right, down, left, left, up, and then six to the right.
	for step: StringName in [&"p1_right", &"ui_right", &"p1_down", &"p1_left", &"p1_left", &"p1_up"]:
		await _press(step)
	_check(_focused() == select._fighter_tiles[0], "around in a square")
	for i in 6:
		await _press(&"p1_right")
	_check(select._cards[0]._shown == _match.roster[6], "the card shows the fighter under the cursor")
	_check(_match.slots[0].character == 0, "which isn't chosen yet")
	await _test_living_animals(select)
	await _press(&"p1_attack")
	_check(_match.slots[0].character == 6, "attack chooses it")
	_check(select._cards[0]._animal_view._act == LivingAnimal._Act.CHEER, "and it's pleased")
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
	_check(select._stage_name.text == _match.stages[1].display_name and _match.stage_index == 0, "a stage can be looked at first")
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
	var pause := _match._pause_menu
	_check(pause.visible and get_tree().paused, "Escape pauses")
	_check(pause._stats == null and _focused() == pause._resume_button, "the comparison is opt-in")
	for i in 3:
		await _press(&"p1_down")
	_check(_focused() == pause._stats_button, "the stick reaches fighter stats")
	await _press(&"p1_attack")
	_check(pause._stats != null and not pause._home.visible and get_tree().paused, "stats replace the actions")
	await _press(&"p1_special")
	_check(pause._stats == null and _focused() == pause._stats_button and get_tree().paused, "back returns to the same button")
	await _press(&"pause")
	_check(not _match._pause_menu.visible and not get_tree().paused, "and goes on")
	var before := _match.simulation.phase_frame
	await _press(&"reset_match")
	_check(_match.simulation.phase_frame > before or _match.simulation.phase == FightSimulation.Phase.FIGHT, "the reset key is for training only")
	_match.open_select()
	await _frames(2)
	_check(select.visible and get_tree().paused and not _match._hud.visible, "quitting leads back to the select screen")


## The roster leans, and sticks still find their way through it.
func _test_strip(select: SelectScreen) -> void:
	await _press(&"p1_left")
	_check(_focused() == select._random, "random is left of the first fighter")
	await _press(&"p1_right")
	await _press(&"p1_up")
	_check(_focused() == select._cards[0]._tag, "the P1 tag is above the roster")
	await _press(&"p1_up")
	_check(_focused() == select._back, "and the way back above that")
	select._fighter_tiles[4].grab_focus()
	await _press(&"p1_up")
	_check(_focused() == select._cards[1]._kind, "the P2 selector is above the roster")
	await _press(&"p1_left")
	_check(_focused() == select._cards[1]._kind_previous, "the previous option has its own button")
	await _press(&"p1_right")
	await _press(&"p1_right")
	_check(_focused() == select._cards[1]._kind_next, "the next option has its own button")
	select._fighter_tiles[7].grab_focus()
	await _press(&"p1_right")
	_check(_focused() == select._next, "the last one leads to the button that goes on")
	select._fighter_tiles[0].grab_focus()
	await _frames(20)
	var ratings := FighterRating.of_all(_match.roster)
	for bar in FighterRating.TITLES.size():
		_check(is_equal_approx(select._cards[0]._bars[bar]._value, StatBar.filled(ratings[0][bar])), "%s is shown as it is" % FighterRating.TITLES[bar])
	var before := select._cards[0]._bars[0]._value
	select._fighter_tiles[1].grab_focus()
	await _frames(40)
	_check(select._cards[0]._bars[0]._value < before, "a bar changes with the fighter")
	select._fighter_tiles[0].grab_focus()
	await _frames(2)
	# The corners of a tile belong to its neighbours.
	var tile := select._fighter_tiles[2]
	_check(not tile._has_point(Vector2(3.0, 3.0)) and tile._has_point(Vector2(3.0, tile.size.y - 3.0)), "tiles lean, and so does what a click hits")
	_check(tile._has_point(tile.size * 0.5), "around their middle")
	var third := tile.get_global_rect()
	var fourth := select._fighter_tiles[3].get_global_rect()
	_check(third.end.x > fourth.position.x and third.position.x < fourth.position.x, "side by side")


## The animals on the cards are the models of the fight, and don't stand still.
func _test_living_animals(select: SelectScreen) -> void:
	for card in select._cards:
		var animal := card._animal_view
		_check(animal._model != null and animal._model.scene_file_path == card._shown.model_scene.resource_path, "%s stands there in person" % card._shown.display_name)
	var animal: LivingAnimal = select._cards[0]._animal_view
	await _frames(30)
	_check(animal.modulate.a == 1.0 and animal._landed and absf(animal._model.position.y) < 0.001, "it has hopped in")
	_check(animal.get_global_rect().grow(1.0).encloses(select._cards[0]._stand.get_global_rect()), "with room for a jump")
	var before := animal._at
	await _frames(10)
	_check(animal._act == LivingAnimal._Act.IDLE and animal._at > before, "it breathes")
	animal._next = 0.0
	await _frames(3)
	_check(animal._act == LivingAnimal._Act.FIDGET, "gets restless")
	await _until(func() -> bool: return animal._act == LivingAnimal._Act.IDLE, 6.0)
	_check(animal._act == LivingAnimal._Act.IDLE and animal._next > animal._clock, "and calms down again")
	var models := animal._world.find_children("*", "KeyframedFighterModel", false, false).size()
	_check(models == 1, "whoever was there before has left (%d there)" % models)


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
	select.open(SelectScreen.Mode.TRAINING, SelectScreen.Page.STAGE, true)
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
	_check(_match._results._name.text == "%s wins!" % _match.roster[_match.slots[0].character].display_name, "with the winner's name")
	_check(_match._results._table.get_child_count() == 3 * 6, "and a table that counts the self-destruct (%d)" % _match._results._table.get_child_count())
	_check(_focused() == _match._results._rematch, "a rematch is one press away")
	var winner := _match._results._winner
	_check(winner._act == LivingAnimal._Act.DANCE and winner._data == _match.roster[_match.slots[0].character], "the winner is there to dance")
	await _until(func() -> bool: return winner.beat > 1.0, 3.0)
	_check(winner._clip() == &"dance" and winner._model._player.assigned_animation == &"dance", "and does, soon")
	_check(winner.sprites().count() > 20, "in confetti (%d)" % winner.sprites().count())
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
	select.open(SelectScreen.Mode.TRAINING, SelectScreen.Page.FIGHTERS, true)
	_match.slots[1].kind = PlayerSlot.Kind.CPU
	_match.slots[1].cpu_mode = CpuController.Mode.STAND
	select._refresh()
	select._cards[0]._kind_next.pressed.emit()
	_check(_match.slots[0].is_cpu(), "Training still allows a P1 CPU")
	select._cards[0]._kind_previous.pressed.emit()
	_check(select._cards[1]._kind.text == "Dummy", "training offers a dummy")
	select._cards[1]._kind_next.pressed.emit()
	_check(_match.slots[1].kind == PlayerSlot.Kind.HUMAN, "or a human")
	select._cards[1]._kind_previous.pressed.emit()
	_check(select._cards[1]._kind.text == "Dummy", "previous wraps from Human to Dummy")
	select._cards[1]._kind_previous.pressed.emit()
	_check(select._cards[1]._kind.text == "CPU", "or a CPU that fights")
	select._cards[1]._kind_next.pressed.emit()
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
	var pause := _match._pause_menu
	_check(pause._control_select.visible and pause._di_select.visible, "the pause menu has the dummy's settings")
	await _press(&"ui_right")
	await _press(&"p1_left")
	_check(pause._level.visible and not pause._di_select.visible, "switching to CPU replaces DI with level")
	var level := _match.slots[1].cpu_level
	await _press(&"ui_down")
	await _press(&"ui_right")
	_check(_match.slots[1].cpu_level == level + 1, "the stick adjusts CPU level")
	await _press(&"ui_left")
	_check(_match.slots[1].cpu_level == level, "the level goes both ways")
	pause.close()


func _test_two_players() -> void:
	var select := _match._select
	_match.slots[1].kind = PlayerSlot.Kind.HUMAN
	_match.slots[0].character = 0
	_match.slots[1].character = 1
	select.open(SelectScreen.Mode.FIGHT)
	await _frames(2)
	await _press(&"p2_right")
	await _press(&"p2_down")
	_check(select._second_cursor == 10 and _focused() == select._fighter_tiles[0], "player 2 has a cursor of their own")
	await _press(&"p1_down")
	_check(select._second_cursor == 10 and _focused() == select._fighter_tiles[8], "and so does player 1")
	await _press(&"p2_attack")
	_check(_match.slots[1].character == 10 and _match.slots[0].character == 0, "each chooses for themselves")
	await _press(&"p2_right")
	_check(select._second_cursor == 10, "whoever has chosen stands still")
	await _press(&"p2_special")
	await _press(&"p2_right")
	_check(select._second_cursor == 11, "until they take it back")
	await _press(&"p2_attack")
	await _press(&"p1_attack")
	_check(_match.slots[0].character == 8 and _match.slots[1].character == 11 and _focused() == select._next, "then they go on")
	await _start()
	_check(_match.fighters[0].controller is PlayerController and _match.fighters[1].controller is PlayerController, "two humans fight")


func _test_touch() -> void:
	GameInput.device = GameInput.Device.TOUCH
	var select := _match._select
	_match.slots[1].kind = PlayerSlot.Kind.HUMAN
	select.open(SelectScreen.Mode.FIGHT, SelectScreen.Page.FIGHTERS, true)
	await _frames(3)
	_check(_focused() == null, "a finger needs no cursor")
	_check(_match.slots[1].is_cpu(), "one touch screen, one human")
	await _tap(select._fighter_tiles[9])
	await _tap(select._fighter_tiles[15])
	_check(_match.slots[0].character == 9 and _match.slots[1].character == 15, "two taps choose both fighters")
	await _tap(select._cards[0]._stand)
	var poked := select._cards[0]._animal_view
	_check(poked._poked > 0.0 and poked._lids_closed() == 1.0, "which notices the finger")
	await _tap(select._fighter_tiles[2])
	_check(_match.slots[0].character == 2 and _match.slots[1].character == 15, "tapping a fighter's card changes that one")
	await _tap(select._cards[1]._level.get_child(2) as Control)
	_check(_match.slots[1].cpu_level == CpuController.DEFAULT_LEVEL + 1, "the level can be raised")
	await _tap(select._next)
	await _tap(select._stage_tiles[3])
	_check(_match.stage_index == 3, "another tap chooses the stage")
	await _tap(select._back)
	_check(select.page == SelectScreen.Page.FIGHTERS, "the button in the corner leads back to the fighters")
	await _tap(select._next)
	await _tap(select._pair_tiles[1])
	_check(select.page == SelectScreen.Page.FIGHTERS and select._active == 1, "tapping a fighter there does as well, to change this one")
	await _tap(select._back)
	_check(not select.visible and _match._menu.is_open(), "and once more to the main menu")
	select.open(SelectScreen.Mode.FIGHT, SelectScreen.Page.STAGE, true)
	_match._menu.close()
	_match.refresh_menus()
	await _frames(3)
	_check(not _match._touch_controls._root.visible, "no fighting buttons on the select screen")
	await _tap(select._next)
	await _until(func() -> bool: return not _match._loading, 5.0)
	await _frames(2)
	_check(_match._touch_controls._root.visible, "but in the fight")
	await _press(&"pause")
	var pause := _match._pause_menu
	await _tap(pause._stats_button)
	_check(pause._stats != null, "a tap opens stats")
	if pause._stats:
		await _tap(pause._stats.back)
	_check(pause._home.visible and get_tree().paused, "back keeps the fight paused")
	await _tap(pause._resume_button)
	_check(not get_tree().paused, "tap Resume to play")


## A phone browser can resize its canvas at any time, even during a match.
func _test_portrait() -> void:
	var window := get_window()
	var original := window.size
	var wide_fov := _match._camera.fov
	window.size = Vector2i(390, 844)
	await _frames(4)
	_check(window.content_scale_size == Vector2i(640, 1024), "portrait uses the phone canvas")
	_check(get_viewport().get_visible_rect().encloses(_match._title._notice.get_global_rect()), "the notice fits")
	await _start_game(false)
	var menu := _match._menu
	await _until(func() -> bool: return menu._entered >= MainMenu._ENTRANCE, 2.0)
	GameInput.device = GameInput.Device.TOUCH
	for i in menu._row:
		var tile := menu._slices[i]
		_check(menu.entry_at(tile.position + tile.size * 0.5) == i, "portrait slice %d responds where drawn" % i)
	await _drag(Vector2(320, 200), Vector2(320, 750), true)
	_check(menu.is_active() and menu.entry == MainMenu.Entry.GUIDE, "a vertical swipe browses")
	await _frames(40)
	await _tap(menu._slices[MainMenu.Entry.GUIDE])
	await _until(func() -> bool: return _match._page != null, 2.0)
	await _frames(5)
	var guide := _match._page as GuideScreen
	_check(guide != null and guide._heads.columns == 8 and guide._stage.size.y > 0, "the guide fits above its tabs")
	if guide:
		await _tap(guide._back)
	await _until(menu.is_active, 1.0)
	menu.open(MainMenu.Entry.FIGHT)
	await _frames(4)
	await _enter_fights()
	await _until(func() -> bool: return menu._entered >= MainMenu._ENTRANCE, 2.0)
	_check(menu._back.get_global_rect().end.y < menu._edge(0), "Back clears the ways to fight in portrait")
	for i in menu._row:
		var tile := menu._slices[i]
		_check(menu.entry_at(tile.position + tile.size * 0.5) == i, "portrait way to fight %d responds where drawn" % i)
	await _frames(4)
	await _enter()
	var select := _match._select
	for pixels: Vector2i in [Vector2i(320, 568), Vector2i(360, 540), Vector2i(430, 932)]:
		window.size = pixels
		await _frames(6)
		var screen := get_viewport().get_visible_rect().grow(1.0)
		_check(select._fighter_grid.columns == 4, "four fighters in each row")
		for control: Control in [select._fighter_grid, select._next, select._random, select._bar]:
			_check(screen.encloses(control.get_global_rect()), "%s fits at %s" % [control, pixels])
		_check(select._fighter_grid.get_global_rect().end.y <= select._next.position.y, "the actions clear the roster")
	# Reuse the complete touch flow, including the CPU level, stage and Back.
	await _test_touch()
	var touch := _match._touch_controls
	var round_playing := _match.simulation
	await _until(func() -> bool: return not _match._versus.visible, 1.0)
	# Touch events reach the real stick and buttons through the viewport.
	var origin := touch._stick.global_position + touch._stick.size * touch._stick.rest_ratio
	var attack := (touch._root.get_node(^"Attack") as VirtualButton).get_global_rect().get_center()
	var drag := InputEventScreenDrag.new()
	drag.index = 0
	drag.position = origin + Vector2.RIGHT * touch._stick.radius
	drag.relative = drag.position - origin
	_finger(0, origin, true)
	get_viewport().push_input(drag, true)
	_finger(1, attack, true)
	await _frames(3)
	_check(Input.is_action_pressed(&"p1_right") and Input.is_action_pressed(&"p1_attack"), "move and attack together")
	_finger(1, attack, false)
	_finger(0, drag.position, false)
	await _frames(3)
	_check(not Input.is_action_pressed(&"p1_right") and not Input.is_action_pressed(&"p1_attack"), "both fingers released")
	for scale: float in [GameOptions.MIN_TOUCH_SCALE, 1.0, GameOptions.MAX_TOUCH_SCALE]:
		GameOptions.touch_scale = scale
		touch.arrange()
		for button in touch._homes:
			var rect := button.get_global_rect()
			_check(touch._root.get_global_rect().grow(0.5).encloses(rect), "%s stays on screen" % button.name)
			for other in touch._homes:
				if other != button:
					var gap := rect.get_center().distance_to(other.get_global_rect().get_center())
					_check(gap >= (button.size.x + other.size.x) * 0.5, "%s clears %s" % [button.name, other.name])
	GameOptions.reset_touch()
	touch.arrange()
	_check(_match._hud._meters.position.y < 100.0, "meters leave both thumbs free")
	_check(_match._camera.view_at(0.0).size.x >= 9.59, "portrait keeps a playable view")
	window.size = Vector2i(844, 390)
	await _frames(5)
	_check(not touch._portrait and is_equal_approx(_match._camera.fov, wide_fov), "landscape restores its controls and lens")
	window.size = Vector2i(390, 664)
	await _frames(5)
	_check(touch._portrait and _match.simulation == round_playing, "the same match survives rotation")
	_match._pause_menu.open()
	await _frames(4)
	_check(get_viewport().get_visible_rect().encloses(_match._pause_menu._resume_button.get_global_rect()), "Resume stays reachable")
	for child in _match._pause_menu._actions.get_children():
		if child is Button and child.text == "Options":
			await _tap(child)
			break
	var options := _match._page as OptionsScreen
	_check(options != null, "Options opens from portrait Pause")
	if options:
		_check(options._list_columns.vertical, "portrait settings stack")
		_check(get_viewport().get_visible_rect().encloses(options._debug.get_global_rect()), "all portrait settings fit")
		window.size = Vector2i(844, 390)
		await _frames(5)
		_check(not options._list_columns.vertical, "open Options reflows on rotation")
		await _tap(options._controls)
		window.size = Vector2i(390, 664)
		await _frames(5)
		_check(options._guide._tabs[2].is_visible_in_tree() and options._guide._grid.columns == 2, "portrait Controls keeps its tabs")
		_check(get_viewport().get_visible_rect().encloses(options._guide._cards[7].get_global_rect()), "and all cards fit")
		await _tap(options._back)
		await _tap(options._back)
	_match._pause_menu.close()
	window.size = original
	await _frames(3)


func _test_online_choices() -> void:
	var select := _match._select
	var online := _match.online
	var menu := _match._online_menu
	var broker := NetConfig.test_broker
	# Nobody answers there.
	NetConfig.test_broker = "ws://127.0.0.1:1"
	select.close()
	_match._menu.open_inside(MainMenu.Entry.ONLINE)
	_match.open_online_menu()
	await _frames(2)
	_check(menu._view == OnlineMenu.View.HOME and menu._doors.get_child_count() == 2, "two ways in")

	# A guest types a code.
	menu._start_joining()
	await _frames(2)
	_check(menu._view == OnlineMenu.View.JOIN and menu._entry.is_visible_in_tree(), "a code is entered letter by letter")
	for key: Key in [KEY_K, KEY_1, KEY_I, KEY_W, KEY_SPACE, KEY_D]:
		await _type(key)
	_check(menu._entry.code == "KWD", "only the letters of codes count: " + menu._entry.code)
	_check(menu._entry.first().has_focus(), "and none of them moves the focus")
	await _type(KEY_BACKSPACE)
	await _tap(menu._entry._keys.get_child(0))
	_check(menu._entry.code == "KWA", "letters can be taken back, and tapped: " + menu._entry.code)
	if RtcLink.is_supported():
		for key: Key in [KEY_B, KEY_C, KEY_E]:
			await _type(key)
		_check(online.status == OnlineSession.Status.SEARCHING and online.room_code == "KWABCE", "the last one looks for the room")
		_check(not menu._entry._keys.visible, "which takes the letters away")
		await _press(&"ui_cancel")
		_check(online.status == OnlineSession.Status.OFFLINE and menu._view == OnlineMenu.View.JOIN and menu._entry.code == "KWABCE", "until it's called off")
	menu._entry.replace("the code: abc-xyz")
	_check(menu._entry.code == "ABCXYZ", "a message can be pasted")
	online.leave()
	await _frames(2)
	await _type(KEY_ESCAPE)
	_check(menu.visible and menu._view == OnlineMenu.View.HOME, "back leads to both ways in")

	# A host waits.
	menu._host()
	await _frames(2)
	_check(menu._view == OnlineMenu.View.ROOM and online.status == OnlineSession.Status.WAITING, "a room opens at once")
	_check(menu._room._code.text == RoomCode.format(online.room_code) and menu._room._code.text.length() == 7, "with a short code: " + menu._room._code.text)
	_check(menu._room._ready_button.disabled and menu._room._change_stage.visible, "the host can pick the stage, but not start alone")
	_match.open_online_select(SelectScreen.Page.FIGHTERS)
	await _frames(2)
	_check(not menu.visible and select.is_active() and not select._cards[1].visible, "one fighter to choose")
	select._pick(0, 11)
	select._go_on()
	await _frames(2)
	_check(menu.visible and not select.visible and _match.slots[0].character == 11 and online._character == 11, "then it's back to the room")
	_match.open_online_select(SelectScreen.Page.STAGE)
	await _frames(2)
	_check(select.page == SelectScreen.Page.STAGE, "or the stage")
	select._choose_stage(4)
	await _press(&"ui_cancel")
	_check(menu.visible and online.stage == 4, "which counts")

	# A guest comes.
	online.other_character = 2
	online._set_status(OnlineSession.Status.ROOM)
	await _frames(2)
	_check(not menu._room._ready_button.disabled and menu._room._ready_button.has_focus(), "with a guest, the host can get ready")
	await _press(&"ui_accept")
	_check(online.wants_round and menu._room._unready_button.is_visible_in_tree(), "gets ready")
	await _press(&"ui_cancel")
	_check(not online.wants_round and online.status == OnlineSession.Status.ROOM, "back only takes that back")
	await _press(&"ui_cancel")
	_check(online.status == OnlineSession.Status.ROOM and menu._back.has_focus(), "then it points at the way out")
	_match.open_online_select(SelectScreen.Page.FIGHTERS)
	online._lose_guest(OnlineSession.REASON_LEFT)
	await _frames(2)
	_check(select.is_active() and not menu.visible, "a guest who leaves doesn't interrupt choosing")
	await _press(&"ui_cancel")
	_check(menu._view == OnlineMenu.View.ROOM and menu._room._ready_button.disabled, "the room is still open")
	online.other_character = 2
	online._set_status(OnlineSession.Status.ROOM)
	online.is_host = false
	await _frames(2)
	_check(not menu._room._change_stage.visible, "guests can't pick the stage")
	_match.open_online_select(SelectScreen.Page.FIGHTERS)
	online._stop(OnlineSession.REASON_CLOSED)
	await _frames(2)
	_check(not select.visible and menu.visible and menu._view == OnlineMenu.View.HOME and menu._notice.text == (OnlineSession.REASON_CLOSED if RtcLink.is_supported() else OnlineMenu._UNSUPPORTED), "but hear when it closes")
	await _press(&"ui_cancel")
	_check(not menu.visible and _match._menu.is_open(), "and back leads to the main menu")
	_match._menu.close()
	NetConfig.test_broker = broker
	_match.open_select()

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
	await _frames(2)
	_check(not online.wants_round and menu._view == OnlineMenu.View.ROOM, "or they go back to the room")
	_match.open_online_select(SelectScreen.Page.FIGHTERS)
	select._pick(0, 3)
	select._go_on()
	await _frames(2)
	_check(online._character == 3 and menu._view == OnlineMenu.View.ROOM and not select.visible, "for another fighter")
	menu._toggle_ready()
	_check(online.wants_round, "and get ready there")
	online._begin_round(2)
	await _frames(2)
	_check(not menu.visible and not _match._results.visible and not get_tree().paused, "the next round closes the room")
	await _press(&"pause")
	_check(menu._view == OnlineMenu.View.FIGHT and not get_tree().paused, "during a fight, it offers leaving")
	online.leave()
	await _frames(2)
	_check(not _match.is_online() and _match._menu.is_open() and menu._view == OnlineMenu.View.HOME, "which leads to both ways in")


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
	# The folder is named after the game, which has a new name.
	var old := "user://old_%s" % _settings.get_file()
	DirAccess.rename_absolute(_settings, old)
	GameOptions.adopt(old, _settings)
	_check(FileAccess.get_file_as_string(_settings) == FileAccess.get_file_as_string(old), "settings from before are taken along")
	DirAccess.remove_absolute(_settings)
	_match.training = false
	_match.save_settings()
	GameOptions.adopt(old, _settings)
	_check(FileAccess.get_file_as_string(_settings) != FileAccess.get_file_as_string(old), "but never over newer ones")
	DirAccess.remove_absolute(old)
	_check(GameOptions.former_path("Before", _settings) == OS.get_user_data_dir().get_base_dir() + "/Before/" + _settings.get_file(), "from the folder with the old name")

#endregion


#region Helpers

## Which share of the tests to run, as (index from 1, count). All of them by default.
func _shard() -> Vector2i:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shard="):
			var parts := arg.trim_prefix("--shard=").split("/")
			var count := maxi(parts[1].to_int(), 1) if parts.size() == 2 else 1
			return Vector2i(clampi(parts[0].to_int(), 1, count), count)
	return Vector2i(1, 1)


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
func _key(key: Key) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = key
		event.physical_keycode = key
		event.pressed = pressed
		Input.parse_input_event(event)
		await _frames(2)


func _press(action: StringName) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = pressed
		event.strength = 1.0 if pressed else 0.0
		Input.parse_input_event(event)
		await _frames(2)


## A key of a keyboard.
func _type(key: Key) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = key
		event.physical_keycode = key
		event.pressed = pressed
		Input.parse_input_event(event)
		await _frames(2)


## Past the title screen, and past the main menu to the select screen.
func _start_game(to_select: bool = true) -> void:
	_match._title.finish_intro()
	await _press(&"p1_attack")
	await _until(func() -> bool: return _title_count() == 0, 1.0)
	if to_select:
		await _press(&"p1_right")
		await _enter_fights()
		await _enter()


## Goes from the main row to the ways to fight.
func _enter_fights() -> void:
	await _press(&"p1_attack")
	await _until(func() -> bool: return _match._menu._row == MainMenu._FIGHTS, 1.0)
	await _frames(3)


## Goes into the chosen entry of the main menu.
func _enter() -> void:
	await _press(&"p1_attack")
	await _until(func() -> bool: return not _match._menu.is_active() and _match._menu._state != MainMenu._State.OPENING, 2.0)
	await _until(func() -> bool: return _match._menu._state != MainMenu._State.FADING, 1.0)
	await _frames(3)


## The left mouse button, or the one that Godot makes [param from_touch], moved while it's down.
func _drag(from: Vector2, to: Vector2, from_touch: bool) -> void:
	var transform := get_viewport().get_screen_transform()
	for step in 8:
		var event: InputEventMouse
		if step in [0, 7]:
			var button := InputEventMouseButton.new()
			button.button_index = MOUSE_BUTTON_LEFT
			button.pressed = step == 0
			event = button
		else:
			event = InputEventMouseMotion.new()
			event.button_mask = MOUSE_BUTTON_MASK_LEFT
		event.device = InputEvent.DEVICE_ID_EMULATION if from_touch else 0
		event.position = transform * from.lerp(to, clampf((step - 1) / 5.0, 0.0, 1.0))
		event.global_position = event.position
		Input.parse_input_event(event)
		await _frames(1)
	await _frames(1)


## Title screens that are there, also those fading out.
func _title_count() -> int:
	return _match.find_children("*", "TitleScreen", false, false).size()


func _finger(index: int, at: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = at
	event.pressed = down
	get_viewport().push_input(event, true)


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


func _test_locks() -> void:
	var select := _match._select
	_match.slots[1].kind = PlayerSlot.Kind.HUMAN
	select.open(SelectScreen.Mode.FIGHT)
	await _frames(3)
	await _press(&"p2_right")
	await _press(&"p2_attack")
	_check(_match.slots[1].character == 1 and not select._chosen[1], "second cursor cannot pick Puma")
	select._fighter_tiles[3].grab_focus()
	await _press(&"p1_attack")
	await _tap(select._fighter_tiles[3])
	_check(not select._chosen[0] and select._fighter_tiles[3].locked, "buttons and touch respect locks")
	for mode: SelectScreen.Mode in [SelectScreen.Mode.FIGHT, SelectScreen.Mode.TRAINING, SelectScreen.Mode.ONLINE_FIGHTER]:
		select.open(mode)
		for i in 30:
			select._choose_random()
			for slot in _match.slots:
				_check(_match.progress.is_unlocked(_match.roster[slot.character]), "Random respects locks")
	_match.slots[0].character = 3
	_match.slots[1].character = 2
	_match.save_settings()
	_match.load_settings()
	_check(_match.slots[0].character == 0 and _match.slots[1].character == 1, "old locked picks replaced")
	_match.progress.recruit(JourneyProgress.DATA.fights[0])
	_match.save_settings()
	_match.progress = JourneyProgress.new()
	_match.load_settings()
	for mode: SelectScreen.Mode in [SelectScreen.Mode.FIGHT, SelectScreen.Mode.TRAINING, SelectScreen.Mode.ONLINE_FIGHTER]:
		select.open(mode)
		select._pick(0, 3)
		_check(_match.slots[0].character == 3 and not select._fighter_tiles[3].locked, "recruits survive a reload")
	_match.start_journey(JourneyProgress.DATA.fights[1], _match.progress.last)
	await _until(func() -> bool: return not _match._loading, 4)
	_match.online.is_host = true
	_match.online.characters.assign([0, 2])
	_match.online._begin_round(1)
	await _frames(3)
	_check(_match.setup == null and _match.fighters[1].data == _match.roster[2], "online replaces Journey with locked opponent")
	_match.online.leave()


func _verdict(winner: int) -> void:
	_match.simulation.phase = FightSimulation.Phase.OVER
	_match.simulation.winner = winner
	_match.simulation.phase_frame = Match.RESULTS_AFTER
	await _frames(18)


func _test_journey() -> void:
	_match.hazards = false
	_match.training = true
	_match.stage_index = 6
	_match.rules = MatchRules.new(4, 8)
	await _enter()
	var page := _match._page as JourneyScreen
	_check(page != null and page._story, "Campaign tells its story")
	_check(page._unlock_badge.count.text == "7/16", "unlock badge starts with the seven starters")
	await _press(&"p1_down")
	_check(_focused() == page._target, "down on a single row stays on the current fight")
	await _press(&"p1_right")
	await _press(&"p1_attack")
	_check(page._on_map and _focused() == page._grid.get_child(1), "locked stops only preview")
	var original := get_window().size
	get_window().size = Vector2i(390, 844)
	await _frames(12)
	_check(page._grid.columns == 3 and page._preview == page._grid.get_child(1), "rotation keeps rival preview")
	var badge := page._unlock_badge.get_global_rect()
	_check(get_viewport().get_visible_rect().encloses(badge) and badge.position.y >= page._back.get_global_rect().end.y,
			"unlock badge fits below the portrait header")
	_check(page._action.get_global_rect().end.y < page._grid.get_global_rect().position.y, "action clears the route")
	await _tap(page._action)
	_check(page._on_map and page._preview == page._target, "locked preview returns to current fight")
	await _tap(page._action)
	await _frames(20)
	_check(not page._on_map and page._grid.columns == 4, "portrait picker opens from the action")
	await _tap(page._back)
	get_window().size = original
	await _frames(24)
	_check(page._grid.columns == 9, "route fits one row in landscape")
	_check(page._unlock_badge.get_parent() == page._heading.get_parent(), "unlock badge returns to the landscape header")
	page._target.grab_focus()
	for down: bool in [true, false]:
		var button := InputEventJoypadButton.new()
		button.button_index = JOY_BUTTON_A
		button.pressed = down
		Input.parse_input_event(button)
		await _frames(3)
	_check(page._grid.get_child_count() == 7, "only starters")
	await _tap(page._action)
	await _until(func() -> bool: return Sounds._instance._track == Sounds.Track.FIGHT, 1.0)
	_check(_match._loading and Sounds._instance._place == JourneyProgress.DATA.fights[0].stage.folder(), "the music of the campaign's stage, not of the chosen one (%s)" % Sounds._instance._place)
	await _until(func() -> bool: return not _match._loading, 4)
	_check(_match.stage.hazard.enabled and not _match.setup.training and _match.setup.rules.stocks == 2, "fixed campaign rules")
	_match._pause_menu.open()
	await _frames(4)
	await _tap(_match._pause_menu._actions.get_child(4))
	_check(_match._page is OptionsScreen, "options over Journey")
	_match.save_settings()
	_match._page.go_back()
	await _frames(18)
	await _tap(_match._pause_menu._actions.get_child(3))
	_check(not _match._pause_menu.visible and _match.simulation.phase == FightSimulation.Phase.COUNTDOWN, "restart Journey")
	_match.load_settings()
	_check(_match.training and not _match.hazards and _match.rules.stocks == 4 and _match.stage_index == 6 and _match.slots[0].character == 0, "Fight survives Journey")
	await _verdict(1)
	await _tap(_match._results._rematch)
	_check(_match.simulation.winner == -1 and _match.progress.wins.is_empty(), "retry costs nothing")
	await _verdict(1)
	await _tap(_match._results._fighters)
	await _frames(20)
	page = _match._page as JourneyScreen
	await _tap(page._grid.get_child(0))
	await _until(func() -> bool: return not _match._loading, 4)
	_match.simulation.phase = FightSimulation.Phase.OVER
	_match.simulation.winner = 0
	await _frames(3)
	_match._pause_menu.open()
	await _frames(14)
	await _tap(_match._pause_menu._quit)
	_match.progress = JourneyProgress.new()
	_match.load_settings()
	_check(_match.progress.wins.size() == 1 and _match.progress.last == _match.roster[0], "quit before results keeps win and pick")
	page = _match._page as JourneyScreen
	await _frames(24)
	await _tap(page._grid.get_child(0))
	await _frames(22)
	await _tap(page._target)
	await _until(func() -> bool: return not _match._loading, 4)
	await _verdict(0)
	_check(_match._results._rematch.text == "Map" and not _match.first_win, "replay")
	await _tap(_match._results._stage)
	_check(_match.simulation.winner == -1, "fight again")
	await _verdict(0)
	await _tap(_match._results._rematch)
	await _frames(24)
	page = _match._page as JourneyScreen
	await _tap(page._target)
	for i in range(1, 9):
		await _frames(24)
		page = _match._page as JourneyScreen
		await _tap(page._target)
		await _until(func() -> bool: return not _match._loading, 4)
		_check(_match.setup.stop == JourneyProgress.DATA.fights[i], "next rival")
		await _verdict(0)
		_check(_match.first_win and _match.progress.wins.size() == i + 1, "recruited")
		_check(not _match._results._buttons.get_children().any(func(button: Button) -> bool: return button.visible), "a new teammate can't be missed")
		await _tap(_match._results._rematch)
		await _test_recruit(i)
	page = _match._page as JourneyScreen
	_check(page._heading.text == "World Champions" and page._grid.get_child_count() == 16, "ending")
	_check(page._unlock_badge.count.text == "16/16", "unlock badge counts the full roster after the final win")
	await _tap(page._back)
	_match.progress = JourneyProgress.new()
	_match.online.is_host = true
	_match.online.characters.assign([0, 3])
	_match.online._begin_round(1)
	await _frames(3)
	_check(_match._page == null and _match.setup == null and _match.fighters[1].data == _match.roster[3], "online interrupts page with locked rival")
	_match.online.leave()


## The new teammate's own screen, after win number [param index].
func _test_recruit(index: int) -> void:
	var screen := _match._recruit
	var last := index == JourneyProgress.DATA.fights.size() - 1
	_check(screen and screen.is_playing() and not _match._results.visible and get_tree().paused, "a teammate gets a screen of its own")
	_check(screen._name.text == JourneyProgress.DATA.fights[index].rival.display_name and screen._badge.count.text == "%d/16" % (8 + index), "with its name (%s)" % screen._badge.count.text)
	_check(not screen._animal._model.visible and not screen._buttons.visible, "it's still in the crate")
	await _frames(2)
	_check(Sounds._instance._track == Sounds.Track.NONE, "in silence")
	if index == 1:
		_check(RecruitScreen.LENGTH < 5.0, "it doesn't take long")
		await _until(func() -> bool: return not screen.is_playing(), 5.0)
		_check(not screen.is_playing() and screen._name.visible and screen._joined.visible and screen._badge.visible, "it ends by itself")
		_check(screen._animal._dancing and screen._animal._model.visible and not screen._crate.visible, "with the animal out of its crate")
		await _frames(2)
		_check(_focused() == screen._next, "the next fight is one press away")
		await _press(&"p1_left")
		_check(_focused() == screen._map, "and so is the map")
		var original := get_window().size
		get_window().size = Vector2i(390, 844)
		await _frames(12)
		var view := get_viewport().get_visible_rect()
		for part: Control in [screen._name, screen._joined, screen._badge, screen._buttons]:
			_check(view.encloses(part.get_global_rect()), "%s fits in portrait" % part.get_class())
		_check(screen._badge.get_global_rect().end.y <= screen._buttons.get_global_rect().position.y, "clear of the buttons")
		get_window().size = original
		await _frames(12)
		_check(screen._badge.get_global_rect().end.y <= screen._buttons.get_global_rect().position.y, "in landscape too")
		await _tap(screen._map)
		_check(_match._recruit == null and (_match._page as JourneyScreen)._on_map, "the map opens")
		await _frames(24)
		# The next fight is chosen from there, like from the team.
		await _tap((_match._page as JourneyScreen)._target)
		return
	# Where the button is going to be. A touch comes with a click made from it.
	var at := screen._next.get_global_rect().get_center()
	await _finger(0, at, true)
	await _click(at, true)
	await _finger(0, at, false)
	_check(_match._recruit == screen and screen._burst and screen._animal._model.visible and screen._name.visible, "a tap skips to the end")
	await _until(func() -> bool: return not screen.is_playing(), 1.0)
	await _frames(4)
	_check(_match._recruit == screen and screen._buttons.visible, "and no further")
	_check(Sounds._instance._track == Sounds.Track.VICTORY, "music!")
	_check(screen._map.visible != last and screen._next.text == ("Continue" if last else "Next fight"), "what's next")
	await _tap(screen._next)
	_check(_match._recruit == null, "on it goes")
