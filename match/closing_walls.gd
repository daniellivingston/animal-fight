class_name ClosingWalls
extends MeshInstance3D
## Shows where the blast zone is while it closes in during sudden death: a red,
## moving curtain on every side. Visual only.

const _DEPTH := 60.0
const _SHADER := preload("res://match/closing_walls.gdshader")

var _simulation: FightSimulation
var _shown := Rect2()


func _init() -> void:
	mesh = ArrayMesh.new()
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var curtain := ShaderMaterial.new()
	curtain.shader = _SHADER
	material_override = curtain
	visible = false


func setup(simulation: FightSimulation) -> void:
	_simulation = simulation


func _process(_delta: float) -> void:
	visible = _simulation != null and _simulation.sudden_death \
			and _simulation.phase == FightSimulation.Phase.FIGHT \
			and _simulation.phase_frame > SmashFormulas.SUDDEN_DEATH_CLOSES_AFTER
	if visible and _simulation.stage.blast_zone != _shown:
		_shown = _simulation.stage.blast_zone
		_build()


## Four strips around the blast zone. UV.x runs along the edge (meters), UV.y away from it.
func _build() -> void:
	var vertices := PackedVector3Array()
	var uvs := PackedVector2Array()
	var low := _shown.position
	var high := _shown.end
	var corners: Array[Vector2] = [low, Vector2(high.x, low.y), high, Vector2(low.x, high.y)]
	for i in 4:
		var a := corners[i]
		var b := corners[(i + 1) % 4]
		var along := (b - a).normalized()
		var out := Vector2(along.y, -along.x)
		var length := a.distance_to(b)
		# Mitred at the corners, so the strips don't overlap.
		var quad: Array[Vector2] = [a, b, b + (out + along) * _DEPTH, a + (out - along) * _DEPTH]
		var uv: Array[Vector2] = [Vector2.ZERO, Vector2(length, 0.0), Vector2(length + _DEPTH, _DEPTH), Vector2(-_DEPTH, _DEPTH)]
		for corner: int in [0, 1, 2, 0, 2, 3]:
			vertices.append(Vector3(quad[corner].x, quad[corner].y, 0.5))
			uvs.append(uv[corner])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	var curtain := mesh as ArrayMesh
	curtain.clear_surfaces()
	curtain.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
