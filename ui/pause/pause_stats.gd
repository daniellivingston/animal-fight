extends VBoxContainer
## A comparison for the current matchup, built only when requested.

var back: Button


func _init(first: FighterData, second: FighterData, leave: Callable) -> void:
	add_theme_constant_override(&"separation", 0)
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override(&"separation", 22)
	add_child(bar)
	back = Look.back_button(leave)
	back.custom_minimum_size.y = 70
	bar.add_child(back)
	bar.add_child(Look.title("Fighter stats", 44))
	bar.add_child(Look.gap())
	bar.add_child(Look.title("Ultimate units", 22, Look.SAND))
	add_spacer(false).custom_minimum_size.y = 14
	_add_row("", first.display_name, second.display_name, true)
	for row in _stat_rows():
		var getter: Callable = row[1]
		_add_row(row[0], getter.call(first.stats), getter.call(second.stats))


func _add_row(stat: String, left: String, right: String, header: bool = false) -> void:
	var panel := PanelContainer.new()
	var ground := Color(0.27, 0.20, 0.15) if get_child_count() % 2 else Color(0.21, 0.155, 0.12)
	panel.add_theme_stylebox_override(&"panel", Look.box(Look.INK if header else ground, 6))
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.custom_minimum_size.y = 52 if header else 35
	add_child(panel)
	var row := HBoxContainer.new()
	panel.add_child(row)
	for i in 3:
		var label := Look.title([stat, left, right][i], 24, Look.SAND if i == 0 else Look.CREAM)
		if header and i > 0:
			label.add_theme_color_override(&"font_color", Look.PLAYERS[i - 1])
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.size_flags_stretch_ratio = 1.2 if i == 0 else 1.0
		row.add_child(label)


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
