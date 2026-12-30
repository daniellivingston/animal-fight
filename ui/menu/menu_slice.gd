class_name MenuSlice
extends Control
## One entry of the [MainMenu]: a slanted cut of a stage with an animal or two, its
## name and, once it's chosen, a poem. The menu says how wide it is.

const _SHADER := preload("res://ui/menu/menu_slice.gdshader")
const _TITLE_SIZE := 92
const _NAME_SIZE := 29
const _POEM_SIZE := 20
## The whole menu is drawn for a screen of this height, and grows with it.
const _HEIGHT := 720.0
const _TEXT_LEFT := 30.0
const _NAME_LEFT := 16.0

var entry: MainMenuEntry
## 0 to 1: how much it's the chosen one.
var lit := 0.0
## Fades by itself.
var flash := 0.0
## Size of the name while it isn't chosen. All slices have the same, or it looks like an accident.
var name_scale := 1.0

var _paint := ShaderMaterial.new()
var _picture := ColorRect.new()
var _front: Texture2D
var _back: Texture2D
var _scenery: Texture2D
var _words := Node2D.new()
var _title: Label
var _name: Label
var _poem := VBoxContainer.new()
var _lines: Label
var _poet: Label
var _title_width := 0.0


func _init(p_entry: MainMenuEntry, scenery: Texture2D, front: Texture2D, back: Texture2D) -> void:
	entry = p_entry
	_scenery = scenery
	_front = front
	_back = back
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_paint.shader = _SHADER
	_paint.set_shader_parameter(&"scenery", scenery)
	_paint.set_shader_parameter(&"front", front)
	_paint.set_shader_parameter(&"has_back", 1.0 if back else 0.0)
	_paint.set_shader_parameter(&"back", back if back else front)
	_paint.set_shader_parameter(&"tint", Vector3(entry.color.r, entry.color.g, entry.color.b))
	_picture.material = _paint
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(Look.fill(_picture))
	add_child(_words)
	_name = Look.title(entry.title, _NAME_SIZE, Look.SAND, 10)
	_title = Look.title(entry.title, _TITLE_SIZE, Look.CREAM, 26)
	_title_width = Look.FONT.get_string_size(entry.title, HORIZONTAL_ALIGNMENT_LEFT, -1, _TITLE_SIZE).x
	_poem.add_theme_constant_override(&"separation", 1)
	_poem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# With word joiners, so that no line ends within "plumb-weighted".
	_lines = Look.body(entry.poem.replace("-", "-\u2060"), _POEM_SIZE, Look.CREAM)
	_poet = Look.body(entry.poet, 15, Look.AMBER)
	for label: Label in [_lines, _poet]:
		label.add_theme_color_override(&"font_outline_color", Color(Look.INK, 0.9))
		label.add_theme_constant_override(&"outline_size", 7)
		_poem.add_child(label)
	for part: Control in [_name, _title, _poem]:
		_words.add_child(part)


## Cuts the slice from [param from] to [param to] (at half height), on a screen of
## [param screen]. [param opened] (0 to 1) is how far it has taken over the screen,
## and [param chosen_width] how wide a chosen slice is before that.
func place(from: float, to: float, screen: Vector2, slant: float, opened: float, chosen_width: float, time: float) -> void:
	var portrait := screen.y > screen.x
	var span := maxf(to - from, 0.0)
	var start := from - slant * 0.5
	position = Vector2(0.0, start) if portrait else Vector2(start, 0.0)
	size = Vector2(screen.x, span + slant) if portrait else Vector2(span + slant, screen.y)
	visible = span > 0.5
	if not visible:
		return
	_paint.set_shader_parameter(&"portrait", portrait)
	_paint.set_shader_parameter(&"size", size)
	_paint.set_shader_parameter(&"slant", slant)
	_paint.set_shader_parameter(&"lit", lit)
	_paint.set_shader_parameter(&"flash", flash)
	_paint.set_shader_parameter(&"foot", 1.0 - opened * 0.6)
	_paint.set_shader_parameter(&"edge", 7.0 * (1.0 - opened))
	_paint.set_shader_parameter(&"animals", 1.0 if entry.opened_at >= 0.0 else 1.0 - opened)
	var grown := lerpf(0.86, 1.0, lit) * (1.0 + 0.006 * sin(time * 1.2 + entry.focus * 20.0))
	if portrait:
		_place_row(slant, opened, grown, time)
		return
	var unit := screen.y / _HEIGHT
	# What of it can be seen at half height.
	var middle := (maxf(from, 0.0) + minf(to, screen.x)) * 0.5
	var cover := maxf(screen.x / _scenery.get_width(), screen.y / _scenery.get_height())
	var wide := _scenery.get_width() * cover
	var drift := sin(time * 0.21 + entry.focus * 9.0) * 6.0 * unit * (1.0 - opened)
	var least := minf(to + slant * 0.5, screen.x) - wide
	var most := maxf(from - slant * 0.5, 0.0)
	var x := clampf(middle - entry.focus * wide + drift, least, most) if least < most else (least + most) * 0.5
	_paint.set_shader_parameter(&"scenery_at", Vector4(x - position.x, (screen.y - _scenery.get_height() * cover) * 0.5, wide, _scenery.get_height() * cover))
	var stand := lerpf(middle, screen.x * entry.opened_at, opened) if entry.opened_at >= 0.0 else middle
	_paint.set_shader_parameter(&"front_at", _stand(_front, entry.front, stand, grown, unit))
	if _back:
		_paint.set_shader_parameter(&"back_at", _stand(_back, entry.back, stand, grown, unit))
	_place_words(slant, opened, chosen_width, unit)


## In a horizontal slice the animal stands to the right of the words. The
## sky and ground come into view as the slice grows, keeping the horizon centered.
func _place_row(slant: float, opened: float, grown: float, time: float) -> void:
	var cover := maxf(size.x / _scenery.get_width(), size.y / _scenery.get_height())
	var scenery := _scenery.get_size() * cover
	var drift := sin(time * 0.21 + entry.focus * 9.0) * 6.0 * (1.0 - opened)
	var x := clampf(size.x * 0.5 - entry.focus * scenery.x + drift, size.x - scenery.x, 0.0)
	_paint.set_shader_parameter(&"scenery_at", Vector4(x, (size.y - scenery.y) * 0.5, scenery.x, scenery.y))
	var unit := minf(size.x / 680.0, (size.y - slant) / 356.0 + 0.22)
	var middle := size.x * lerpf(0.76, 0.5, opened)
	var front := _stand(_front, entry.front, middle, grown, unit)
	front.y = size.y * 0.5 - front.w * 0.56
	_paint.set_shader_parameter(&"front_at", front)
	if _back:
		var back := _stand(_back, entry.back, middle, grown, unit)
		back.y = size.y * 0.5 - back.w * 0.75
		_paint.set_shader_parameter(&"back_at", back)

	var room := size.x * 0.54
	_poem.custom_minimum_size.x = room
	_poem.size = Vector2(room, 0.0)
	var height := _poem.get_combined_minimum_size().y
	var full := smoothstep(0.5, 1.0, lit) * smoothstep(height + 92.0, height + 150.0, size.y - slant)
	var fit := minf(lerpf(0.44, 0.78, lit), room / maxf(_title_width, 1.0))
	var title_height := 104.0 * fit
	_words.position = Vector2(_TEXT_LEFT, (size.y - title_height - height * full) * 0.5 + slant * 0.25)
	_words.scale = Vector2.ONE
	_words.skew = 0.0
	_words.modulate.a = clampf(1.0 - opened * 3.0, 0.0, 1.0) * smoothstep(36.0, 72.0, size.y - slant)
	_name.modulate.a = 0.0
	_title.visible = true
	_title.modulate.a = 1.0
	_title.scale = Vector2.ONE * fit
	_title.position = Vector2.ZERO
	_poem.visible = full > 0.0
	_poem.modulate.a = full
	_poem.position = Vector2(0.0, title_height)


## How large the name can be in a slice of [param width] on a screen of [param height], at most 1.
func fit_name(width: float, height: float) -> float:
	var needed := Look.FONT.get_string_size(entry.title, HORIZONTAL_ALIGNMENT_LEFT, -1, _NAME_SIZE).x
	return clampf((width * _HEIGHT / height - _NAME_LEFT - 10.0) / needed, 0.1, 1.0)


## Where an animal's picture goes: it stands on [code]where.y[/code], beside the middle.
func _stand(picture: Texture2D, where: MainMenuEntry.Place, middle: float, grown: float, unit: float) -> Vector4:
	var tall := where.height * grown * unit
	var wide := tall * picture.get_width() / picture.get_height()
	var foot := lerpf(where.foot - 62.0, where.foot, lit) * unit
	var x := middle + where.aside * grown * unit * lerpf(0.45, 1.0, lit) - wide * 0.5 - position.x
	return Vector4(x, foot - tall, -wide if where.mirrored else wide, tall)


func _place_words(slant: float, opened: float, chosen_width: float, unit: float) -> void:
	# The words stand on the left edge, and lean with it.
	_words.position = Vector2(maxf(0.0, -position.x) + _TEXT_LEFT * unit, size.y)
	_words.skew = atan(slant / size.y)
	_words.scale = Vector2.ONE * unit
	_words.modulate.a = clampf(1.0 - opened * 3.0, 0.0, 1.0)
	var room := (chosen_width - _TEXT_LEFT * 2.0) / unit
	_name.modulate.a = clampf(1.0 - lit * 2.5, 0.0, 1.0)
	_name.scale = Vector2.ONE * name_scale
	_name.position = Vector2(_NAME_LEFT - _TEXT_LEFT - 4.0, -56.0 - 18.0 * name_scale)
	var full := clampf(lit * 1.8 - 0.8, 0.0, 1.0)
	_poem.visible = full > 0.0
	_poem.modulate.a = full
	_poem.custom_minimum_size.x = room
	_poem.size = Vector2(room, 0.0)
	var poem_tall := _poem.get_combined_minimum_size().y
	_poem.position = Vector2(0.0, -26.0 - poem_tall)
	var fit := minf(1.0, room / maxf(_title_width, 1.0)) * lerpf(0.8, 1.0, full)
	_title.visible = full > 0.0
	_title.modulate.a = full
	_title.scale = Vector2.ONE * fit
	_title.position = Vector2(-4.0, _poem.position.y - 104.0 * fit)
