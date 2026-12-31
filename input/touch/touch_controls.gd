class_name TouchControls
extends CanvasLayer
## On-screen controls for touch devices: a floating stick on the left and the
## five fighting buttons on the right, all feeding player 1's actions. Shown
## while touch is the active device and the game isn't paused.
##
## The buttons use the layout for the current orientation, unless the player has moved or resized
## them ([GameOptions]); while they do that, it's [member arranging].

## Above the options, whose picture is behind the buttons then.
const _ARRANGING_LAYER := 33
const _FIGHT_LAYER := 10

## Portrait centres measured from the bottom right, and radii. Jump sits
## above Attack, leaving room for the stick on the other side of a phone.
const _PORTRAIT: Dictionary[StringName, Vector3] = {
	&"Attack": Vector3(-143, -125, 63),
	&"Special": Vector3(-263, -105, 52),
	&"Jump": Vector3(-65, -225, 54),
	&"Shield": Vector3(-175, -252, 46),
	&"Grab": Vector3(-273, -218, 46),
}
const _CLUSTER_WIDTH := 320.0

## Set while a menu covers the fight, also one that doesn't pause.
var suspended := false:
	set(value):
		suspended = value
		if is_node_ready():
			_refresh()

## Shows the buttons on top of everything, to be dragged instead of pressed.
var arranging := false:
	set(value):
		if value == arranging:
			return
		arranging = value
		layer = _ARRANGING_LAYER if arranging else _FIGHT_LAYER
		process_mode = Node.PROCESS_MODE_ALWAYS if arranging else Node.PROCESS_MODE_INHERIT
		for button in _homes:
			button.movable = arranging
		_pause.visible = not arranging
		_stick.mouse_filter = Control.MOUSE_FILTER_IGNORE if arranging else Control.MOUSE_FILTER_STOP
		_refresh()
		arrange()

## Where the scene has the buttons that can be moved, from the bottom right corner.
var _homes: Dictionary[VirtualButton, Rect2] = {}
var _font_sizes: Dictionary[VirtualButton, int] = {}
var _stick_radius := 0.0
var _rest := Vector2.ZERO
var _portrait := false

@onready var _root: Control = %SafeArea
@onready var _stick: TouchStick = %Stick
@onready var _pause: VirtualButton = %Pause


func _ready() -> void:
	for child in _root.get_children():
		var button := child as VirtualButton
		if button and button != _pause:
			_homes[button] = Rect2(button.offset_left, button.offset_top, button.offset_right - button.offset_left, button.offset_bottom - button.offset_top)
			_font_sizes[button] = button.font_size
			button.dragged.connect(_on_button_dragged.bind(button))
	_stick_radius = _stick.radius
	_rest = _stick.rest_ratio
	_root.resized.connect(arrange)
	arrange()
	GameInput.device_changed.connect(_refresh.unbind(1))
	_refresh()


## Puts the buttons where [GameOptions] says, but never off the screen.
func arrange() -> void:
	if _root.size.x <= 0.0 or _root.size.y <= 0.0:
		return
	var screen := get_viewport().get_visible_rect().size
	_portrait = screen.y > screen.x
	_pause.offset_left = -96.0 if _portrait else -84.0
	_pause.offset_bottom = 90.0 if _portrait else 78.0
	var scale := _button_scale()
	# The resting stick follows the buttons up from the bottom, even
	# when the browser toolbar appears or disappears.
	var width := _root.size.x * 0.45
	if _portrait:
		width = minf(width, _root.size.x - _CLUSTER_WIDTH * scale)
	_stick.set_anchor_and_offset(SIDE_RIGHT, width / _root.size.x, 0.0)
	_stick.offset_top = 220.0 if _portrait else 110.0
	var height := maxf(_root.size.y - _stick.offset_top, 1.0)
	_stick.radius = minf(_stick_radius * scale, width * 0.44)
	_stick.rest_ratio = Vector2(0.5, 1.0 - 150.0 * scale / height) if _portrait else _rest
	for button in _homes:
		var home := _homes[button]
		if _portrait:
			var placement := _PORTRAIT[button.name]
			var radius := Vector2.ONE * placement.z
			home = Rect2(Vector2(placement.x, placement.y) - radius, radius * 2.0)
		var half := home.size * 0.5 * scale
		var middle: Vector2 = GameOptions.touch_places.get(_key(button), home.get_center()) * scale
		var inset := Vector2(0.0, 88.0) if _portrait else Vector2.ZERO
		middle = middle.clamp(half - _root.size + inset, -half)
		button.offset_left = middle.x - half.x
		button.offset_top = middle.y - half.y
		button.offset_right = middle.x + half.x
		button.offset_bottom = middle.y + half.y
		button.font_size = roundi(_font_sizes[button] * scale)


## Where everything is on the screen, for a picture of it, by node name.
func places() -> Dictionary[StringName, Rect2]:
	var found: Dictionary[StringName, Rect2] = {}
	for child: Control in _root.get_children():
		found[child.name] = child.get_rect()
	return found


func extent() -> Vector2:
	return _root.size


func stick_middle() -> Vector2:
	return _stick.position + _stick.size * _stick.rest_ratio


func stick_radius() -> float:
	return _stick.radius


func _button_scale() -> float:
	if not _portrait:
		return GameOptions.touch_scale
	# Reserve a thumb's width on the left at the largest setting.
	return minf(GameOptions.touch_scale, _root.size.x / (_CLUSTER_WIDTH + 100.0))


## Keep existing landscape placements intact when a player turns their phone.
func _key(button: VirtualButton) -> StringName:
	return StringName("portrait_" + String(button.name)) if _portrait else button.name


func _on_button_dragged(middle: Vector2, button: VirtualButton) -> void:
	GameOptions.touch_places[_key(button)] = (middle - _root.size) / _button_scale()
	arrange()


func _process(_delta: float) -> void:
	if _root.visible != _is_wanted():
		_refresh()


func _is_wanted() -> bool:
	return arranging or GameInput.device == GameInput.Device.TOUCH and not suspended and not get_tree().paused


func _refresh() -> void:
	_root.visible = _is_wanted()
