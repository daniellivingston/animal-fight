class_name TouchControls
extends CanvasLayer
## On-screen controls for touch devices: a floating stick on the left and the
## five fighting buttons on the right, all feeding player 1's actions. Shown
## while touch is the active device and the game isn't paused. Also asks phone
## players to turn the screen sideways.
##
## The buttons are where the scene has them, unless the player has moved or resized
## them ([GameOptions]); while they do that, it's [member arranging].

## Above the options, whose picture is behind the buttons then.
const _ARRANGING_LAYER := 33
const _FIGHT_LAYER := 10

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

@onready var _root: Control = %SafeArea
@onready var _stick: TouchStick = %Stick
@onready var _pause: VirtualButton = %Pause
@onready var _rotate_hint: Control = %RotateHint


func _ready() -> void:
	for child in _root.get_children():
		var button := child as VirtualButton
		if button and button != _pause:
			_homes[button] = Rect2(button.offset_left, button.offset_top, button.offset_right - button.offset_left, button.offset_bottom - button.offset_top)
			_font_sizes[button] = button.font_size
			button.dragged.connect(_on_button_dragged.bind(button))
	_stick_radius = _stick.radius
	_root.resized.connect(arrange)
	arrange()
	GameInput.device_changed.connect(_refresh.unbind(1))
	get_viewport().size_changed.connect(_refresh)
	_refresh()


## Puts the buttons where [GameOptions] says, but never off the screen.
func arrange() -> void:
	var scale := GameOptions.touch_scale
	_stick.radius = _stick_radius * scale
	for button in _homes:
		var home := _homes[button]
		var half := home.size * 0.5 * scale
		var middle: Vector2 = GameOptions.touch_places.get(button.name, home.get_center()) * scale
		middle = middle.clamp(half - _root.size, -half)
		button.offset_left = middle.x - half.x
		button.offset_top = middle.y - half.y
		button.offset_right = middle.x + half.x
		button.offset_bottom = middle.y + half.y
		button.font_size = roundi(_font_sizes[button] * scale)


func _on_button_dragged(middle: Vector2, button: VirtualButton) -> void:
	GameOptions.touch_places[button.name] = (middle - _root.size) / GameOptions.touch_scale
	arrange()


func _process(_delta: float) -> void:
	if _root.visible != _is_wanted():
		_refresh()


func _is_wanted() -> bool:
	return arranging or GameInput.device == GameInput.Device.TOUCH and not suspended and not get_tree().paused


func _refresh() -> void:
	var touch := GameInput.device == GameInput.Device.TOUCH
	_root.visible = _is_wanted()
	var size := get_viewport().get_visible_rect().size
	_rotate_hint.visible = touch and size.y > size.x and not arranging
