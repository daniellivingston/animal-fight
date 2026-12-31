class_name Sounds
extends Node
## Plays every sound and the music. [Match] owns the only one; everybody else calls
## the static methods, which do nothing without it (in tests, or tools).
##
## Sounds come from [code]audio/sfx/[/code], by file name. Music comes from
## [code]audio/music/[/code] and may be missing (see the README there). Fights are
## listened to by [FightSounds]. Menus need nothing: this watches the focus and
## all buttons, and plays one sound a frame, the one that says most.

## Something was played, for tests.
signal played(sound: StringName)

enum Track { NONE, TITLE, MENU, FIGHT, VICTORY }

const MOVE := &"menu_move"
const CONFIRM := &"menu_confirm"
## Before the file name of an animal, its call.
const VOICE := "voice_"

const _SFX := "res://audio/sfx/%s.ogg"
const _MUSIC := "res://audio/music/%s"
## Before the folder of a stage, its theme.
const _THEME := "stage_"
const _FORMATS: Array[String] = [".ogg", ".mp3"]
const _FILES: Dictionary[Track, Array] = {
	Track.NONE: [],
	# Once, and then the menu's.
	Track.TITLE: ["title"],
	Track.MENU: ["menu"],
	# They take turns with the stage's own.
	Track.FIGHT: ["fight_a", "fight_b"],
	Track.VICTORY: ["victory"],
}
## What brings each file to the loudness its job asks for, in dB. The files all have the
## same peak, which says little: these come from measuring them (EBU R 128, the loudest 0.4 s).
const _LEVELS: Dictionary[StringName, float] = {
	&"swing": -11.8, &"hit_light": -4.1, &"hit_heavy": -0.5, &"slam": -6.6, &"shield_hit": -4.9, &"shield_break": -0.5,
	&"knockout": 2.1, &"special": -7.7, &"jump": -10.4, &"land": -7.3, &"dodge": -7.3,
	&"hazard_warning": -13.2, &"hazard_strike": -3.4, &"countdown": -2.8, &"go": -4.2, &"start": -1.6, MOVE: -9.1, CONFIRM: -13.1,
	&"voice_cassowary": -3.6, &"voice_chimp": -14.3, &"voice_cobra": -10.0, &"voice_croc": -5.2, &"voice_eagle": -10.3,
	&"voice_gnocci": -10.4, &"voice_gorilla": -3.3, &"voice_grizzly": -7.2, &"voice_huss": -2.3, &"voice_kangaroo": -5.8,
	&"voice_puma": -7.7, &"voice_rhino": -3.8, &"voice_sammy": -3.5, &"voice_tiger": -8.5, &"voice_toast": -7.0, &"voice_wolverine": -1.3,
}
## These are signals: they always sound the same.
const _STEADY: Array[StringName] = [MOVE, CONFIRM, &"countdown", &"go", &"start", &"hazard_warning"]
## How far the pitch of the others wanders, and that of voices.
const _WANDER := 0.07
const _VOICE_WANDER := 0.03
const _BACK_PITCH := 0.72
const _PLAYERS := 16
## The same sound twice within this many frames is one sound.
const _ECHO := 3
## The focus also moves when a button opens something. That isn't a step.
const _QUIET_AFTER_PRESS := 6
const _FADE := 0.4
## The victory music's beats per minute. Its first beat is at its very start.
const VICTORY_TEMPO := 131.0
const _SILENT := -60.0

static var _instance: Sounds

var _streams: Dictionary[StringName, AudioStream] = {}
var _players: Array[AudioStreamPlayer] = []
## The frame each player started on, and each sound was last played on.
var _started: Array[int] = []
var _last: Dictionary[StringName, int] = {}
var _frame := 0
## What the menus want to be heard in this frame. The later in this list, the more it says.
enum _Menu { NOTHING, MOVE, CONFIRM, BACK, VOICE }
var _menu := _Menu.NOTHING
var _pressed_at := -100
var _focused: Control

var _music := AudioStreamPlayer.new()
var _track := Track.NONE
## The folder of the stage of the last fight, and how many fights in a row were there:
## the themes take turns.
var _place := ""
var _turn := 0
var _fade: Tween


func _enter_tree() -> void:
	_instance = self


func _exit_tree() -> void:
	if _instance == self:
		_instance = null
	# What still plays when the game ends would count as leaked.
	for player: AudioStreamPlayer in [_music] + _players:
		player.stop()
		player.stream = null


func _ready() -> void:
	# Menus and music go on while the fight stands still.
	process_mode = Node.PROCESS_MODE_ALWAYS
	for sound in _LEVELS:
		var stream := load(_SFX % sound) as AudioStream
		_streams[sound] = stream
		if OS.has_feature("web"):
			# Unpacked now rather than at the first hit.
			AudioServer.register_stream_as_sample(stream)
	for i in _PLAYERS:
		var player := AudioStreamPlayer.new()
		player.bus = &"Effects"
		add_child(player)
		_players.append(player)
		_started.append(-1)
	_music.bus = &"Music"
	# In a browser, a sample would be the whole track unpacked in memory. A stream is mixed
	# between two frames, so it gets a long buffer (audio/driver/output_latency.web). Effects
	# are samples there and don't wait for it.
	_music.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
	_music.finished.connect(_on_music_finished)
	add_child(_music)
	apply_volumes()
	get_viewport().gui_focus_changed.connect(_on_focus_changed)
	get_tree().node_added.connect(_watch)
	for button in get_tree().root.find_children("*", "BaseButton", true, false):
		_watch(button)


func _process(_delta: float) -> void:
	_frame += 1
	if _menu == _Menu.NOTHING:
		return
	if _menu == _Menu.MOVE:
		if _frame - _pressed_at > _QUIET_AFTER_PRESS:
			_start(MOVE, 0.0, 1.0)
	else:
		_pressed_at = _frame
		if _menu != _Menu.VOICE:
			_start(CONFIRM, 0.0, _BACK_PITCH if _menu == _Menu.BACK else 1.0)
	_menu = _Menu.NOTHING


#region Effects

## Plays [param sound], [param louder] by so many dB and at [param pitch].
static func play(sound: StringName, louder: float = 0.0, pitch: float = 1.0) -> void:
	if _instance:
		_instance._start(sound, louder, pitch)


## The call of the animal [param data], if it has one.
static func call_of(data: FighterData, louder: float = 0.0, pitch: float = 1.0) -> void:
	play(StringName(VOICE + data.resource_path.get_file().get_basename()), louder, pitch)


func _start(sound: StringName, louder: float, pitch: float) -> void:
	if not _streams.has(sound) or _frame - _last.get(sound, -100) < _ECHO:
		return
	_last[sound] = _frame
	var wander := 0.0 if sound in _STEADY else _VOICE_WANDER if String(sound).begins_with(VOICE) else _WANDER
	var i := _free_player()
	_started[i] = _frame
	_players[i].stream = _streams[sound]
	_players[i].volume_db = _LEVELS[sound] + louder
	_players[i].pitch_scale = pitch * randf_range(1.0 - wander, 1.0 + wander)
	_players[i].play()
	played.emit(sound)


## One that's silent, or else the one that has been playing for longest.
func _free_player() -> int:
	var oldest := 0
	for i in _players.size():
		if not _players[i].playing:
			return i
		if _started[i] < _started[oldest]:
			oldest = i
	return oldest

#endregion


#region Menus

## A step through a menu that has no focus to watch.
static func move() -> void:
	_say(_Menu.MOVE)


static func confirm() -> void:
	_say(_Menu.CONFIRM)


static func back() -> void:
	_say(_Menu.BACK)


## Somebody has chosen the animal [param data]: it answers, in place of a click.
static func choose(data: FighterData) -> void:
	_say(_Menu.VOICE)
	call_of(data)


static func _say(what: _Menu) -> void:
	if _instance and what > _instance._menu:
		_instance._menu = what


func _watch(node: Node) -> void:
	var button := node as BaseButton
	if button and not button.pressed.is_connected(confirm):
		button.pressed.connect(confirm)


## Only steps from one thing to another are heard, not a menu that opens, and not
## fingers and mice, whose presses are heard anyway.
func _on_focus_changed(control: Control) -> void:
	var from := _focused if is_instance_valid(_focused) else null
	_focused = control
	if from and from != control and from.is_visible_in_tree() and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		move()

#endregion


#region Music

## Changes to [param track], unless it's on already. Without a file for it, it's quiet.
## For fights, [param place] is the folder of the stage.
static func music(track: Track, place: String = "") -> void:
	if _instance and _instance._track == Track.TITLE and track == Track.MENU:
		# What started on the title goes on in the menu.
		_instance._track = track
	elif _instance and (_instance._track != track or track == Track.FIGHT and _instance._place != place):
		_instance._change_track(track, place)


## How many beats of the victory music have been heard, or -1 while it isn't playing.
static func beat() -> float:
	if not _instance or _instance._track != Track.VICTORY or not _instance._music.playing:
		return -1.0
	if _instance._fade and _instance._fade.is_running():
		# That's still the music before.
		return -1.0
	var heard := _instance._music.get_playback_position() + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency()
	return maxf(heard, 0.0) * VICTORY_TEMPO / 60.0


func _change_track(track: Track, place: String) -> void:
	_track = track
	if track == Track.FIGHT:
		_turn = _turn + 1 if place == _place else 1
		_place = place
	var stream := _next_stream(track)
	if _fade:
		_fade.kill()
	_fade = create_tween()
	if _music.playing:
		_fade.tween_property(_music, ^"volume_db", _SILENT, _FADE)
	_fade.tween_callback(func() -> void:
		_music.stop()
		_music.stream = stream
		_music.volume_db = 0.0
		if stream:
			_music.play())


func _on_music_finished() -> void:
	if _track in [Track.TITLE, Track.MENU]:
		_music.stream = _next_stream(Track.MENU)
		_music.play()


func _next_stream(track: Track) -> AudioStream:
	var streams: Array[AudioStream] = []
	for file: String in _FILES[track]:
		var stream := music_file(file)
		if stream:
			streams.append(stream)
	var theme := music_file(_THEME + _place) if track == Track.FIGHT else null
	if theme:
		# Before each of the others: theme, A, theme, B.
		for i in range(streams.size() - 1, -1, -1):
			streams.insert(i, theme)
		if streams.is_empty():
			streams.append(theme)
	if streams.is_empty():
		return null
	var stream := streams[(_turn - 1) % streams.size()] if track == Track.FIGHT else streams[0]
	# Whatever the import settings say.
	stream.set(&"loop", not track in [Track.TITLE, Track.VICTORY])
	return stream


## The music called [param file] in any format, or null.
static func music_file(file: String) -> AudioStream:
	for format in _FORMATS:
		var path := _MUSIC % (file + format)
		if ResourceLoader.exists(path):
			return load(path) as AudioStream
	return null

#endregion


## Sets both buses to what the player has chosen in [GameOptions].
static func apply_volumes() -> void:
	for entry: Array in [[&"Music", GameOptions.music_volume], [&"Effects", GameOptions.effects_volume]]:
		var bus := AudioServer.get_bus_index(entry[0] as StringName)
		if bus < 0:
			continue
		var volume := entry[1] as float
		AudioServer.set_bus_mute(bus, volume <= 0.0)
		# Squared, so that half sounds like half.
		AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(volume * volume, 0.0001)))
