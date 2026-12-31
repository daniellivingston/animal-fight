class_name Match
extends Node
## The game: the title, the main menu and the select screen, then a fight or
## training (the stage, two fighters, the camera and the UI), then the results, and in
## the campaign the new teammate.
##
## The match owns the simulation loop. Each physics tick (one Smash frame) it
## runs one step of the [FightSimulation], records what CPUs will see
## ([AiWorld]) and then updates visuals. Fighters never run their own physics
## callbacks, so the order is fixed and frame-exact.
##
## Online ([OnlineSession]), the [RollbackSession] steps the simulation instead,
## sometimes several frames or none in a tick, and the game can't pause. Offline,
## everything stands still while a menu is open ([method refresh_menus]).

## Corrections of the other player's position beyond this (meters) jump instead of gliding.
const _MAX_GLIDE := 3.0
## Pass [code]-- --fight[/code] on the command line to start a fight with the last
## choices at once, or [code]-- --train[/code] for training.
const FIGHT_ARG := "--fight"
const TRAIN_ARG := "--train"
## Frames between the last knockout and the results. Longer than online play looks
## ahead, so by then both devices agree on them.
const RESULTS_AFTER := 130

## What the game was called when it saved its settings in another folder.
const _FORMER_NAME := "Animal Fight"

## Where the choices are kept between runs. Tests use a file of their own.
static var settings_path := "user://settings.cfg"

## The stage list. The first is the default.
@export var stages: Array[StageData] = []
@export var fighter_scene: PackedScene
@export var roster: Array[FighterData] = []

## Who plays each fighter, in player order.
var slots: Array[PlayerSlot] = []
## Separate from the choices saved for Fight and Training.
var setup: FightSetup
var progress := JourneyProgress.new()
var first_win := false
## Seeds every CPU's random choices (with its slot), so a match can be
## reproduced. New at each start and reset; shown in the training overlay.
var match_seed := 0
## The chosen stage (an index in [member stages]), whether its hazard is on, and
## the rules. Online, the host's choice counts.
var stage_index := 0
var hazards := true
var rules := MatchRules.new()
## Training has no rules and no end.
var training := false
var stage: Stage
var fighters: Array[Fighter] = []
## The rules of the fight, shared with online play.
var simulation: FightSimulation
var online := OnlineSession.new()
## What CPUs see: snapshots of every fighter, captured at the end of each frame.
var ai_world: AiWorld

## Whoever plays online uses the controls of player 1, on either side.
var _local_controls := PlayerController.new(1)
var _projectiles := ProjectileViews.new()
var _effects := FightEffects.new()
var _fight_sounds := FightSounds.new()
# The entry of [member stages] that [member stage] was made from.
var _stage_data: StageData
## Null, unless it's what the player sees.
var _title: TitleScreen
var _menu := MainMenu.new()
## The field guide, the options or the credits while one is open, or null.
var _page: MenuPage
var _select := SelectScreen.new()
var _versus := VersusCard.new()
var _results := ResultsScreen.new()
## Null, unless a new teammate is being introduced.
var _recruit: RecruitScreen
var _closing_walls := ClosingWalls.new()
## Behind the versus card: the fight isn't on yet.
var _loading := false
var _results_shown := false

@onready var _fighters_root: Node3D = %Fighters
@onready var _camera: FightCamera = %FightCamera
@onready var _hud: Hud = %HUD
@onready var _training_info: TrainingInfo = %TrainingInfo
@onready var _pause_menu: PauseMenu = %PauseMenu
@onready var _online_menu: OnlineMenu = %OnlineMenu
@onready var _online_banner: OnlineBanner = %OnlineBanner
@onready var _touch_controls: TouchControls = %TouchControls


func _enter_tree() -> void:
	get_window().size_changed.connect(_fit_window)
	_fit_window()


## Keep the whole stage and every control in the same canvas coordinate system.
## With stretch/aspect = expand, extra height goes to the portrait layout.
func _fit_window() -> void:
	var window := get_window()
	var pixels := window.size
	if pixels.x <= 0 or pixels.y <= 0:
		return
	var design := Vector2i(640, 1024) if pixels.y > pixels.x else Vector2i(1280, 720)
	# Changing the design size itself signals another resize.
	if window.content_scale_size != design:
		window.content_scale_size = design


func _ready() -> void:
	_default_slots()
	load_settings()
	for node: Node in [Sounds.new(), _projectiles, _effects, _fight_sounds, _closing_walls, _select, _results, _versus, _menu]:
		add_child(node)
	var ai_debug := AiDebugDraw.new()
	add_child(ai_debug)
	ai_debug.setup(self)
	_pause_menu.setup(self)
	_training_info.setup(self)
	online.fingerprint = GameFingerprint.of(roster, stages)
	online.start_round = _start_online_round
	for happened: Signal in [online.ended, online.interrupted]:
		happened.connect(_on_online_stopped)
	add_child(online)
	_online_menu.setup(self)
	_online_banner.setup(online)
	_select.setup(self)
	_select.confirmed.connect(_on_select_confirmed)
	_select.cancelled.connect(_on_select_cancelled)
	_menu.setup(self)
	_menu.chosen.connect(_on_menu_chosen)
	_menu.left.connect(open_title)
	_results.setup(self)
	_results.rematch_pressed.connect(rematch)
	_results.fighters_pressed.connect(change_choice.bind(SelectScreen.Page.FIGHTERS))
	_results.stage_pressed.connect(change_choice.bind(SelectScreen.Page.STAGE))
	_results.leave_pressed.connect(online.leave)
	_versus.lifted.connect(func() -> void:
		_loading = false
		refresh_menus())
	var arguments := OS.get_cmdline_user_args()
	if arguments.has(FIGHT_ARG) or arguments.has(TRAIN_ARG):
		training = arguments.has(TRAIN_ARG)
		start()
		_online_menu.open_room_link()
	elif _online_menu.open_room_link():
		# The browser reloaded the page, and the other player is waiting.
		_menu.open_inside(MainMenu.Entry.ONLINE)
		refresh_menus()
	else:
		open_title(true)


## P1 is a human, P2 a level 3 CPU. In training it stands still, except on touch devices.
func _default_slots() -> void:
	slots = [PlayerSlot.new(PlayerSlot.Kind.HUMAN, _starter(0)), PlayerSlot.new(PlayerSlot.Kind.CPU, _starter(1))]
	if GameInput.device != GameInput.Device.TOUCH:
		slots[1].cpu_mode = CpuController.Mode.STAND


func _starter(side: int) -> int:
	# Preserve the original Gorilla vs Tiger defaults regardless of roster order.
	var starters := JourneyProgress.DATA.starters
	return roster.find(starters[3 if side == 0 else 0])


## Whether an online fight is on (also while its connection is interrupted).
func is_online() -> bool:
	return online.rollback != null


## Starts a fight (or training) with what's chosen, behind the versus card.
func start(round_setup: FightSetup = null) -> void:
	setup = round_setup if round_setup else FightSetup.new(slots, stage_index, hazards, rules, training)
	_close_page()
	_menu.close()
	_select.close()
	_close_results()
	_loading = true
	_versus.cover(roster[setup.slots[0].character], roster[setup.slots[1].character], _place_line(setup.stage_index, setup.rules))
	refresh_menus()
	# The card has to be on the screen before loading the stage holds everything up.
	for i in 2:
		await get_tree().process_frame
	if not _loading:
		# An online round came first.
		return
	_use_stage(setup.stage_index, setup.hazards)
	_create_fighters(setup.slots)
	reset()
	_camera.setup(stage, fighters)
	_versus.leave()


func _place_line(stage_at: int, by: MatchRules) -> String:
	return "%s · %s" % [stages[stage_at].display_name, by.summary()]


## Switches to stage [param index] (if it isn't there already), with its hazard on or
## off. Create the fighters afterwards.
func _use_stage(index: int, with_hazards: bool) -> void:
	var data := stages[clampi(index, 0, stages.size() - 1)]
	if data != _stage_data:
		for fighter in fighters:
			fighter.queue_free()
		fighters.clear()
		if stage:
			remove_child(stage)
			stage.queue_free()
		_stage_data = data
		stage = data.load_scene().instantiate() as Stage
		add_child(stage)
		move_child(stage, 0)
		simulation = FightSimulation.new(stage, fighters)
		ai_world = AiWorld.new(stage, fighters)
	if stage.hazard:
		stage.hazard.enabled = with_hazards


func _create_fighters(players: Array[PlayerSlot]) -> void:
	for fighter in fighters:
		fighter.queue_free()
	fighters.clear()
	for i in players.size():
		var fighter := fighter_scene.instantiate() as Fighter
		fighter.data = roster[players[i].character]
		fighter.player_slot = i + 1
		fighter.stage = stage
		fighter.name = "P%d" % (i + 1)
		_fighters_root.add_child(fighter)
		fighters.append(fighter)
		fighter.hit_taken.connect(_camera.feel_hit)
	_hud.setup(simulation, players, setup and setup.training and not is_online())
	_closing_walls.setup(simulation)
	_effects.setup(fighters, stage, _camera)
	_fight_sounds.setup(simulation)


## Starts over on the same stage, with new choices by the CPUs.
func reset() -> void:
	_begin(setup.rules)
	match_seed = randi()
	apply_controllers()


func _begin(by: MatchRules) -> void:
	first_win = false
	_results_shown = false
	_projectiles.clear()
	simulation.begin(by)
	for fighter in fighters:
		fighter.sync_visuals()
	_effects.reset()
	_fight_sounds.reset()


## Gives each fighter the controller its slot asks for. Humans take the Input
## Map slots in player order; CPUs get fresh controllers seeded from
## [member match_seed] and their slot.
func apply_controllers() -> void:
	ai_world.clear()
	var next_input := 1
	for i in mini(setup.slots.size(), fighters.size()):
		var slot := setup.slots[i]
		if slot.kind == PlayerSlot.Kind.HUMAN and next_input <= InputActions.MAX_LOCAL_PLAYERS:
			slot.input_slot = next_input
			next_input += 1
			fighters[i].controller = PlayerController.new(slot.input_slot)
		else:
			var cpu := CpuController.new(slot.cpu_level, slot.mode(setup.training))
			cpu.dummy_di = slot.dummy_di
			cpu.setup(ai_world, CpuController.seed_for(match_seed, i), fighters[i].data.cpu_profile)
			fighters[i].controller = cpu
	_hud.refresh_labels()
	refresh_keyboard()


func save_settings() -> void:
	var config := ConfigFile.new()
	config.load(settings_path)
	for i in slots.size():
		slots[i].save(config, "p%d" % (i + 1))
		config.set_value("p%d" % (i + 1), "fighter", roster[slots[i].character].display_name)
	config.set_value("match", "stage", stages[stage_index].display_name)
	config.set_value("match", "hazards", hazards)
	config.set_value("match", "rules", rules.to_byte())
	config.set_value("match", "training", training)
	config.set_value("match", "tap_jump", int(GameInput.tap_jump))
	progress.save(config)
	GameOptions.save(config)
	config.save(settings_path)


func load_settings() -> void:
	var config := ConfigFile.new()
	GameOptions.reset()
	GameOptions.adopt(GameOptions.former_path(_FORMER_NAME, settings_path), settings_path)
	if config.load(settings_path) != OK:
		return
	progress.load_from(config, roster)
	GameOptions.load_from(config)
	Sounds.apply_volumes()
	_touch_controls.arrange()
	GameInput.tap_jump = clampi(config.get_value("match", "tap_jump", 0), 0, GameInput.TapJump.size() - 1) as GameInput.TapJump
	hazards = config.get_value("match", "hazards", hazards)
	training = config.get_value("match", "training", training)
	var saved := MatchRules.from_byte(config.get_value("match", "rules", rules.to_byte()))
	if not saved.is_endless():
		rules = saved
	# By name, so the choice survives changes to the lists.
	for i in slots.size():
		var section := "p%d" % (i + 1)
		slots[i].load_from(config, section)
		for j in roster.size():
			if roster[j].display_name == config.get_value(section, "fighter", ""):
				slots[i].character = j
		if not progress.is_unlocked(roster[slots[i].character]):
			slots[i].character = _starter(i)
	for i in stages.size():
		if stages[i].display_name == config.get_value("match", "stage", ""):
			stage_index = i


func _physics_process(_delta: float) -> void:
	if is_online():
		_tick_online()
		return
	if _loading or not simulation or fighters.is_empty():
		return
	simulation.step()
	for fighter in fighters:
		fighter.sync_visuals()
	_projectiles.sync(fighters)
	_effects.tick()
	_fight_sounds.tick()
	if stage.hazard:
		stage.hazard.sync_visuals()
	ai_world.capture()
	_watch_end()


#region Menus

## Call after opening or closing a menu. Offline, the game stands still while one is open.
func refresh_menus() -> void:
	var covered := _title != null or _menu.is_open() or _select.visible or _results.visible or _recruit != null
	_menu.set_covered(_select.visible)
	get_tree().paused = not is_online() and (covered or _loading or _pause_menu.visible or _online_menu.visible)
	_touch_controls.suspended = covered or _loading or _online_menu.visible
	_hud.visible = simulation != null and not covered
	# Nothing of the stage shows behind those.
	get_viewport().disable_3d = covered
	refresh_keyboard()
	# On the way from one screen to the next, there's a moment with neither.
	_choose_music.call_deferred()


## The results keep what they came with: the victory, and then nothing. A new teammate
## brings its own.
func _choose_music() -> void:
	if _title:
		Sounds.music(Sounds.Track.TITLE)
	elif _menu.is_open() or _select.visible:
		Sounds.music(Sounds.Track.MENU)
	elif not _results.visible and not _recruit:
		# Behind the versus card, the stage to come isn't there yet.
		var data := stages[setup.stage_index] if _loading and setup and not is_online() else _stage_data
		if data:
			Sounds.music(Sounds.Track.FIGHT, data.folder())


## Gives player 1 the keys from the options, or the usual ones while player 2 needs
## the arrow keys. Call after changing who plays, or the option.
func refresh_keyboard() -> void:
	KeyboardLayout.use(KeyboardLayout.Layout.WASD if is_keyboard_shared() else GameOptions.keyboard_layout)


## Whether two people play on this device, so that player 2 needs the arrow keys.
func is_keyboard_shared() -> bool:
	if is_online():
		return false
	if _select.visible:
		return _select.mode <= SelectScreen.Mode.TRAINING and _are_two_people(slots)
	return setup != null and not _title and not _menu.is_open() and _are_two_people(setup.slots)


func _are_two_people(players: Array[PlayerSlot]) -> bool:
	return players.all(func(player: PlayerSlot) -> bool: return player.kind == PlayerSlot.Kind.HUMAN)


## Whether something is open on top of the select or results screen, and takes the input.
func is_menu_above() -> bool:
	return _online_menu.visible or _pause_menu.visible or _loading


## For the options, where the buttons can be arranged.
func touch_controls() -> TouchControls:
	return _touch_controls


## Whether something is open on top of the main menu.
func is_above_main_menu() -> bool:
	return _title != null or _page != null or _select.visible or is_menu_above()


## Whether something is open on top of the pause menu.
func is_above_pause_menu() -> bool:
	return _page != null


## Shows the title screen, with its [param intro] when the game starts.
func open_title(intro: bool = false) -> void:
	_menu.close()
	_select.close()
	_title = TitleScreen.new()
	add_child(_title)
	_title.started.connect(_on_title_started)
	_title.open(intro)
	refresh_menus()


func _on_title_started() -> void:
	# It fades out and frees itself.
	Sounds.play(&"start")
	_title = null
	open_main_menu(MainMenu.Entry.CAMPAIGN)


## Shows the main menu. [param from_inside]: coming back from what's behind [param entry].
func open_main_menu(entry: MainMenu.Entry, from_inside: bool = false) -> void:
	_pause_menu.close()
	_close_results()
	_select.close()
	_menu.open(entry, from_inside)
	refresh_menus()


func _on_menu_chosen(entry: MainMenu.Entry) -> void:
	match entry:
		MainMenu.Entry.CAMPAIGN:
			open_page(JourneyScreen.new())
		MainMenu.Entry.QUICK_MATCH, MainMenu.Entry.TRAINING:
			training = entry == MainMenu.Entry.TRAINING
			_menu.fade()
			open_select()
		MainMenu.Entry.ONLINE:
			open_online_menu()
		MainMenu.Entry.GUIDE:
			open_page(GuideScreen.new())
		MainMenu.Entry.OPTIONS:
			open_page(OptionsScreen.new())
		MainMenu.Entry.CREDITS:
			open_page(CreditsScreen.new())


## Opens [param page] on top of the main menu or the pause menu. It frees itself when it's left.
func open_page(page: MenuPage) -> void:
	if _page:
		return
	_page = page
	add_child(page)
	page.left.connect(_on_page_left)
	page.open(self, _menu.is_open())
	refresh_menus()


func _on_page_left() -> void:
	# It fades out and frees itself.
	_page = null
	refresh_menus()
	if _pause_menu.visible:
		_pause_menu.wake()


func _close_page() -> void:
	if _page:
		_page.queue_free()
		_page = null


## Goes to the select screen, which ends an offline fight.
func open_select(page: SelectScreen.Page = SelectScreen.Page.FIGHTERS) -> void:
	_pause_menu.close()
	_close_results()
	# From the main menu, it's still fading out.
	if _menu.is_open():
		_menu.close()
	_select.open(SelectScreen.Mode.TRAINING if training else SelectScreen.Mode.FIGHT, page, true)
	refresh_menus()


## Chooses this player's fighter, or the host the stage and rules, for the next online
## round. Then it's back to the room.
func open_online_select(page: SelectScreen.Page) -> void:
	online.withdraw_round()
	_online_menu.close()
	_results.visible = false
	_select.open(SelectScreen.Mode.ONLINE_STAGE if page == SelectScreen.Page.STAGE else SelectScreen.Mode.ONLINE_FIGHTER, page, true)
	refresh_menus()


func _on_select_confirmed() -> void:
	if _select.mode <= SelectScreen.Mode.TRAINING:
		training = _select.mode == SelectScreen.Mode.TRAINING
		save_settings()
		start()
		return
	save_settings()
	_return_from_online_select()


func _on_select_cancelled() -> void:
	if _select.mode > SelectScreen.Mode.TRAINING:
		_return_from_online_select()
	else:
		open_main_menu(MainMenu.Entry.TRAINING if _select.mode == SelectScreen.Mode.TRAINING else MainMenu.Entry.QUICK_MATCH, true)


func _return_from_online_select() -> void:
	_select.close()
	_results.visible = _results_shown and is_online()
	offer_match()
	open_online_menu()


## Shows the results a moment after the end.
func _watch_end() -> void:
	var over := simulation.is_over()
	if over and simulation.winner == 0 and setup and setup.stop and not first_win:
		if progress.recruit(setup.stop):
			first_win = true
			save_settings()
	if over and not _results_shown and simulation.phase_frame > RESULTS_AFTER:
		_results_shown = true
		var tags: Array[String] = []
		for i in fighters.size():
			tags.append(_hud.tag(i))
		if is_online():
			_online_menu.close()
		_results.open(simulation, tags, _stage_data.display_name)
		Sounds.music(Sounds.Track.VICTORY)
		refresh_menus()
	elif not over and _results_shown:
		# Online: the other device knew better.
		_results_shown = false
		_results.close()
		refresh_menus()


## Journey never borrows the players or rules that save_settings writes.
func start_journey(stop: JourneyFight, animal: FighterData) -> void:
	var index := JourneyProgress.DATA.fights.find(stop)
	if not progress.is_unlocked(animal) or index < 0 or index > progress.wins.size():
		return
	progress.last = animal
	save_settings()
	var player := PlayerSlot.new(PlayerSlot.Kind.HUMAN, roster.find(animal))
	var cpu := PlayerSlot.new(PlayerSlot.Kind.CPU, roster.find(stop.rival))
	cpu.cpu_level = stop.level
	var fight := FightSetup.new([player, cpu], stages.find(stop.stage), true, MatchRules.new(stop.stocks, stop.minutes))
	fight.stop = stop
	start(fight)


func open_journey(pick := -1, ending := false) -> void:
	_pause_menu.close()
	_close_results()
	setup = null
	_menu.open_inside(MainMenu.Entry.CAMPAIGN)
	var page := JourneyScreen.new()
	page.pick = pick
	page.ending_view = ending
	open_page(page)


## Introduces the rival of the last fight, who has just joined the team.
func open_recruit() -> void:
	var won := progress.wins.size()
	var finished := won == JourneyProgress.DATA.fights.size()
	_close_results()
	_recruit = RecruitScreen.new()
	add_child(_recruit)
	_recruit.next_pressed.connect(open_journey.bind(-1 if finished else won, finished))
	_recruit.map_pressed.connect(open_journey)
	_recruit.open(self, setup.stop.rival, JourneyProgress.DATA.starters.size() + won, roster.size(), finished)
	# It starts in silence.
	Sounds.music(Sounds.Track.NONE)
	refresh_menus()


func _close_results() -> void:
	_results.close()
	if _recruit:
		_recruit.queue_free()
		_recruit = null


func rematch() -> void:
	if setup and setup.stop and simulation.winner == 0:
		if first_win:
			open_recruit()
		else:
			open_journey()
	elif is_online():
		offer_match()
		online.request_round(slots[0].character)
	else:
		_results.close()
		reset()
		refresh_menus()


## From the results: another fighter or stage. Online, both are chosen in the room.
func change_choice(page: SelectScreen.Page) -> void:
	if setup and setup.stop:
		if page == SelectScreen.Page.FIGHTERS:
			open_journey(JourneyProgress.DATA.fights.find(setup.stop))
		elif simulation.winner == 0:
			_results.close()
			reset()
			refresh_menus()
		else:
			open_journey()
	elif is_online():
		online.withdraw_round()
		open_online_menu()
	else:
		open_select(page)

#endregion


#region Online

## Tells the online session what this player has chosen. The stage and rules count if it hosts.
func offer_match() -> void:
	online.choose_character(slots[0].character)
	if online.is_host or online.status == OnlineSession.Status.OFFLINE:
		online.stage = stage_index
		online.hazards = hazards
		online.rules = rules


## Creates the fighters for an online round, for [member OnlineSession.start_round].
func _start_online_round(characters: Array[int], local_index: int) -> FightSimulation:
	setup = null
	var players: Array[PlayerSlot] = []
	for i in characters.size():
		var kind := PlayerSlot.Kind.HUMAN if i == local_index else PlayerSlot.Kind.REMOTE
		var player := PlayerSlot.new(kind, clampi(characters[i], 0, roster.size() - 1))
		player.tag = "You" if i == local_index else "Online"
		players.append(player)
	_use_stage(online.stage, online.hazards)
	_create_fighters(players)
	for fighter in fighters:
		fighter.controller = NetController.new()
	_begin(online.rules)
	_camera.setup(stage, fighters)
	if _title:
		_title.queue_free()
		_title = null
	_close_page()
	_menu.close()
	_select.close()
	_close_results()
	_pause_menu.close()
	_online_menu.close()
	_loading = false
	_versus.cover(fighters[0].data, fighters[1].data, _place_line(online.stage, online.rules))
	# Short: the other player isn't waiting for it.
	_versus.leave(0.3)
	# The round counts as online when this returns.
	refresh_menus.call_deferred()
	return simulation


## Away from an online fight, if there was one. The online menu opens on top.
func _on_online_stopped(_reason: String) -> void:
	if not fighters.is_empty() and fighters[0].controller is NetController and not _menu.is_open():
		_versus.dismiss()
		_results.close()
		_select.close()
		_results_shown = false
		_menu.open_inside(MainMenu.Entry.ONLINE)
	elif is_choosing() and online.status == OnlineSession.Status.OFFLINE:
		_select.close()
	refresh_menus()


## Whether this player is on the select screen for the next online round.
func is_choosing() -> bool:
	return _select.visible and _select.mode > SelectScreen.Mode.TRAINING


## Whether the results of a fight are due, also while something else is on top of them.
func has_results() -> bool:
	return _results_shown


func _tick_online() -> void:
	var rollback := online.rollback
	var input := InputFrame.new() if _online_menu.visible or _select.visible or _results.visible else _local_controls.poll(null)
	var advanced := rollback.tick(InputCodec.pack(input), Time.get_ticks_msec())
	var corrections := rollback.take_corrections()
	for i in fighters.size():
		var glide := fighters[i].visual_offset + corrections[i]
		fighters[i].visual_offset = glide if glide.length() < _MAX_GLIDE else Vector3.ZERO
		if advanced or corrections[i] != Vector3.ZERO:
			fighters[i].sync_visuals()
	_projectiles.sync(fighters)
	if advanced:
		_effects.tick()
		_fight_sounds.tick()
	if stage.hazard and advanced:
		stage.hazard.sync_visuals()
	_watch_end()

#endregion


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(InputActions.PAUSE):
		_open_menu()
		if is_menu_above():
			Sounds.confirm()
	elif event.is_action_pressed(InputActions.RESET_MATCH):
		if setup and setup.training and not is_online():
			reset()
	elif not DebugSettings.handle_shortcut(event):
		return
	get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	# Phones and browser tabs going to the background pause the game.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and (OS.has_feature("mobile") or OS.has_feature("web")):
		if is_node_ready() and not is_online():
			_open_menu()


## The pause menu, or the online menu (which doesn't pause) in an online match.
func _open_menu() -> void:
	if is_online():
		_online_menu.open()
	elif not _online_menu.visible and not _title and not _menu.is_open() and not _select.visible and not _results.visible and not _recruit and not _loading:
		_pause_menu.open()


## From the main menu, the results or the select screen.
func open_online_menu() -> void:
	_pause_menu.close()
	_online_menu.open()


static func toggle_fullscreen() -> void:
	var fullscreen := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if fullscreen else DisplayServer.WINDOW_MODE_FULLSCREEN)

