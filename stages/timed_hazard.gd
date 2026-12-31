class_name TimedHazard
extends StageHazard
## A hazard that comes back on a clock: quiet, then a warning of 1.75 seconds,
## then it strikes for [method strike_length] frames, and all over again.
##
## The whole state is four counters. Everything else (where a floe is, whether a
## ledge has crumbled) is worked out from them in [method StageHazard.pose].

const _NOBODY: Array[Fighter] = []

## Quiet frames between two visits (it varies, the same way in every fight).
const MIN_WAIT := 840
const MAX_WAIT := 1440
## It can be seen coming.
const WARNING := 105

## Frames since the fight started.
var clock := 0
## Which visit this is, frames since the last one ended, and a bit per player
## slot already hit this time.
var visit := 0
var frame := 0
var struck := 0

var _debug: Array[MeshInstance3D] = []


func reset() -> void:
	clock = 0
	visit = 0
	frame = 0
	struck = 0
	pose(_NOBODY)


func step(fighters: Array[Fighter], damage_multiplier: float) -> void:
	if not enabled:
		return
	clock += 1
	frame += 1
	var at := strike_frame()
	if at >= 0 and at < strike_length():
		strike(at, fighters, damage_multiplier)
	elif at >= strike_length():
		visit += 1
		frame = 0
		struck = 0
	pose(fighters)


## How long a visit lasts after its warning, in frames.
func strike_length() -> int:
	return 60


## Hits whoever is in the way on frame [param _at] of the strike.
func strike(_at: int, _fighters: Array[Fighter], _damage_multiplier: float) -> void:
	pass


## The frames of a strike that are dangerous; the rest is aftermath.
func danger_length() -> int:
	return strike_length()


## Quiet frames before visit [param number]. Spread by a multiplier, so fights
## don't settle into a beat.
static func wait_before(number: int) -> int:
	return MIN_WAIT + (number * 389 + 211) % (MAX_WAIT - MIN_WAIT + 1)


## Frames since the strike began; negative before it.
func strike_frame() -> int:
	return frame - wait_before(visit) - WARNING


func save_state() -> Array:
	return [clock, visit, frame, struck]


func load_state(state: Array) -> void:
	clock = state[0]
	visit = state[1]
	frame = state[2]
	struck = state[3]
	pose(_NOBODY)


func warned_for() -> int:
	var since := strike_frame() + WARNING
	return since if enabled and since >= 0 and since < WARNING + danger_length() else -1


func danger_in() -> int:
	return maxi(-strike_frame(), 0) if warned_for() >= 0 else -1


## Hits every fighter touching the capsule from [param from] to [param to]
## (units), once per visit. [param direction] is which way it knocks them.
func hit_all(hitbox: HitboxData, from: Vector2, to: Vector2, direction: int, by: String,
		fighters: Array[Fighter], damage_multiplier: float) -> void:
	var active := ActiveHitbox.new(hitbox, from, to)
	for fighter in fighters:
		var bit := 1 << fighter.player_slot
		if struck & bit == 0 and HitResolver.hit_by_stage(active, direction, by, fighter, damage_multiplier):
			struck |= bit


## With hitboxes shown: the zones, while the hazard warns and strikes.
func draw_debug() -> void:
	var zones: Array[Rect2] = []
	if DebugSettings.show_hitboxes and danger_in() >= 0:
		zones = danger_zones()
	for mesh in _debug:
		mesh.hide()
	for i in zones.size():
		if i >= _debug.size():
			var mesh := MeshInstance3D.new()
			mesh.mesh = BoxMesh.new()
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(mesh)
			_debug.append(mesh)
		var mesh := _debug[i]
		var zone := zones[i]
		(mesh.mesh as BoxMesh).size = Vector3(zone.size.x, zone.size.y, 10.0) / Units.PER_METER
		mesh.material_override = FighterDebugDraw.shape_material(Color(1.0, 0.1, 0.1, 0.35 if danger_in() == 0 else 0.15))
		var middle := zone.get_center() / Units.PER_METER
		mesh.global_position = Vector3(middle.x, middle.y, 0.0)
		mesh.show()
