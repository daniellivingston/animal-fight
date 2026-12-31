class_name ChoiceTile
extends Button
## One fighter or stage to choose from: its picture, a frame in the colour of
## whoever has chosen it, a tag with their name, and the cursors on it. It can lean
## (see [LeanGrid]); then its corners don't count.

const _PICKED := 6.0
const _RADIUS := 14.0

## What each player's tag says ("P1", "CPU"), or "" while they haven't chosen this.
var tags: Array[String] = ["", ""]
## Player 2's own cursor is here. Player 1's is the focus.
var second_cursor := false
## Chosen where there are no players to tell apart: a frame without a tag.
var marked := false
var locked := false

var _lean := 0.0
var _picture: TilePicture
var _frame := Control.new()


func _init(picture: Texture2D, tint: Color, lean: float = 0.0, middle: Vector2 = Vector2(0.5, 0.5)) -> void:
	_lean = lean
	for style: StringName in [&"normal", &"hover", &"pressed", &"focus", &"disabled", &"hover_pressed"]:
		add_theme_stylebox_override(style, StyleBoxEmpty.new())
	_picture = TilePicture.new(picture, tint, _RADIUS)
	_picture.lean = lean
	_picture.focus = middle
	add_child(Look.fill(_picture))
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.draw.connect(_draw_frame)
	add_child(Look.fill(_frame))
	for happened: Signal in [focus_entered, focus_exited, mouse_entered, mouse_exited]:
		happened.connect(refresh)
	resized.connect(func() -> void: pivot_offset = size * 0.5)
	refresh()


func set_lean(value: float) -> void:
	_lean = value
	_picture.lean = value
	_frame.queue_redraw()


func _has_point(point: Vector2) -> bool:
	return Look.is_in_slant(point, size, _lean)


## Shows somebody else.
func show_picture(picture: Texture2D, tint: Color) -> void:
	_picture.texture = picture
	_picture.tint = tint
	_picture.queue_redraw()


## Call after changing [member tags] or [member second_cursor].
func refresh() -> void:
	_picture.lit = is_chosen() or marked or has_focus() or second_cursor or is_hovered()
	_picture.dimmed = locked
	z_index = 2 if has_focus() or second_cursor or is_hovered() else 1 if is_chosen() or marked else 0
	_frame.queue_redraw()


func is_chosen() -> bool:
	return tags[0] != "" or tags[1] != ""


## A little jump when it's chosen.
func pop() -> void:
	scale = Vector2.ONE * 1.12
	create_tween().tween_property(self, ^"scale", Vector2.ONE, 0.22).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)


func _draw_frame() -> void:
	if locked:
		var center := size * Vector2(0.5, 0.4)
		_frame.draw_arc(center, 8, PI, TAU, 12, Look.CREAM, 4, true)
		_frame.draw_rect(Rect2(center - Vector2(12, 0), Vector2(24, 17)), Look.CREAM)
		_frame.draw_circle(center + Vector2(0, 8), 3, Look.INK)
	if tags[0] != "" and tags[1] != "":
		_outline(2.0, Look.PLAYERS[0], _PICKED)
		_outline(2.0 - _PICKED, Look.PLAYERS[1], _PICKED)
	elif is_chosen():
		_outline(2.0, Look.PLAYERS[0 if tags[0] != "" else 1], _PICKED)
	elif marked:
		_outline(2.0, Look.AMBER, _PICKED)
	if has_focus():
		_outline(6.0, Look.CREAM, 5.0)
	elif is_hovered() and GameInput.device != GameInput.Device.TOUCH:
		# What a mouse points at is shown large, so it has to be clear which one it is.
		_outline(5.0, Look.CREAM, 3.0)
	if second_cursor:
		_outline(6.0, Look.PLAYERS[1].lightened(0.55), 5.0)
	for side in 2:
		if tags[side] != "":
			_draw_tag(tags[side], side)


func _draw_tag(text: String, side: int) -> void:
	var font_size := 18
	var tall := 25.0
	var width := Look.FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x + 16.0
	var middle := _lean * (size.y - tall * 0.5) + width * 0.5
	if side == 1:
		middle = size.x - _lean * tall * 0.5 - width * 0.5
	var area := Rect2(middle - width * 0.5, 0.0, width, tall)
	_frame.draw_style_box(Look.slanted(Look.PLAYERS[side], 7, _lean), area)
	_frame.draw_string(Look.FONT, area.position + Vector2(8.0, 19.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Look.INK)


## A line [param width] thick, whose outer edge is [param grown] outside of the tile.
func _outline(grown: float, color: Color, width: float) -> void:
	var style := Look.slanted(color, int(_RADIUS) + 3, _lean)
	style.draw_center = false
	style.border_color = color
	style.set_border_width_all(int(width))
	Look.draw_slanted(_frame, style, grown)
