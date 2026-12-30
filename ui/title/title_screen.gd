class_name TitleScreen
extends CanvasLayer
## The first screen: a tiger and an eagle in the dark, with the logo in front.
##
## The intro starts with nothing but their eyes, which is also the picture shown
## while the game loads (art/splash.png). Then ANIMAL and FIGHT hit the screen,
## each lighting its animal, and the 2 is painted across them. Any button goes
## on; during the intro it only skips that.
##
## The pictures are made by tools/concept_art/logo.py and title.py. They
## are loaded with this screen and go with it: it frees itself once it has left.

## Somebody wants to play. The screen is still fading out then.
signal started

const LEAVE := 0.35

const _ART := "res://ui/title/art/%s"
## Everything is placed on a sheet of this size in the middle of the screen.
const _SHEET := Vector2(1280.0, 720.0)
const _TIGER := Rect2(-4.0, -174.0, 720.0, 720.0)
const _EAGLE := Rect2(597.0, -196.0, 840.0, 840.0)
## Where the eyes are in the two pictures (0 to 1).
const _TIGER_EYE := Vector2(0.52, 0.503)
const _EAGLE_EYE := Vector2(0.541, 0.4)
## The corner of the logo on the sheet, and the size of its pixels.
const _LOGO_AT := Vector2(210.0, 321.0)
const _LOGO_SCALE := 0.3964
## Where the logo's parts are in it, in its pixels (printed by logo.py).
const _PARTS: Dictionary[String, Rect2] = {
	"animal": Rect2(32, 68, 1564, 364),
	"fight": Rect2(136, 340, 1476, 388),
	"two": Rect2(1264, 76, 904, 764),
}
const _SHEEN_EVERY := 6.5
const _OWNERS := "© 2027 Daniel Livingston, Dario Amodei & Sam Altman"
const _RIGHTS := "All rights reserved"
## Tiny and raised, behind the last line. It's a joke.
const _RIGHTS_NOTE := "(by Claude)"
const _KEYS_THAT_DONT_COUNT: Array[Key] = [KEY_ESCAPE, KEY_SHIFT, KEY_CTRL, KEY_ALT, KEY_META, KEY_CAPSLOCK, KEY_NUMLOCK, KEY_PRINT,
		KEY_VOLUMEUP, KEY_VOLUMEDOWN, KEY_VOLUMEMUTE]

var _root := Control.new()
var _sheet := Control.new()
var _backdrop := ColorRect.new()
var _drift := TitleDrift.new()
var _prompt: Label
var _notice := VBoxContainer.new()
var _tiger: TextureRect
var _eagle: TextureRect
var _letters: Dictionary[String, TextureRect] = {}
var _tween: Tween
var _time := 0.0
var _shake := 0.0
## Counts up to the next sweep of light across the logo.
var _sheen := 0.0
var _playing := false
var _leaving := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 14
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(Look.fill(_root))
	_backdrop.material = _shader("title_backdrop")
	_root.add_child(Look.fill(_backdrop))
	_sheet.size = _SHEET
	_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_sheet)
	_tiger = _add_picture("tiger.webp", _TIGER, _shader("title_head"))
	_tiger.material.set_shader_parameter(&"eye", _TIGER_EYE)
	_eagle = _add_picture("eagle.webp", _EAGLE, _shader("title_head"))
	_eagle.material.set_shader_parameter(&"eye", _EAGLE_EYE)
	_drift.feather = load(_ART % "feather.webp")
	_root.add_child(Look.fill(_drift))
	_root.move_child(_drift, _sheet.get_index())
	var logo := Control.new()
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.add_child(logo)
	for part in _PARTS:
		var at := Rect2(_LOGO_AT + _PARTS[part].position * _LOGO_SCALE, _PARTS[part].size * _LOGO_SCALE)
		var letters := _add_picture(part + ".webp", at, _shader("title_letters"))
		letters.material.set_shader_parameter(&"offset", _PARTS[part].position * _LOGO_SCALE)
		_letters[part] = letters
	_letters["two"].material.set_shader_parameter(&"stroke", load(_ART % "two_stroke.png"))
	_prompt = Look.title("", 26, Look.CREAM, 10)
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.pivot_offset.x = _SHEET.x * 0.5
	_prompt.size.x = _SHEET.x
	_sheet.add_child(_prompt)
	_add_notice()
	GameInput.device_changed.connect(_on_device_changed)
	_on_device_changed(GameInput.device)
	_place()


## Shows the screen. Without [param intro], everything is there at once.
func open(intro: bool) -> void:
	if intro:
		_play_intro()
	else:
		finish_intro()


## Whether the intro is still running.
func is_playing() -> bool:
	return _playing


## Skips to the end of the intro.
func finish_intro() -> void:
	if _tween:
		_tween.kill()
	_playing = false
	for side in 2:
		_set_eyes(1.0, side)
		_set_light(1.0, side)
	for part in _letters:
		_letters[part].visible = true
		_letters[part].scale = Vector2.ONE
		_set_letters(0.0, &"flash", part)
	_set_letters(1.1, &"painted", "two")
	_drift.strength = 1.0
	_prompt.visible = true
	_notice.visible = true
	_sheen = _SHEEN_EVERY * 0.6


#region Intro

func _play_intro() -> void:
	_playing = true
	_prompt.visible = false
	_notice.visible = false
	for part in _letters:
		_letters[part].visible = false
	for side in 2:
		_set_eyes(0.0, side)
		_set_light(0.0, side)
	_tween = create_tween()
	_tween.tween_interval(0.25)
	_tween.tween_method(_set_eyes.bind(0), 0.0, 1.0, 0.35)
	_tween.parallel().tween_method(_set_eyes.bind(1), 0.0, 1.0, 0.35).set_delay(0.2)
	_tween.tween_interval(0.3)
	_slam("animal", 0)
	_tween.tween_interval(0.26)
	_slam("fight", 1)
	_tween.tween_interval(0.32)
	# The 2, in one stroke.
	_tween.tween_callback(func() -> void: _letters["two"].visible = true)
	_tween.tween_method(_set_letters.bind(&"painted", "two"), 0.0, 1.1, 0.42).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_callback(func() -> void:
		_hit("two", 0, 13.0)
		_hit("two", 1, 13.0)
		_sheen = _SHEEN_EVERY)
	_tween.tween_interval(0.7)
	_tween.tween_callback(func() -> void:
		_playing = false
		_prompt.visible = true
		_notice.visible = true)


## A word flies in from its animal's side and hits the screen.
func _slam(part: String, side: int) -> void:
	var letters := _letters[part]
	var home := letters.position
	_tween.tween_callback(func() -> void: letters.visible = true)
	_tween.tween_property(letters, ^"scale", Vector2.ONE, 0.15).from(Vector2(2.4, 2.4)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tween.parallel().tween_property(letters, ^"position", home, 0.15).from(home + Vector2(-420.0 if side == 0 else 420.0, -60.0)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tween.parallel().tween_property(letters, ^"modulate:a", 1.0, 0.1).from(0.0)
	_tween.tween_callback(_hit.bind(part, side, 9.0))


## The flash, the light on the animal and the shake of a hit. They fade by themselves.
func _hit(part: String, side: int, strength: float) -> void:
	if GameOptions.screen_shake:
		_shake = maxf(_shake, strength)
	_drift.strength = 1.0
	var fade := create_tween().set_parallel()
	fade.tween_method(_set_letters.bind(&"flash", part), 0.85, 0.0, 0.28)
	fade.tween_method(_set_light.bind(side), 2.1, 1.0, 0.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _set_eyes(glow: float, side: int) -> void:
	(_tiger if side == 0 else _eagle).material.set_shader_parameter(&"glow", glow)


func _set_light(light: float, side: int) -> void:
	(_tiger if side == 0 else _eagle).material.set_shader_parameter(&"light", light)
	_backdrop.material.set_shader_parameter(&"left" if side == 0 else &"right", light)


func _set_letters(value: float, parameter: StringName, part: String) -> void:
	_letters[part].material.set_shader_parameter(parameter, value)

#endregion


func _process(delta: float) -> void:
	_time += delta
	_shake *= exp(-delta * 9.0)
	_place()
	# They breathe, each at its own pace.
	_tiger.scale = Vector2.ONE * (1.0 + 0.006 * sin(_time * 1.15))
	_eagle.scale = Vector2.ONE * (1.0 + 0.006 * sin(_time * 0.95 + 2.0))
	_tiger.position += Vector2(sin(_time * 0.31) * 5.0, sin(_time * 1.15) * 2.0)
	_eagle.position += Vector2(sin(_time * 0.27 + 1.0) * 5.0, sin(_time * 0.95 + 2.0) * 2.0)
	_prompt.modulate.a = 0.8 + 0.2 * sin(_time * 3.2)
	if not _playing:
		_sheen = fposmod(_sheen + delta, _SHEEN_EVERY)
	for part in _letters:
		_set_letters(lerpf(-200.0, 1300.0, _sheen / 1.3), &"sheen", part)


func _place() -> void:
	# Keep the letters on one sheet so rotation never interrupts their flight.
	var portrait := _root.size.y > _root.size.x
	var unit := clampf(_root.size.x / 960.0, 0.1, 1.0) if portrait else 1.0
	var shake := Vector2(sin(_time * 83.0), cos(_time * 67.0)) * _shake
	_sheet.scale = Vector2.ONE * unit
	_sheet.position = ((_root.size - _SHEET * unit) * 0.5 + shake).round()
	_tiger.position = _TIGER.position
	_eagle.position = _EAGLE.position
	if portrait:
		# Lift the faces into the space above the logo, keeping both eyes in frame.
		var lift := minf(200.0, _root.size.y * 0.09 / unit)
		_tiger.position += Vector2(36.0, -lift)
		_eagle.position += Vector2(-136.0, -lift * 0.52)
	_prompt.scale = Vector2.ONE * (1.3 / unit if portrait else 1.0)
	_prompt.position.y = _SHEET.y * 0.5 + _root.size.y * 0.29 / unit if portrait else 645.0
	_backdrop.material.set_shader_parameter(&"size", _root.size)


func _input(event: InputEvent) -> void:
	if _leaving or not _is_press(event):
		return
	if _playing:
		finish_intro()
	else:
		_leaving = true
		# Once everybody has seen this event, or it would press something on the next screen.
		_leave.call_deferred()


## Whether [param event] is somebody pressing a button, a key or the screen.
func _is_press(event: InputEvent) -> bool:
	# A touch also arrives as a click made from it.
	if event.device == InputEvent.DEVICE_ID_EMULATION or not event.is_pressed() or event.is_echo():
		return false
	if event is InputEventKey:
		var key := (event as InputEventKey).physical_keycode
		return not key in _KEYS_THAT_DONT_COUNT and (key < KEY_F1 or key > KEY_F35)
	if event is InputEventMouseButton:
		return (event as InputEventMouseButton).button_index <= MOUSE_BUTTON_MIDDLE
	return event is InputEventJoypadButton or event is InputEventScreenTouch or event is InputEventAction


func _leave() -> void:
	started.emit()
	_drift.set_process(false)
	var fade := create_tween().set_parallel()
	fade.tween_property(_root, ^"modulate:a", 0.0, LEAVE).set_trans(Tween.TRANS_SINE)
	for part in _letters:
		fade.tween_method(_set_letters.bind(&"flash", part), 0.5, 0.0, LEAVE * 0.6)
	fade.chain().tween_callback(queue_free)


func _on_device_changed(device: GameInput.Device) -> void:
	match device:
		GameInput.Device.TOUCH:
			_prompt.text = "Tap to start"
		GameInput.Device.GAMEPAD:
			_prompt.text = "Press any button"
		_:
			_prompt.text = "Press any key"


## Whose game it is, at the very bottom of the screen, whatever its shape.
func _add_notice() -> void:
	var safe := SafeArea.new()
	safe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(safe)
	_notice.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_notice.add_theme_constant_override(&"separation", -3)
	safe.add_child(_notice)
	_notice.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_notice.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_notice.offset_top = -4.0
	_notice.offset_bottom = -4.0
	var owners := _small_print(_OWNERS, 13)
	owners.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_notice.add_child(owners)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override(&"separation", 2)
	_notice.add_child(row)
	row.add_child(_small_print(_RIGHTS, 13))
	var note := _small_print(_RIGHTS_NOTE, 7)
	note.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(note)


func _small_print(text: String, font_size: int) -> Label:
	var label := Look.body(text, font_size, Color(Look.SAND, 0.75))
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	return label


func _add_picture(file: String, at: Rect2, material: ShaderMaterial) -> TextureRect:
	var picture := TextureRect.new()
	picture.texture = load(_ART % file)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.material = material
	picture.position = at.position
	picture.size = at.size
	picture.pivot_offset = at.size / 2.0
	_sheet.add_child(picture)
	return picture


func _shader(name: String) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = load("res://ui/title/%s.gdshader" % name)
	return material
