@tool
extends Node3D
## Water-worn sandstone, wetland plants and fish in the moat beyond the causeway.

const PAINT := preload("res://stages/angkor/ambience/paint.gdshader")
const SHOAL := preload("res://stages/angkor/ambience/shoal.gdshader")
const WATER := -3.2
const FISH_CENTERS: Array[Vector2] = [Vector2(-11.8, -6.4), Vector2(12.2, -8.4)]
const JADE := Color("3f7665")
const MOON := Color("78a084")

var _shoal: MultiMesh
var _seconds := 0.0


func _ready() -> void:
	var shore := SurfaceTool.new()
	shore.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Roots follow the outer shoulders of the two nearest stone faces.
	_root(shore, [
		Vector3(-10.95, 2.75, -10.98), Vector3(-11.05, 2.38, -10.88),
		Vector3(-11.35, 1.96, -11.02), Vector3(-11.19, 1.60, -11.08),
		Vector3(-11.42, 1.18, -11.03), Vector3(-11.56, 0.63, -11.07),
		Vector3(-11.53, 0.14, -11.10), Vector3(-11.78, -0.49, -11.10),
		Vector3(-11.84, -1.10, -10.88), Vector3(-12.06, -1.71, -11.01),
	], 0.108)
	_root(shore, [
		Vector3(-11.42, 1.18, -11.04), Vector3(-11.79, 0.96, -11.08),
		Vector3(-11.96, 0.55, -11.28), Vector3(-12.32, 0.18, -11.32),
		Vector3(-12.49, -0.31, -11.29),
	], 0.050)
	_root(shore, [
		Vector3(11.92, 2.86, -14.21), Vector3(12.08, 2.48, -14.40),
		Vector3(12.46, 2.16, -14.31), Vector3(12.51, 1.77, -14.28),
		Vector3(12.44, 1.31, -14.13), Vector3(12.75, 0.99, -14.16),
		Vector3(12.85, 0.35, -14.21), Vector3(13.21, -0.23, -14.36),
	], 0.096)
	_root(shore, [
		Vector3(12.51, 1.77, -14.29), Vector3(12.79, 1.55, -14.29),
		Vector3(13.00, 1.31, -14.36), Vector3(13.16, 0.96, -14.60),
	], 0.052)
	_sedges(shore, Vector3(-11.05, 2.37, -10.92), 0.41, 0.53)
	_sedges(shore, Vector3(-11.42, 1.17, -11.09), 0.32, 1.8)
	_sedges(shore, Vector3(12.11, 2.46, -14.58), 0.45, 0.9)
	_sedges(shore, Vector3(12.43, 1.33, -14.25), 0.29, 1.9)

	# The stone fragments are half drowned, outside the causeway and below its ledges.
	_broken_stone(shore, Vector3(-12.5, WATER, -9.5), 0.89, -0.3)
	_broken_stone(shore, Vector3(-13.02, WATER - 0.04, -8.92), 0.37, 0.6)
	_broken_stone(shore, Vector3(12.9, WATER, -11.6), 0.67, 0.45)
	_broken_stone(shore, Vector3(13.59, WATER - 0.03, -11.16), 0.36, -0.32)
	_sedges(shore, Vector3(-12.72, WATER - 0.01, -9.28), 0.82, 0.15)
	_sedges(shore, Vector3(-13.17, WATER - 0.01, -9.22), 0.46, 2.4)
	_sedges(shore, Vector3(13.39, WATER - 0.01, -11.49), 0.92, 1.7)
	_sedges(shore, Vector3(13.64, WATER - 0.01, -11.89), 0.46, 0.9)
	_sedges(shore, Vector3(6.08, WATER - 0.01, -21.31), 0.54, 1.8)
	_sedges(shore, Vector3(6.68, WATER - 0.01, -21.57), 0.30, 0.25)
	_lily(shore, Vector3(-11.94, WATER + 0.034, -7.94), 0.31, 0.10, true)
	_lily(shore, Vector3(-12.39, WATER + 0.034, -8.20), 0.24, 2.53, false)
	_lily(shore, Vector3(-12.45, WATER + 0.034, -7.70), 0.18, -0.74, false)
	_lily(shore, Vector3(12.41, WATER + 0.034, -10.29), 0.28, 0.42, true)
	_lily(shore, Vector3(12.96, WATER + 0.034, -10.19), 0.23, 2.4, false)
	_lily(shore, Vector3(12.81, WATER + 0.034, -10.57), 0.17, 1.7, false)
	var bank := MeshInstance3D.new()
	bank.name = "DrownedStoneAndWaterPlants"
	bank.mesh = shore.commit()
	bank.material_override = _material(PAINT)
	bank.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(bank)

	_shoal = MultiMesh.new()
	_shoal.transform_format = MultiMesh.TRANSFORM_3D
	_shoal.mesh = _fish_mesh()
	_shoal.instance_count = FISH_CENTERS.size() * 3
	_shoal.custom_aabb = AABB(Vector3(-15, -3.3, -11), Vector3(31, 0.35, 6.5))
	var fish := MultiMeshInstance3D.new()
	fish.name = "Shoal"
	fish.multimesh = _shoal
	fish.material_override = _material(SHOAL)
	fish.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(fish)
	_process(0.0)
	set_process(not Engine.is_editor_hint())


func _process(delta: float) -> void:
	_seconds = fposmod(_seconds + delta, 112.0)
	for bank: int in FISH_CENTERS.size():
		var center := FISH_CENTERS[bank]
		var period := 14.0 + 2.0 * float(bank)
		for lane: int in 3:
			var phase := TAU * _seconds / period - float(lane) * 0.43 + float(bank) * 1.2
			var width := 1.05 + 0.11 * float(lane)
			var depth := 0.61 + 0.18 * float(lane)
			var origin := Vector3(center.x + width * sin(phase), WATER + 0.018, center.y + depth * cos(phase))
			var yaw := atan2(depth * sin(phase), width * cos(phase))
			var scale_factor := 1.16 - float(lane) * 0.15
			var basis := Basis(Vector3.UP, yaw).scaled(Vector3.ONE * scale_factor)
			_shoal.set_instance_transform(bank * 3 + lane, Transform3D(basis, origin))


func _material(shader: Shader) -> ShaderMaterial:
	var paint := ShaderMaterial.new()
	paint.shader = shader
	return paint


func _root(surface: SurfaceTool, knots: Array[Vector3], thickness: float) -> void:
	var ink := Color("456b5d")
	var rim := Color("799178")
	var left := knots[0] - Vector3.RIGHT * thickness
	var right := knots[0] + Vector3.RIGHT * thickness
	var ridge := knots[0] + Vector3.BACK * thickness
	for i: int in range(1, knots.size()):
		var point := knots[i]
		var width := thickness * (1.0 - float(i) / float(knots.size()))
		var side := (point - knots[i - 1]).cross(Vector3.BACK).normalized() * width
		# Point the same edge left along the whole profile.
		var next_left := point + side
		var next_right := point - side
		var next_ridge := point + Vector3.BACK * width
		var facet := rim.lerp(ink, 0.18 + 0.14 * cos(float(i) * 1.9))
		_triangle(surface, left, next_left, next_ridge, ink, ink, facet)
		_triangle(surface, left, next_ridge, ridge, ink, facet, rim)
		_triangle(surface, ridge, next_ridge, next_right, rim, facet, ink)
		_triangle(surface, ridge, next_right, right, rim, ink, ink)
		left = next_left
		right = next_right
		ridge = next_ridge


func _broken_stone(surface: SurfaceTool, center: Vector3, size: float, yaw: float) -> void:
	var rim := Color("648478")
	var shadow := Color("3a695d")
	var outline: Array[Vector3] = [
		Vector3(-0.72, 0.22, 0.24), Vector3(-0.46, 0.32, 0.42), Vector3(0.48, 0.32, 0.44),
		Vector3(0.73, 0.15, 0.21), Vector3(0.57, 0.17, -0.47), Vector3(-0.50, 0.32, -0.44),
	]
	var top := center + Vector3(0.0, size * 0.37, 0.0)
	for i: int in outline.size():
		var a := center + outline[i].rotated(Vector3.UP, yaw) * size
		var b := center + outline[(i + 1) % outline.size()].rotated(Vector3.UP, yaw) * size
		var bottom_a := Vector3(a.x, center.y - 0.10, a.z)
		var bottom_b := Vector3(b.x, center.y - 0.10, b.z)
		var face := shadow.lerp(rim, 0.38 + 0.16 * cos(float(i) * 2.7))
		_triangle(surface, a, b, top, rim, face, rim.lightened(0.08))
		_triangle(surface, a, bottom_a, b, face, shadow, face.lightened(0.04))
		_triangle(surface, b, bottom_a, bottom_b, face.lightened(0.04), shadow, shadow)


func _sedges(surface: SurfaceTool, root: Vector3, height: float, yaw: float) -> void:
	for i: int in 6:
		var angle := yaw + float(i) * 2.4
		var side := Vector3(cos(angle), 0.0, sin(angle))
		var start := root + side * height * 0.09
		var middle := start + (Vector3.UP * (0.55 - 0.04 * float(i)) + side * 0.22) * height
		var tip := middle + (Vector3.UP * (0.53 - 0.065 * float(i)) + side * 0.25) * height
		var width := side.cross(Vector3.UP) * height * (0.085 - 0.008 * float(i))
		var ridge := middle + Vector3.UP * height * 0.035
		var tint := JADE.lerp(MOON, 0.24 + 0.19 * cos(angle))
		_triangle(surface, start, middle - width, ridge, JADE, tint, MOON)
		_triangle(surface, start, ridge, middle + width, JADE, MOON, JADE)
		_triangle(surface, ridge, middle - width, tip, MOON, tint, tint)
		_triangle(surface, ridge, tip, middle + width, MOON, tint, JADE)


func _lily(surface: SurfaceTool, root: Vector3, radius: float, yaw: float, flower: bool) -> void:
	var olive := Color("5a8466")
	var edge := Color("789e7d")
	var last := root + Vector3(cos(yaw + 0.22), 0.0, sin(yaw + 0.22)) * radius * 0.85
	for i: int in 10:
		var theta := yaw + 0.22 + float(i + 1) * (TAU - 0.48) / 10.0
		var step := radius * (0.92 + 0.08 * sin(float(i) * 2.1))
		var next := root + Vector3(cos(theta) * step, 0.012 + 0.01 * sin(theta * 2.0), sin(theta) * step)
		var middle := root.lerp(next, 0.72) + Vector3.UP * 0.016
		var tint := olive.lerp(JADE, 0.2 + 0.19 * cos(theta))
		_triangle(surface, root, last, middle, tint, olive, edge)
		_triangle(surface, last, next, middle, olive, tint, edge)
		last = next
	if not flower:
		return
	var orchid := Color("777f83")
	var lip := Color("a7a2a3")
	var base := root + Vector3.UP * 0.047
	for i: int in 6:
		var theta := yaw + float(i) * TAU / 6.0
		var side := Vector3(cos(theta), 0.0, sin(theta))
		var middle := base + (side * 0.17 + Vector3.UP * 0.15) * radius
		var width := side.cross(Vector3.UP) * radius * 0.11
		var tip := middle + (side * 0.12 + Vector3.UP * 0.13) * radius
		_triangle(surface, base, middle - width, tip, orchid, orchid, lip)
		_triangle(surface, base, tip, middle + width, orchid, lip, orchid)


func _fish_mesh() -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var silver := Color("6b9d8e", 0.73)
	var ink := Color("295556", 0.79)
	var tail := Color("3b6962", 0.63)
	var glint := Color("86b5a4", 0.37)
	var nose := Vector3(0.26, 0.008, 0.0)
	var spine := Vector3(0.055, 0.052, 0.0)
	var stem := Vector3(-0.19, 0.004, 0.0)
	for side: float in [-1.0, 1.0]:
		var belly := Vector3(0.025, 0.0, 0.109 * side)
		_triangle(surface, nose, belly, spine, ink, ink, silver)
		_triangle(surface, spine, belly, stem, silver, ink, tail)
		_triangle(surface, stem, Vector3(-0.314, 0.004, 0.107 * side), Vector3(-0.270, 0.004, 0.0), tail, ink, tail)
		var wake := glint if side > 0.0 else glint.darkened(0.12)
		var fade := Color(wake, 0.0)
		_triangle(surface, Vector3(0.10, 0.003, side * 0.092), Vector3(-0.14, 0.003, side * 0.15), Vector3(-0.17, 0.003, side * 0.178), fade, wake, wake)
		_triangle(surface, Vector3(-0.17, 0.003, side * 0.178), Vector3(-0.36, 0.003, side * 0.22), Vector3(-0.14, 0.003, side * 0.15), wake, fade, wake)
	return surface.commit()


func _triangle(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, ca: Color, cb: Color, cc: Color) -> void:
	surface.set_color(ca)
	surface.add_vertex(a)
	surface.set_color(cb)
	surface.add_vertex(b)
	surface.set_color(cc)
	surface.add_vertex(c)
