class_name GuideStage
extends TextureRect
## One fighter on a patch of ground, to look at from every side. It's a real
## [Fighter] in a world of its own that does its real moves, so whatever it shows
## here is what happens in a fight. For throws, somebody volunteers. Tapped, it shows off.

const _SOFT_SIDES := preload("res://ui/guide/soft_sides.gdshader")
const _GROUND := preload("res://ui/guide/guide_ground.gdshader")
## Radians for a drag across the whole width, and per second with buttons.
const _TURN := 5.0
const _TURN_RATE := 2.6
## How it stands when nobody turns it, in radians: a little toward the camera.
const _HOME := 0.38
## How fast the camera follows, per second, and how fast when a move takes off.
const _LOOK_RATE := 7.0
const _LEAP_RATE := 30.0
## Room above an animal for what it leaps for (a frisbee, a vine), as a share of its height.
const _HEADROOM := 1.9
## Frames that both are left alone after a move.
const _REST := 40
## How far a finger may slip, in pixels of the canvas, and still tap.
const _SLIP := 12.0

## Whether it's in the middle of a move.
var busy := false
## -1 or 1 while a button that turns it is held.
var turning := 0.0

var _world := AnimalWorld.new()
var _stage := Stage.new()
var _camera: Camera3D
var _ground := MeshInstance3D.new()
var _paint := ShaderMaterial.new()
var _projectiles := ProjectileViews.new()
var _fighter_scene: PackedScene
var _fighter: Fighter
var _volunteer: Fighter
var _slot := &""
## The move hasn't started yet: it may need a jump first.
var _waiting := false
## Keep the camera in front while a tap-triggered move plays.
var _showing_move := false
var _rest := 0
var _yaw := _HOME
var _goal := _HOME
var _look := Vector3(0.0, 1.0, 12.0)
var _held := false
var _pressed_at := Vector2.ZERO
## The finger went too far for a tap.
var _dragged := false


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
	add_child(_world)
	texture = _world.get_texture()
	resized.connect(_world.fit.bind(self))
	get_viewport().size_changed.connect(_world.fit.bind(self))
	_world.fit(self)
	_camera = _world.camera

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
	if data.show_off_move:
		show_off()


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


## Roars, beats its chest or whatever this animal does to impress.
func show_off() -> void:
	var move := _fighter.data.show_off_move
	if move:
		if not busy or _slot != move:
			watch(move)
			_showing_move = true
			_yaw = 0.0
		return
	if is_showing_off() or _show_length() <= 0.0:
		return
	_stand()
	_fighter.cheering = KeyframedFighterModel.CHEER_AFTER


func is_showing_off() -> bool:
	return _fighter != null and _fighter.cheering >= 0


## In frames.
func _show_length() -> float:
	var model := _fighter.model as KeyframedFighterModel if _fighter else null
	return model.length_of(&"flourish") if model else 0.0


## Back to the middle, doing nothing.
func _stand() -> void:
	busy = false
	_waiting = false
	_showing_move = false
	_slot = &""
	_rest = 0
	_projectiles.clear()
	_fighter.cheering = -1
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
	if is_showing_off():
		_fighter.cheering += 1
		if _fighter.cheering - KeyframedFighterModel.CHEER_AFTER >= _show_length():
			_fighter.cheering = -1
	if busy and not _waiting and _fighter.state is IdleState:
		_showing_move = false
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
	if not _showing_move:
		_goal += turning * _TURN_RATE * delta
	_yaw = lerp_angle(_yaw, _goal, 1.0 - exp(-delta * 9.0))
	var framing := _framing()
	# Quick to keep up with a leap, in no hurry to come back down.
	_look = _look.lerp(framing, 1.0 - exp(-delta * (_LEAP_RATE if framing.z > _look.z and busy else _LOOK_RATE)))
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
	var half := tan(deg_to_rad(AnimalWorld.FOV) * 0.5)
	var aspect := maxf(size.x / maxf(size.y, 1.0), 0.4)
	var room := 1.45 if busy or is_showing_off() else 1.0
	var distance := maxf(tall * 1.75 * room / half, wide * 1.6 * room / (half * aspect)) * 0.5
	var up := at.y
	var middle := tall * 0.52 + up * 0.75
	if busy:
		# What it leaps for has to be in the picture from the start.
		var top := up + tall * (1.0 + (_HEADROOM if _slot == Moveset.UP_SPECIAL else 0.0))
		distance = maxf(distance, (top - middle) / half)
	return Vector3(at.x, middle, distance)


func _gui_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button and button.button_index == MOUSE_BUTTON_LEFT:
		if button.pressed:
			_pressed_at = button.position
			_dragged = false
		elif _held and not _dragged:
			show_off()
		_held = button.pressed
	elif event is InputEventMouseMotion and _held:
		var motion := event as InputEventMouseMotion
		_dragged = _dragged or motion.position.distance_to(_pressed_at) > _SLIP
		if not _showing_move:
			_goal -= motion.relative.x / maxf(size.x, 1.0) * _TURN
	accept_event()
