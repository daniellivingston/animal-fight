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
		hero.anchor_left = 0.02 + side * 0.5
		hero.anchor_right = 0.48 + side * 0.5
		hero.anchor_top = 0.1
		hero.anchor_bottom = 0.76
		_root.add_child(hero)
		var name := Look.title("", 62, Look.CREAM, 16)
		name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name.anchor_left = side * 0.5
		name.anchor_right = 0.5 + side * 0.5
		name.anchor_top = 0.76
		name.anchor_bottom = 0.76
		_names.append(name)
		_root.add_child(name)
	_versus = Look.title("vs", 110, Look.AMBER, 26)
	_versus.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_versus.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_versus.grow_vertical = Control.GROW_DIRECTION_BOTH
	_root.add_child(_versus)
	_place = Look.title("", 26, Look.SAND, 10)
	_place.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_place.anchor_right = 1.0
	_place.anchor_top = 0.91
	_place.anchor_bottom = 0.91
	_root.add_child(_place)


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
