class_name MainMenu
extends CanvasLayer
## The main menu: every entry is a slanted cut of a stage. The chosen one is wide
## and bright, the others wait in the dark. Going in, a slice takes over the whole
## screen, and it's still there when somebody comes back.
##
## The slice of [constant Entry.FIGHT] stays behind as the ground for slices of its
## own: the ways to fight. Going back from those leads to the main row.
##
## [signal chosen] tells [Match] what comes next. Pages like the options open on top
## of the slice; it closes again by itself when nothing is above it any more.

## The slice of [param entry] fills the screen.
signal chosen(entry: Entry)
## Back to the title.
signal left

enum Entry { CAMPAIGN, FIGHT, GUIDE, OPTIONS, CREDITS, QUICK_MATCH, TRAINING, ONLINE }

const _MAIN: Array[Entry] = [Entry.CAMPAIGN, Entry.FIGHT, Entry.GUIDE, Entry.OPTIONS, Entry.CREDITS]
const _FIGHTS: Array[Entry] = [Entry.QUICK_MATCH, Entry.TRAINING, Entry.ONLINE]

## How long a slice takes to fill the screen, and to make room again.
const OPENING := 0.34
const CLOSING := 0.3
const FADE := 0.22
## How long the ways to fight take to leave.
const _LEAVING := 0.2
const _ENTRANCE := 0.75
## A finger that has moved this far is looking around, not choosing.
const _DRAG := 28.0
## The outer edges are this far off the screen.
const _BLEED := 12.0
const _LOGO := preload("res://ui/common/logo.webp")
const _LOGO_AT := Rect2(30.0, 22.0, 316.0, 113.0)
const _KEYS_HINT := "%s to choose, %s to go back"

enum _State { CLOSED, BROWSING, OPENING, OPEN, CLOSING, LEAVING, FADING }

## The entry the player is on.
var entry := Entry.CAMPAIGN

var _match: Match
var _state := _State.CLOSED
var _root := Control.new()
## One for each [enum Entry], also those that aren't in [member _row].
var _slices: Array[MenuSlice] = []
## The entries to choose from now, in order.
var _row := _MAIN
var _safe := SafeArea.new()
var _logo := TextureRect.new()
var _hint: Label
## In place of the logo, over the ways to fight.
var _bar := HBoxContainer.new()
var _back: Button
## In the browser only, else null.
var _fullscreen: Button
var _input_device := MenuInput.new(1)
## Width of each slice in the row as a share of what there is to share out.
var _widths := PackedFloat32Array()
## 0: a menu, 1: the slice of [member entry] covers the screen.
var _opened := 0.0
var _time := 0.0
## Counts up from 0 while the slices fall into place.
var _entered := 0.0
var _covered := false
## Where a finger or the mouse button went down, or INF.
var _down := Vector2.INF
var _dragging := false
var _tween: Tween
var _awake := false


## What the menu offers, in the order of [enum Entry].
static func entries() -> Array[MainMenuEntry]:
	var place := func(aside: float, foot: float, height: float, mirrored: bool = false) -> MainMenuEntry.Place:
		return MainMenuEntry.Place.new(aside, foot, height, mirrored)
	return [
		MainMenuEntry.new("Campaign", Color("ff8a2a"), "Serengeti", 0.5, 0.3) \
				.with_front("Tiger", place.call(-92.0, 536.0, 216.0)).with_back("Rhino", place.call(66.0, 480.0, 206.0)),
		MainMenuEntry.new("Fight", Color("e0562c"), "Yellowstone", 0.5, -1.0) \
				.with_front("Grizzly", place.call(0.0, 528.0, 360.0)),
		MainMenuEntry.new("Field guide", Color("a45ce8"), "Tokyo", 0.78, -1.0) \
				.with_front("Gnocci", place.call(0.0, 528.0, 350.0)),
		MainMenuEntry.new("Options", Color("6cc04a"), "Amazon", 0.36, 0.17) \
				.with_front("Chimpanzee", place.call(0.0, 530.0, 380.0)),
		MainMenuEntry.new("Credits", Color("2fc4b2"), "Angkor", 0.3, 0.17) \
				.with_front("Sammy", place.call(0.0, 528.0, 320.0)),
		MainMenuEntry.new("Quick Match", Color("9a6cf0"), "Arctic", 0.5, 0.3) \
				.with_front("Cassowary", place.call(-128.0, 532.0, 380.0)).with_back("Cobra", place.call(132.0, 516.0, 340.0, true)).with_row_scale(0.64),
		MainMenuEntry.new("Training", Color("e0562c"), "Outback", 0.3, 0.3) \
				.with_front("Kangaroo", place.call(0.0, 522.0, 366.0)),
		MainMenuEntry.new("Online PvP", Color("4aa3e8"), "Himalaya", 0.62, 0.16) \
				.with_front("Eagle", place.call(0.0, 520.0, 380.0, true)),
	]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 13
	visible = false


func setup(match_node: Match) -> void:
	_match = match_node
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.gui_input.connect(_on_gui_input)
	add_child(Look.fill(_root))
	var ground := ColorRect.new()
	ground.color = Color.BLACK
	ground.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(Look.fill(ground))
	for data in entries():
		var slice := MenuSlice.new(data, _picture(data.stage), _animal(data.front_fighter), _animal(data.back_fighter) if data.back else null)
		_slices.append(slice)
		_root.add_child(slice)
		_widths.append(0.0)
	_safe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_safe)
	_logo.texture = _LOGO
	_logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_logo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_logo.position = _LOGO_AT.position
	_logo.size = _LOGO_AT.size
	_safe.add_child(_logo)
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.position = Vector2(24.0, 14.0)
	_bar.add_theme_constant_override(&"separation", 18)
	_safe.add_child(_bar)
	_back = Look.back_button(go_back)
	_back.focus_mode = Control.FOCUS_NONE
	_bar.add_child(_back)
	var heading := Look.title(entries()[Entry.FIGHT].title, 38, Look.CREAM, 12)
	heading.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_bar.add_child(heading)
	_hint = Look.title("", 18, Look.SAND, 8)
	_hint.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_hint.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_hint.offset_right = -24.0
	_hint.offset_top = 18.0
	_safe.add_child(_hint)
	if OS.has_feature("web"):
		# Browsers only allow it when somebody presses something.
		_fullscreen = Look.button("Fullscreen", Match.toggle_fullscreen, false, 20)
		_fullscreen.focus_mode = Control.FOCUS_NONE
		_fullscreen.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		_fullscreen.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		_fullscreen.offset_right = -20.0
		_fullscreen.offset_top = 14.0
		_hint.offset_right = -190.0
		_hint.offset_top = 28.0
		_safe.add_child(_fullscreen)


## Whether the player is here, or on a page that belongs to it.
func is_open() -> bool:
	return _state != _State.CLOSED and _state != _State.FADING


## Whether it takes input.
func is_active() -> bool:
	return _state == _State.BROWSING and visible and not _match.is_above_main_menu()


## Shows the menu. [param from_inside]: coming back from [param at], whose slice still
## fills the screen and makes room now. Otherwise the slices fall into place.
func open(at: Entry = entry, from_inside: bool = false) -> void:
	_stop()
	entry = at
	_row = _FIGHTS if at in _FIGHTS else _MAIN
	_root.modulate.a = 1.0
	_entered = _ENTRANCE if from_inside else 0.0
	_opened = 1.0 if from_inside else 0.0
	_rest(true)
	_awake = false
	if from_inside:
		_state = _State.OPEN
		settle()
	else:
		_state = _State.BROWSING
	_refresh_visible()
	_lay_out()


## Shows the slice of [param at] over the whole screen, for something that opens on top of it.
func open_inside(at: Entry) -> void:
	open(at, true)
	_stop()
	_state = _State.OPEN
	_opened = 1.0
	_lay_out()


## Closes it at once.
func close() -> void:
	_stop()
	_state = _State.CLOSED
	_refresh_visible()


## Fades out, over whatever has opened below.
func fade() -> void:
	_stop()
	_state = _State.FADING
	_tween = create_tween()
	_tween.tween_property(_root, ^"modulate:a", 0.0, FADE)
	_tween.tween_callback(close)


## Back from a page: the slice makes room for the others.
func settle() -> void:
	_stop()
	_state = _State.CLOSING
	_tween = create_tween()
	_tween.tween_property(self, ^"_opened", 0.0, CLOSING).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_callback(func() -> void: _state = _State.BROWSING)


## Hides it while the select screen is all there is to see.
func set_covered(covered: bool) -> void:
	_covered = covered
	_refresh_visible()


## Goes into the entry the player is on.
func go_in() -> void:
	if _state != _State.BROWSING:
		return
	_stop()
	Sounds.confirm()
	_entered = _ENTRANCE
	_state = _State.OPENING
	_slices[entry].flash = 0.5
	_tween = create_tween()
	_tween.tween_property(self, ^"_opened", 1.0, OPENING).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_callback(func() -> void:
		_state = _State.OPEN
		if entry == Entry.FIGHT:
			open(Entry.QUICK_MATCH)
			return
		_lay_out()
		chosen.emit(entry))


## From the ways to fight to the main row, and from there to the title.
func go_back() -> void:
	if _state != _State.BROWSING:
		return
	if _row == _MAIN:
		left.emit()
		return
	_stop()
	_state = _State.LEAVING
	_tween = create_tween()
	_tween.tween_property(self, ^"_entered", 0.0, _LEAVING * _entered / _ENTRANCE)
	_tween.tween_callback(open.bind(Entry.FIGHT, true))


func _refresh_visible() -> void:
	visible = _state != _State.CLOSED and (not _covered or _state == _State.FADING)


func _stop() -> void:
	if _tween:
		_tween.kill()
		_tween = null


#region Input

func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	if _state != _State.LEAVING:
		_entered = minf(_entered + delta, _ENTRANCE)
	if _state == _State.OPEN and not _match.is_above_main_menu():
		settle()
	var active := is_active()
	if active and not _awake:
		_input_device.reset(true)
		_down = Vector2.INF
		get_viewport().gui_release_focus()
		_refresh_hint()
	_awake = active
	if active:
		var direction := _input_device.poll(delta)
		var step := direction.y if _portrait() and direction.y != 0 else direction.x
		if step != 0:
			_choose(_row[posmod(_row.find(entry) + step, _row.size())])
	_rest(false, delta)
	_lay_out()


func _input(event: InputEvent) -> void:
	if not visible or _covered or not MenuInput.is_control(event) or _match.is_above_main_menu():
		return
	get_viewport().set_input_as_handled()
	if _state != _State.BROWSING:
		return
	match _input_device.press(event):
		MenuInput.Press.CHOOSE:
			go_in()
		MenuInput.Press.BACK:
			Sounds.back()
			go_back()


## A tap goes in; a finger that moves on only looks around. The mouse chooses by pointing.
func _on_gui_input(event: InputEvent) -> void:
	if not is_active():
		return
	var button := event as InputEventMouseButton
	if button and button.button_index == MOUSE_BUTTON_LEFT:
		if button.pressed:
			if _portrait() and _position_across_slices(button.position) < _edge(0):
				return
			_down = button.position
			_dragging = false
			_choose(entry_at(button.position))
		elif _down != Vector2.INF:
			_down = Vector2.INF
			if not _dragging:
				go_in()
	elif button and button.pressed and button.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		_choose(_row[clampi(_row.find(entry) + (1 if button.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1), 0, _row.size() - 1)])
	elif event is InputEventMouseMotion:
		var at := (event as InputEventMouseMotion).position
		if _down == Vector2.INF:
			_choose(entry_at(at))
			return
		_dragging = _dragging or absf(_along(at - _down)) > _DRAG
		if _dragging:
			# By equal parts of the screen, because the slices move under the finger.
			_choose(_row[clampi(floori((_along(at) - _start()) / _length() * _row.size()), 0, _row.size() - 1)])


func _position_across_slices(at: Vector2) -> float:
	var across := at.x / _root.size.x if _portrait() else at.y / _root.size.y
	return _along(at) - _slant() * (0.5 - across)


## The entry whose slice is at [param at] on the screen.
func entry_at(at: Vector2) -> Entry:
	var point := _position_across_slices(at)
	for i in _row.size():
		if point < _edge(i + 1):
			return _row[i]
	return _row[-1]


func _choose(which: Entry) -> void:
	if which == entry:
		return
	entry = which
	Sounds.move()
	_slices[entry].flash = 0.32

#endregion


#region Layout

## In portrait the slices run down the screen under a short masthead.
func _portrait() -> bool:
	return _root.size.y > _root.size.x


func _along(point: Vector2) -> float:
	return point.y if _portrait() else point.x


func _start() -> float:
	return _safe.position.y + 122.0 if _portrait() else 0.0


func _length() -> float:
	return maxf(1.0, _along(_root.size) - _start())


## Difference between the ends of each sloping edge.
func _slant() -> float:
	if _portrait():
		return minf(_root.size.x * 0.06, 42.0)
	return minf(_root.size.y * Look.LEAN, _root.size.x * 0.13)


## Width of place [param i] in the row while it isn't chosen: the outer two lose a corner to the
## edge of the screen, so they get a little more.
func _narrow(i: int) -> float:
	if _portrait():
		var bottom := _root.size.y - _safe.position.y - _safe.size.y
		return _length() * 0.7 / _row.size() + (bottom + _slant() * 0.5 + _BLEED if i == _row.size() - 1 else 0.0)
	var width := clampf(_root.size.x * 0.7, 840.0, 1290.0) / _row.size()
	if i == 0:
		return width + _slant() * 0.8
	return width + _slant() * 0.45 if i == _row.size() - 1 else width


func _wide() -> float:
	var width := _length() + (_slant() * 0.5 + _BLEED) * (1.0 if _portrait() else 2.0)
	for i in _row.size():
		if _row[i] != entry:
			width -= _narrow(i)
	return width


## Moves every slice toward its width and light, or puts it there [param now].
func _rest(now: bool, delta: float = 0.0) -> void:
	var t := 1.0 if now else 1.0 - exp(-delta * 13.0)
	for i in _row.size():
		_widths[i] = lerpf(_widths[i], _wide() if _row[i] == entry else _narrow(i), t)
	for i in _slices.size():
		_slices[i].lit = lerpf(_slices[i].lit, 1.0 if i == entry else 0.0, t)
		if absf(_slices[i].lit - (1.0 if i == entry else 0.0)) < 0.002:
			_slices[i].lit = 1.0 if i == entry else 0.0
		_slices[i].flash = 0.0 if now else maxf(_slices[i].flash - delta * 1.1, 0.0)


## Where place [param i] in the row begins, at half the height of the screen.
func _edge(i: int) -> float:
	var total := 0.0
	var before := 0.0
	for j in _row.size():
		total += _widths[j]
		if j < i:
			before += _widths[j]
	var slant := _slant()
	var least := -slant * 0.5 - _BLEED
	var most := _along(_root.size) + slant * 0.5 + _BLEED
	var at := lerpf(_start() if _portrait() else least, most, before / maxf(total, 1.0))
	var out := least if i <= _row.find(entry) else most
	return lerpf(at, out, _opened)


func _lay_out() -> void:
	var slant := _slant()
	var portrait := _portrait()
	_logo.position = Vector2(20.0, 10.0) if portrait else _LOGO_AT.position
	_logo.size = Vector2(232.0, 83.0) if portrait else _LOGO_AT.size
	_hint.visible = not portrait
	_logo.visible = _row == _MAIN
	_bar.visible = not _logo.visible
	_back.custom_minimum_size.y = 72.0 if portrait else 54.0
	var chosen_width := _wide() - (slant * 0.5 if entry == _row[0] or entry == _row[-1] else 0.0)
	var name_scale := 1.0
	if not portrait:
		for i in _row:
			name_scale = minf(name_scale, _slices[i].fit_name(_narrow(1), _root.size.y))
	for slice in _slices:
		slice.visible = false
	if _row == _FIGHTS:
		_slices[Entry.FIGHT].place(-slant * 0.5 - _BLEED, _along(_root.size) + slant * 0.5 + _BLEED, _root.size, slant, 1.0, chosen_width, _time)
	for i in _row.size():
		var slice := _slices[_row[i]]
		slice.name_scale = name_scale
		slice.place(_edge(i), _edge(i + 1), _root.size, slant, _opened if _row[i] == entry else 0.0, chosen_width, _time)
		# They fall into place one after another, from above and below, along their own lean.
		var t := clampf((_entered - i * 0.055) / (_ENTRANCE - 0.055 * _row.size()), 0.0, 1.0)
		var away := pow(1.0 - t, 3.0) * (-1.0 if i % 2 == 0 else 1.0)
		slice.position += (Vector2(_root.size.x, -slant) if portrait else Vector2(-slant, _root.size.y)) * away
	_logo.modulate.a = clampf(1.0 - _opened * 2.0, 0.0, 1.0) * clampf(_entered / _ENTRANCE * 3.0 - 1.6, 0.0, 1.0)
	_bar.modulate.a = _logo.modulate.a
	_hint.modulate.a = _logo.modulate.a
	if _fullscreen:
		_fullscreen.custom_minimum_size.y = 70.0 if portrait else 54.0
		_fullscreen.modulate.a = _logo.modulate.a
		_fullscreen.visible = _opened < 0.5

#endregion


func _refresh_hint() -> void:
	match GameInput.device:
		GameInput.Device.GAMEPAD:
			_hint.text = _KEYS_HINT % ["A", "B"]
		GameInput.Device.KEYBOARD_MOUSE:
			_hint.text = _KEYS_HINT % ["Enter", "Esc"]
		_:
			_hint.text = ""


func _picture(stage: String) -> Texture2D:
	for data in _match.stages:
		if data.display_name.contains(stage):
			return data.picture
	return _match.stages[0].picture


func _animal(species: String) -> Texture2D:
	for data in _match.roster:
		if data.species == species:
			return data.hero
	return _match.roster[0].hero
