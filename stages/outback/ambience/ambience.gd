extends Node3D
## Sandstone beds, spinifex and two budgerigars in a sparse wattle above the back cut.

const _PAINT := preload("res://stages/outback/ambience/sandstone.gdshader")
const _BARK := Color("a78a71")
const _CROWN := Color("cabd78")
const _BREAST := Color("a5a469")
const _OLIVE := Color("778460")
const _TAIL := Color("6e8b7d")
const _CLIFF_RING := [
	Vector2(-0.94, 0.17), Vector2(-0.64, 0.83), Vector2(-0.14, 1.0),
	Vector2(0.36, 0.93), Vector2(0.87, 0.64), Vector2(1.0, 0.15),
	Vector2(0.72, -0.65), Vector2(-0.55, -0.8),
]
# Each row is height, width inset, and warmer or cooler pigment.
const _BEDS := [
	Vector3(0.00, 1.00, -0.08), Vector3(0.21, 0.98, -0.05),
	Vector3(0.25, 1.02, 0.03), Vector3(0.29, 1.00, -0.06),
	Vector3(0.32, 0.91, -0.02), Vector3(0.49, 0.91, 0.00),
	Vector3(0.53, 0.95, 0.05), Vector3(0.57, 0.95, -0.045),
	Vector3(0.61, 0.81, -0.025), Vector3(0.76, 0.82, 0.035),
	Vector3(0.81, 0.86, 0.055), Vector3(0.84, 0.85, -0.03),
	Vector3(0.90, 0.71, -0.015), Vector3(0.98, 0.68, 0.045),
]

var _material := ShaderMaterial.new()
var _heads: Array[Node3D] = []
var _time := 0.0


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_material.shader = _PAINT
	var terrain := _surface()
	# Behind the playable cliffs: slope the shelves into the established gorge walls
	# and leave a clear view down the river between them.
	_terrace(terrain, Vector3(-10.65, -7.8, -9.05), Vector3(6.05, 8.05, 3.03), Color("bd7755"), 0.5)
	_terrace(terrain, Vector3(-16.1, -7.7, -14.2), Vector3(4.4, 10.35, 2.85), Color("c78360"), 2.9)
	_terrace(terrain, Vector3(11.65, -7.9, -10.2), Vector3(5.9, 8.75, 2.95), Color("bd7757"), 2.3)
	_terrace(terrain, Vector3(15.55, -7.7, -14.5), Vector3(4.85, 10.95, 3.0), Color("c38365"), 1.8)
	_terrace(terrain, Vector3(7.05, -3.45, -5.27), Vector3(1.57, 3.31, 1.1), Color("bd825e"), 3.4)
	_terrace(terrain, Vector3(8.33, -3.95, -5.39), Vector3(1.17, 3.07, 0.87), Color("b07758"), 1.1)
	_add_mesh(self, &"SandstoneBeds", terrain.commit())

	var scrub := _surface()
	_wattle(scrub)
	_spinifex(scrub, Vector3(6.53, -0.20, -5.01), 0.40, 0.1)
	_spinifex(scrub, Vector3(7.41, -0.29, -4.94), 0.32, 0.5)
	_spinifex(scrub, Vector3(8.56, -0.97, -5.09), 0.42, 2.1)
	_spinifex(scrub, Vector3(-10.40, 0.03, -8.93), 0.57, 0.3)
	_spinifex(scrub, Vector3(-9.25, -0.76, -7.76), 0.54, 1.8)
	_spinifex(scrub, Vector3(11.84, 0.65, -10.00), 0.43, 3.2)
	_spinifex(scrub, Vector3(11.06, 0.63, -9.84), 0.61, 2.4)
	_add_mesh(self, &"WattleAndSpinifex", scrub.commit())

	var bodies := _surface()
	var heads := _surface()
	_budgerigar(bodies, heads)
	var body_mesh := bodies.commit()
	var head_mesh := heads.commit()
	_place_bird(Vector3(7.81, 1.74, -5.05), -2.9, 1.08, body_mesh, head_mesh)
	_place_bird(Vector3(6.67, 1.26, -5.05), -0.44, 0.96, body_mesh, head_mesh)


func _process(delta: float) -> void:
	_time = fposmod(_time + delta, 7.5)
	for i in _heads.size():
		# A small, staggered preen and a slower glance between the perches.
		var beat := fposmod(_time + i * 3.1, 7.5)
		var preen := sin(PI * clampf((beat - 2.55) / 1.05, 0.0, 1.0)) ** 2
		_heads[i].rotation.z = -0.58 * preen + 0.052 * sin(beat * TAU / 7.5)
		_heads[i].rotation.y = -0.29 * preen + 0.32 * sin(beat * TAU / 7.5)


func _terrace(surface: SurfaceTool, base: Vector3, size: Vector3, sandstone: Color, phase: float) -> void:
	var rings := PackedVector3Array()
	var count := _CLIFF_RING.size()
	for bed: Vector3 in _BEDS:
		for i in count:
			var edge: Vector2 = _CLIFF_RING[i]
			var lean := sin(bed.x * 7.0 + phase) * 0.085
			var cut := sin(i * 2.71 + phase) * 0.07 + sin(i * 1.7 + bed.x * 8.0) * 0.04
			var x := size.x * (edge.x * (bed.y + cut) + lean) * 0.5
			var z := size.z * (edge.y * (bed.y + cut) - lean) * 0.5
			var y := size.y * (bed.x + 0.017 * sin(i * 2.6 + phase) + 0.014 * edge.x)
			rings.append(base + Vector3(x, y, z))
	var summit := base + Vector3(-size.x * 0.10, size.y, -size.z * 0.09)
	for i in count:
		var j := (i + 1) % count
		var facet := 0.039 * sin(i * 2.0 + phase)
		for row in _BEDS.size() - 1:
			var a := rings[count * row + i]
			var b := rings[count * row + j]
			var c := rings[count * (row + 1) + j]
			var d := rings[count * (row + 1) + i]
			var grade: float = _BEDS[row].z + facet
			var tone := sandstone.lerp(Color("e7ad7c"), 0.15 + 0.13 * d.y / size.y)
			var face := tone + Color(grade, grade * 0.91, grade * 0.68, 0.0)
			_triangle(surface, a, b, c, face, 1.0)
			_triangle(surface, a, c, d, face.lightened(0.018), 1.0)
		var top := count * (_BEDS.size() - 1)
		_triangle(surface, rings[top + i], rings[top + j], summit, sandstone.lightened(0.12 + facet), 1.0)


func _wattle(surface: SurfaceTool) -> void:
	var fork := Vector3(7.14, 0.87, -5.29)
	_branch(surface, Vector3(7.22, -0.25, -5.45), Vector3(7.02, 0.39, -5.38), 0.151, 0.109)
	_branch(surface, Vector3(7.02, 0.39, -5.38), fork, 0.109, 0.087)
	_branch(surface, fork, Vector3(7.58, 1.48, -5.12), 0.086, 0.048)
	_branch(surface, Vector3(7.58, 1.48, -5.12), Vector3(7.81, 1.71, -5.05), 0.048, 0.043)
	_branch(surface, Vector3(7.81, 1.71, -5.05), Vector3(8.09, 2.13, -5.19), 0.043, 0.018)
	_branch(surface, Vector3(8.09, 2.13, -5.19), Vector3(8.39, 2.38, -5.32), 0.018, 0.008)
	_branch(surface, fork, Vector3(6.91, 1.16, -5.17), 0.066, 0.046)
	_branch(surface, Vector3(6.91, 1.16, -5.17), Vector3(6.67, 1.23, -5.05), 0.046, 0.040)
	_branch(surface, Vector3(6.67, 1.23, -5.05), Vector3(6.35, 1.43, -5.10), 0.040, 0.013)
	_branch(surface, Vector3(6.35, 1.43, -5.10), Vector3(6.14, 1.63, -5.16), 0.013, 0.005)
	_branch(surface, Vector3(7.55, 1.44, -5.13), Vector3(7.41, 1.74, -5.31), 0.038, 0.014)
	_phyllodes(surface, Vector3(8.21, 2.24, -5.25), 0.6, 0.23)
	_phyllodes(surface, Vector3(6.24, 1.53, -5.14), 1.9, 0.19)
	_phyllodes(surface, Vector3(7.41, 1.73, -5.30), 1.2, 0.15)


func _branch(surface: SurfaceTool, base: Vector3, tip: Vector3, foot: float, end: float) -> void:
	var direction := (tip - base).normalized()
	var start := base - direction * foot * 0.36
	var finish := tip + direction * end * 0.30
	var right := direction.cross(Vector3.BACK).normalized()
	var front := right.cross(direction)
	for i in 6:
		var first := i * TAU / 6.0
		var second := (i + 1) * TAU / 6.0
		var a := right * cos(first) + front * sin(first)
		var b := right * cos(second) + front * sin(second)
		var tint := _BARK.lerp(Color("795f54"), 0.29 + cos(first) * 0.22)
		_triangle(surface, start + a * foot, start + b * foot, finish + b * end, tint)
		_triangle(surface, start + a * foot, finish + b * end, finish + a * end, tint.lightened(0.04))


func _phyllodes(surface: SurfaceTool, base: Vector3, phase: float, size: float) -> void:
	for i in 9:
		var angle := i * 2.40 + phase
		var radial := Vector3(cos(angle), 0.35 * sin(i * 0.94 + phase), sin(angle))
		var start := base + radial * (size * 0.30) + Vector3.UP * (i * 0.015)
		var middle := start + radial * (size * 0.48) + Vector3.UP * size * 0.35
		var end := start + radial * (size * (1.3 + 0.4 * sin(i * 1.4))) + Vector3.DOWN * size * 0.22
		var fold := Vector3(-radial.z * 0.048, 0.023, radial.x * 0.048)
		_triangle(surface, start, middle - fold, end, Color("7f835c"))
		_triangle(surface, start, middle + fold, end, Color("a1a16e"))


func _spinifex(surface: SurfaceTool, base: Vector3, size: float, phase: float) -> void:
	for i in 19:
		var angle := i * 2.39996 + phase
		var up := Vector3.UP * (0.55 + 0.37 * sin(i * 1.0 + phase))
		var radial := Vector3(cos(angle), 0, sin(angle)) * (0.70 + 0.23 * cos(i * 2.11))
		var across := Vector3(-radial.z, 0, radial.x) * 0.063
		var middle := base + (radial * 0.57 + up * 0.81) * size
		var end := base + (radial + up * 0.94) * size
		_triangle(surface, base, middle + across, middle, Color("97905b"))
		_triangle(surface, base, middle, middle - across, Color("8e8055"))
		_triangle(surface, middle + across, end, middle - across, Color("bcab70"))


func _place_bird(base: Vector3, yaw: float, size: float, body: ArrayMesh, head: ArrayMesh) -> void:
	var perch := Node3D.new()
	perch.name = &"Budgerigar"
	perch.position = base
	perch.rotation.y = yaw
	perch.scale = Vector3.ONE * size
	add_child(perch, true)
	_add_mesh(perch, &"ScallopedBody", body)
	var pivot := Node3D.new()
	pivot.name = &"HeadTilt"
	pivot.position = Vector3(0.062, 0.289, 0)
	perch.add_child(pivot)
	_add_mesh(pivot, &"YellowCrown", head)
	_heads.append(pivot)


func _budgerigar(body: SurfaceTool, head: SurfaceTool) -> void:
	_oval(body, Vector3(0, 0.212, 0), Vector3(0.130, 0.176, 0.107), _BREAST, 0.05)
	for side: float in [-1.0, 1.0]:
		var tail := Vector3(-0.230, -0.122, side * 0.023)
		_triangle(body, Vector3(-0.123, 0.210, side * 0.067), tail, Vector3(-0.037, 0.108, side * 0.057), _TAIL)
		_triangle(body, Vector3(-0.114, 0.173, side * 0.051), tail, Vector3(-0.037, 0.108, side * 0.057), _TAIL.darkened(0.14))
		_oval(body, Vector3(-0.069, 0.218, side * 0.079), Vector3(0.122, 0.123, 0.052), _OLIVE, 0.37)
		for i in 3:
			var x := -0.143 + 0.038 * i
			var y := 0.240 + 0.017 * i
			var z := side * (0.115 + 0.006 * i)
			_triangle(body, Vector3(x + 0.007, y + 0.031, z - side * 0.012), Vector3(x + 0.031, y - 0.017, z),
				Vector3(x + 0.025, y + 0.023, z), Color("5f7057"))
		_oval(body, Vector3(0.044, 0.031, side * 0.050), Vector3(0.025, 0.040, 0.017), Color("8a7d70"), 0.2)
		_oval(body, Vector3(0.040, 0.006, side * 0.055), Vector3(0.053, 0.021, 0.022), Color("8a7d70"), 0.4)
	_oval(head, Vector3(0, 0.064, 0), Vector3(0.109, 0.112, 0.098), _CROWN, 0.12)
	_oval(head, Vector3(0.093, 0.046, 0), Vector3(0.048, 0.037, 0.035), Color("ddd095"), 0.23)
	_oval(head, Vector3(0.114, 0.027, 0), Vector3(0.022, 0.029, 0.022), Color("b8a973"), 0.5)
	for side: float in [-1.0, 1.0]:
		_oval(head, Vector3(0.038, 0.033, side * 0.089), Vector3(0.032, 0.024, 0.014), _TAIL, 0.23)
		_oval(head, Vector3(0.051, 0.101, side * 0.076), Vector3(0.019, 0.020, 0.011), Color("5b594a"), 0.34)
		for i in 3:
			var y := 0.081 + 0.024 * i
			var z := side * (0.079 - 0.006 * i)
			_triangle(head, Vector3(-0.068, y - 0.006, z), Vector3(-0.036, y + 0.012, z + side * 0.012),
				Vector3(-0.065, y + 0.012, z), Color("8d905c"))


func _oval(surface: SurfaceTool, center: Vector3, radius: Vector3, tint: Color, phase: float) -> void:
	for i in 8:
		var first := i * TAU / 8.0 + phase
		var second := (i + 1) * TAU / 8.0 + phase
		var a := Vector3(cos(first), 0, sin(first)) * radius
		var b := Vector3(cos(second), 0, sin(second)) * radius
		var y := Vector3.UP * radius.y
		var shoulder := y * 0.61
		var color := tint.lightened(0.045 + 0.037 * sin(first))
		_triangle(surface, center + y, center + shoulder + a * 0.55, center + shoulder + b * 0.55, color.lightened(0.049))
		_triangle(surface, center + shoulder + a * 0.55, center + a, center + b, color)
		_triangle(surface, center + shoulder + a * 0.55, center + b, center + shoulder + b * 0.55, color)
		_triangle(surface, center + a, center - shoulder + a * 0.61, center + b, color.darkened(0.075))
		_triangle(surface, center + b, center - shoulder + a * 0.61, center - shoulder + b * 0.61, color.darkened(0.075))
		_triangle(surface, center - y, center - shoulder + a * 0.61, center - shoulder + b * 0.61, color.darkened(0.15))


func _surface() -> SurfaceTool:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	return surface


func _triangle(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, tint: Color, strata := 0.0) -> void:
	surface.set_color(Color(tint, strata))
	surface.add_vertex(a)
	surface.add_vertex(b)
	surface.add_vertex(c)


func _add_mesh(parent: Node3D, label: StringName, shape: ArrayMesh) -> void:
	var detail := MeshInstance3D.new()
	detail.name = label
	detail.mesh = shape
	detail.material_override = _material
	detail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(detail)
