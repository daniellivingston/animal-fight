class_name TouchControls
extends CanvasLayer
## On-screen controls for touch devices: a floating stick on the left and the
## five fighting buttons on the right, all feeding player 1's actions. Shown
## while touch is the active device and the game isn't paused. Also asks phone
## players to turn the screen sideways.

## Set while a menu covers the fight, also one that doesn't pause.
var suspended := false:
	set(value):
		suspended = value
		if is_node_ready():
			_refresh()

@onready var _root: Control = %SafeArea
@onready var _rotate_hint: Control = %RotateHint


func _ready() -> void:
	GameInput.device_changed.connect(_refresh.unbind(1))
	get_viewport().size_changed.connect(_refresh)
	_refresh()


func _process(_delta: float) -> void:
	if _root.visible != _is_wanted():
		_refresh()


func _is_wanted() -> bool:
	return GameInput.device == GameInput.Device.TOUCH and not suspended and not get_tree().paused


func _refresh() -> void:
	var touch := GameInput.device == GameInput.Device.TOUCH
	_root.visible = _is_wanted()
	var size := get_viewport().get_visible_rect().size
	_rotate_hint.visible = touch and size.y > size.x
