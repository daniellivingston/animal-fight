class_name PauseMenu
extends CanvasLayer
## Offline match actions, a matchup preview and the training partner controls.

## What player 2 can be in training: label, slot kind, CPU mode.
const _CONTROL_OPTIONS: Array[Array] = [
	["Human", PlayerSlot.Kind.HUMAN, CpuController.Mode.FIGHT],
	["CPU", PlayerSlot.Kind.CPU, CpuController.Mode.FIGHT],
	["Dummy: stand", PlayerSlot.Kind.CPU, CpuController.Mode.STAND],
	["Dummy: shield", PlayerSlot.Kind.CPU, CpuController.Mode.SHIELD],
	["Dummy: jump", PlayerSlot.Kind.CPU, CpuController.Mode.JUMP],
	["CPU: walk", PlayerSlot.Kind.CPU, CpuController.Mode.WALK],
	["CPU: run away", PlayerSlot.Kind.CPU, CpuController.Mode.EVADE],
]
const _DI_OPTIONS: Array[String] = ["None", "Survival DI", "Combo DI"]
## Longer names are written smaller, so that they stay clear of the animals.
const _NAME_WIDTH := 250.0

const Action := preload("res://ui/pause/pause_action.gd")
const Stats := preload("res://ui/pause/pause_stats.gd")

var _match: Match
var _safe := SafeArea.new()
var _home := BoxContainer.new()
var _actions := VBoxContainer.new()
var _matchup := VBoxContainer.new()
var _stage := Look.title("", 24, Look.SAND, 6)
var _pictures: Array[TextureRect] = []
var _tags: Array[Label] = []
var _names: Array[Label] = []
var _quit: Button
var _resume_button: Button
var _stats_button: Button
var _stats: Stats
var _control_select := OptionRow.new("Player 2", "")
var _level := OptionRow.new("CPU level", "")
var _di_select := OptionRow.new("Dummy DI", "")
var _input_device := MenuInput.new(1)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 30
	visible = false
	var shade := ColorRect.new()
	shade.color = Color(Look.INK, 0.82)
	add_child(Look.fill(shade))
	shade.add_child(_safe)
	_safe.add_child(_home)
	_build_actions()
	_build_matchup()
	_safe.resized.connect(_fit)
	_home.minimum_size_changed.connect(_fit)


func setup(match_node: Match) -> void:
	_match = match_node


func open() -> void:
	if visible:
		return
	_quit.text = "Back to map" if _match.setup.stop else "Quit"
	_stage.text = _match.stages[_match.setup.stage_index].display_name
	for i in 2:
		var fighter := _match.roster[_match.setup.slots[i].character]
		_pictures[i].texture = fighter.hero
		_pictures[i].flip_h = i == 1 and fighter.hero_mirrors
		_names[i].text = fighter.display_name
		_names[i].add_theme_font_size_override(&"font_size", mini(40, floori(40.0 * _NAME_WIDTH / Look.FONT.get_string_size(fighter.display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 40).x)))
	visible = true
	_match.refresh_menus()
	wake()
	_home.modulate.a = 0.0
	create_tween().tween_property(_home, ^"modulate:a", 1.0, 0.14)


## Takes the focus, when it opens or a page above it has closed.
func wake() -> void:
	_home.show()
	_refresh()
	_fit()
	_focus(_resume_button)


func _focus(button: Button) -> void:
	_input_device.reset(true)
	if GameInput.device == GameInput.Device.TOUCH:
		get_viewport().gui_release_focus()
	else:
		button.grab_focus.call_deferred()


func close() -> void:
	visible = false
	if _stats:
		_hide_stats()
	_match.refresh_menus()


func _show_stats() -> void:
	_stats = Stats.new(_match.roster[_match.setup.slots[0].character], _match.roster[_match.setup.slots[1].character], _hide_stats)
	_home.hide()
	_safe.add_child(_stats)
	_stats.minimum_size_changed.connect(_fit)
	_fit()
	_focus(_stats.back)


func _hide_stats() -> void:
	_stats.hide()
	_stats.queue_free()
	_stats = null
	_home.show()
	_fit()
	if visible:
		_focus(_stats_button)


## The project's expanding canvas can be thousands of units high on a phone.
## Lay out first, then scale the whole menu (including its hit targets) to the safe area.
func _fit() -> void:
	if not visible or _safe.size.x <= 0 or _safe.size.y <= 0:
		return
	var stacked := _safe.is_portrait()
	if _home.vertical != stacked or not _home.has_theme_constant_override(&"separation"):
		_home.vertical = stacked
		_home.add_theme_constant_override(&"separation", 26 if stacked else 50)
	var page: Container = _stats if _stats else _home
	var extent := page.get_combined_minimum_size()
	if _stats:
		extent.x = maxf(extent.x, 620 if stacked else 890)
		if stacked:
			extent.y = 990
	if extent.x <= 0 or extent.y <= 0:
		return
	var zoom := minf(_safe.size.x * 0.91 / extent.x, _safe.size.y * 0.9 / extent.y)
	page.oversampling_with_scale = CanvasItem.OVERSAMPLING_WITH_SCALE_ENABLED
	page.size = extent
	page.scale = Vector2.ONE * zoom
	page.position = (_safe.size - extent * zoom) * 0.5


func _build_actions() -> void:
	_actions.custom_minimum_size.x = 400
	_actions.add_theme_constant_override(&"separation", 12)
	_home.add_child(_actions)
	var heading := HBoxContainer.new()
	heading.add_theme_constant_override(&"separation", 16)
	_actions.add_child(heading)
	var bars := Control.new()
	bars.custom_minimum_size = Vector2(48, 48)
	bars.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bars.draw.connect(func() -> void:
		for x in [8, 30]:
			bars.draw_style_box(Look.slanted(Look.AMBER, 3), Rect2(x, 0, 14, 48)))
	heading.add_child(bars)
	heading.add_child(Look.title("Paused", 68, Look.CREAM, 10))
	_actions.add_child(_stage)
	_resume_button = Action.new("Resume", Action.Icon.PLAY, close)
	_actions.add_child(_resume_button)
	_actions.add_child(Action.new("Restart", Action.Icon.RESTART, func() -> void:
		_match.reset()
		close()))
	_actions.add_child(Action.new("Options", Action.Icon.OPTIONS, func() -> void:
		_home.hide()
		_match.open_page(OptionsScreen.new())))
	_stats_button = Action.new("Fighter stats", Action.Icon.STATS, _show_stats)
	_actions.add_child(_stats_button)
	_quit = Action.new("Quit", Action.Icon.QUIT, func() -> void:
		if _match.setup.stop:
			_match.open_journey()
		else:
			_match.open_select())
	_actions.add_child(_quit)


func _build_matchup() -> void:
	_matchup.custom_minimum_size.x = 596
	_matchup.add_theme_constant_override(&"separation", 12)
	_home.add_child(_matchup)
	var banner := Control.new()
	banner.custom_minimum_size.y = 384
	banner.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_matchup.add_child(banner)
	for i in 2:
		var card := TilePicture.new(null, Look.PLAYERS[i], 19)
		card.lean = Look.LEAN
		card.anchor_right = 1
		card.anchor_top = i * 0.5
		card.anchor_bottom = (i + 1) * 0.5
		card.offset_top = 15
		card.offset_bottom = -15
		banner.add_child(card)

		var hero := TextureRect.new()
		hero.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		hero.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		hero.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		hero.anchor_left = 0.49 * i
		hero.anchor_right = hero.anchor_left + 0.51
		hero.anchor_bottom = 1
		hero.offset_top = -24
		hero.offset_bottom = 12
		card.add_child(hero)
		_pictures.append(hero)

		var words := VBoxContainer.new()
		words.alignment = BoxContainer.ALIGNMENT_CENTER
		words.anchor_left = 0.48 if i == 0 else 0.08
		words.anchor_right = words.anchor_left + 0.44
		words.anchor_bottom = 1
		card.add_child(words)
		var tag := Look.title("", 25, Look.AMBER, 8)
		var label := Look.title("", 40, Look.CREAM, 10)
		for line in [tag, label]:
			line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			words.add_child(line)
		_tags.append(tag)
		_names.append(label)
	var vs := Look.title("VS", 66, Look.AMBER, 16)
	banner.add_child(vs)
	vs.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	for option: OptionRow in [_control_select, _level, _di_select]:
		option.custom_minimum_size.y = 68
		_matchup.add_child(option)
	_control_select.stepped.connect(_step_player)
	_level.add_step_buttons()
	_level.stepped.connect(func(by: int) -> void:
		_match.setup.slots[1].step_level(by)
		_apply_slots())
	_di_select.stepped.connect(func(by: int) -> void:
		_match.setup.slots[1].dummy_di = posmod(_match.setup.slots[1].dummy_di + by, _DI_OPTIONS.size()) as AiDi.Mode
		_apply_slots())


func _player_index() -> int:
	var player := _match.setup.slots[1]
	for i in _CONTROL_OPTIONS.size():
		if _CONTROL_OPTIONS[i][1] == player.kind and (not player.is_cpu() or _CONTROL_OPTIONS[i][2] == player.cpu_mode):
			return i
	return 0


func _step_player(by: int) -> void:
	var option: Array = _CONTROL_OPTIONS[posmod(_player_index() + by, _CONTROL_OPTIONS.size())]
	_match.setup.slots[1].kind = option[1]
	_match.setup.slots[1].cpu_mode = option[2]
	_apply_slots()


func _apply_slots() -> void:
	_match.apply_controllers()
	_match.save_settings()
	_refresh()


func _refresh() -> void:
	var player := _match.setup.slots[1]
	var dummy := player.is_cpu() and player.cpu_mode in [CpuController.Mode.STAND, CpuController.Mode.SHIELD, CpuController.Mode.JUMP]
	_control_select.visible = _match.setup.training
	_level.visible = _match.setup.training and player.is_cpu() and not dummy
	_di_select.visible = _match.setup.training and dummy
	_control_select.show_value(_CONTROL_OPTIONS[_player_index()][0])
	_level.show_value("Level %d" % player.cpu_level)
	_di_select.show_value(_DI_OPTIONS[player.dummy_di])
	for i in 2:
		var tag := _match.setup.slots[i].label(_match.setup.training)
		_tags[i].text = tag if tag else "P%d" % (i + 1)


func _process(delta: float) -> void:
	if not visible or _match.is_above_pause_menu() or _stats:
		return
	var direction := _input_device.poll(delta)
	if direction == Vector2i.ZERO:
		return
	var focused := get_viewport().gui_get_focus_owner()
	if not focused:
		_resume_button.grab_focus()
	elif direction.x and focused is OptionRow:
		Sounds.move()
		focused.stepped.emit(direction.x)
	elif direction.x > 0 and not _home.vertical and _match.setup.training:
		_control_select.grab_focus()
	elif direction.y:
		# Both columns form a single loop, leaving left/right for changing values.
		var buttons: Array[Button] = []
		for column in [_actions, _matchup]:
			for child in column.get_children():
				if child is Button and child.visible:
					buttons.append(child)
		buttons[posmod(buttons.find(focused) + direction.y, buttons.size())].grab_focus()


func _input(event: InputEvent) -> void:
	if not visible or _match.is_above_pause_menu():
		return
	if event.is_action_pressed(InputActions.PAUSE) or _input_device.press(event) == MenuInput.Press.BACK:
		get_viewport().set_input_as_handled()
		Sounds.back()
		if _stats:
			_hide_stats()
		else:
			close()
		return
	if MenuInput.is_control(event):
		get_viewport().set_input_as_handled()
		if _input_device.press(event) == MenuInput.Press.CHOOSE:
			var focused := get_viewport().gui_get_focus_owner() as Button
			if focused and focused.is_visible_in_tree():
				focused.pressed.emit()
			else:
				_focus(_stats.back if _stats else _resume_button)
