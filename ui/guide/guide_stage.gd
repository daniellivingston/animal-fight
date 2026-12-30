class_name GuideStage
extends TextureRect
## One fighter on a patch of ground, to look at from every side. It's a real
## [Fighter] in a world of its own that does its real moves, so whatever it shows
## here is what happens in a fight. For throws, somebody volunteers.

const _SOFT_SIDES := preload("res://ui/guide/soft_sides.gdshader")
const _GROUND := preload("res://ui/guide/guide_ground.gdshader")
const _FOV := 26.0
## Radians for a drag across the whole width, and per second with buttons.
const _TURN := 5.0
const _TURN_RATE := 2.6
## How it stands when nobody turns it, in radians: a little toward the camera.
const _HOME := 0.38
## Frames that both are left alone after a move.
const _REST := 40
const _LARGEST := 1400

## Whether it's in the middle of a move.
var busy := false
## -1 or 1 while a button that turns it is held.
var turning := 0.0

var _world := SubViewport.new()
var _stage := Stage.new()
var _camera := Camera3D.new()
var _ground := MeshInstance3D.new()
var _paint := ShaderMaterial.new()
var _projectiles := ProjectileViews.new()
var _fighter_scene: PackedScene
var _fighter: Fighter
var _volunteer: Fighter
var _slot := &""
## The move hasn't started yet: it may need a jump first.
var _waiting := false
var _rest := 0
var _yaw := _HOME
var _goal := _HOME
var _look := Vector3(0.0, 1.0, 12.0)
var _held := false


func _init(fighter_scene: PackedScene) -> void:
	_fighter_scene = fighter_scene
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_SCALE
	var soft := ShaderMaterial.new()
	soft.shader = _SOFT_SIDES
	material = soft
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_DRAG


func _ready() -> void:
	_world.own_world_3d = true
	_world.transparent_bg = true
	_world.msaa_3d = Viewport.MSAA_2X if OS.has_feature("mobile") or OS.has_feature("web") else Viewport.MSAA_4X
	_world.render_target_update_mode = SubViewport.UPDATE_WHEN_PARENT_VISIBLE
	add_child(_world)
	texture = _world.get_texture()
	resized.connect(_fit)
	get_viewport().size_changed.connect(_fit)
	_fit()

	var air := WorldEnvironment.new()
	air.environment = Environment.new()
	air.environment.background_mode = Environment.BG_CLEAR_COLOR
	air.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.environment.ambient_light_color = Color(0.62, 0.6, 0.72)
	air.environment.ambient_light_energy = 0.8
	air.environment.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	_world.add_child(air)
	_add_light(Vector3(-0.95, -0.7, 0.0), Color(1.0, 0.92, 0.78), 1.2, true)
	_add_light(Vector3(-0.5, -2.6, 0.0), Color(1.0, 0.72, 0.85), 0.5, false)
	_camera.fov = _FOV
	_camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_world.add_child(_camera)

	var plane := PlaneMesh.new()
	plane.size = Vector2(40.0, 24.0)
	_ground.mesh = plane
	_paint.shader = _GROUND
	_ground.material_override = _paint
	_ground.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_world.add_child(_ground)
	var floor_body := StaticBody3D.new()
	floor_body.collision_layer = PhysicsLayers.WORLD
	floor_body.collision_mask = 0
	var box := CollisionShape3D.new()
	box.shape = BoxShape3D.new()
	(box.shape as BoxShape3D).size = Vector3(4000.0, 2.0, 6.0)
	box.position.y = -1.0
	floor_body.add_child(box)
	_stage.add_child(floor_body)
	_world.add_child(_stage)
	_world.add_child(_projectiles)


## Shows [param data]. [param volunteer] is who gets thrown.
func show_fighter(data: FighterData, volunteer: FighterData) -> void:
	for old: Fighter in [_fighter, _volunteer]:
		if old:
			old.queue_free()
	_projectiles.clear()
	_fighter = _make(data)
	_volunteer = _make(volunteer)
	_paint.set_shader_parameter(&"paint", data.color.lerp(Color(0.5, 0.42, 0.36), 0.45).darkened(0.25))
	_goal = _HOME
	_stand()
	_look = _framing()


func _make(data: FighterData) -> Fighter:
	var fighter := _fighter_scene.instantiate() as Fighter
	fighter.data = data
	fighter.stage = _stage
	_world.add_child(fighter)
	fighter.controller = FighterController.new()
	return fighter


## Shows the move in [param slot], from the start.
func watch(slot: StringName) -> void:
	_stand()
	_slot = slot
	busy = true
	_waiting = true
	_goal = 0.0


## Back to the middle, doing nothing.
func _stand() -> void:
	busy = false
	_waiting = false
	_slot = &""
	_rest = 0
	_projectiles.clear()
	_fighter.spawn(Vector3.ZERO)
	_fighter.facing = 1
	_volunteer.spawn(Vector3(500.0, 0.0, 0.0))
	_volunteer.visible = false


func _physics_process(_delta: float) -> void:
	if not _fighter or not is_visible_in_tree():
		return
	if _waiting:
		_begin()
	var fighters: Array[Fighter] = [_fighter]
	if _volunteer.visible:
		fighters.append(_volunteer)
	for fighter in fighters:
		fighter.tick()
	HitResolver.resolve(fighters, 1.0)
	for fighter in fighters:
		fighter.sync_visuals()
	_projectiles.sync(fighters)
	if busy and not _waiting and _fighter.state is IdleState:
		_rest += 1
		if _rest > _REST:
			busy = false
			_volunteer.visible = false


## Gets into position for the move, and starts it.
func _begin() -> void:
	var move := _fighter.moveset.get_move(_slot)
	match _slot:
		Moveset.NEUTRAL_AIR, Moveset.FORWARD_AIR, Moveset.BACK_AIR, Moveset.UP_AIR, Moveset.DOWN_AIR:
			if _fighter.grounded:
				_fighter.launch_jump(true)
				return
			if _fighter.velocity_self.y > _fighter.stats.gravity * 7.0:
				return
		Moveset.DASH_ATTACK:
			_fighter.velocity_self.x = _fighter.stats.run_speed
		Moveset.FORWARD_THROW, Moveset.BACK_THROW, Moveset.UP_THROW, Moveset.DOWN_THROW:
			_volunteer.spawn(Vector3(Units.to_meters(_fighter.stats.radius + _volunteer.stats.radius), 0.0, 0.0))
			_volunteer.facing = -1
			_volunteer.visible = true
			_volunteer.percent = 40.0
			_fighter.catch_fighter(_volunteer)
			(_fighter.state as HoldingState).hand_over(ThrowState.new(_fighter, _volunteer, _slot, move))
			_waiting = false
			return
	_waiting = false
	_fighter.start_attack(_slot, move)


func _process(delta: float) -> void:
	if not _fighter:
		return
	_goal += turning * _TURN_RATE * delta
	_yaw = lerp_angle(_yaw, _goal, 1.0 - exp(-delta * 9.0))
	_look = _look.lerp(_framing(), 1.0 - exp(-delta * 7.0))
	var at := Vector3(_look.x, _look.y, 0.0)
	_camera.position = at + Vector3(sin(_yaw), 0.16, cos(_yaw)) * _look.z
	_camera.look_at(at)
	_ground.position.x = _look.x
	_paint.set_shader_parameter(&"middle", Vector2(_look.x, 0.0))
	_paint.set_shader_parameter(&"reach", _look.z * 0.36)


## Where the camera looks (x, y) and from how far (z): far enough for all of the
## animal, and for how high a move takes it.
func _framing() -> Vector3:
	var stats := _fighter.stats
	var tall := Units.to_meters(stats.height)
	var wide := Units.to_meters(maxf(stats.body_length, stats.radius * 2.6))
	var at := _fighter.get_global_transform_interpolated().origin
	var half := tan(deg_to_rad(_FOV) * 0.5)
	var aspect := maxf(size.x / maxf(size.y, 1.0), 0.4)
	var room := 1.0 if not busy else 1.45
	var distance := maxf(tall * 1.75 * room / half, wide * 1.6 * room / (half * aspect)) * 0.5
	var up := at.y
	if up > tall * 0.5:
		distance += (up - tall * 0.5) * 0.9
	return Vector3(at.x, tall * 0.52 + up * 0.55, distance)


func _gui_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button and button.button_index == MOUSE_BUTTON_LEFT:
		_held = button.pressed
	elif event is InputEventMouseMotion and _held:
		_goal -= (event as InputEventMouseMotion).relative.x / maxf(size.x, 1.0) * _TURN
	accept_event()


## As sharp as the screen, whatever the size of the window.
func _fit() -> void:
	var pixels := size * get_viewport().get_screen_transform().get_scale()
	var most := maxf(pixels.x, pixels.y)
	if most < 2.0:
		return
	_world.size = Vector2i(pixels * minf(1.0, _LARGEST / most)).max(Vector2i(2, 2))


func _add_light(turn: Vector3, color: Color, energy: float, shadows: bool) -> void:
	var light := DirectionalLight3D.new()
	light.rotation = turn
	light.light_color = color
	light.light_energy = energy
	light.shadow_enabled = shadows
	light.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	light.directional_shadow_max_distance = 40.0
	_world.add_child(light)
