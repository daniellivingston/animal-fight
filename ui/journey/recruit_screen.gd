class_name RecruitScreen
extends CanvasLayer
## A new teammate, after the results of a first win in the campaign: a crate falls into
## the dark, something in it wants out, and with the first beat of the victory music it
## does. Everything is there after [constant LENGTH] seconds. Any button skips to that.
##
## [Match] makes one for every teammate and frees it when it's left.

signal next_pressed
signal map_pressed

## The first beat of the music, in seconds from the start.
const BURST := 1.72
const LENGTH := BURST + 3.0 * _BEAT

const _BEAT := 60.0 / Sounds.VICTORY_TEMPO
const _BACKDROP := preload("res://ui/journey/recruit_backdrop.gdshader")
const _SPLINTERS: Array[StringName] = [&"plank_a", &"plank_b"]
const _PUFFS: Array[StringName] = [&"puff_a", &"puff_b"]
## In the dark, and in the light.
const _DUST: Array[Color] = [Color(0.5, 0.4, 0.32), Color(0.86, 0.79, 0.68)]
## How far the colour has to tear to fill any screen, in its heights.
const _EVERYWHERE := 3.2

var _match: Match
var _data: FighterData
var _root := Control.new()
var _backdrop := ColorRect.new()
## Everything that shakes.
var _sheet := Control.new()
var _area := SafeArea.new()
var _animal := LivingAnimal.new()
var _crate := RecruitCrate.new()
var _flash := ColorRect.new()
var _name := SlamWord.new(112)
var _joined := SlamWord.new(42, Look.AMBER)
var _team := Look.title("", 26, Look.CREAM, 9)
var _buttons := HBoxContainer.new()
var _next: Button
var _map: Button
var _input_device := MenuInput.new(1)
var _awake := false
## What happens when: seconds, and what to do.
var _cues: Array[Array] = []
var _time := 0.0
var _reach := 0.0
var _turn := 0.0
var _shake := 0.0
var _burst := false
var _playing := true
var _skipped := false
var _bar := -1


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 8
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(Look.fill(_root))
	var paint := ShaderMaterial.new()
	paint.shader = _BACKDROP
	_backdrop.material = paint
	_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(Look.fill(_backdrop))
	_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(Look.fill(_sheet))
	_sheet.add_child(_area)
	_area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_animal.turned = 0.62
	_animal.is_dancer = true
	_animal.sharpen(2048)
	for part: Control in [_crate, _animal]:
		_area.add_child(part)
	_flash.color = Color(Look.CREAM, 0.0)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(Look.fill(_flash))
	_root.move_child(_flash, _sheet.get_index())
	_team.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for words: SlamWord in [_joined, _name]:
		words.centered = true
		_area.add_child(words)
	_area.add_child(_team)
	_next = Look.button("Next fight", func() -> void: next_pressed.emit(), true, 34)
	_map = Look.button("Map", func() -> void: map_pressed.emit())
	_buttons.add_theme_constant_override(&"separation", 12)
	for button: Button in [_map, _next]:
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_buttons.add_child(button)
	_next.size_flags_stretch_ratio = 2.2
	_area.add_child(_buttons)
	_area.resized.connect(_lay_out)
	_crate.landed.connect(_on_crate_landed)
	_animal.landed.connect(_on_animal_landed)
	_name.hit.connect(_on_hit.bind(12.0))
	_joined.hit.connect(func() -> void:
		_team.visible = true
		_on_hit(4.0))


## [param data] joins the team, which has [param team] of [param all] animals then.
## [param last]: there's no fight left.
func open(match_node: Match, data: FighterData, team: int, all: int, last: bool) -> void:
	_match = match_node
	_data = data
	(_backdrop.material as ShaderMaterial).set_shader_parameter(&"bright", data.color)
	_animal.show_animal(data)
	_animal.hide_away()
	_name.text = data.display_name
	_joined.text = "joined your team!"
	_team.text = "Team %d/%d" % [team, all]
	_next.text = "Continue" if last else "Next fight"
	_map.visible = not last
	for part: Control in [_name, _joined, _team, _buttons]:
		part.visible = false
	_cues = [
		[0.06, _crate.drop.bind(3.2)],
		[0.72, _rattle.bind(-1.0, 0.8, 0.35)],
		[1.06, _rattle.bind(1.0, 1.15, 0.65)],
		[1.36, _strain],
		[BURST, _break_open],
		[BURST + 1.5 * _BEAT - 0.15, func() -> void: _name.slam(0.0, Vector2(0.0, 220.0))],
		[BURST + 2.5 * _BEAT - 0.15, func() -> void: _joined.slam(0.0, Vector2(0.0, 90.0))],
		[LENGTH, _finish],
	]
	_lay_out()
	_paint()


## Whether the reveal is still going on.
func is_playing() -> bool:
	return _playing


## Skips to the end of the reveal.
func finish() -> void:
	if not _playing or _skipped:
		return
	_skipped = true
	if not _burst:
		_break_open()
	# The buttons wait until this press is over, or it would be theirs too.
	_cues = [[_time + 0.2, _finish]]
	_name.settle()
	_joined.settle()
	_team.visible = true


func _finish() -> void:
	_playing = false
	_buttons.visible = true
	_awake = false


func _process(delta: float) -> void:
	_time += delta
	while not _cues.is_empty() and _time >= _cues[0][0]:
		(_cues.pop_front()[1] as Callable).call()
	if _burst:
		_reach = minf(_reach + delta * (2.4 + _reach * 9.0), _EVERYWHERE)
		_turn += delta * 0.32
		var bar := floori(_animal.beat)
		if bar != _bar and bar >= 0:
			_bar = bar
			Confetti.rain(_animal, _data, Rect2(Vector2.ZERO, _area.size), 7)
	_flash.color.a = maxf(_flash.color.a - delta * 3.4, 0.0)
	_shake *= exp(-delta * 9.0)
	_sheet.position = (Vector2(sin(_time * 83.0), cos(_time * 67.0)) * _shake).round()
	_paint()
	_navigate(delta)


func _paint() -> void:
	var paint := _backdrop.material as ShaderMaterial
	var screen := _root.size.max(Vector2.ONE)
	paint.set_shader_parameter(&"aspect", screen.x / screen.y)
	paint.set_shader_parameter(&"at", (_crate.position + _crate.size * 0.5 + _area.position) / screen)
	paint.set_shader_parameter(&"glow", _crate.glow)
	paint.set_shader_parameter(&"reach", _reach)
	paint.set_shader_parameter(&"turn", _turn if _burst else _time * 0.5)
	paint.set_shader_parameter(&"pulse", pow(1.0 - fposmod(_animal.beat, 1.0), 2.0) if _burst and _animal.beat >= 0.0 else 0.0)


#region The reveal

func _rattle(side: float, force: float, glow: float) -> void:
	_crate.kick(side, force)
	_crate.glow = glow
	Sounds.play(&"hit_light", -5.0, 0.7)
	# From inside a crate, a voice is low and quiet.
	Sounds.call_of(_data, -10.0, 0.74)


func _strain() -> void:
	_crate.kick(-1.0, 0.6)
	Sounds.play(&"special", -4.0, 0.7)
	var tween := create_tween().set_parallel().set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.tween_property(_crate, ^"glow", 1.0, BURST - 1.36)
	tween.tween_property(_crate, ^"tremble", 1.0, BURST - 1.36)


func _break_open() -> void:
	_burst = true
	_crate.visible = false
	_flash.color.a = 0.85
	_jolt(18.0)
	Sounds.play(&"knockout")
	Sounds.music(Sounds.Track.VICTORY)
	_animal.leap()
	_scatter()


## The boards, the lid and the dust of the crate.
func _scatter() -> void:
	var unit := _animal.view().size.y / _area.size.y
	if unit <= 0.0:
		return
	var sprites := _animal.sprites()
	var middle := _animal.spot(_crate.position + _crate.size * 0.5)
	var wide := _crate.size.x * unit
	for k in 11:
		var out := Vector2.from_angle(randf_range(0.05, PI - 0.05))
		var plank := sprites.toss(_SPLINTERS.pick_random(), middle + Vector3(out.x * wide * 0.32, randf_range(-0.2, 0.3) * wide, randf_range(-0.4, 0.6) * wide),
				Vector3(out.x * randf_range(1.2, 2.8), out.y * randf_range(1.3, 3.0), 0.0) * wide, wide * randf_range(0.25, 0.5), randf_range(0.7, 1.05))
		plank.gravity = wide * 5.0
		plank.angle = randf_range(-0.8, 0.8)
		plank.spin = randf_range(-9.0, 9.0)
		plank.rise = 0.0
		plank.fall = 0.2
	var lid := sprites.toss(&"lid", middle + Vector3(0.0, wide * 0.3, wide * 0.5), Vector3(-0.9, 3.4, 0.0) * wide, wide, 1.1)
	lid.size.y *= 0.4
	lid.gravity = wide * 5.0
	lid.spin = 7.0
	lid.rise = 0.0
	_puff(12, wide, wide * 1.5)
	Confetti.burst(_animal, _data, Rect2(Vector2.ZERO, _area.size), 34)


## Dust along the ground, to both sides.
func _puff(many: int, wide: float, speed: float) -> void:
	var ground := _animal.spot(_crate.position + Vector2(_crate.size.x * 0.5, _crate.size.y))
	for k in many:
		var side := -1.0 if k % 2 == 0 else 1.0
		var puff := _animal.sprites().toss(_PUFFS.pick_random(), ground + Vector3(side * randf_range(0.2, 0.55) * wide, wide * 0.05, wide * randf_range(-0.2, 0.4)),
				Vector3(side * randf_range(0.5, 1.3), randf_range(0.05, 0.4), 0.0) * speed, wide * randf_range(0.16, 0.34), randf_range(0.4, 0.75), _DUST[int(_burst)])
		puff.drag = 4.0
		puff.angle = randf() * TAU
		puff.spin = -side * 2.0
		puff.fall = 0.7


func _on_crate_landed(force: float) -> void:
	var unit := _animal.view().size.y / _area.size.y
	if force >= 1.0:
		_jolt(11.0)
		_crate.glow = 0.12
		Sounds.play(&"slam")
	else:
		_jolt(3.0)
		Sounds.play(&"land")
	if unit > 0.0:
		_puff(10 if force >= 1.0 else 4, _crate.size.x * unit, _crate.size.x * unit * (1.0 if force >= 1.0 else 0.5))


func _on_animal_landed() -> void:
	_jolt(7.0)
	Sounds.play(&"land", 4.0)
	Sounds.call_of(_data)


func _on_hit(strength: float) -> void:
	_jolt(strength)
	Sounds.play(&"hit_heavy" if strength > 8.0 else &"hit_light", -5.0)


func _jolt(strength: float) -> void:
	if GameOptions.screen_shake:
		_shake = maxf(_shake, strength)

#endregion


#region What's next

func _navigate(delta: float) -> void:
	var awake := not _playing and not _match.is_menu_above()
	if awake and not _awake:
		_input_device.reset(true)
		if GameInput.device == GameInput.Device.TOUCH:
			get_viewport().gui_release_focus()
		else:
			_next.grab_focus()
	_awake = awake
	if not awake:
		return
	var direction := _input_device.poll(delta)
	if direction.x == 0:
		return
	var next := _map if direction.x < 0 and _map.visible else _next
	if not next.has_focus():
		next.grab_focus()


func _input(event: InputEvent) -> void:
	if _match.is_menu_above():
		return
	if _playing:
		if MenuInput.is_press(event):
			get_viewport().set_input_as_handled()
			finish()
		return
	if not MenuInput.is_control(event):
		return
	get_viewport().set_input_as_handled()
	if _input_device.press(event) == MenuInput.Press.CHOOSE:
		if _map.has_focus():
			_map.pressed.emit()
		elif _next.has_focus():
			_next.pressed.emit()
		else:
			_next.grab_focus()

#endregion


func _lay_out() -> void:
	var screen := _area.size
	if screen.x < 80.0 or not _data:
		return
	var portrait := _area.is_portrait()
	var place: Rect2
	_joined.points = 52 if portrait else 42
	if portrait:
		place = Rect2(screen.x * 0.07, screen.y * 0.17, screen.x * 0.86, screen.y * 0.42)
		_name.points = 150
		_name.size = Vector2(screen.x - 32.0, 150.0)
		_name.position = Vector2(16.0, screen.y * 0.625)
		_buttons.size = Vector2(screen.x - 40.0, 90.0)
		_buttons.position = Vector2(20.0, screen.y - 110.0)
	else:
		place = Rect2(screen.x * 0.24, screen.y * 0.12, screen.x * 0.52, screen.y * 0.475)
		_name.points = 112
		_name.size = Vector2(screen.x * 0.8, 122.0)
		_name.position = Vector2(screen.x * 0.1, screen.y - 288.0)
		_buttons.size = Vector2(560.0, 72.0)
		_buttons.position = Vector2((screen.x - 560.0) * 0.5, screen.y - 90.0)
	_joined.size = Vector2(_name.size.x, _joined.points * 1.14)
	_joined.position = Vector2(_name.position.x, _name.position.y + _name.size.y - 6.0)
	_team.size = Vector2(screen.x, 30.0)
	_team.position = Vector2(0.0, _joined.position.y + _joined.size.y - 4.0)
	var wide := minf(place.size.x * 0.85, place.size.y * 0.8 * RecruitCrate.SHAPE.aspect())
	_crate.size = Vector2(wide, wide / RecruitCrate.SHAPE.aspect())
	_crate.position = Vector2(place.get_center().x - wide * 0.5, place.end.y - _crate.size.y + place.size.y * 0.03)
	# Whatever flies about may fly anywhere.
	_animal.stand_in(place, Rect2(-_area.position, _root.size))
