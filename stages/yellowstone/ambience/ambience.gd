extends Node3D
## A still mineral wash in the vent, and farther back, a few weathered spring terraces.

const WATER := preload("res://stages/yellowstone/ambience/mineral_water.gdshader")
const RAVENS := preload("res://stages/yellowstone/ambience/ravens.gdshader")
const SINTER := preload("res://stages/yellowstone/ambience/sinter.gdshader")
const TERRACE_COLORS: Array[Color] = [
	Color("#9e927e"), Color("#ad8b6d"), Color("#bd8e69"), Color("#ccab7e"),
	Color("#ac785a"), Color("#c69160"), Color("#dec392"),
]
const TERRACE_LEVELS: Array[Vector2] = [
	Vector2(1.0, 0.0), Vector2(0.96, 0.31), Vector2(0.84, 0.49), Vector2(0.85, 0.57),
	Vector2(0.73, 0.63), Vector2(0.76, 0.75), Vector2(0.63, 0.92), Vector2(0.57, 1.0),
]
const SIDES := 24
const BACK_LIP := [
	Vector3(-1.23, -0.29, -1.04), Vector3(-1.03, -0.24, -1.18),
	Vector3(-0.72, -0.30, -1.30), Vector3(-0.38, -0.31, -1.34),
	Vector3(-0.13, -0.27, -1.37), Vector3(0.18, -0.32, -1.36),
	Vector3(0.39, -0.29, -1.35), Vector3(0.70, -0.25, -1.28),
	Vector3(1.03, -0.29, -1.18), Vector3(1.23, -0.27, -1.08),
]


func _ready() -> void:
	var vent := PlaneMesh.new()
	vent.size = Vector2(2.53, 2.72)
	var vent_material := _paint(WATER)
	vent_material.set_shader_parameter("vent", true)
	_add_mesh("StillWater", vent, vent_material, Vector3(0.0, -0.38, -0.04))
	_build_minerals()
	_add_flock()


func _build_minerals() -> void:
	var banks := _begin_mesh()
	_rim(banks)
	var springs := _begin_mesh()
	# The off-axis clusters sit on the low valley floor. Their facing banks are
	# broken up into broad bands, with smaller basins overlapping the foot.
	_terrace(banks, springs, Vector3(-10.6, -6.62, -5.6), Vector3(2.5, 3.5, 2.45), 0.6)
	_terrace(banks, springs, Vector3(-12.6, -6.62, -4.55), Vector3(1.95, 2.4, 1.65), 3.9)
	_terrace(banks, springs, Vector3(-8.8, -6.62, -4.4), Vector3(1.5, 2.2, 1.45), 1.6)
	_terrace(banks, springs, Vector3(10.45, -6.62, -5.65), Vector3(2.9, 3.85, 2.75), 2.5)
	_terrace(banks, springs, Vector3(12.7, -6.62, -5.05), Vector3(1.7, 2.85, 1.82), 5.5)
	_terrace(banks, springs, Vector3(9.9, -6.62, -3.92), Vector3(1.7, 2.85, 1.45), 0.9)
	_add_mesh("SinterBanks", banks.commit(), _paint(SINTER), Vector3.ZERO)
	_add_mesh("ValleySprings", springs.commit(), _paint(WATER), Vector3.ZERO)


func _rim(banks: SurfaceTool) -> void:
	# A low scalloped rim anchors the painted water to the back of the actual cut.
	for i: int in range(BACK_LIP.size() - 1):
		var a: Vector3 = BACK_LIP[i]
		var b: Vector3 = BACK_LIP[i + 1]
		var sand := Color("#bb8257").lerp(Color("#d5a369"), 0.35 + 0.28 * sin(i * 1.8))
		var shell := Color("#ead5a8").lerp(Color("#d6b17f"), 0.42 + 0.32 * sin(i * 2.1))
		var inner := Vector3(0.0, -0.24, 0.21)
		var foot := Vector3(0.0, -0.32, -0.09)
		var cap := Vector3(0.0, 0.023, -0.10)
		_triangle(banks, a, b, b + inner, sand)
		_triangle(banks, a, b + inner, a + inner, sand.darkened(0.1))
		_triangle(banks, a, b + cap, b, shell)
		_triangle(banks, a, a + cap, b + cap, shell.lightened(0.05))
		_triangle(banks, a + cap, b + foot, b + cap, sand.darkened(0.19))
		_triangle(banks, a + cap, a + foot, b + foot, sand.darkened(0.23))


func _terrace(banks: SurfaceTool, springs: SurfaceTool, at: Vector3, size: Vector3, seed: float) -> void:
	var rings: Array[PackedVector3Array] = []
	for level: Vector2 in TERRACE_LEVELS:
		var ring := PackedVector3Array()
		for side: int in range(SIDES):
			var angle := float(side) * TAU / float(SIDES)
			var scallop := 1.0 + 0.11 * sin(angle * 3.0 + seed) + 0.065 * sin(angle * 5.0 + seed * 1.7)
			var bevel := 0.094 * sin(angle * 4.0 + seed) * sin(PI * level.y)
			var leaning := 0.12 * sin(seed) * level.y
			ring.append(at + size * Vector3(cos(angle) * scallop * level.x + leaning, level.y + bevel,
					sin(angle) * scallop * level.x + 0.13 * level.y))
		rings.append(ring)
	for band: int in range(rings.size() - 1):
		var near_ring := rings[band]
		var next_ring := rings[band + 1]
		var base := TERRACE_COLORS[band]
		for side: int in range(SIDES):
			var other := (side + 1) % SIDES
			var brush := 0.5 + 0.5 * sin(float(side) * 1.82 + float(band) * 0.51 + seed)
			var face := base.darkened(0.13 * brush).lerp(Color("#b5b9c8"), 0.20)
			_triangle(banks, near_ring[side], next_ring[side], next_ring[other], face)
			_triangle(banks, near_ring[side], next_ring[other], near_ring[other], face.lightened(0.035))
	var top := rings.back() as PackedVector3Array
	var center := at + size * Vector3(0.12 * sin(seed), 1.0, 0.13)
	for side: int in range(SIDES):
		var previous := float(side) * TAU / float(SIDES)
		var next := float(side + 1) * TAU / float(SIDES)
		var corner := Vector2(cos(previous), sin(previous)) * 0.5 + Vector2(0.5, 0.5)
		var tip := Vector2(cos(next), sin(next)) * 0.5 + Vector2(0.5, 0.5)
		springs.set_uv(Vector2(0.5, 0.5))
		springs.add_vertex(center)
		springs.set_uv(corner)
		springs.add_vertex(top[side])
		springs.set_uv(tip)
		springs.add_vertex(top[(side + 1) % SIDES])


func _add_flock() -> void:
	var bird := _begin_mesh()
	var breast := Vector3(0.17, -0.063, 0.0)
	var crown := Vector3(0.23, 0.076, 0.0)
	var bill := Vector3(0.39, 0.039, 0.0)
	var tail := Vector3(-0.50, -0.012, 0.0)
	var shoulder := Vector3(-0.04, 0.04, 0.0)
	for side: float in [-1.0, 1.0]:
		var wrist := Vector3(-0.04, 0.013, 0.43 * side)
		var tip := Vector3(-0.27, -0.014, 0.70 * side)
		var feather := Vector3(-0.21, -0.05, 0.53 * side)
		var trailing := Vector3(-0.34, -0.065, 0.30 * side)
		var cheek := Vector3(0.15, 0.017, 0.089 * side)
		_triangle(bird, shoulder, wrist, tip, Color("#5e6e82"))
		_triangle(bird, shoulder, tip, feather, Color("#54657a"))
		_triangle(bird, shoulder, feather, trailing, Color("#647387"))
		_triangle(bird, crown, bill, cheek, Color("#627084"))
		_triangle(bird, crown, cheek, shoulder, Color("#66768a"))
		_triangle(bird, bill, breast, cheek, Color("#526275"))
		_triangle(bird, breast, tail, cheek, Color("#59697d"))
		_triangle(bird, cheek, tail, shoulder, Color("#647489"))
		_triangle(bird, shoulder, tail, Vector3(-0.39, 0.003, 0.13 * side), Color("#526275"))
	var flock := MultiMesh.new()
	flock.transform_format = MultiMesh.TRANSFORM_3D
	flock.use_custom_data = true
	flock.use_colors = true
	flock.mesh = bird.commit()
	flock.instance_count = 3
	flock.custom_aabb = AABB(Vector3(-49.0, 1.0, -20.0), Vector3(98.0, 9.0, 12.0))
	for i: int in range(flock.instance_count):
		var size := 1.03 - 0.13 * float(i)
		var basis := Basis.from_scale(Vector3.ONE * size)
		var offset := Vector3(-1.8 * i, 4.9 + 0.44 * i, -12.7 - 0.73 * i)
		flock.set_instance_transform(i, Transform3D(basis, offset))
		flock.set_instance_custom_data(i, Color(0.31 * i, size, 0.0, 0.0))
		flock.set_instance_color(i, Color.WHITE)
	var birds := MultiMeshInstance3D.new()
	birds.name = "Ravens"
	birds.multimesh = flock
	birds.material_override = _paint(RAVENS)
	birds.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(birds)


func _begin_mesh() -> SurfaceTool:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	return surface


func _triangle(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, tint: Color) -> void:
	surface.set_color(tint)
	surface.add_vertex(a)
	surface.add_vertex(b)
	surface.add_vertex(c)


func _paint(shader: Shader) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = shader
	return material


func _add_mesh(label: String, mesh: Mesh, material: Material, at: Vector3) -> void:
	var instance := MeshInstance3D.new()
	instance.name = label
	instance.mesh = mesh
	instance.material_override = material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	instance.position = at
	add_child(instance)
