extends Node3D
## A winter-coated Arctic fox that dozes on a distant pressure ridge.

const _COAT := Color("bbcadc")
const _MASK := Color("cbd9e3")
const _MITTENS := Color("9aaec7")
const _NOSE := Color("514f72")
const _EAR := Color("8991b0")
const _SIDES := 8
const _IDLE_PERIOD := 13.0

@export var paint: ShaderMaterial

var _head: MeshInstance3D
var _tail: MeshInstance3D
var _lids: MeshInstance3D
var _clock := 0.0


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var body := _surface()
	_loft(body, [Vector3(-0.91, 0.38, -0.06), Vector3(-0.60, 0.44, 0),
			Vector3(-0.14, 0.42, 0), Vector3(0.39, 0.44, -0.04), Vector3(0.57, 0.46, 0)],
			[Vector2(0.06, 0.10), Vector2(0.38, 0.43), Vector2(0.34, 0.37),
			Vector2(0.26, 0.30), Vector2(0.05, 0.07)], _COAT)
	# One little forepaw and a tucked haunch show in front of the coat.
	_loft(body, [Vector3(0.04, 0.12, 0.21), Vector3(0.34, 0.10, 0.29), Vector3(0.63, 0.10, 0.31)],
			[Vector2(0.11, 0.13), Vector2(0.10, 0.12), Vector2(0.05, 0.08)], _MITTENS)
	_loft(body, [Vector3(-0.77, 0.24, 0.22), Vector3(-0.55, 0.24, 0.31), Vector3(-0.28, 0.12, 0.34)],
			[Vector2(0.12, 0.11), Vector2(0.20, 0.19), Vector2(0.08, 0.10)], _COAT)
	_add_mesh("Body", body, self)

	var tail := _surface()
	_loft(tail, [Vector3(-0.27, -0.06, -0.08), Vector3(-0.11, -0.10, 0.22),
			Vector3(0.19, -0.13, 0.42), Vector3(0.64, -0.14, 0.49), Vector3(1.01, -0.13, 0.44),
			Vector3(1.20, -0.11, 0.34), Vector3(1.30, -0.08, 0.30)],
			[Vector2(0.04, 0.06), Vector2(0.12, 0.17), Vector2(0.19, 0.23), Vector2(0.18, 0.23),
			Vector2(0.14, 0.18), Vector2(0.07, 0.11), Vector2(0.02, 0.03)], _COAT.lightened(0.06))
	_tail = _add_mesh("Tail", tail, self)
	_tail.position = Vector3(-0.77, 0.31, 0.10)

	var head := _surface()
	_loft(head, [Vector3(-0.25, 0.01, 0), Vector3(-0.01, 0.07, 0),
			Vector3(0.25, 0.07, 0.04), Vector3(0.51, -0.04, 0.10), Vector3(0.66, -0.05, 0.12)],
			[Vector2(0.15, 0.18), Vector2(0.28, 0.30), Vector2(0.22, 0.24),
			Vector2(0.09, 0.10), Vector2(0.04, 0.05)], _MASK)
	_loft(head, [Vector3(0.56, -0.037, 0.12), Vector3(0.68, -0.025, 0.12), Vector3(0.716, -0.034, 0.12)],
			[Vector2(0.042, 0.061), Vector2(0.046, 0.061), Vector2(0.015, 0.026)], _NOSE)
	_ear(head, Vector3(0.13, 0.30, -0.18), 0.23)
	_ear(head, Vector3(-0.06, 0.26, 0.17), 0.29)
	_head = _add_mesh("Head", head, self)
	_head.position = Vector3(0.35, 0.50, 0.03)

	var eyes := _surface()
	_loft(eyes, [Vector3(-0.072, 0.0, -0.023), Vector3(0.018, 0.006, 0.011), Vector3(0.075, 0.017, -0.025)],
			[Vector2(0.007, 0.009), Vector2(0.040, 0.021), Vector2(0.006, 0.007)], _NOSE)
	_lids = _add_mesh("NearEye", eyes, _head)
	_lids.position = Vector3(0.211, 0.143, 0.270)
	_pose()


func _process(delta: float) -> void:
	_clock = fposmod(_clock + delta, _IDLE_PERIOD)
	_pose()


func _pose() -> void:
	var alert := smoothstep(3.2, 4.2, _clock) * (1.0 - smoothstep(6.0, 7.4, _clock))
	var tail_twitch := smoothstep(9.5, 9.8, _clock) * (1.0 - smoothstep(9.9, 10.6, _clock))
	_head.rotation.z = lerpf(-0.33, 0.21, alert) + 0.027 * sin(_clock * TAU / _IDLE_PERIOD * 4.0)
	_head.rotation.y = -0.10 - 0.24 * alert
	_lids.scale.y = 0.24 + 0.76 * alert
	_tail.rotation.y = -0.085 * sin(_clock * TAU / _IDLE_PERIOD * 3.0) - 0.19 * tail_twitch
	_tail.rotation.z = 0.10 * tail_twitch


func _ear(surface: SurfaceTool, at: Vector3, height: float) -> void:
	var outer := at + Vector3(-0.145, -0.055, 0.05)
	var inner := at + Vector3(0.13, -0.07, -0.024)
	var back := at + Vector3(-0.08, -0.06, -0.138)
	var tip := at + Vector3(-0.10, height, 0.007)
	var round_tip := tip + Vector3(0.079, -0.038, 0.015)
	_face(surface, outer, tip, round_tip, _COAT)
	_face(surface, outer, round_tip, inner, _COAT)
	_face(surface, outer, back, tip, _MITTENS)
	_face(surface, back, inner, round_tip, _MITTENS)
	_face(surface, back, round_tip, tip, _MITTENS)
	_face(surface, outer.lerp(inner, 0.21) + Vector3(0, 0.027, 0.008),
			round_tip.lerp(at, 0.25) + Vector3(0, 0, 0.011),
			inner.lerp(outer, 0.21) + Vector3(0, 0.036, 0.008), _EAR)


func _loft(surface: SurfaceTool, centers: PackedVector3Array, radii: PackedVector2Array, fur: Color) -> void:
	for i: int in centers.size() - 1:
		for side: int in _SIDES:
			var a := TAU * side / _SIDES
			var b := TAU * (side + 1) / _SIDES
			var p := centers[i] + Vector3(0, cos(a) * radii[i].x, sin(a) * radii[i].y)
			var q := centers[i] + Vector3(0, cos(b) * radii[i].x, sin(b) * radii[i].y)
			var r := centers[i + 1] + Vector3(0, cos(a) * radii[i + 1].x, sin(a) * radii[i + 1].y)
			var s := centers[i + 1] + Vector3(0, cos(b) * radii[i + 1].x, sin(b) * radii[i + 1].y)
			var shade := fur.lerp(Color("767995"), 0.33 - 0.27 * cos((a + b) * 0.5))
			_face(surface, p, q, s, shade)
			_face(surface, p, s, r, shade.lightened(0.025))
			if i == 0:
				_face(surface, p, centers[0], q, shade)
			if i == centers.size() - 2:
				_face(surface, r, s, centers[-1], shade)


func _face(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
	surface.set_color(color)
	surface.add_vertex(a)
	surface.add_vertex(b)
	surface.add_vertex(c)


func _surface() -> SurfaceTool:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	return surface


func _add_mesh(part_name: String, surface: SurfaceTool, parent: Node3D) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.name = part_name
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	part.mesh = surface.commit()
	part.material_override = paint
	parent.add_child(part)
	return part
