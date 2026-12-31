class_name Look
## Colours, the display font and the few building blocks that all menus share,
## so they look like one painted set. Buttons get their look from the theme
## (ui/theme/main_theme.tres).

const FONT := preload("res://ui/theme/fonts/lilita_one.woff2")
const INK := Color(0.105, 0.08, 0.065)
const CREAM := Color(1.0, 0.945, 0.847)
const SAND := Color(0.88, 0.8, 0.67)
const AMBER := Color(1.0, 0.722, 0.22)
const ALERT := Color(1.0, 0.42, 0.3)
## Player 1 and player 2, wherever they have to be told apart.
const PLAYERS: Array[Color] = [Color(1.0, 0.4, 0.26), Color(0.2, 0.7, 0.88)]
## How far things lean to the right per unit of height: like the letters of the logo.
const LEAN := 0.2126


## Text in the display font. With an [param outline] it can stand on any picture.
static func title(text: String, size: int, color: Color = CREAM, outline: int = 0) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_override(&"font", FONT)
	label.add_theme_font_size_override(&"font_size", size)
	label.add_theme_color_override(&"font_color", color)
	if outline > 0:
		label.add_theme_color_override(&"font_outline_color", INK)
		label.add_theme_constant_override(&"outline_size", outline)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


## Text for reading, which wraps.
static func body(text: String, size: int = 18, color: Color = CREAM) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override(&"font_size", size)
	label.add_theme_color_override(&"font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


## The font for reading in italics, for Latin names.
static func italic() -> Font:
	var font := FontVariation.new()
	font.variation_transform = Transform2D(Vector2(1.0, LEAN), Vector2(0.0, 1.0), Vector2.ZERO)
	return font


## A button for thumbs. [param primary] is the one that goes on.
static func button(text: String, action: Callable, primary: bool = false, size: int = 24) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(56.0, 60.0 if primary else 54.0)
	button.add_theme_font_size_override(&"font_size", size)
	if primary:
		button.theme_type_variation = &"PrimaryButton"
	button.pressed.connect(action)
	return button


## A button that says whether something is on.
static func toggle() -> Button:
	var button := Button.new()
	button.toggle_mode = true
	button.text = "Off"
	button.toggled.connect(func(on: bool) -> void:
		button.text = "On" if on else "Off"
		button.theme_type_variation = &"PrimaryButton" if on else &"")
	return button


## A box with rounded corners.
static func box(color: Color, radius: int = 14, margin: float = 0.0) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(radius)
	style.set_content_margin_all(margin)
	style.anti_aliasing = true
	return style


## A box that leans like the logo. It leans around its middle, so its corners stick out at the sides.
static func slanted(color: Color, radius: int = 12, lean: float = LEAN) -> StyleBoxFlat:
	var style := box(color, radius)
	style.skew = Vector2(lean, 0.0)
	return style


## Whether [param point] is in a slanted shape that touches all sides of a control of [param size].
static func is_in_slant(point: Vector2, size: Vector2, lean: float = LEAN) -> bool:
	var left := lean * (size.y - point.y)
	return point.y >= 0.0 and point.y <= size.y and point.x >= left and point.x <= left + size.x - lean * size.y


## Draws a frame in a control of [param size] whose sides lean, [param grown] outside of it.
static func draw_slanted(on: Control, style: StyleBoxFlat, grown: float = 0.0) -> void:
	on.draw_style_box(style, Rect2(Vector2.ZERO, on.size).grow_individual(grown - style.skew.x * on.size.y * 0.5, grown, grown - style.skew.x * on.size.y * 0.5, grown))


## The button in the upper left corner that leads back, with an arrow.
static func back_button(action: Callable) -> Button:
	var button := button("Back", action)
	button.pressed.connect(Sounds.back)
	for state: StringName in [&"normal", &"hover", &"pressed"]:
		var style := button.get_theme_stylebox(state).duplicate() as StyleBox
		style.content_margin_left = 44.0
		button.add_theme_stylebox_override(state, style)
	button.draw.connect(func() -> void:
		var tip := Vector2(18.0, button.size.y * 0.5 - 2.0)
		button.draw_polyline(PackedVector2Array([tip + Vector2(10.0, -10.0), tip, tip + Vector2(10.0, 10.0)]), CREAM, 5.0, true))
	return button


## Lets [param control] fill its parent.
static func fill(control: Control) -> Control:
	control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return control


## An empty stretch that takes [param share] of the space left over in a box.
static func gap(share: float = 1.0) -> Control:
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	gap.size_flags_stretch_ratio = share
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return gap
