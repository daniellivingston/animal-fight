class_name Spray
extends MeshInstance3D
## A cheap particle burst that follows the simulation instead of the clock:
## dust, splashes, ice chips, sparks. Its look comes from the material
## (spray.gdshader); [method show_at] says how far along it is.

@export var count := 60

static var _meshes: Dictionary[int, ArrayMesh] = {}


func _ready() -> void:
	mesh = _quads(count)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-12.0, -12.0, -4.0), Vector3(24.0, 24.0, 8.0))
	visible = false


## Shows the spray [param frames] after it began; it stopped throwing after
## [param length] frames. Hidden before it starts and once everything has faded.
func show_at(frames: int, length: int) -> void:
	var material := material_override as ShaderMaterial
	var life: float = material.get_shader_parameter(&"life")
	visible = frames >= 0 and frames / 60.0 < length / 60.0 + life * 1.3
	if visible:
		material.set_shader_parameter(&"age", frames / 60.0)
		material.set_shader_parameter(&"stop", length / 60.0)


## [param amount] quads with their random numbers in the vertex colors.
static func _quads(amount: int) -> ArrayMesh:
	if _meshes.has(amount):
		return _meshes[amount]
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var points := PackedVector3Array()
	var uvs := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	for i in amount:
		var at := Vector3(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0))
		var dice := Color(rng.randf(), rng.randf(), rng.randf(), rng.randf())
		for corner: Vector2 in [Vector2(0.0, 0.0), Vector2(1.0, 0.0), Vector2(1.0, 1.0), Vector2(0.0, 1.0)]:
			points.append(at)
			uvs.append(corner)
			colors.append(dice)
		for k: int in [0, 1, 2, 0, 2, 3]:
			indices.append(i * 4 + k)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var quads := ArrayMesh.new()
	quads.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_meshes[amount] = quads
	return quads
