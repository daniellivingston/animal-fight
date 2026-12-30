class_name AnimalWorld
extends SubViewport
## A little world of its own to show an animal in on a menu: warm light from the
## front, pink light from behind, a camera, and nothing in the background.

const FOV := 26.0

## Pixels along the longer side, at most.
var largest := 1400
var camera := Camera3D.new()


func _init() -> void:
	own_world_3d = true
	transparent_bg = true
	msaa_3d = Viewport.MSAA_2X if OS.has_feature("mobile") or OS.has_feature("web") else Viewport.MSAA_4X
	render_target_update_mode = SubViewport.UPDATE_WHEN_PARENT_VISIBLE
	var air := WorldEnvironment.new()
	air.environment = Environment.new()
	air.environment.background_mode = Environment.BG_CLEAR_COLOR
	air.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.environment.ambient_light_color = Color(0.62, 0.6, 0.72)
	air.environment.ambient_light_energy = 0.8
	air.environment.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	add_child(air)
	_add_light(Vector3(-0.95, -0.7, 0.0), Color(1.0, 0.92, 0.78), 1.2, true)
	_add_light(Vector3(-0.5, -2.6, 0.0), Color(1.0, 0.72, 0.85), 0.5, false)
	camera.fov = FOV
	camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(camera)


## As sharp as the screen for a picture as large as [param shown], whatever the size of the window.
func fit(shown: Control) -> void:
	var pixels := shown.size * shown.get_viewport().get_screen_transform().get_scale()
	var most := maxf(pixels.x, pixels.y)
	if most < 2.0:
		return
	size = Vector2i(pixels * minf(1.0, largest / most)).max(Vector2i(2, 2))


func _add_light(turn: Vector3, color: Color, energy: float, shadows: bool) -> void:
	var light := DirectionalLight3D.new()
	light.rotation = turn
	light.light_color = color
	light.light_energy = energy
	light.shadow_enabled = shadows
	light.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	light.directional_shadow_max_distance = 40.0
	add_child(light)
