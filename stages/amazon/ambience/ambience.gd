@tool
extends Node3D
## Epiphytes on the kapoks and a pair of blue morphos in the west understory.

const PAINT := preload("res://stages/amazon/ambience/paint.gdshader")
const AUBURN := Color("92634c")
const COPPER := Color("c48b68")
const FLIGHT_CENTERS: Array[Vector3] = [Vector3(-7.95, 4.15, -7.45), Vector3(-6.3, 4.85, -9.7)]

var _morphos: Array[MeshInstance3D] = []
var _seconds := 0.0


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var paint := ShaderMaterial.new()
	paint.shader = PAINT
	var plants := SurfaceTool.new()
	plants.begin(Mesh.PRIMITIVE_TRIANGLES)
	var shade := Color("476f4b")
	var light := Color("83965d")
	_rosette(plants, Vector3(-10.04, 3.94, -7.70), 1.04, 0.2, shade, light, true)
	_rosette(plants, Vector3(-10.38, 3.62, -7.74), 0.70, 2.2, shade, light, false)
	_trailer(plants, Vector3(-9.97, 3.77, -7.65), shade, light)
	_rosette(plants, Vector3(-10.78, 1.42, -7.86), 0.82, 1.6, shade, light, false)
	_rosette(plants, Vector3(9.08, 1.36, -9.72), 0.87, 0.7, shade, light, true)
	_rosette(plants, Vector3(9.47, 1.16, -9.74), 0.59, 3.2, shade, light, false)
	_rosette(plants, Vector3(-2.28, 2.11, -20.70), 1.08, 0.5, Color("89754b"), Color("ab975f"), false)
	_add_mesh("KapokEpiphytes", plants.commit(), paint)
	var morpho := _morpho()
	_morphos.append(_add_mesh("Morpho", morpho, paint))
	_morphos.append(_add_mesh("SecondMorpho", morpho, paint))
	_morphos[1].scale = Vector3.ONE * 0.84
	_process(0.0)
	set_process(not Engine.is_editor_hint())


func _process(delta: float) -> void:
	_seconds = fposmod(_seconds + delta, 80.0)
	for i: int in _morphos.size():
		var phase := TAU * _seconds / 8.0 + float(i) * 1.72
		var offset := Vector3(0.86 * sin(phase), 0.19 * cos(phase * 2.0), 0.37 * cos(phase))
		_morphos[i].position = FLIGHT_CENTERS[i] + offset
		_morphos[i].rotation = Vector3(-0.35 + 0.24 * sin(phase), atan2(0.37 * sin(phase), 0.86 * cos(phase)), -0.16 * sin(phase * 2.0))


func _add_mesh(mesh_name: String, mesh: Mesh, paint: Material) -> MeshInstance3D:
	var view := MeshInstance3D.new()
	view.name = mesh_name
	view.mesh = mesh
	view.material_override = paint
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	view.extra_cull_margin = 0.3
	add_child(view)
	return view


func _rosette(surface: SurfaceTool, base: Vector3, size: float, yaw: float, shade: Color, light: Color, bloom: bool) -> void:
	for i: int in 9:
		var angle := yaw + float(i) * 2.39996
		var side := Vector3(cos(angle), 0.0, sin(angle))
		var spread := size * (0.2 + 0.08 * float(i))
		var rise := size * (0.77 - 0.13 * float(i))
		var tip := base + side * spread + Vector3.UP * rise
		var blade_color := shade.lerp(light, 0.38 + 0.24 * sin(angle * 2.0))
		_blade(surface, base, tip, side.cross(Vector3.UP) * size * 0.155, blade_color, light)
	if not bloom:
		return
	var top := base + Vector3(0.11, 0.84, 0.12) * size
	_stem(surface, base, top, 0.025 * size, shade)
	for i: int in 8:
		var foot := base.lerp(top, 0.34 + float(i) * 0.088)
		var angle := yaw + float(i) * 2.39996
		var side := Vector3(cos(angle), 0.0, sin(angle))
		var tip := foot + (side * (0.24 - float(i) * 0.020) + Vector3.UP * 0.20) * size
		_blade(surface, foot, tip, side.cross(Vector3.UP) * size * 0.077, AUBURN, COPPER)


func _trailer(surface: SurfaceTool, base: Vector3, shade: Color, light: Color) -> void:
	var last := base
	for i: int in 7:
		var t := float(i + 1) / 7.0
		var point := base + Vector3(0.32 * sin(PI * t), -1.32 * t, 0.23 * t)
		_stem(surface, last, point, 0.024 - 0.012 * t, shade.darkened(0.22))
		var side := 1.0 if i % 2 == 0 else -1.0
		var tip := point + Vector3(side * (0.38 - 0.18 * t), -0.30 + 0.12 * t, 0.18)
		_blade(surface, point, tip, Vector3(0.067, 0.065 * side, 0.012), shade, light)
		last = point


func _stem(surface: SurfaceTool, base: Vector3, tip: Vector3, width: float, pigment: Color) -> void:
	var edge := (tip - base).cross(Vector3.BACK).normalized() * width
	_triangle(surface, base - edge, base + edge, tip + edge * 0.72, pigment, pigment.lightened(0.07), pigment)
	_triangle(surface, base - edge, tip + edge * 0.72, tip - edge * 0.72, pigment, pigment, pigment.darkened(0.18))


func _blade(surface: SurfaceTool, base: Vector3, tip: Vector3, width: Vector3, shade: Color, light: Color) -> void:
	var mid := base.lerp(tip, 0.46)
	var ridge := mid + Vector3(0.0, 0.15, 0.9) * width.length() * 0.58
	var left := mid - width
	var right := mid + width
	var root := shade.darkened(0.24)
	_triangle(surface, base, left, ridge, root, shade, light)
	_triangle(surface, left, tip, ridge, shade, light.lerp(shade, 0.48), light)
	_triangle(surface, base, ridge, right, root, light, shade.darkened(0.10))
	_triangle(surface, ridge, tip, right, light, light.lerp(shade, 0.48), shade.darkened(0.10))


func _morpho() -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ink := Color("385c59")
	for side: float in [-1.0, 1.0]:
		_wing(surface, side, Vector3(-0.074, -0.008, 0.095), [
			Vector3(-0.005, 0.0, 0.016), Vector3(-0.086, -0.027, 0.208),
			Vector3(-0.146, -0.021, 0.193), Vector3(-0.189, 0.0, 0.122),
			Vector3(-0.158, 0.008, 0.057), Vector3(-0.092, 0.0, 0.010),
		], Color("66968d"), ink)
		_wing(surface, side, Vector3(0.027, 0.021, 0.123), [
			Vector3(0.065, 0.0, 0.012), Vector3(0.127, 0.012, 0.168),
			Vector3(0.076, -0.003, 0.273), Vector3(-0.020, -0.008, 0.254),
			Vector3(-0.099, 0.006, 0.146), Vector3(-0.052, 0.0, 0.012),
		], Color("619b9d"), ink)
		_triangle(surface, Vector3(0.115, 0.0, 0.0), Vector3(-0.13, 0.0, 0.0), Vector3(-0.003, 0.0, side * 0.026), ink, ink, ink.lightened(0.08))
		_triangle(surface, Vector3(0.115, 0.0, 0.0), Vector3(-0.003, 0.0, side * 0.026), Vector3(-0.018, 0.035, 0.0), ink, ink, ink.lightened(0.18))
	return surface.commit()


func _wing(surface: SurfaceTool, side: float, center: Vector3, outline: Array[Vector3], color: Color, edge: Color) -> void:
	var flip := Vector3(1.0, 1.0, side)
	for i: int in outline.size():
		var a := outline[i]
		var b := outline[(i + 1) % outline.size()]
		var inner_a := center.lerp(a, 0.78)
		var inner_b := center.lerp(b, 0.80)
		var panel := color.lerp(edge, 0.20 + 0.13 * cos(float(i) * 2.4))
		_triangle(surface, a * flip, b * flip, inner_b * flip, edge, edge, panel, 1.0)
		_triangle(surface, a * flip, inner_b * flip, inner_a * flip, edge, panel, panel, 1.0)
		_triangle(surface, inner_a * flip, inner_b * flip, center * flip, panel, panel, color, 1.0)


func _triangle(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, ca: Color, cb: Color, cc: Color, hinge := 0.0) -> void:
	surface.set_uv(Vector2(hinge, 0.0))
	surface.set_color(ca)
	surface.add_vertex(a)
	surface.set_color(cb)
	surface.add_vertex(b)
	surface.set_color(cc)
	surface.add_vertex(c)
