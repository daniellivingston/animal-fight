class_name SlantButton
extends Button
## A large button that leans like everything in the logo, with a sign above its
## text. Its corners don't count as the button.

enum Sign { NONE, FORWARD, DICE }

const _DOTS: Array[Vector2] = [Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2.ZERO, Vector2(-0.5, 0.5), Vector2(0.5, 0.5)]

var _sign := Sign.NONE
var _color := Look.CREAM


func _init(p_sign: Sign, action: Callable, primary: bool = false, font_size: int = 22) -> void:
	_sign = p_sign
	_color = Look.INK if primary else Look.CREAM
	var ground := Look.AMBER if primary else Color(0.2, 0.15, 0.115)
	for state: StringName in [&"normal", &"hover", &"pressed", &"disabled", &"focus"]:
		add_theme_stylebox_override(state, _style(state, ground))
	for item: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_focus_color", &"font_hover_pressed_color"]:
		add_theme_color_override(item, _color)
	add_theme_font_size_override(&"font_size", font_size)
	pressed.connect(action)
	resized.connect(_fit)


func _has_point(point: Vector2) -> bool:
	return Look.is_in_slant(point, size)


## The box in the middle, which [member StyleBoxFlat.skew] then leans.
func _fit() -> void:
	var side := Look.LEAN * size.y * 0.5
	for state: StringName in [&"normal", &"hover", &"pressed", &"disabled", &"focus"]:
		var style := get_theme_stylebox(state) as StyleBoxFlat
		var grown := 6.0 if state == &"focus" else 0.0
		style.expand_margin_left = grown - side
		style.expand_margin_right = grown - side
		style.expand_margin_top = grown
		style.expand_margin_bottom = grown


func _style(state: StringName, ground: Color) -> StyleBoxFlat:
	var style := Look.slanted(ground, 12)
	match state:
		&"hover":
			style.bg_color = ground.lightened(0.14)
		&"pressed":
			style.bg_color = ground.darkened(0.12)
		&"disabled":
			style.bg_color.a = 0.45
		&"focus":
			style.draw_center = false
			style.set_corner_radius_all(16)
			style.set_border_width_all(5)
			style.border_color = Look.CREAM
	if state != &"focus":
		style.border_width_bottom = 3 if state == &"pressed" else 7
		style.border_color = style.bg_color.darkened(0.38)
	style.content_margin_top = 58.0 if _sign != Sign.NONE else 0.0
	# Where the text stands, the middle is further left.
	style.content_margin_right = Look.LEAN * style.content_margin_top
	return style


func _draw() -> void:
	var middle := Vector2(size.x * 0.5 + Look.LEAN * 24.0, size.y * 0.5 - 24.0)
	match _sign:
		Sign.FORWARD:
			for k in 2:
				var tip := middle + Vector2(4.0 + k * 22.0, 0.0)
				draw_polyline(PackedVector2Array([tip + Vector2(-14.0, -19.0), tip, tip + Vector2(-14.0, 19.0)]), Color(_color, 0.55 + 0.45 * k), 9.0, true)
		Sign.DICE:
			draw_set_transform(middle, 0.22)
			draw_style_box(Look.box(_color, 9), Rect2(-21.0, -21.0, 42.0, 42.0))
			for dot in _DOTS:
				draw_circle(dot * 21.0, 4.4, Look.INK, true, -1.0, true)
			draw_set_transform(Vector2.ZERO)
