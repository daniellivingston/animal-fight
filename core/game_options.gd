class_name GameOptions
## What a player sets once and forgets: how much the picture shakes, how loud it is, the
## keys, and where the touch buttons are. Kept in [Match]'s settings file. (Tap jump, which
## belongs to the controls, is in [code]GameInput[/code].)

const MIN_TOUCH_SCALE := 0.7
const MAX_TOUCH_SCALE := 1.5
const TOUCH_SCALE_STEP := 0.1
const VOLUME_STEPS := 10
const _MUSIC_VOLUME := 0.7
const _EFFECTS_VOLUME := 1.0
const _SECTION := "options"

## Whether hard hits shake the camera.
static var screen_shake := true
## From 0 to 1. After changing them, call [method Sounds.apply_volumes].
static var music_volume := _MUSIC_VOLUME
static var effects_volume := _EFFECTS_VOLUME
## The keys of whoever plays alone; two people always have the usual ones.
static var keyboard_layout := KeyboardLayout.Layout.WASD
## Size of the touch buttons and the stick. They grow out of their corner.
static var touch_scale := 1.0
## Touch buttons that have been moved: their middle, from the bottom right corner
## of the safe area, at normal size. By node name; the others are where the scene has them.
static var touch_places: Dictionary[StringName, Vector2] = {}


static func reset() -> void:
	screen_shake = true
	music_volume = _MUSIC_VOLUME
	effects_volume = _EFFECTS_VOLUME
	keyboard_layout = KeyboardLayout.Layout.WASD
	reset_touch()


## Puts the touch buttons back.
static func reset_touch() -> void:
	touch_scale = 1.0
	touch_places.clear()


static func step_touch_scale(by: int) -> void:
	touch_scale = clampf(snappedf(touch_scale + by * TOUCH_SCALE_STEP, TOUCH_SCALE_STEP), MIN_TOUCH_SCALE, MAX_TOUCH_SCALE)


## The volume [param by] steps from [param volume]. After the loudest comes silence.
static func step_volume(volume: float, by: int) -> float:
	return float(posmod(roundi(volume * VOLUME_STEPS) + by, VOLUME_STEPS + 1)) / VOLUME_STEPS


static func save(config: ConfigFile) -> void:
	config.set_value(_SECTION, "screen_shake", screen_shake)
	config.set_value(_SECTION, "music_volume", music_volume)
	config.set_value(_SECTION, "effects_volume", effects_volume)
	config.set_value(_SECTION, "keyboard_layout", int(keyboard_layout))
	config.set_value(_SECTION, "touch_scale", touch_scale)
	var places := {}
	for button in touch_places:
		places[String(button)] = touch_places[button]
	config.set_value(_SECTION, "touch_places", places)


## Whatever is missing or makes no sense stays as it is by default.
static func load_from(config: ConfigFile) -> void:
	reset()
	var shake: Variant = config.get_value(_SECTION, "screen_shake", true)
	if shake is bool:
		screen_shake = shake
	music_volume = _load_volume(config, "music_volume", _MUSIC_VOLUME)
	effects_volume = _load_volume(config, "effects_volume", _EFFECTS_VOLUME)
	var layout: Variant = config.get_value(_SECTION, "keyboard_layout", 0)
	if layout is int and layout in KeyboardLayout.Layout.values():
		keyboard_layout = layout as KeyboardLayout.Layout
	var size: Variant = config.get_value(_SECTION, "touch_scale", 1.0)
	if size is float and is_finite(size):
		touch_scale = clampf(size, MIN_TOUCH_SCALE, MAX_TOUCH_SCALE)
	var places: Variant = config.get_value(_SECTION, "touch_places", {})
	if places is Dictionary:
		for button: Variant in places:
			var at: Variant = places[button]
			if button is String and at is Vector2 and (at as Vector2).is_finite():
				touch_places[StringName(button as String)] = at


static func _load_volume(config: ConfigFile, key: String, usual: float) -> float:
	var volume: Variant = config.get_value(_SECTION, key, usual)
	return clampf(volume, 0.0, 1.0) if volume is float and is_finite(volume) else usual


## Copies the settings from [param old_path], where they were before the game got its
## new name (Godot names the folder after the game), if there are none at [param path] yet.
static func adopt(old_path: String, path: String) -> void:
	if FileAccess.file_exists(old_path) and not FileAccess.file_exists(path):
		DirAccess.copy_absolute(old_path, path)


## Where a file in this game's folder was while the game was called [param name].
static func former_path(name: String, path: String) -> String:
	return OS.get_user_data_dir().get_base_dir().path_join(name).path_join(path.get_file())
