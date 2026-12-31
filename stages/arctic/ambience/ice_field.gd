extends Node3D
## Blue pressure ice and a distant second curtain over the painted polar sky.

const _ICE_TOP := Color("b1ccda")
const _ICE_FROST := Color("cbd7e6")
const _ICE_LIT := Color("829ab9")
const _ICE_DARK := Color("626f9d")
const _ICE_BAND := Color("91b9cd")
const _HAZE := Color("9c8fcb")

# Lopsided perimeter of a raft. An offset, broken crest keeps the ice from
# reading as a row of little platforms. The top centre is one radius above water.
const _RIM := [
	Vector3(-1.00, 0.06, 0.07), Vector3(-0.66, 0.38, 0.67),
	Vector3(-0.16, 0.02, 0.96), Vector3(0.55, -0.12, 0.75),
	Vector3(0.95, -0.36, 0.16), Vector3(0.76, -0.24, -0.61),
	Vector3(0.11, 0.25, -0.93), Vector3(-0.67, -0.06, -0.70),
]

@export var ice_paint: ShaderMaterial
@export var aurora_paint: ShaderMaterial


func _ready() -> void:
	var field := SurfaceTool.new()
	field.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Stage sea level is -5.2. The main ridge carries the fox, several meters
	# behind the deck; its fore-ice slopes down into the violet water.
	_raft(field, Vector3(-10.25, -5.35, -12.45), Vector3(3.12, 5.75, 2.30), -0.18, 0.12)
	_raft(field, Vector3(-13.5, -5.38, -12.6), Vector3(2.65, 2.72, 1.6), 1.6, 0.18)
	_raft(field, Vector3(-7.2, -5.31, -12.9), Vector3(1.6, 0.73, 1.15), 2.1, 0.22)
	_raft(field, Vector3(-17.7, -5.37, -17.7), Vector3(2.4, 0.82, 1.57), -0.7, 0.30)
	_raft(field, Vector3(-2.3, -5.31, -19.0), Vector3(2.1, 0.47, 1.5), 1.1, 0.32)
	_raft(field, Vector3(3.7, -5.38, -22.8), Vector3(2.45, 0.72, 1.72), -0.4, 0.37)
	_raft(field, Vector3(10.75, -5.34, -14.4), Vector3(2.78, 3.4, 1.95), 2.75, 0.20)
	_raft(field, Vector3(13.8, -5.34, -13.2), Vector3(1.65, 1.42, 1.34), 0.3, 0.20)
	_raft(field, Vector3(17.0, -5.31, -15.7), Vector3(1.1, 0.48, 1.19), 2.2, 0.27)
	_raft(field, Vector3(22.1, -5.31, -18.9), Vector3(2.55, 1.02, 1.56), 0.9, 0.34)
	_add_mesh("PressureIce", field.commit(), ice_paint)
	_add_mesh("AuroraFold", _curtain(), aurora_paint)


func _raft(surface: SurfaceTool, origin: Vector3, radii: Vector3, yaw: float, haze: float) -> void:
	var crest := PackedVector3Array()
	var frost_line := PackedVector3Array()
	var lip := PackedVector3Array()
	var seam := PackedVector3Array()
	var foot := PackedVector3Array()
	var turn := Basis(Vector3.UP, yaw)
	for i: int in _RIM.size():
		var rim: Vector3 = _RIM[i]
		crest.append(origin + turn * (Vector3(rim.x * 0.40, 0.99 + rim.y * 0.12, rim.z * 0.43) * radii))
		lip.append(origin + turn * (Vector3(rim.x, 0.68 + rim.y * 0.58, rim.z) * radii))
		seam.append(origin + turn * (Vector3(rim.x * 1.07, 0.51 + rim.y * 0.48, rim.z * 1.03) * radii))
		foot.append(origin + turn * (Vector3(rim.x * 0.90 - 0.09, 0.0, rim.z * 0.92) * radii))
		frost_line.append(crest[i].lerp(lip[i], 0.29 + 0.12 * sin(i * 2.1 + yaw)))
	var center := origin + Vector3.UP * radii.y
	for i: int in _RIM.size():
		var j := (i + 1) % _RIM.size()
		var facet := 0.5 + 0.5 * sin(i * 2.4 + yaw * 2.0)
		var snow := _ICE_FROST.lerp(_ICE_TOP, 0.62 * facet).lerp(_HAZE, haze)
		var wall := _ICE_LIT.lerp(_ICE_DARK, 0.23 + 0.66 * facet).lerp(_HAZE, haze)
		var band := _ICE_BAND.lerp(wall, 0.25 + 0.36 * facet).lerp(_HAZE, haze)
		_face(surface, center, crest[i], crest[j], snow)
		_face(surface, crest[i], frost_line[i], frost_line[j], snow.lerp(wall, 0.17))
		_face(surface, crest[i], frost_line[j], crest[j], snow.lerp(wall, 0.09))
		_face(surface, frost_line[i], lip[i], lip[j], band.lerp(wall, 0.51))
		_face(surface, frost_line[i], lip[j], frost_line[j], band.lerp(wall, 0.23))
		_face(surface, lip[i], seam[i], lip[j], band)
		_face(surface, seam[i], seam[j], lip[j], band.lerp(wall, 0.22))
		_face(surface, seam[i], foot[i], foot[j], wall)
		_face(surface, seam[i], foot[j], seam[j], wall.lerp(_ICE_LIT, 0.22))


func _curtain() -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	const COLUMNS := 48
	for i: int in COLUMNS:
		var left := float(i) / COLUMNS
		var right := float(i + 1) / COLUMNS
		_aurora_vertex(surface, left, 0.0)
		_aurora_vertex(surface, left, 1.0)
		_aurora_vertex(surface, right, 1.0)
		_aurora_vertex(surface, left, 0.0)
		_aurora_vertex(surface, right, 1.0)
		_aurora_vertex(surface, right, 0.0)
	return surface.commit()


func _aurora_vertex(surface: SurfaceTool, across: float, height: float) -> void:
	var x := lerpf(-92.0, 94.0, across)
	var base := 14.0 + 4.6 * sin(across * 7.4) + 1.6 * sin(across * 17.0)
	var depth := -115.0 + 8.5 * sin(across * 8.0 + 0.6)
	surface.set_uv(Vector2(across, height))
	surface.add_vertex(Vector3(x, base + height * 19.0, depth))


func _face(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
	surface.set_color(color)
	surface.add_vertex(a)
	surface.add_vertex(b)
	surface.add_vertex(c)


func _add_mesh(mesh_name: String, mesh: ArrayMesh, material: ShaderMaterial) -> void:
	var piece := MeshInstance3D.new()
	piece.name = mesh_name
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	piece.mesh = mesh
	piece.material_override = material
	add_child(piece)
