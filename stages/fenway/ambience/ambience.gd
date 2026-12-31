extends Node3D
## Boston's ducklings and their mother cross the back of the infield, there and
## back again, and a little plane pulls a banner over the park.

const _BANNER := preload("res://stages/fenway/art/banner.png")
const _DUCKLINGS := 8
## Half the way they walk, in meters, and seconds for all of it.
const _WALK := 7.3
const _CROSSING := 26.0
## Seconds between two ducks, and how far back on the deck they keep.
const _GAP := 1.15
const _LANE := -1.32
const _PLANE_SECONDS := 46.0
const _FOLDS := 24
const _BANNER_SIZE := Vector2(15.0, 1.9)

var _paint := StandardMaterial3D.new()
var _ducks: Array[Node3D] = []
var _plane := Node3D.new()
var _propeller: MeshInstance3D
var _time := 9.0


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_paint.vertex_color_use_as_albedo = true
	_paint.vertex_color_is_srgb = true
	_paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mother := _duck(Color("8a6446"), Color("6a4a38"), Color("a07a58"))
	var duckling := _duck(Color("f2cf4a"), Color("c99a34"), Color("f8dc68"))
	for i in _DUCKLINGS + 1:
		var duck := _add_mesh(self, &"Mother" if i == 0 else StringName("Duckling%d" % i), mother if i == 0 else duckling)
		duck.scale = Vector3.ONE * (1.0 if i == 0 else 0.56 + 0.03 * (i % 3))
		_ducks.append(duck)
	_add_plane()
	_process(0.0)


func _process(delta: float) -> void:
	_time = fposmod(_time + delta, _CROSSING * _PLANE_SECONDS)
	for i in _ducks.size():
		var duck := _ducks[i]
		var own := _time - i * _GAP
		# The last one keeps falling behind and running to catch up.
		if i == _DUCKLINGS:
			own -= 0.55 * (0.5 + 0.5 * sin(_time * 0.9))
		var lap := fposmod(own / _CROSSING, 2.0)
		var out := lap < 1.0
		var step := sin(own * (9.0 if i == 0 else 15.0))
		duck.position = Vector3(lerpf(-_WALK, _WALK, lap if out else 2.0 - lap), 0.02 + 0.025 * absf(step), _LANE + 0.02 * (i % 2))
		# They turn around on the spot, toward the camera.
		var turn := smoothstep(0.0, 0.03, minf(fposmod(lap, 1.0), 1.0)) * PI
		duck.rotation = Vector3(0.10 * step, PI - turn if out else -turn, 0.0)
	_plane.position = Vector3(lerpf(-46.0, 62.0, fposmod(_time / _PLANE_SECONDS, 1.0)), 13.6 + 0.3 * sin(_time * 0.7), -38.0)
	_propeller.rotation.x = _time * 31.0


## One mesh facing +x, 0.5 m tall.
func _duck(body: Color, wing: Color, head: Color) -> ArrayMesh:
	var surface := _surface()
	_blob(surface, Vector3(0.0, 0.19, 0.0), Vector3(0.23, 0.13, 0.14), body)
	_blob(surface, Vector3(-0.21, 0.25, 0.0), Vector3(0.09, 0.06, 0.07), wing)
	_blob(surface, Vector3(0.17, 0.40, 0.0), Vector3(0.10, 0.10, 0.09), head)
	_blob(surface, Vector3(0.14, 0.29, 0.0), Vector3(0.06, 0.11, 0.06), head)
	_blob(surface, Vector3(0.29, 0.38, 0.0), Vector3(0.075, 0.022, 0.05), Color("ee8f2c"))
	for side: float in [-1.0, 1.0]:
		_blob(surface, Vector3(-0.03, 0.20, side * 0.12), Vector3(0.15, 0.08, 0.035), wing)
		_blob(surface, Vector3(0.215, 0.425, side * 0.072), Vector3(0.02, 0.022, 0.014), Color("241a1c"))
		_blob(surface, Vector3(0.03, 0.035, side * 0.06), Vector3(0.055, 0.035, 0.035), Color("ee8f2c"))
	return surface.commit()


func _add_plane() -> void:
	_plane.name = &"BannerPlane"
	add_child(_plane)
	var surface := _surface()
	_blob(surface, Vector3.ZERO, Vector3(1.7, 0.42, 0.42), Color("e2584a"))
	_blob(surface, Vector3(0.35, 0.36, 0.0), Vector3(0.5, 0.3, 0.3), Color("bfe0ee"))
	_blob(surface, Vector3(0.35, 0.05, 0.0), Vector3(0.48, 0.08, 2.4), Color("f6e6c4"))
	_blob(surface, Vector3(-1.5, 0.4, 0.0), Vector3(0.3, 0.5, 0.07), Color("f6e6c4"))
	_blob(surface, Vector3(-1.5, 0.1, 0.0), Vector3(0.3, 0.06, 0.8), Color("f6e6c4"))
	_add_mesh(_plane, &"Fuselage", surface.commit())
	surface = _surface()
	_blob(surface, Vector3.ZERO, Vector3(0.05, 0.85, 0.09), Color("5a4a48"))
	_propeller = _add_mesh(_plane, &"Propeller", surface.commit())
	_propeller.position.x = 1.72
	surface = _surface()
	_triangle(surface, Vector3(-1.7, 0.05, 0.0), Vector3(-3.6, 0.7, 0.0), Vector3(-3.6, 0.62, 0.0), Color("6a5a58"))
	_triangle(surface, Vector3(-1.7, 0.0, 0.0), Vector3(-3.6, -0.7, 0.0), Vector3(-3.6, -0.62, 0.0), Color("6a5a58"))
	_add_mesh(_plane, &"Ropes", surface.commit())

	surface = _surface()
	for i in _FOLDS:
		for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
			var u := (i + corner.x) / _FOLDS
			surface.set_uv(Vector2(u, corner.y))
			surface.add_vertex(Vector3(-3.6 - _BANNER_SIZE.x * (1.0 - u), _BANNER_SIZE.y * (0.5 - corner.y) + 0.10 * sin(u * 17.0), 0.0))
	var banner := _add_mesh(_plane, &"Banner", surface.commit())
	var cloth := StandardMaterial3D.new()
	cloth.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
	cloth.albedo_texture = _BANNER
	banner.material_override = cloth


## A faceted pebble, painted lighter on top.
func _blob(surface: SurfaceTool, at: Vector3, half: Vector3, tint: Color) -> void:
	const RINGS: Array[Vector2] = [Vector2(-1.0, 0.0), Vector2(-0.55, 0.83), Vector2(0.35, 0.94), Vector2(1.0, 0.0)]
	for ring in 3:
		for i in 7:
			var a := TAU * i / 7.0
			var b := TAU * (i + 1) / 7.0
			var low := RINGS[ring]
			var high := RINGS[ring + 1]
			var shade := tint.darkened(0.30 - 0.15 * ring).lightened(0.05 * maxf(sin(a + 0.4), 0.0))
			var p := at + Vector3(cos(a) * low.y, low.x, sin(a) * low.y) * half
			var q := at + Vector3(cos(b) * low.y, low.x, sin(b) * low.y) * half
			var r := at + Vector3(cos(b) * high.y, high.x, sin(b) * high.y) * half
			var s := at + Vector3(cos(a) * high.y, high.x, sin(a) * high.y) * half
			_triangle(surface, p, q, r, shade)
			_triangle(surface, p, r, s, shade)


func _surface() -> SurfaceTool:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	return surface


func _triangle(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, tint: Color) -> void:
	surface.set_color(tint)
	for point: Vector3 in [a, b, c]:
		surface.add_vertex(point)


func _add_mesh(parent: Node3D, label: StringName, mesh: ArrayMesh) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = label
	instance.mesh = mesh
	instance.material_override = _paint
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(instance)
	return instance
