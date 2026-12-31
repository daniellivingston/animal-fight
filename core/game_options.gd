class_name GameOptions
## What a player sets once and forgets: how much the picture shakes, the keys, and where
## the touch buttons are. Kept in [Match]'s settings file. (Tap jump, which
## belongs to the controls, is in [code]GameInput[/code].)

const MIN_TOUCH_SCALE := 0.7
const MAX_TOUCH_SCALE := 1.5
const TOUCH_SCALE_STEP := 0.1
const _SECTION := "options"

## Whether hard hits shake the camera.
static var screen_shake := true
## The keys of whoever plays alone; two people always have the usual ones.
static var keyboard_layout := KeyboardLayout.Layout.WASD
## Size of the touch buttons and the stick. They grow out of their corner.
static var touch_scale := 1.0
## Touch buttons that have been moved: their middle, from the bottom right corner
## of the safe area, at normal size. By node name; the others are where the scene has them.
static var touch_places: Dictionary[StringName, Vector2] = {}


static func reset() -> void:
	screen_shake = true
	keyboard_layout = KeyboardLayout.Layout.WASD
	reset_touch()


## Puts the touch buttons back.
static func reset_touch() -> void:
	touch_scale = 1.0
	touch_places.clear()


static func step_touch_scale(by: int) -> void:
	touch_scale = clampf(snappedf(touch_scale + by * TOUCH_SCALE_STEP, TOUCH_SCALE_STEP), MIN_TOUCH_SCALE, MAX_TOUCH_SCALE)


static func save(config: ConfigFile) -> void:
	config.set_value(_SECTION, "screen_shake", screen_shake)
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


## Copies the settings from [param old_path], where they were before the game got its
## new name (Godot names the folder after the game), if there are none at [param path] yet.
static func adopt(old_path: String, path: String) -> void:
	if FileAccess.file_exists(old_path) and not FileAccess.file_exists(path):
		DirAccess.copy_absolute(old_path, path)


## Where a file in this game's folder was while the game was called [param name].
static func former_path(name: String, path: String) -> String:
	return OS.get_user_data_dir().get_base_dir().path_join(name).path_join(path.get_file())
