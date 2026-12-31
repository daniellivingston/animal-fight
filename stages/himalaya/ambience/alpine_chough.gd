extends Node3D
## Small yellow-billed choughs alternate quick strokes and long glides over the far valley.

const _PERIOD := 24.0
const _BACK := Color("7e7f9e")
const _FLIGHT_FEATHERS := Color("5e607f")
const _BILL := Color("dbb874")
const _LEGS := Color("a37486")

@export var paint: ShaderMaterial
@export var phase := 0.0
@export var offset := Vector3.ZERO

var _left: MeshInstance3D
var _right: MeshInstance3D
var _time := 0.0


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var body := SurfaceTool.new()
	body.begin(Mesh.PRIMITIVE_TRIANGLES)
	_body_shape(body)
	_add_mesh("Body", body)
	_left = _wing(-1.0)
	_right = _wing(1.0)
	_pose()


func _process(delta: float) -> void:
	_time = fposmod(_time + delta, _PERIOD)
	_pose()


func _pose() -> void:
	var along := TAU * _time / _PERIOD + phase
	position = _path(along)
	# Transform the model's -Z along the path, then bank into the turn.
	var heading := _path(along + 0.02) - position
	rotation.y = atan2(-heading.x, -heading.z)
	rotation.x = atan2(heading.y, Vector2(heading.x, heading.z).length())
	rotation.z = -0.14 - 0.09 * cos(along * 2.0)
	var effort := smoothstep(0.40, 0.85, sin(along * 4.0 + 1.65))
	var stroke := sin(along * 42.0 + phase * 4.0)
	var wing_angle := lerpf(0.10, -0.13 + 0.74 * stroke, effort)
	_left.rotation.z = -wing_angle
	_right.rotation.z = wing_angle


func _path(along: float) -> Vector3:
	return offset + Vector3(15.3 * sin(along), 4.97 + 0.76 * sin(along * 2.0 + 0.8), -18.2 + 4.8 * cos(along))


func _wing(side: float) -> MeshInstance3D:
	# The five outer primaries are cut into the tapered tip, rather than
	# painted onto a flat triangle. A raised elbow gives the wing two planes.
	const EDGE := [
		Vector3(0.0, 0, -0.17), Vector3(0.32, 0.05, -0.26),
		Vector3(0.66, 0.04, -0.20), Vector3(0.90, 0.00, -0.04),
		Vector3(1.00, -0.02, 0.067), Vector3(0.91, -0.013, 0.085),
		Vector3(0.965, -0.03, 0.15), Vector3(0.862, -0.026, 0.14),
		Vector3(0.896, -0.04, 0.212), Vector3(0.79, -0.039, 0.187),
		Vector3(0.806, -0.05, 0.256), Vector3(0.665, -0.042, 0.228),
		Vector3(0.677, -0.05, 0.266), Vector3(0.45, -0.018, 0.20),
		Vector3(0.0, 0, 0.17),
	]
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var elbow := Vector3(side * 0.39, 0.082, -0.016)
	for i: int in EDGE.size():
		var a: Vector3 = EDGE[i]
		var b: Vector3 = EDGE[(i + 1) % EDGE.size()]
		a.x *= side
		b.x *= side
		var color := _BACK.lerp(_FLIGHT_FEATHERS, smoothstep(-0.17, 0.24, (a.z + b.z) * 0.5))
		_face(surface, elbow, a, b, color.darkened(0.035 * (i % 2)))
	var wing := _add_mesh("WestWing" if side < 0.0 else "EastWing", surface)
	wing.position.x = 0.105 * side
	return wing


func _body_shape(surface: SurfaceTool) -> void:
	var bill_tip := Vector3(0, 0.047, -0.58)
	var brow := Vector3(0, 0.19, -0.34)
	var bill_base := Vector3(0, 0.11, -0.439)
	var throat := Vector3(0, -0.047, -0.362)
	var rump := Vector3(0, 0.03, 0.37)
	var spine := Vector3(0, 0.156, 0.031)
	var breast := Vector3(0, -0.149, -0.12)
	for side: float in [-1.0, 1.0]:
		var cheek := Vector3(side * 0.102, 0.067, -0.315)
		var neck := Vector3(side * 0.094, 0.042, -0.22)
		var shoulder := Vector3(side * 0.137, -0.034, -0.068)
		var flank := Vector3(side * 0.105, -0.028, 0.208)
		var jaw := Vector3(side * 0.057, 0.037, -0.419)
		_face(surface, brow, bill_base, cheek, _BACK)
		_face(surface, cheek, bill_base, jaw, _BACK)
		_face(surface, bill_base, bill_tip, jaw, _BILL)
		_face(surface, throat, cheek, jaw, _FLIGHT_FEATHERS)
		_face(surface, throat, cheek, neck, _FLIGHT_FEATHERS)
		_face(surface, cheek, spine, brow, _BACK)
		_face(surface, cheek, neck, spine, _BACK)
		_face(surface, neck, spine, shoulder, _BACK)
		_face(surface, spine, shoulder, flank, _BACK)
		_face(surface, spine, flank, rump, _BACK)
		_face(surface, throat, neck, breast, _FLIGHT_FEATHERS)
		_face(surface, breast, neck, shoulder, _FLIGHT_FEATHERS)
		_face(surface, breast, shoulder, flank, _FLIGHT_FEATHERS)
		_face(surface, breast, flank, rump, _FLIGHT_FEATHERS)
		_face(surface, rump, Vector3(side * 0.14, -0.045, 0.59), Vector3(0, -0.033, 0.56), _FLIGHT_FEATHERS)
		_face(surface, rump, Vector3(side * 0.14, -0.045, 0.59), flank, _BACK.darkened(0.07))
		_face(surface, Vector3(side * 0.067, -0.1, 0.036), Vector3(side * 0.081, -0.128, 0.19),
				Vector3(side * 0.041, -0.123, 0.145), _LEGS)


func _face(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
	surface.set_color(color)
	surface.add_vertex(a)
	surface.add_vertex(b)
	surface.add_vertex(c)


func _add_mesh(part_name: String, surface: SurfaceTool) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.name = part_name
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	part.mesh = surface.commit()
	part.material_override = paint
	add_child(part)
	return part
