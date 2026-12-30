class_name Hud
extends CanvasLayer
## Damage meters for every fighter, the clock and the announcer. The meters
## move under the clock in portrait to leave the bottom free for both thumbs.
## CPU slots show "CPU" and their level.

## Width that the fighting buttons take on the right, on touch screens.
const _TOUCH_BUTTONS := 420.0

var _slots: Array[PlayerSlot] = []
var _training := false
var _meter_list: Array[DamageMeter] = []
var _clock := MatchClock.new()
var _announcer := Announcer.new()
var _shade := TextureRect.new()

@onready var _meters: HBoxContainer = %Meters
@onready var _safe_area: Control = %SafeArea


func _ready() -> void:
	# Fade the edges of the stage into ink behind the meters and controls.
	var ink := Color(Look.INK, 0.94)
	var clear := Color(Look.INK, 0.0)
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.32, 0.62, 1.0])
	gradient.colors = PackedColorArray([ink, clear, clear, ink])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill_to = Vector2.DOWN
	texture.width = 2
	texture.height = 256
	_shade.texture = texture
	_shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(Look.fill(_shade))
	move_child(_shade, 0)
	_clock.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_clock.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_clock.offset_top = 6.0
	_safe_area.add_child(_clock)
	add_child(Look.fill(_announcer))
	_meters.resized.connect(_make_room)
	_safe_area.resized.connect(_make_room)
	GameInput.device_changed.connect(_make_room.unbind(1))
	_make_room()


func setup(simulation: FightSimulation, slots: Array[PlayerSlot], training: bool) -> void:
	_slots = slots
	_training = training
	_clock.simulation = simulation
	_announcer.simulation = simulation
	_meter_list.clear()
	for child in _meters.get_children():
		child.queue_free()
	for i in simulation.fighters.size():
		var meter := DamageMeter.new()
		_meters.add_child(meter)
		meter.setup(simulation, i)
		_meter_list.append(meter)
	refresh_labels()


## Moves the meters out of the way of the touch buttons on narrow screens.
func _make_room() -> void:
	var screen := get_viewport().get_visible_rect().size
	var portrait := screen.y > screen.x
	_shade.visible = portrait
	var room := _safe_area.size - _meters.size
	var at := Vector2(room.x * 0.5, room.y - 12.0)
	var fit := 1.0
	if portrait:
		at.y = 80.0
		# Long names, training scores and nine-stock games still fit.
		fit = clampf((_safe_area.size.x - 32.0) / maxf(_meters.size.x, 1.0), 0.1, 1.0)
	elif GameInput.device == GameInput.Device.TOUCH:
		at.x = minf(at.x, room.x - _TOUCH_BUTTONS)
	_meters.pivot_offset = Vector2(_meters.size.x * 0.5, 0.0)
	_meters.scale = Vector2.ONE * fit
	_meters.position = at


## Updates the CPU tags after slots change.
func refresh_labels() -> void:
	for i in mini(_meter_list.size(), _slots.size()):
		_meter_list[i].set_tag(_slots[i].label(_training), _slots[i].color(_training).lightened(0.5))


## What player [param index] is called: "P1", "CPU 3", "You".
func tag(index: int) -> String:
	return _meter_list[index].tag()
