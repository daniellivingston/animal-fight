class_name BoaHazard
extends TimedHazard
## The Amazon's tree boa. It sleeps on a branch over the right edge. Now and
## then it wakes: leaves rain down for 1.75 seconds while it draws its head
## back and the right raft drifts out. After the strike the raft swings in,
## briefly leaving a small gap to the left raft, then swings home.
##
## The raft's position follows the same saved counters as the strike.

## The head comes down, one point of [constant _STRIKE_PATH] per frame, and bites.
const STRIKE := 9
## It hangs there for a moment, harmless.
const HOLD := 18
## It climbs back.
const RETURN := 66

const _TUG_OUT := 10.0
const _SWING_IN := -48.0
const _SWING_DIP := 2.8
const _BRACE := 12
const _SWING_FRAMES := 65
const _BRIDGE_FRAMES := 48
const _RESET_FRAMES := 58

## Position of the head on each frame of the strike, in units.
const _STRIKE_PATH: Array[Vector2] = [
	Vector2(74.0, 41.0), Vector2(72.0, 29.0), Vector2(70.5, 16.0), Vector2(70.0, 8.0), Vector2(70.0, 6.5),
	Vector2(70.0, 6.5), Vector2(70.0, 6.5), Vector2(70.0, 6.5), Vector2(70.0, 6.5),
]

## Meters: the branch it lies on, the head asleep, drawn back and at the bottom.
const _BRANCH := Vector3(8.4, 5.36, -1.6)
const _ASLEEP := Vector3(7.25, 4.2, -0.95)
const _READY := Vector3(8.05, 4.55, -0.7)
const _BITE_DEPTH := 0.3
const _BODY_LENGTH := 7.5
const _COIL_RADIUS := 0.42

@export var skeleton_root: Node3D
@export var leaves: MeshInstance3D
@export var raft: SoftPlatform
@export var boa_material: Material

var _bite := HitboxData.new()
var _skeleton: Skeleton3D
var _bones := 0
var _jaw := -1
var _jaw_offset := Transform3D()
var _age := 0


func _init() -> void:
	_bite.damage = 9.0
	_bite.angle = 68
	_bite.base_knockback = 48.0
	_bite.knockback_growth = 66.0
	_bite.radius = 8.0


func _ready() -> void:
	for node in skeleton_root.find_children("*", "MeshInstance3D", true, false):
		var body := node as MeshInstance3D
		body.material_override = boa_material
		# The bones move it far from where it was modelled.
		body.custom_aabb = AABB(Vector3(-12.0, -12.0, -12.0), Vector3(24.0, 24.0, 24.0))
	_skeleton = skeleton_root.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	_skeleton.top_level = true
	_skeleton.global_transform = Transform3D()
	_jaw = _skeleton.find_bone("jaw")
	_bones = _skeleton.get_bone_count() - 1
	_jaw_offset = _skeleton.get_bone_rest(_jaw)
	sync_visuals()


#region Simulation

func step(fighters: Array[Fighter], damage_multiplier: float) -> void:
	if enabled:
		super(fighters, damage_multiplier)
	elif raft.offset != Vector2.ZERO:
		pose(fighters)


func strike_length() -> int:
	return STRIKE + _SWING_FRAMES + _BRIDGE_FRAMES + _RESET_FRAMES


func danger_length() -> int:
	return STRIKE


func strike(at: int, fighters: Array[Fighter], damage_multiplier: float) -> void:
	if at < STRIKE:
		hit_all(_bite, _STRIKE_PATH[maxi(at - 1, 0)], _STRIKE_PATH[at], -1, "Tree boa", fighters, damage_multiplier)


func danger_zone() -> Rect2:
	return Rect2(62.0, 0.0, 16.0, 46.0)


func pose(riders: Array[Fighter]) -> void:
	var at := strike_frame()
	var offset := Vector2.ZERO
	if enabled:
		if at < STRIKE:
			offset.x = _TUG_OUT * smoothstep(-WARNING, -_BRACE, at)
		else:
			var after := at - STRIKE
			var swing := smoothstep(0, _SWING_FRAMES, after)
			var bridge_end := _SWING_FRAMES + _BRIDGE_FRAMES
			var reset := smoothstep(bridge_end, bridge_end + _RESET_FRAMES, after)
			offset.x = lerpf(lerpf(_TUG_OUT, _SWING_IN, swing), 0.0, reset)
			# Each swing is lowest at its midpoint and level at its ends.
			offset.y = -4.0 * _SWING_DIP * (swing * (1.0 - swing) + reset * (1.0 - reset))
	raft.place(offset, false, riders)

#endregion


#region Visuals

func sync_visuals() -> void:
	_age += 1
	var bite := strike_frame() if enabled else -WARNING - 1
	var warned := bite + WARNING
	var breath := sin(_age * 0.035)
	var head := _ASLEEP + Vector3(0.05 * sin(_age * 0.021), 0.05 * breath, 0.05 * cos(_age * 0.017))
	var look := Vector3(-0.72, -0.42 + 0.06 * breath, 0.52)
	var turns := 1.55
	var jaw := 0.0
	if warned >= 0 and bite < 0:
		# Wakes, then draws back and trembles.
		var t := smoothstep(0.0, 1.0, clampf(warned / 55.0, 0.0, 1.0))
		var tremble := smoothstep(55.0, WARNING, warned)
		head = head.lerp(_READY, t) + Vector3(0.03 * sin(_age * 1.9), 0.02 * sin(_age * 2.3), 0.0) * tremble
		look = look.lerp(Vector3(-0.42, -0.88, 0.22), t)
		jaw = 0.75 * smoothstep(70.0, WARNING, warned)
	elif bite >= 0:
		var at := _STRIKE_PATH[mini(bite, STRIKE - 1)] / Units.PER_METER
		var down := Vector3(at.x, at.y, _BITE_DEPTH)
		var up := smoothstep(0.0, 1.0, clampf(float(bite - STRIKE - HOLD) / RETURN, 0.0, 1.0))
		head = down.lerp(head, up)
		look = Vector3(-0.2, -0.97, 0.1).lerp(look, up)
		turns = lerpf(lerpf(1.55, 0.35, clampf((bite + 1) / 4.0, 0.0, 1.0)), 1.55, up)
		jaw = 1.0 if bite < 3 else maxf(0.12 - up, 0.0)
	_pose(head, look.normalized(), turns, jaw)
	leaves.visible = warned >= 0 and bite < STRIKE + HOLD + RETURN
	if leaves.visible:
		(leaves.material_override as ShaderMaterial).set_shader_parameter(&"age", warned / 60.0)
	draw_debug()


## Bends the snake along a curve: tail along the branch, [param turns] coils
## around it, then hanging free to [param head].
func _pose(head: Vector3, look: Vector3, turns: float, jaw: float) -> void:
	var points := PackedVector3Array()
	points.append(_BRANCH + Vector3(1.9, 0.33, -0.2))
	points.append(_BRANCH + Vector3(1.5, 0.40, -0.12))
	var steps := maxi(int(turns * 14.0), 4)
	for i in steps + 1:
		var t := float(i) / steps
		var angle := PI * 0.5 - TAU * (turns * t) - PI * 0.75
		points.append(_BRANCH + Vector3(1.15 - 1.6 * t, 0.06 + _COIL_RADIUS * 1.12 * sin(angle), _COIL_RADIUS * cos(angle)))
	# From the last coil to the head: a cubic that leaves along the coil.
	var from := points[points.size() - 1]
	var leave := (from - points[points.size() - 2]).normalized()
	var reach := from.distance_to(head)
	var slack := maxf(_BODY_LENGTH - _length(points) - reach, 0.0)
	var handle := clampf(reach * 0.45 + slack * 0.55, 0.3, 2.2)
	for i in range(1, 17):
		points.append(from.bezier_interpolate(from + leave * handle, head - look * handle, head, i / 16.0))

	var total := _length(points)
	var up := Vector3(0.0, 1.0, 0.0)
	var walked := 0.0
	var segment := 0
	var parent := Transform3D()
	for i in _bones:
		var target := total * i / (_bones - 1)
		while segment < points.size() - 2 and walked + points[segment].distance_to(points[segment + 1]) < target:
			walked += points[segment].distance_to(points[segment + 1])
			segment += 1
		var length := points[segment].distance_to(points[segment + 1])
		var t := clampf((target - walked) / maxf(length, 0.0001), 0.0, 1.0)
		var at := points[segment].lerp(points[segment + 1], t)
		var before := points[maxi(segment - 1, 0)] if t < 0.5 else points[segment]
		var after := points[segment + 1] if t < 0.5 else points[mini(segment + 2, points.size() - 1)]
		var along := look if i == _bones - 1 else (after - before).normalized()
		# Carry the back's direction along the curve, so the body never twists;
		# the head turns its back away from the way it looks.
		var side := along.cross(up)
		if side.length_squared() > 0.0001:
			up = side.cross(along).normalized()
		if i > _bones - 7:
			var top := Vector3(0.75, 0.55, 0.3)
			up = up.lerp((top - along * top.dot(along)).normalized(), 0.4).normalized()
			up = (up - along * up.dot(along)).normalized()
		var pose := Transform3D(Basis(along, up, along.cross(up)), at)
		_set_bone(i, parent, pose)
		parent = pose
	var hinge := parent * _jaw_offset
	hinge.basis = parent.basis.rotated(parent.basis.z.normalized(), -0.85 * jaw)
	_set_bone(_jaw, parent, hinge)


func _set_bone(bone: int, parent: Transform3D, pose: Transform3D) -> void:
	var local := parent.affine_inverse() * pose
	_skeleton.set_bone_pose_position(bone, local.origin)
	_skeleton.set_bone_pose_rotation(bone, local.basis.get_rotation_quaternion())


static func _length(points: PackedVector3Array) -> float:
	var total := 0.0
	for i in points.size() - 1:
		total += points[i].distance_to(points[i + 1])
	return total

#endregion
