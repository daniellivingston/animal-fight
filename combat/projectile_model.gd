class_name ProjectileModel
extends Node3D
## How a projectile looks: a model that tumbles as it flies and breaks into drops
## when it ends. See [ProjectileViews].

const _DROPS := 14

## Degrees per frame about each axis.
@export var tumble := Vector3.ZERO
## Tips along its path instead (a drop, an arrow).
@export var follows_path := false
## The model's paint, set here because the .glb carries only the mesh.
@export var material: Material
@export var drop_color := Color.WHITE
@export var drop_size := 0.16
## Whether it breaks into drops at all.
@export var bursts := true
## For a model that is only a shader: frames for its [code]progress[/code] from 0 to 1.
@export var lasts := 60

var _last := Vector3.INF
var _shaders: Array[ShaderMaterial] = []

@onready var _model: Node3D = get_child(0)


func _ready() -> void:
	for node in find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if material:
			mesh.material_override = material
		elif mesh.material_override is ShaderMaterial:
			mesh.material_override = mesh.material_override.duplicate() as ShaderMaterial
			_shaders.append(mesh.material_override as ShaderMaterial)


## Called once a frame with the frames in flight.
func fly(age: int) -> void:
	for shader in _shaders:
		shader.set_shader_parameter(&"progress", clampf(float(age) / lasts, 0.0, 1.0))
	if follows_path:
		if _last.is_finite() and _last.distance_to(position) > 0.001:
			var way := position - _last
			_model.rotation.z = atan2(way.y, absf(way.x))
		_last = position
	else:
		_model.rotation_degrees = tumble * age


## The end: hides the model and splashes.
func burst() -> void:
	if not bursts:
		queue_free()
		return
	_model.visible = false
	var splash := CPUParticles3D.new()
	splash.one_shot = true
	splash.explosiveness = 1.0
	splash.amount = _DROPS
	splash.lifetime = 0.4
	splash.direction = Vector3.UP
	splash.spread = 110.0
	splash.gravity = Vector3(0.0, -16.0, 0.0)
	splash.initial_velocity_min = 2.0
	splash.initial_velocity_max = 5.5
	splash.scale_amount_min = drop_size * 0.5
	splash.scale_amount_max = drop_size
	splash.color = drop_color
	var drop := SphereMesh.new()
	drop.radial_segments = 8
	drop.rings = 4
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	paint.roughness = 0.5
	drop.material = paint
	splash.mesh = drop
	splash.emitting = true
	splash.finished.connect(queue_free)
	add_child(splash)
