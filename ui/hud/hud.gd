class_name Hud
extends CanvasLayer
## Damage meters for every fighter at the bottom in the middle (the corners
## belong to the touch controls), the clock at the top, and the announcer.
## CPU slots show "CPU" and their level.

## Width that the fighting buttons take on the right, on touch screens.
const _TOUCH_BUTTONS := 420.0

var _slots: Array[PlayerSlot] = []
var _training := false
var _meter_list: Array[DamageMeter] = []
var _clock := MatchClock.new()
var _announcer := Announcer.new()

@onready var _meters: HBoxContainer = %Meters
@onready var _safe_area: Control = %SafeArea


func _ready() -> void:
	_clock.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_clock.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_clock.offset_top = 6.0
	_safe_area.add_child(_clock)
	add_child(Look.fill(_announcer))
	_meters.resized.connect(_make_room)
	_safe_area.resized.connect(_make_room)
	GameInput.device_changed.connect(_make_room.unbind(1))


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
	var over := 0.0
	if GameInput.device == GameInput.Device.TOUCH:
		over = maxf((_safe_area.size.x + _meters.size.x) * 0.5 - (_safe_area.size.x - _TOUCH_BUTTONS), 0.0)
	# Move both edges at once. Changing one offset at a time emits resized again.
	_meters.position.x = (_safe_area.size.x - _meters.size.x) * 0.5 - over


## Updates the CPU tags after slots change.
func refresh_labels() -> void:
	for i in mini(_meter_list.size(), _slots.size()):
		_meter_list[i].set_tag(_slots[i].label(_training), _slots[i].color(_training).lightened(0.5))


## What player [param index] is called: "P1", "CPU 3", "You".
func tag(index: int) -> String:
	return _meter_list[index].tag()
