class_name BoaHazard
extends StageHazard
## The Amazon's tree boa. It sleeps on a branch over the right edge. Now and
## then it wakes: leaves rain down for 1.75 seconds while it draws its head
## back, then it strikes straight down past the platform, and climbs back up.
##
## The fight only knows a frame counter and who was already hit; the snake's
## body is a curve drawn from those.

## Frames between two visits (it varies, the same way in every fight).
const MIN_WAIT := 840
const MAX_WAIT := 1440
## Leaves fall and the head draws back.
const WARNING := 105
## The head comes down, one point of [constant _STRIKE_PATH] per frame, and bites.
const STRIKE := 9
## It hangs there for a moment, harmless.
const HOLD := 18
## It climbs back.
const RETURN := 66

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
@export var boa_material: Material

## Which visit this is, frames since the last one ended, and a bit per player
## slot already bitten this time.
var visit := 0
var frame := 0
var bitten := 0

var _bite := HitboxData.new()
var _skeleton: Skeleton3D
var _bones := 0
var _jaw := -1
var _jaw_offset := Transform3D()
var _age := 0
var _debug: MeshInstance3D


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

func reset() -> void:
	visit = 0
	frame = 0
	bitten = 0


func step(fighters: Array[Fighter], damage_multiplier: float) -> void:
	if not enabled:
		return
	frame += 1
	var bite := bite_frame()
	if bite >= 0 and bite < STRIKE:
		var to := _STRIKE_PATH[bite]
		var from := _STRIKE_PATH[maxi(bite - 1, 0)]
		var hitbox := ActiveHitbox.new(_bite, from, to)
		for fighter in fighters:
			var bit := 1 << fighter.player_slot
			if bitten & bit == 0 and HitResolver.hit_by_stage(hitbox, -1, "Tree boa", fighter, damage_multiplier):
				bitten |= bit
	elif bite >= STRIKE + HOLD + RETURN:
		visit += 1
		frame = 0
		bitten = 0


## Frames it sleeps before visit [param number]. Spread by a multiplier, so
## fights don't settle into a beat.
static func wait_before(number: int) -> int:
	return MIN_WAIT + (number * 389 + 211) % (MAX_WAIT - MIN_WAIT + 1)


## Frames since the strike began; negative before it.
func bite_frame() -> int:
	return frame - wait_before(visit) - WARNING


func save_state() -> Array:
	return [visit, frame, bitten]


func load_state(state: Array) -> void:
	visit = state[0]
	frame = state[1]
	bitten = state[2]


func danger_zone() -> Rect2:
	return Rect2(62.0, 0.0, 16.0, 46.0)


func warned_for() -> int:
	var since := bite_frame() + WARNING
	return since if enabled and since >= 0 and since < WARNING + STRIKE else -1


func danger_in() -> int:
	return maxi(-bite_frame(), 0) if warned_for() >= 0 else -1

#endregion


#region Visuals

func sync_visuals() -> void:
	_age += 1
	var bite := bite_frame() if enabled else -WARNING - 1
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
	_draw_debug(warned, bite)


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


## With hitboxes shown: the zone while it warns, the bite while it's out.
func _draw_debug(warned: int, bite: int) -> void:
	var shown := DebugSettings.show_hitboxes and warned >= 0 and bite < STRIKE
	if _debug:
		_debug.visible = shown
	if not shown:
		return
	if not _debug:
		_debug = MeshInstance3D.new()
		_debug.material_override = FighterDebugDraw.shape_material(Color(1.0, 0.1, 0.1, 0.3))
		_debug.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_debug)
	if bite < 0:
		var zone := danger_zone()
		var box := BoxMesh.new()
		box.size = Vector3(zone.size.x, zone.size.y, 1.0) / Units.PER_METER
		_debug.mesh = box
		var middle := zone.get_center() / Units.PER_METER
		_debug.global_position = Vector3(middle.x, middle.y, 0.0)
	else:
		var ball := SphereMesh.new()
		ball.radius = Units.to_meters(_bite.radius)
		ball.height = ball.radius * 2.0
		_debug.mesh = ball
		var at := _STRIKE_PATH[bite] / Units.PER_METER
		_debug.global_position = Vector3(at.x, at.y, 0.0)

#endregion
