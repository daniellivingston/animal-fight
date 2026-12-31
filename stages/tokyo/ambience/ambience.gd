extends Node3D
## Rain-dark roof glazes, a few occupied flats and traffic deep in the alleys.

const GLAZE := preload("res://stages/tokyo/ambience/roof_glaze.gdshader")
const APARTMENTS := preload("res://stages/tokyo/ambience/apartments.gdshader")
const NIGHT_WALL := Color("#3e365a")
const RAIL := Color("#585073")
const TRAIN_SHELL := Color("#67627b")
const TRAIN_WINDOWS := Color("#b7a389")
const LOFT_SIDES := 8

var _paint: StandardMaterial3D
var _train: MeshInstance3D
var _pigeon: Node3D
var _head: MeshInstance3D
var _seconds := 0.0


func _ready() -> void:
	_paint = StandardMaterial3D.new()
	_paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_paint.vertex_color_use_as_albedo = true
	_paint.vertex_color_is_srgb = true
	_paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	_add_glaze()
	_add_apartments()
	_add_train()
	_add_pigeon()
	_process(0.0)


func _process(delta: float) -> void:
	_seconds = fposmod(_seconds + delta, 132.0)
	_train.position.x = lerpf(-44.0, 44.0, fposmod(_seconds / 22.0 + 0.34, 1.0))
	# Mostly still, with two quick pecks and a look into the alley.
	var pause := fposmod(_seconds, 6.0)
	var first := maxf(0.0, 1.0 - absf(pause - 2.2) / 0.18)
	var next := maxf(0.0, 1.0 - absf(pause - 2.67) / 0.18)
	var peck := maxf(first, next)
	_head.position = Vector3(0.08 + peck * 0.036, 0.267 - peck * 0.105, 0.0)
	_head.rotation.z = -0.67 * peck
	_pigeon.rotation.y = 2.7 + 0.12 * sin(_seconds * TAU / 6.0)


func _add_glaze() -> void:
	var material := _shader_material(GLAZE)
	var middle := PlaneMesh.new()
	middle.size = Vector2(10.76, 3.26)
	var side := PlaneMesh.new()
	side.size = Vector2(3.79, 3.26)
	_instance("WetConcrete", middle, material).position = Vector3(0.0, 0.033, 0.0)
	_instance("WetRamenRoof", side, material).position = Vector3(-10.5, -0.967, 0.0)
	_instance("WetPenthouse", side, material).position = Vector3(10.5, 0.883, 0.0)


func _add_apartments() -> void:
	var panes := _surface()
	# These are set into the sculpt's existing recesses, behind the masonry lips.
	_pane(panes, Vector2(-4.455, -2.64), Color(0.54, 0.76, 0.70))
	_pane(panes, Vector2(-1.485, -2.64), Color(0.19, 0.72, 0.93))
	_pane(panes, Vector2(1.485, -2.64), Color(0.83, 0.78, 0.88))
	_pane(panes, Vector2(4.455, -2.64), Color(0.49, 0.53, 0.28))
	_pane(panes, Vector2(-2.970, -4.56), Color(0.82, 0.63, 0.82))
	_pane(panes, Vector2(0.0, -4.56), Color(0.51, 0.56, 0.49))
	_pane(panes, Vector2(2.970, -4.56), Color(0.16, 0.65, 0.73))
	_pane(panes, Vector2(-10.50, -3.64), Color(0.48, 0.84, 0.84))
	_pane(panes, Vector2(-8.88, -3.64), Color(0.18, 0.59, 0.63))
	_pane(panes, Vector2(10.50, -1.79), Color(0.83, 0.72, 0.67))
	_pane(panes, Vector2(12.12, -1.79), Color(0.52, 0.79, 0.97))
	_pane(panes, Vector2(10.50, -3.71), Color(0.24, 0.57, 0.31))
	_instance("OccupiedFlats", panes.commit(), _shader_material(APARTMENTS))


func _pane(panes: SurfaceTool, center: Vector2, paint: Color) -> void:
	var tl := Vector3(center.x - 0.41, center.y + 0.52, 1.386)
	var tr := Vector3(center.x + 0.41, center.y + 0.52, 1.386)
	var bl := Vector3(center.x - 0.41, center.y - 0.52, 1.386)
	var br := Vector3(center.x + 0.41, center.y - 0.52, 1.386)
	panes.set_color(paint)
	for vertex: Vector3 in [tl, tr, br, tl, br, bl]:
		var uv := Vector2((vertex.x - tl.x) / 0.82, (tl.y - vertex.y) / 1.04)
		panes.set_uv(uv)
		panes.add_vertex(vertex)


func _add_train() -> void:
	# An elevated line at z = -10.5. The roofs hide it except beyond the rims and
	# through the two alley gaps; muted paint keeps it in the background.
	var viaduct := _surface()
	_box(viaduct, Vector3(0.0, -4.55, -10.50), Vector3(76.0, 0.23, 1.16), NIGHT_WALL)
	for track: float in [-10.91, -10.09]:
		_box(viaduct, Vector3(0.0, -4.39, track), Vector3(76.0, 0.07, 0.064), RAIL.darkened(0.12))
	for i: int in range(-6, 7):
		var x := 5.4 * i + 1.3
		_box(viaduct, Vector3(x, -7.73, -10.50), Vector3(0.42, 6.44, 0.55), NIGHT_WALL)
		_box(viaduct, Vector3(x, -4.83, -10.50), Vector3(0.77, 0.31, 1.04), RAIL.darkened(0.15))
	_instance("ElevatedLine", viaduct.commit(), _paint)
	var cars := _surface()
	for i: int in range(3):
		var x := -2.58 * i
		_box(cars, Vector3(x, 0.0, 0.0), Vector3(2.44, 0.67, 0.67), TRAIN_SHELL)
		_box(cars, Vector3(x, 0.32, -0.027), Vector3(2.28, 0.13, 0.59), RAIL)
		_box(cars, Vector3(x, -0.26, 0.338), Vector3(2.38, 0.091, 0.025), Color("#9b687b"))
		_box(cars, Vector3(x, 0.096, 0.338), Vector3(2.21, 0.294, 0.018), NIGHT_WALL)
		for window: int in range(4):
			var warm := TRAIN_WINDOWS.lerp(Color("#958ea8"), float((i + window) % 3) * 0.26)
			_box(cars, Vector3(x - 0.85 + 0.54 * window, 0.08, 0.357), Vector3(0.41, 0.21, 0.021), warm)
		_box(cars, Vector3(x, -0.36, 0.0), Vector3(1.83, 0.10, 0.47), NIGHT_WALL)
	_box(cars, Vector3(1.215, 0.07, 0.0), Vector3(0.12, 0.43, 0.50), RAIL)
	_box(cars, Vector3(1.282, -0.104, 0.178), Vector3(0.03, 0.078, 0.10), TRAIN_WINDOWS)
	_train = _instance("NightTrain", cars.commit(), _paint)
	_train.position = Vector3(0.0, -3.98, -10.50)
	_train.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func _add_pigeon() -> void:
	_pigeon = Node3D.new()
	_pigeon.name = "RoofPigeon"
	_pigeon.position = Vector3(11.85, 0.882, -1.12)
	_pigeon.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_pigeon)
	var body := _surface()
	_loft(body, Vector3(-0.045, 0.15, 0.0), Vector3(0.19, 0.104, 0.101), Color("#8b91a8"))
	_loft(body, Vector3(-0.125, 0.162, 0.044), Vector3(0.137, 0.070, 0.071), Color("#60677f"))
	_loft(body, Vector3(-0.125, 0.162, -0.044), Vector3(0.137, 0.070, 0.071), Color("#60677f"))
	_loft(body, Vector3(-0.22, 0.113, 0.0), Vector3(0.11, 0.036, 0.078), Color("#4c4d67"))
	_loft(body, Vector3(0.068, 0.206, 0.0), Vector3(0.088, 0.107, 0.073), Color("#657f87"))
	for foot: float in [-0.043, 0.043]:
		_box(body, Vector3(0.0, 0.052, foot), Vector3(0.028, 0.086, 0.026), Color("#a87583"))
		_box(body, Vector3(0.014, 0.01, foot), Vector3(0.064, 0.023, 0.043), Color("#a87583"))
	_pigeon.add_child(_instance("Plumage", body.commit(), _paint, false))
	var head := _surface()
	_loft(head, Vector3.ZERO, Vector3(0.085, 0.069, 0.063), Color("#798696"))
	_loft(head, Vector3(0.080, -0.016, 0.0), Vector3(0.047, 0.023, 0.030), Color("#ac9590"))
	for eye: float in [-0.057, 0.057]:
		_loft(head, Vector3(0.032, 0.018, eye), Vector3(0.017, 0.014, 0.01), Color("#40374e"))
	_head = _instance("Head", head.commit(), _paint, false)
	_pigeon.add_child(_head)


func _loft(surface: SurfaceTool, at: Vector3, half_size: Vector3, tint: Color) -> void:
	for side: int in range(LOFT_SIDES):
		var angle := float(side) * TAU / float(LOFT_SIDES)
		var next := float(side + 1) * TAU / float(LOFT_SIDES)
		var a := Vector3(0.61, cos(angle), sin(angle)) * half_size
		var b := Vector3(0.61, cos(next), sin(next)) * half_size
		a.y *= 0.79
		a.z *= 0.79
		b.y *= 0.79
		b.z *= 0.79
		var flip := Vector3(-1.0, 1.0, 1.0)
		var facet := tint.darkened(0.27 * (1.0 - cos(angle + 0.38)) * 0.5)
		_face(surface, at + a, at + b, at + b * flip, at + a * flip, facet)
		_triangle(surface, at + a, at + b, at + Vector3(half_size.x, 0.0, 0.0), facet.lightened(0.05))
		_triangle(surface, at + a * flip, at + b * flip, at - Vector3(half_size.x, 0.0, 0.0), facet.darkened(0.12))


func _box(surface: SurfaceTool, at: Vector3, size: Vector3, tint: Color) -> void:
	var half := size * 0.5
	var a := at + Vector3(-half.x, -half.y, -half.z)
	var b := at + Vector3(half.x, -half.y, -half.z)
	var c := at + Vector3(half.x, half.y, -half.z)
	var d := at + Vector3(-half.x, half.y, -half.z)
	var forward := Vector3(0.0, 0.0, size.z)
	_face(surface, a, b, c, d, tint.darkened(0.23))
	_face(surface, a + forward, b + forward, c + forward, d + forward, tint)
	_face(surface, d, c, c + forward, d + forward, tint.lightened(0.08))
	_face(surface, a, b, b + forward, a + forward, tint.darkened(0.33))
	_face(surface, a, d, d + forward, a + forward, tint.darkened(0.15))
	_face(surface, b, c, c + forward, b + forward, tint.darkened(0.11))


func _face(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, tint: Color) -> void:
	_triangle(surface, a, b, c, tint)
	_triangle(surface, a, c, d, tint)


func _triangle(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, tint: Color) -> void:
	surface.set_color(tint)
	surface.add_vertex(a)
	surface.add_vertex(b)
	surface.add_vertex(c)


func _surface() -> SurfaceTool:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	return surface


func _shader_material(shader: Shader) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = shader
	return material


func _instance(label: String, mesh: Mesh, material: Material, attach: bool = true) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = label
	instance.mesh = mesh
	instance.material_override = material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if attach:
		add_child(instance)
	return instance
