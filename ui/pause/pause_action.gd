extends SlantButton
## The pause actions carry a small mark beside their name.

enum Icon { PLAY, RESTART, OPTIONS, STATS, QUIT }

var _icon: Icon


func _init(title: String, icon_id: Icon, action: Callable) -> void:
	_icon = icon_id
	var primary := icon_id == Icon.PLAY
	super(Sign.NONE, action, primary, 36 if primary else 30)
	text = title
	alignment = HORIZONTAL_ALIGNMENT_LEFT
	custom_minimum_size.y = 90.0 if primary else 76.0
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	for state: StringName in [&"normal", &"hover", &"pressed", &"focus"]:
		get_theme_stylebox(state).content_margin_left = 92.0


func _draw() -> void:
	draw_set_transform(Vector2(51.0, size.y * 0.5 - 3.0))
	var ink := Look.AMBER
	match _icon:
		Icon.PLAY:
			draw_colored_polygon(PackedVector2Array([Vector2(-10, -15), Vector2(15, 0), Vector2(-10, 15)]), Look.INK)
		Icon.RESTART:
			draw_arc(Vector2.ZERO, 12, -PI * 0.6, PI, 32, ink, 4, true)
			draw_polyline(PackedVector2Array([Vector2(-18, 6), Vector2(-12, -2), Vector2(-4, 5)]), ink, 4, true)
		Icon.OPTIONS:
			for i in 3:
				var y := (i - 1) * 10
				draw_line(Vector2(-14, y), Vector2(14, y), ink, 3, true)
				draw_circle(Vector2(6 if i == 1 else -6, y), 4, ink, true, -1, true)
		Icon.STATS:
			for i in 3:
				draw_rect(Rect2(i * 10 - 13, 1 - i * 8, 6, 12 + i * 8), ink)
		Icon.QUIT:
			draw_polyline(PackedVector2Array([Vector2(4, 14), Vector2(-12, 14), Vector2(-12, -14), Vector2(4, -14)]), Look.ALERT, 4)
			draw_line(Vector2(-4, 0), Vector2(15, 0), Look.ALERT, 4)
			draw_polyline(PackedVector2Array([Vector2(7, -8), Vector2(15, 0), Vector2(7, 8)]), Look.ALERT, 4, true)
	draw_set_transform(Vector2.ZERO)
