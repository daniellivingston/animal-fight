class_name MatchClock
extends Label
## The time left, at the top of the screen. The last ten seconds stand out.

const _LAST := 10 * Units.FRAMES_PER_SECOND

var simulation: FightSimulation


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_font_override(&"font", Look.FONT)
	add_theme_font_size_override(&"font_size", 46)
	add_theme_color_override(&"font_outline_color", Look.INK)
	add_theme_constant_override(&"outline_size", 14)
	horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _process(_delta: float) -> void:
	var left := simulation.time_left() if simulation else -1
	visible = left >= 0 and not simulation.sudden_death
	if not visible:
		return
	# Rounded up, so it shows 0:00 only when time is up.
	var seconds := ceili(float(left) / Units.FRAMES_PER_SECOND)
	text = "%d:%02d" % [seconds / 60, seconds % 60]
	var urgent := left < _LAST and left > 0
	add_theme_color_override(&"font_color", Look.ALERT if urgent else Look.CREAM)
	pivot_offset = size * 0.5
	scale = Vector2.ONE * (1.0 + 0.35 * float(left % Units.FRAMES_PER_SECOND) / Units.FRAMES_PER_SECOND if urgent else 1.0)
