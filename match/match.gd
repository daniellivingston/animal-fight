class_name Match
extends Node
## A training match: the stage, two fighters, the camera and the UI.
##
## The match owns the simulation loop. Each physics tick (one Smash frame) it
## runs one step of the [FightSimulation], records what CPUs will see
## ([AiWorld]) and then updates visuals. Fighters never run their own physics
## callbacks, so the order is fixed and frame-exact.
##
## Online ([OnlineSession]), the [RollbackSession] steps the simulation instead,
## sometimes several frames or none in a tick, and the game can't pause.

## Corrections of the other player's position beyond this (meters) jump instead of gliding.
const _MAX_GLIDE := 3.0
## Where the slot settings (human or CPU, level, mode) are kept between runs.
const SETTINGS_PATH := "user://settings.cfg"

## The stage list. The first is the default.
@export var stages: Array[StageData] = []
@export var fighter_scene: PackedScene
@export var roster: Array[FighterData] = []

## Who plays each fighter, in player order.
var slots: Array[PlayerSlot] = []
## Seeds every CPU's random choices (with its slot), so a match can be
## reproduced. New at each start and reset; shown in the training overlay.
var match_seed := 0
## The stage of offline fights (an index in [member stages]) and whether its
## hazard is on. Online, the host's choice counts.
var stage_index := 0
var hazards := true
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
# The entry of [member stages] that [member stage] was made from.
var _stage_data: StageData

@onready var _fighters_root: Node3D = %Fighters
@onready var _camera: FightCamera = %FightCamera
@onready var _hud: Hud = %HUD
@onready var _training_info: TrainingInfo = %TrainingInfo
@onready var _pause_menu: PauseMenu = %PauseMenu
@onready var _online_menu: OnlineMenu = %OnlineMenu
@onready var _online_banner: OnlineBanner = %OnlineBanner


func _ready() -> void:
	_default_slots()
	load_settings()
	_use_stage(stage_index, hazards)
	add_child(_projectiles)
	var ai_debug := AiDebugDraw.new()
	add_child(ai_debug)
	ai_debug.setup(self)
	_pause_menu.setup(self)
	online.fingerprint = GameFingerprint.of(roster, stages)
	online.start_round = _start_online_round
	online.ended.connect(_on_online_ended)
	add_child(online)
	_online_menu.setup(self)
	_online_banner.setup(online)
	start()
	_online_menu.open_room_link()


## P1 is a human. P2 is the stand dummy, or a level 3 CPU on touch devices,
## where there is only one human.
func _default_slots() -> void:
	slots = [PlayerSlot.new(PlayerSlot.Kind.HUMAN, 0), PlayerSlot.new(PlayerSlot.Kind.CPU, 1)]
	if GameInput.device != GameInput.Device.TOUCH:
		slots[1].cpu_mode = CpuController.Mode.STAND


## Whether an online fight is on (also while its connection is interrupted).
func is_online() -> bool:
	return online.rollback != null


## (Re)creates every fighter from [member slots] at their spawn points.
func start() -> void:
	_use_stage(stage_index, hazards)
	online.stage = stage_index
	online.hazards = hazards
	_create_fighters(slots)
	reset()
	_camera.setup(stage, fighters)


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
		fighter.knocked_out.connect(_burst)
	_hud.setup(fighters, players)
	_training_info.setup(self)


## Puts every fighter back at its spawn point with 0% and no KOs, and starts
## the CPUs over with a new seed.
func reset() -> void:
	_place_fighters()
	match_seed = randi()
	apply_controllers()


func _place_fighters() -> void:
	_projectiles.clear()
	if stage.hazard:
		stage.hazard.reset()
	for i in fighters.size():
		var fighter := fighters[i]
		fighter.spawn(stage.spawn_point(i))
		fighter.facing = 1 if fighter.global_position.x <= 0.0 else -1
		fighter.kos = 0
		fighter.falls = 0
		fighter.sync_visuals()


## Gives each fighter the controller its slot asks for. Humans take the Input
## Map slots in player order; CPUs get fresh controllers seeded from
## [member match_seed] and their slot.
func apply_controllers() -> void:
	ai_world.clear()
	var next_input := 1
	for i in mini(slots.size(), fighters.size()):
		var slot := slots[i]
		if slot.kind == PlayerSlot.Kind.HUMAN and next_input <= InputActions.MAX_LOCAL_PLAYERS:
			slot.input_slot = next_input
			next_input += 1
			fighters[i].controller = PlayerController.new(slot.input_slot)
		else:
			var cpu := CpuController.new(slot.cpu_level, slot.cpu_mode)
			cpu.dummy_di = slot.dummy_di
			cpu.setup(ai_world, CpuController.seed_for(match_seed, i), fighters[i].data.cpu_profile)
			fighters[i].controller = cpu
	_hud.refresh_labels()


func save_settings() -> void:
	var config := ConfigFile.new()
	config.load(SETTINGS_PATH)
	for i in slots.size():
		slots[i].save(config, "p%d" % (i + 1))
	config.set_value("match", "stage", stages[stage_index].display_name)
	config.set_value("match", "hazards", hazards)
	config.save(SETTINGS_PATH)


func load_settings() -> void:
	var config := ConfigFile.new()
	if config.load(SETTINGS_PATH) != OK:
		return
	for i in slots.size():
		slots[i].load_from(config, "p%d" % (i + 1))
	hazards = config.get_value("match", "hazards", hazards)
	# By name, so the choice survives changes to the list.
	for i in stages.size():
		if stages[i].display_name == config.get_value("match", "stage", ""):
			stage_index = i


func _physics_process(_delta: float) -> void:
	if is_online():
		_tick_online()
		return
	simulation.step()
	for fighter in fighters:
		fighter.sync_visuals()
	_projectiles.sync(fighters)
	if stage.hazard:
		stage.hazard.sync_visuals()
	ai_world.capture()


#region Online

## Creates the fighters for an online round, for [member OnlineSession.start_round].
func _start_online_round(characters: Array[int], local_index: int) -> FightSimulation:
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
	_place_fighters()
	_camera.setup(stage, fighters)
	_pause_menu.close()
	return simulation


## Back to training, unless that went on while waiting for the other player.
func _on_online_ended(_reason: String) -> void:
	if fighters[0].controller is NetController:
		start()


func _tick_online() -> void:
	var rollback := online.rollback
	var input := InputFrame.new() if _online_menu.visible else _local_controls.poll(null)
	var advanced := rollback.tick(InputCodec.pack(input), Time.get_ticks_msec())
	var corrections := rollback.take_corrections()
	for i in fighters.size():
		var glide := fighters[i].visual_offset + corrections[i]
		fighters[i].visual_offset = glide if glide.length() < _MAX_GLIDE else Vector3.ZERO
		if advanced or corrections[i] != Vector3.ZERO:
			fighters[i].sync_visuals()
	_projectiles.sync(fighters)
	if stage.hazard and advanced:
		stage.hazard.sync_visuals()

#endregion


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(InputActions.PAUSE):
		_open_menu()
	elif event.is_action_pressed(InputActions.TOGGLE_HITBOXES):
		DebugSettings.show_hitboxes = not DebugSettings.show_hitboxes
	elif event.is_action_pressed(InputActions.TOGGLE_TRAINING_INFO):
		DebugSettings.show_training_info = not DebugSettings.show_training_info
	elif event.is_action_pressed(InputActions.TOGGLE_AI_DEBUG):
		DebugSettings.show_ai_debug = not DebugSettings.show_ai_debug
		if DebugSettings.show_ai_debug:
			DebugSettings.show_training_info = true
	elif event.is_action_pressed(InputActions.RESET_MATCH):
		if not is_online():
			reset()
	else:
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
	elif not _online_menu.visible:
		_pause_menu.open()


## From the pause menu.
func open_online_menu() -> void:
	_pause_menu.close()
	_online_menu.open(slots[0].character)


func _burst(fighter: Fighter) -> void:
	var bounds := stage.camera_bounds
	var p := fighter.global_position
	var at := Vector3(clampf(p.x, bounds.position.x, bounds.end.x),
			clampf(p.y, bounds.position.y, bounds.end.y), 0.0)
	KOBurst.spawn(self, at, fighter.data.color)
