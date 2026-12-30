extends Node3D
## Dusk relief, red-oat grass and a pair of helmeted guineafowl on the far side of the deck.

const _PAINT := preload("res://stages/serengeti/ambience/ochre.gdshader")
const _GRASS := [Color("775048"), Color("ad694a"), Color("cd8c58"), Color("e1ab66")]
const _FEATHERS := Color("705563")
const _WING := Color("896674")
const _PEARLS := Color("b19493")
const _SHIN := Color("825f53")

var _material := ShaderMaterial.new()
var _heads: Array[Node3D] = []
var _time := 0.0


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_material.shader = _PAINT
	var ground := _surface()
	# Warm, low-contrast inselbergs break up the haze behind the running herd.
	_rock(ground, Vector3(-36, -7.1, -65), Vector3(20, 4.2, 5.4), Color("e49d71"), 0.7, 0.37)
	_rock(ground, Vector3(-22, -6.1, -59), Vector3(11, 4.55, 5.0), Color("e39b70"), 1.9, 0.37)
	_rock(ground, Vector3(-13, -7.1, -56), Vector3(9, 3.5, 6.0), Color("e8a173"), 0.9, 0.32)
	_rock(ground, Vector3(30, -7.2, -62), Vector3(22, 4.5, 6.1), Color("e7a278"), 0.3, 0.33)
	_rock(ground, Vector3(43, -7.0, -58), Vector3(15, 4.7, 5.5), Color("e59d74"), 1.0, 0.35)
	# Granite flakes on the far face of the kopje, with a little pocket of grass.
	_rock(ground, Vector3(-5.40, -0.43, -3.08), Vector3(1.62, 0.53, 1.03), Color("b97557"), 0.2)
	_rock(ground, Vector3(-6.38, -0.35, -3.22), Vector3(0.76, 0.54, 0.66), Color("ad6b55"), 1.1)
	_rock(ground, Vector3(-4.09, -0.61, -3.14), Vector3(0.64, 0.58, 0.59), Color("af6a50"), 1.7)
	_rock(ground, Vector3(7.10, -0.55, -2.93), Vector3(1.25, 0.59, 0.86), Color("b87757"), 1.6)
	_rock(ground, Vector3(8.11, -0.55, -2.56), Vector3(0.56, 0.62, 0.62), Color("c68458"), 0.7)
	_draw(self, &"Granite", ground)

	var grass := _surface()
	var tufts: Array[Vector3] = [
		Vector3(-6.75, 0.08, -3.08), Vector3(-6.46, 0.07, -3.47),
		Vector3(-6.17, 0.06, -3.57), Vector3(-5.80, -0.06, -3.66),
		Vector3(-5.43, -0.07, -3.49), Vector3(-4.48, -0.09, -3.54),
		Vector3(-4.23, -0.13, -3.25), Vector3(-2.55, -0.04, -1.71),
		Vector3(-2.27, -0.04, -1.83), Vector3(1.02, -0.03, -1.76),
		Vector3(1.32, -0.03, -1.88), Vector3(6.30, -0.23, -3.12),
		Vector3(6.72, -0.09, -3.21), Vector3(7.15, -0.13, -3.28),
		Vector3(7.47, -0.09, -3.31), Vector3(7.97, -0.09, -2.95),
		Vector3(8.25, -0.11, -2.70),
	]
	for i in tufts.size():
		_grass_tuft(grass, tufts[i], 0.63 + 0.29 * sin(i * 2.23), i * 2.67)
	_draw(self, &"RedOatGrass", grass)

	var bodies := _surface()
	var heads := _surface()
	_guineafowl(bodies, heads)
	var body_mesh := bodies.commit()
	var head_mesh := heads.commit()
	_place_bird(Vector3(-5.40, 0.068, -3.00), -0.23, 1.20, body_mesh, head_mesh)
	_place_bird(Vector3(-4.74, 0.017, -3.15), 2.74, 1.04, body_mesh, head_mesh)


func _process(delta: float) -> void:
	_time = fposmod(_time + delta, 33.0)
	for i in _heads.size():
		# The two birds take turns testing the rock, with a second little tap.
		var beat := fposmod(_time + i * 2.65, 5.5)
		var peck := maxf(_dip(beat, 1.23, 0.52), 0.72 * _dip(beat, 1.92, 0.39))
		_heads[i].position = Vector3(0.105 + 0.023 * peck, 0.315 - 0.105 * peck, 0)
		_heads[i].rotation.z = -1.40 * peck + 0.045 * sin(beat * TAU / 5.5)
		_heads[i].rotation.y = 0.24 * sin(beat * TAU / 5.5) * (1.0 - peck)


func _dip(beat: float, start: float, duration: float) -> float:
	var progress := clampf((beat - start) / duration, 0.0, 1.0)
	return sin(progress * PI) ** 2


func _place_bird(base: Vector3, yaw: float, size: float, body: ArrayMesh, head: ArrayMesh) -> void:
	var perch := Node3D.new()
	perch.name = &"Guineafowl"
	perch.position = base
	perch.rotation.y = yaw
	perch.scale = Vector3.ONE * size
	add_child(perch, true)
	_add_mesh(perch, &"PearledBody", body)
	var pivot := Node3D.new()
	pivot.name = &"HeadTilt"
	pivot.position = Vector3(0.105, 0.315, 0)
	perch.add_child(pivot)
	_add_mesh(pivot, &"HelmetedHead", head)
	_heads.append(pivot)


func _guineafowl(body: SurfaceTool, head: SurfaceTool) -> void:
	_rock(body, Vector3(-0.080, 0.263, 0), Vector3(0.233, 0.153, 0.145), _FEATHERS, 0.3)
	_rock(body, Vector3(-0.291, 0.256, 0), Vector3(0.102, 0.065, 0.095), _FEATHERS.darkened(0.12), 1.1)
	for side: float in [-1.0, 1.0]:
		_rock(body, Vector3(-0.104, 0.267, side * 0.096), Vector3(0.188, 0.118, 0.071), _WING, 1.8)
		for row in 3:
			for dot in 4:
				var x := -0.229 + 0.065 * dot + 0.029 * (row % 2)
				var y := 0.205 + 0.057 * row
				var falloff := Vector2((x + 0.104) / 0.188, (y - 0.267) / 0.118).length_squared()
				var mark := Vector3(x, y, side * (0.108 + 0.065 * sqrt(maxf(0.0, 1.0 - falloff))))
				_triangle(body, mark + Vector3(-0.014, 0, 0), mark + Vector3(0.013, 0.016, 0),
					mark + Vector3(0.010, -0.014, 0), _PEARLS)
		var ankle := Vector3(-0.057, 0.028, side * 0.063)
		_strut(body, Vector3(-0.074, 0.171, side * 0.063), ankle, 0.015, _SHIN)
		_strut(body, ankle, Vector3(0.005, 0.012, side * 0.084), 0.012, _SHIN)
		_strut(body, ankle, Vector3(0.014, 0.012, side * 0.047), 0.012, _SHIN)
	_rock(head, Vector3(0.026, 0.065, 0), Vector3(0.067, 0.128, 0.050), Color("847080"), 0.5)
	_rock(head, Vector3(0.080, 0.167, 0), Vector3(0.074, 0.064, 0.054), Color("9a8a9b"), 0.6)
	_rock(head, Vector3(0.060, 0.228, 0), Vector3(0.034, 0.045, 0.026), Color("997266"), 2.1)
	_triangle(head, Vector3(0.134, 0.155, 0.023), Vector3(0.207, 0.150, 0),
		Vector3(0.131, 0.128, -0.018), Color("b69879"))
	for side: float in [-1.0, 1.0]:
		_rock(head, Vector3(0.101, 0.140, side * 0.046), Vector3(0.031, 0.023, 0.012), Color("bea29c"), 1.4)
		_rock(head, Vector3(0.127, 0.125, side * 0.045), Vector3(0.017, 0.022, 0.010), Color("ba796d"), 1.2)
		_rock(head, Vector3(0.112, 0.181, side * 0.048), Vector3(0.012, 0.013, 0.009), Color("523a4a"), 0.8)


func _grass_tuft(surface: SurfaceTool, root: Vector3, height: float, phase: float) -> void:
	for i in 7:
		var angle := phase + TAU * i / 7.0
		var out := Vector3(cos(angle), 0, sin(angle))
		var side := Vector3(-out.z, 0, out.x)
		var base := root + out * 0.041
		var blade := height * (0.63 + 0.36 * sin(i * 2.7 + phase))
		var middle := base + out * (blade * 0.22) + Vector3.UP * (blade * 0.61)
		var tip := base + out * (blade * 0.67) + Vector3.UP * blade
		var width := 0.028 + 0.011 * cos(phase + i)
		_vertex(surface, base - side * width, _GRASS[0], 0.0)
		_vertex(surface, base + side * width, _GRASS[1], 0.0)
		_vertex(surface, middle + side * width * 0.67, _GRASS[2], 0.35)
		_vertex(surface, base - side * width, _GRASS[0], 0.0)
		_vertex(surface, middle + side * width * 0.67, _GRASS[2], 0.35)
		_vertex(surface, middle - side * width * 0.67, _GRASS[1], 0.35)
		_vertex(surface, middle - side * width * 0.67, _GRASS[1], 0.35)
		_vertex(surface, middle + side * width * 0.67, _GRASS[2], 0.35)
		_vertex(surface, tip, _GRASS[3], 1.0)
		if i < 2:
			var stalk := root + out * height * 0.48 + Vector3.UP * height * 1.29
			_vertex(surface, base - side * 0.014, _GRASS[0], 0.0)
			_vertex(surface, base + side * 0.014, _GRASS[1], 0.0)
			_vertex(surface, stalk, _GRASS[2], 0.87)
			# Paired oat awns make a split brush shape at the end of the seed stalk.
			for seed in 3:
				var joint := stalk - Vector3.UP * (0.12 - seed * 0.045)
				for direction: float in [-1.0, 1.0]:
					_vertex(surface, joint, _GRASS[2], 0.87)
					_vertex(surface, joint + side * direction * 0.067 + Vector3.UP * 0.083, _GRASS[3], 0.95)
					_vertex(surface, joint + Vector3.UP * 0.032, _GRASS[3], 0.90)


func _rock(surface: SurfaceTool, center: Vector3, radius: Vector3, tint: Color, phase: float, relief := 1.0) -> void:
	# Eight chiseled faces and a softer crown. The same low-poly cut makes the plump birds.
	var equator := PackedVector3Array()
	var shoulder := PackedVector3Array()
	for i in 8:
		var angle := TAU * i / 8.0 + phase
		var shape := 1.0 + 0.09 * cos(i * 4.7 + phase)
		var spread := Vector3(cos(angle) * radius.x, 0, sin(angle) * radius.z) * shape
		equator.append(center + spread + Vector3.UP * (radius.y * 0.14 * sin(i * 2.1)))
		shoulder.append(center + spread * 0.69 + Vector3.UP * (radius.y * (0.72 + 0.15 * sin(i * 3.8 + phase))))
	var crown := center + Vector3(-0.14 * radius.x, radius.y, 0.13 * radius.z)
	var bottom := center - Vector3.UP * radius.y
	for i in 8:
		var j := (i + 1) % 8
		var face := tint.lerp(Color("e7b07e"), relief * (0.10 + 0.08 * sin(i * 1.3 + phase)))
		_triangle(surface, equator[i], bottom, equator[j], face.darkened(0.13 * relief))
		_triangle(surface, equator[i], equator[j], shoulder[j], face)
		_triangle(surface, equator[i], shoulder[j], shoulder[i], face.lightened(0.027 * relief))
		_triangle(surface, shoulder[i], shoulder[j], crown, face.lightened(0.064 * relief))


func _strut(surface: SurfaceTool, base: Vector3, end: Vector3, width: float, tint: Color) -> void:
	var side := Vector3(0, 0, width)
	var front := Vector3(width, 0, 0)
	_triangle(surface, base - side, base + side, end + front * 0.6, tint)
	_triangle(surface, base + side, end - front * 0.5, end + front * 0.6, tint.lightened(0.08))


func _surface() -> SurfaceTool:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	return surface


func _triangle(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, tint: Color) -> void:
	_vertex(surface, a, tint, 0.0)
	_vertex(surface, b, tint, 0.0)
	_vertex(surface, c, tint, 0.0)


func _vertex(surface: SurfaceTool, p: Vector3, tint: Color, flex: float) -> void:
	surface.set_color(Color(tint, flex))
	surface.add_vertex(p)


func _draw(parent: Node3D, label: StringName, surface: SurfaceTool) -> void:
	_add_mesh(parent, label, surface.commit())


func _add_mesh(parent: Node3D, label: StringName, shape: ArrayMesh) -> void:
	var detail := MeshInstance3D.new()
	detail.name = label
	detail.mesh = shape
	detail.material_override = _material
	detail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	detail.extra_cull_margin = 0.1
	parent.add_child(detail)
