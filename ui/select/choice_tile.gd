class_name ChoiceTile
extends Button
## One fighter or stage to choose from: its picture, a frame in the colour of
## whoever has chosen it, a tag with their name, and the cursors on it.

const _PICKED := 6.0
const _RADIUS := 14.0

## What each player's tag says ("P1", "CPU"), or "" while they haven't chosen this.
var tags: Array[String] = ["", ""]
## Player 2's own cursor is here. Player 1's is the focus.
var second_cursor := false
## Chosen where there are no players to tell apart: a frame without a tag.
var marked := false
## Written across the lower edge, or "".
var caption := ""

var _picture: TilePicture
var _frame := Control.new()


func _init(picture: Texture2D, tint: Color, p_caption: String = "") -> void:
	caption = p_caption
	for style: StringName in [&"normal", &"hover", &"pressed", &"focus", &"disabled", &"hover_pressed"]:
		add_theme_stylebox_override(style, StyleBoxEmpty.new())
	_picture = TilePicture.new(picture, tint, _RADIUS)
	add_child(Look.fill(_picture))
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.draw.connect(_draw_frame)
	add_child(Look.fill(_frame))
	for happened: Signal in [focus_entered, focus_exited, mouse_entered, mouse_exited]:
		happened.connect(refresh)
	resized.connect(func() -> void: pivot_offset = size * 0.5)
	refresh()


## Call after changing [member tags] or [member second_cursor].
func refresh() -> void:
	_picture.lit = is_chosen() or marked or has_focus() or second_cursor or is_hovered()
	z_index = 1 if is_chosen() or has_focus() or second_cursor else 0
	_frame.queue_redraw()


func is_chosen() -> bool:
	return tags[0] != "" or tags[1] != ""


## A little jump when it's chosen.
func pop() -> void:
	scale = Vector2.ONE * 1.12
	create_tween().tween_property(self, ^"scale", Vector2.ONE, 0.22).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)


func _draw_frame() -> void:
	var area := Rect2(Vector2.ZERO, size)
	if not caption.is_empty():
		var font_size := 21
		var at := Vector2(0.0, size.y - 14.0)
		_frame.draw_string_outline(Look.FONT, at, caption, HORIZONTAL_ALIGNMENT_CENTER, size.x, font_size, 10, Look.INK)
		_frame.draw_string(Look.FONT, at, caption, HORIZONTAL_ALIGNMENT_CENTER, size.x, font_size, Look.CREAM)
	if tags[0] != "" and tags[1] != "":
		_outline(area.grow(2.0), Look.PLAYERS[0], _PICKED)
		_outline(area.grow(2.0 - _PICKED), Look.PLAYERS[1], _PICKED)
	elif is_chosen():
		_outline(area.grow(2.0), Look.PLAYERS[0 if tags[0] != "" else 1], _PICKED)
	elif marked:
		_outline(area.grow(2.0), Look.AMBER, _PICKED)
	if has_focus():
		_outline(area.grow(6.0), Look.CREAM, 5.0)
	if second_cursor:
		_outline(area.grow(6.0), Look.PLAYERS[1].lightened(0.55), 5.0)
	for side in 2:
		if tags[side] != "":
			_draw_tag(tags[side], side)


func _draw_tag(text: String, side: int) -> void:
	var font_size := 18
	var width := Look.FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x + 16.0
	var area := Rect2(0.0 if side == 0 else size.x - width, 0.0, width, 25.0)
	_frame.draw_style_box(Look.box(Look.PLAYERS[side], 7), area)
	_frame.draw_string(Look.FONT, area.position + Vector2(8.0, 19.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Look.INK)


func _outline(area: Rect2, color: Color, width: float) -> void:
	var style := Look.box(color, int(_RADIUS) + 3)
	style.draw_center = false
	style.border_color = color
	style.set_border_width_all(int(width))
	_frame.draw_style_box(style, area)
