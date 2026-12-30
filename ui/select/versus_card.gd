class_name VersusCard
extends CanvasLayer
## Who meets whom and where, while the stage loads and the camera settles.

## The fight behind it may start.
signal lifted

const HOLD := 0.75
const LEAVE := 0.3

var _root := Control.new()
var _backdrop := PaintBackdrop.new()
var _heroes: Array[TextureRect] = [TextureRect.new(), TextureRect.new()]
var _names: Array[Label] = []
var _versus: Label
var _place: Label
var _tween: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 12
	visible = false
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(Look.fill(_root))
	_root.add_child(_backdrop)
	for side in 2:
		var hero := _heroes[side]
		hero.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		hero.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		hero.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_root.add_child(hero)
		var name := Look.title("", 62, Look.CREAM, 16)
		name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_names.append(name)
		_root.add_child(name)
	_versus = Look.title("vs", 110, Look.AMBER, 26)
	_versus.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_versus.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_versus.grow_vertical = Control.GROW_DIRECTION_BOTH
	_root.add_child(_versus)
	_place = Look.title("", 26, Look.SAND, 10)
	_place.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_root.add_child(_place)
	_root.resized.connect(_lay_out)
	_lay_out()


func _lay_out() -> void:
	var screen := _root.size
	if screen.x < 80.0:
		return
	var portrait := screen.y > screen.x
	# Rotate the painted seam to run between the two portraits.
	_backdrop.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_backdrop.size = Vector2(screen.y, screen.x) if portrait else screen
	_backdrop.rotation = PI * 0.5 if portrait else 0.0
	_backdrop.position = Vector2(screen.x, 0.0) if portrait else Vector2.ZERO
	_versus.add_theme_font_size_override(&"font_size", 82 if portrait else 110)
	_place.position = Vector2(0.0, screen.y * (0.94 if portrait else 0.91))
	_place.size = Vector2(screen.x, 0.0)
	for side in 2:
		var hero := _heroes[side]
		var label := _names[side]
		var width := screen.x if portrait else screen.x * 0.5
		var wide := Look.FONT.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 62).x
		label.add_theme_font_size_override(&"font_size", mini(62, floori(62.0 * (width - 36.0) / maxf(wide, 1.0))))
		label.size = Vector2(width, 0.0)
		if portrait:
			var bottom := screen.y * (0.45 if side == 0 else 0.93)
			label.position = Vector2(0.0, bottom - label.size.y)
			hero.position = Vector2(screen.x * 0.04, screen.y * (0.02 if side == 0 else 0.55))
			hero.size = Vector2(screen.x * 0.92, label.position.y - hero.position.y)
		else:
			label.position = Vector2(side * width, screen.y * 0.76)
			hero.position = Vector2(side * width + screen.x * 0.02, screen.y * 0.1)
			hero.size = screen * Vector2(0.46, 0.66)


## Covers the screen. Call [method leave] when the fight is ready.
func cover(first: FighterData, second: FighterData, place: String) -> void:
	if _tween:
		_tween.kill()
	visible = true
	_root.modulate.a = 1.0
	_backdrop.paint(first.color, second.color, 0.5, 0.0)
	for side in 2:
		var data := first if side == 0 else second
		_heroes[side].texture = data.hero
		_heroes[side].flip_h = side == 1 and data.hero_mirrors
		_names[side].text = data.display_name
	_place.text = place
	_lay_out()


## Goes away after [param hold] seconds.
func leave(hold: float = HOLD) -> void:
	_tween = create_tween()
	_tween.tween_interval(hold)
	_tween.tween_callback(lifted.emit)
	_tween.tween_property(_root, ^"modulate:a", 0.0, LEAVE)
	_tween.tween_callback(func() -> void: visible = false)


func dismiss() -> void:
	if _tween:
		_tween.kill()
	visible = false
