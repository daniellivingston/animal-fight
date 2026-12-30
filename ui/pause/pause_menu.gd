class_name PauseMenu
extends CanvasLayer
## The pause menu: go on, start over or back to the select screen, change the
## controls and the debug views, and compare the two fighters' stats. In training,
## also what player 2 does. Settings of player 2 are saved.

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
const _TAP_JUMP_OPTIONS: Array[String] = ["Auto (off on keyboard)", "On", "Off"]

var _match: Match
var _control_select := OptionButton.new()
var _level := Stepper.new(150.0)
var _di_select := OptionButton.new()
var _tap_jump_select := OptionButton.new()
## The rows that only training shows, and those among them for some behaviours only.
var _training_rows: Array[Control] = []
var _level_row: Array[Control] = []
var _di_row: Array[Control] = []
var _hitboxes_toggle := Look.toggle()
var _info_toggle := Look.toggle()
var _ai_debug_toggle := Look.toggle()
var _columns := BoxContainer.new()
var _buttons := GridContainer.new()
var _stats_grid := GridContainer.new()
var _resume_button: Button


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 30
	visible = false
	_build()


func setup(match_node: Match) -> void:
	_match = match_node


func open() -> void:
	if visible:
		return
	_refresh_slots()
	_tap_jump_select.select(int(GameInput.tap_jump))
	_hitboxes_toggle.button_pressed = DebugSettings.show_hitboxes
	_info_toggle.button_pressed = DebugSettings.show_training_info
	_ai_debug_toggle.button_pressed = DebugSettings.show_ai_debug
	_refresh_stats()
	visible = true
	_match.refresh_menus()
	wake()


## Takes the focus, when it opens or a page above it has closed.
func wake() -> void:
	_tap_jump_select.select(int(GameInput.tap_jump))
	_resume_button.grab_focus.call_deferred()


func close() -> void:
	visible = false
	_match.refresh_menus()


func _unhandled_input(event: InputEvent) -> void:
	if visible and not _match.is_above_pause_menu() and (event.is_action_pressed(InputActions.PAUSE) or event.is_action_pressed(&"ui_cancel")):
		Sounds.back()
		close()
		get_viewport().set_input_as_handled()


func _build() -> void:
	var panel := MenuPanel.add_to(self)
	_columns.add_theme_constant_override(&"separation", 32)
	panel.add_child(_columns)

	var settings := VBoxContainer.new()
	settings.add_theme_constant_override(&"separation", 10)
	_columns.add_child(settings)
	settings.add_child(Look.title("Paused", 44))

	_buttons.add_theme_constant_override(&"h_separation", 10)
	_buttons.add_theme_constant_override(&"v_separation", 10)
	settings.add_child(_buttons)
	_resume_button = Look.button("Resume", close, true)
	_buttons.add_child(_resume_button)
	_buttons.add_child(Look.button("Restart", func() -> void:
		_match.reset()
		close()))
	_buttons.add_child(Look.button("Options", func() -> void: _match.open_page(OptionsScreen.new())))
	_buttons.add_child(Look.button("Quit", func() -> void: _match.open_select()))
	if OS.has_feature("web") or OS.has_feature("mobile"):
		_buttons.add_child(Look.button("Fullscreen", Match.toggle_fullscreen))

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override(&"h_separation", 18)
	grid.add_theme_constant_override(&"v_separation", 8)
	settings.add_child(grid)
	var options: Array[String] = []
	for option in _CONTROL_OPTIONS:
		options.append(option[0])
	_training_rows = _add_row(grid, "Player 2", _control_select, options)
	_level_row = _add_row(grid, "CPU level", _level)
	_di_row = _add_row(grid, "Dummy DI", _di_select, _DI_OPTIONS)
	_add_row(grid, "Tap jump", _tap_jump_select, _TAP_JUMP_OPTIONS)
	_add_row(grid, "Hitboxes (F1)", _hitboxes_toggle)
	_add_row(grid, "Training info (F2)", _info_toggle)
	_add_row(grid, "AI debug (F3)", _ai_debug_toggle)

	_control_select.item_selected.connect(_on_control_selected)
	_level.stepped.connect(_on_level_step)
	_di_select.item_selected.connect(func(index: int) -> void:
		_match.slots[1].dummy_di = index as AiDi.Mode
		_apply_slots())
	_tap_jump_select.item_selected.connect(func(index: int) -> void:
		GameInput.tap_jump = index as GameInput.TapJump
		_match.save_settings())
	_hitboxes_toggle.toggled.connect(func(on: bool) -> void: DebugSettings.show_hitboxes = on)
	_info_toggle.toggled.connect(func(on: bool) -> void: DebugSettings.show_training_info = on)
	_ai_debug_toggle.toggled.connect(func(on: bool) -> void:
		DebugSettings.show_ai_debug = on
		if on:
			DebugSettings.show_training_info = true
			_info_toggle.button_pressed = true)

	var stats_column := VBoxContainer.new()
	_columns.add_child(stats_column)
	stats_column.add_child(Look.title("Stats (Ultimate units)", 24, Look.AMBER))
	_stats_grid.columns = 3
	_stats_grid.add_theme_constant_override(&"h_separation", 20)
	stats_column.add_child(_stats_grid)
	get_viewport().size_changed.connect(_layout)
	_layout()


func _layout() -> void:
	var screen := get_viewport().get_visible_rect().size
	var portrait := screen.y > screen.x
	_columns.vertical = portrait
	_buttons.columns = 2 if portrait else _buttons.get_child_count()
	for child in _buttons.get_children():
		var button := child as Button
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.custom_minimum_size.y = 72.0 if portrait else (60.0 if button == _resume_button else 54.0)
	for control: Control in [_level, _control_select, _di_select, _tap_jump_select, _hitboxes_toggle, _info_toggle, _ai_debug_toggle]:
		control.custom_minimum_size.y = 62.0 if portrait else 48.0


## Returns the row's label and control.
func _add_row(grid: GridContainer, text: String, control: Control, options: Array[String] = []) -> Array[Control]:
	var label := Label.new()
	label.text = text
	grid.add_child(label)
	var select := control as OptionButton
	if select:
		for option in options:
			select.add_item(option)
	control.custom_minimum_size = Vector2(240.0, 48.0)
	grid.add_child(control)
	return [label, control]


func _on_control_selected(index: int) -> void:
	var option: Array = _CONTROL_OPTIONS[index]
	_match.slots[1].kind = option[1]
	_match.slots[1].cpu_mode = option[2]
	_apply_slots()


func _on_level_step(step: int) -> void:
	_match.slots[1].step_level(step)
	_apply_slots()


func _apply_slots() -> void:
	_match.apply_controllers()
	_match.save_settings()
	_refresh_slots()


func _refresh_slots() -> void:
	var player := _match.slots[1]
	for i in _CONTROL_OPTIONS.size():
		if _CONTROL_OPTIONS[i][1] == player.kind and (player.kind == PlayerSlot.Kind.HUMAN or _CONTROL_OPTIONS[i][2] == player.cpu_mode):
			_control_select.select(i)
	_level.show_value("Level %d" % player.cpu_level, PlayerSlot.level_color(player.cpu_level).lightened(0.45))
	_di_select.select(int(player.dummy_di))
	# DI is a setting of the training dummy modes only.
	var dummy := player.is_cpu() and player.cpu_mode in [CpuController.Mode.STAND, CpuController.Mode.SHIELD, CpuController.Mode.JUMP]
	for control in _training_rows:
		control.visible = _match.training
	for control in _level_row:
		control.visible = _match.training and player.is_cpu() and not dummy
	for control in _di_row:
		control.visible = _match.training and dummy


func _refresh_stats() -> void:
	for child in _stats_grid.get_children():
		child.queue_free()
	var a := _match.roster[_match.slots[0].character]
	var b := _match.roster[_match.slots[1].character]
	_add_stat_row("", a.display_name, b.display_name, true)
	for row in _stat_rows():
		var getter: Callable = row[1]
		_add_stat_row(row[0], getter.call(a.stats), getter.call(b.stats))


func _add_stat_row(stat: String, left: String, right: String, header: bool = false) -> void:
	for text: String in [stat, left, right]:
		var label := Label.new()
		label.text = text
		label.add_theme_font_size_override(&"font_size", 20 if header else 17)
		if text != stat:
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			if header:
				label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				label.custom_minimum_size.x = 136.0
				label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_stats_grid.add_child(label)


func _stat_rows() -> Array:
	return [
		["Weight", func(s: FighterStats) -> String: return "%.0f" % s.weight],
		["Walk speed", func(s: FighterStats) -> String: return "%.3f" % s.walk_speed],
		["Initial dash", func(s: FighterStats) -> String: return "%.3f" % s.initial_dash_speed],
		["Dash frames", func(s: FighterStats) -> String: return "%d" % s.dash_frames],
		["Run speed", func(s: FighterStats) -> String: return "%.3f" % s.run_speed],
		["Traction", func(s: FighterStats) -> String: return "%.3f" % s.traction],
		["Full / short hop", func(s: FighterStats) -> String: return "%.1f / %.1f" % [s.full_hop_height, s.short_hop_height]],
		["Air jump × count", func(s: FighterStats) -> String: return "%.1f × %d" % [s.air_jump_height, s.jump_count - 1]],
		["Air speed", func(s: FighterStats) -> String: return "%.3f" % s.air_speed],
		["Air accel (max)", func(s: FighterStats) -> String: return "%.3f" % s.air_acceleration(1.0)],
		["Air friction", func(s: FighterStats) -> String: return "%.4f" % s.air_friction],
		["Gravity", func(s: FighterStats) -> String: return "%.3f" % s.gravity],
		["Fall / fast fall", func(s: FighterStats) -> String: return "%.2f / %.2f" % [s.fall_speed, s.fast_fall_speed()]],
		["Landing (hard)", func(s: FighterStats) -> String: return "%d f" % s.hard_landing_frames],
		["Size (h × r)", func(s: FighterStats) -> String: return "%.0f × %.1f" % [s.height, s.radius]],
	]
