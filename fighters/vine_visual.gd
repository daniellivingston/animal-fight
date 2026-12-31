class_name VineVisual
extends MoveVisual
## A vine for a move that swings or climbs. It hangs from a place in the air that
## stays put ([member path], from where the fighter was on the first frame), drops
## down to the hand, bends with it while it's held, and swings away afterwards.
##
## The node itself is at the hand and the shader bends the mesh from there to the
## anchor, so the vine stays in the hand between two physics frames, too.

const _ANCHOR := &"anchor"
const _TRAIL := &"trail"
const _LENGTH := &"rope_length"
const _CLEAR := &"clearance"
## Meters the loose end is dragged behind per unit/frame, and how fast it follows.
const _DRAG := 0.28
const _FOLLOW := 0.22
## How the empty vine swings on: radians per frame, and what's left of it each frame.
const _SWAY := 0.11
const _DAMPING := 0.96
## The bounds the mesh was measured in don't know how far it bends.
const _REACH := 16.0

## The bones that hold it. With two of them, the upper one counts.
@export var hands: Array[StringName] = [&"handR"]
## From the joint of a hand to its palm, in meters.
@export var palm := Vector3.ZERO
## The first and the last frame it's held.
@export var grab_frame := 5
@export var let_go_frame := 20
## In units, from the anchor to the tip.
@export var length := 90.0
## Keeps the loose end this far beside the body, in units, on the side of the right hand.
@export var clearance := 0.0

var _trail := Vector2.ZERO
## From the anchor to the hand when it was held last.
var _hold := Vector3.ZERO


func _ready() -> void:
	super()
	for node in find_children("*", "MeshInstance3D", true, false):
		(node as MeshInstance3D).custom_aabb = AABB(Vector3.ONE * -_REACH, Vector3.ONE * 2.0 * _REACH)


func _place(frame: int, fighter: Fighter, aim: Vector2, yaw: float) -> void:
	super(frame, fighter, aim, yaw)
	var anchor := global_position
	var shown_length := Units.to_meters(length)
	var free := frame - let_go_frame
	if free <= 0:
		_hold = _grip() - anchor
		global_position = anchor + _hold
		shown_length *= smoothstep(0.0, grab_frame, frame)
	else:
		var swing := cos(free * _SWAY) * pow(_DAMPING, free)
		var level := Vector2(_hold.x, _hold.z) * swing
		var drop := sqrt(maxf(_hold.length_squared() - level.length_squared(), 0.0))
		shown_length *= 1.0 - pow(float(free) / (last_frame - let_go_frame + 1), 2.0)
		global_position = anchor + Vector3(level.x, -drop, level.y)
	global_basis = Basis.IDENTITY

	if frame == first_frame:
		_trail = Vector2.ZERO
	elif fighter.hitlag_frames == 0:
		_trail = _trail.lerp(-fighter.velocity_self * _DRAG if free <= 0 else Vector2.ZERO, _FOLLOW)
	for shader in _shaders:
		shader.set_shader_parameter(_ANCHOR, anchor)
		shader.set_shader_parameter(_TRAIL, _trail)
		shader.set_shader_parameter(_LENGTH, shown_length)
		shader.set_shader_parameter(_CLEAR, Units.to_meters(clearance) * fighter.facing)


## Where the palm is. Hand over hand, it passes from one to the other as they cross.
func _grip() -> Vector3:
	var model := get_parent() as KeyframedFighterModel
	var first := model.bone_point(hands[0], palm)
	if hands.size() < 2:
		return first
	var second := model.bone_point(hands[1], palm)
	return second.lerp(first, smoothstep(-0.25, 0.25, first.y - second.y))
