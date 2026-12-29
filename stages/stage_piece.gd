class_name StagePiece
extends StaticBody3D
## Ground that a [StageHazard] can move or take away: a floe that drifts, a
## stone that sinks, a ledge that crumbles. Needs a [BoxShape3D] child.
##
## A piece has no state of its own. Where it is follows from the hazard's saved
## state ([method StageHazard.pose]), so replayed frames put it back exactly.

## How close feet have to be to the top to count as standing on it, in meters.
const _TOUCH := 0.03

## Its mesh, moved along with it (modelled in place: at rest it sits at the origin).
@export var visual: Node3D

## How far it has moved from where the scene put it, in units.
var offset := Vector2.ZERO
## Taken away: nothing collides with it.
var gone := false

var _home := Vector3.ZERO
## Its box at rest, in meters: position is the bottom-left corner.
var _box := Rect2()


func _ready() -> void:
	collision_layer = _layer()
	collision_mask = 0
	_home = global_position
	for child in get_children():
		var shape := child as CollisionShape3D
		if shape and shape.shape is BoxShape3D:
			var size := (shape.shape as BoxShape3D).size * shape.global_basis.get_scale()
			_box = Rect2(shape.global_position.x - size.x * 0.5, shape.global_position.y - size.y * 0.5, size.x, size.y)
			return
	push_warning("%s has no BoxShape3D." % name)


## World height of its surface, in meters.
func get_top() -> float:
	return _box.end.y + offset.y / Units.PER_METER


## Where its box is now, in units.
func get_rect() -> Rect2:
	return Rect2(_box.position * Units.PER_METER + offset, _box.size * Units.PER_METER)


## Moves it to [param to] (units from its place in the scene), taking along the
## [param riders] who stand on it.
func place(to: Vector2, taken_away: bool, riders: Array[Fighter]) -> void:
	if to != offset:
		var moved := to - offset
		if not gone and not taken_away:
			for fighter in riders:
				if carries(fighter):
					fighter.global_position += Vector3(moved.x, moved.y, 0.0) / Units.PER_METER
		offset = to
		global_position = _home + Vector3(to.x, to.y, 0.0) / Units.PER_METER
		if visual:
			visual.position = Vector3(to.x, to.y, 0.0) / Units.PER_METER
	if taken_away != gone:
		gone = taken_away
		collision_layer = 0 if gone else _layer()


## Whether [param fighter] is standing on it.
func carries(fighter: Fighter) -> bool:
	if not fighter.grounded or gone or absf(fighter.global_position.y - get_top()) > _TOUCH:
		return false
	var slack := Units.to_meters(fighter.stats.radius) * 0.3
	var x := fighter.global_position.x - offset.x / Units.PER_METER
	return x >= _box.position.x - slack and x <= _box.end.x + slack


func _layer() -> int:
	return PhysicsLayers.WORLD
