class_name LivingAnimal
extends TextureRect
## An animal on a menu that isn't a picture: it hops in, breathes, blinks, finds
## something to do while it waits, enjoys being chosen, and minds being poked.
## Without a [KeyframedFighterModel] it's the painted picture after all.

enum _Act { IDLE, FIDGET, CHEER }

## How far it's turned to whoever is watching, in radians.
const _YAW := 0.44
## Around the place where it stands, there's room for tails, wings and jumps: left and
## right, above, and below, as shares of the place's size.
const _ROOM := Vector3(0.22, 0.50, 0.10)
## Frames until it can't wait any longer.
const _PATIENCE := Vector2(130.0, 330.0)
const _HOP := 13.0
const _POKED := 46.0
const _BLEND := 0.14

## Whether it faces left instead of right.
var to_left := false

var _world := AnimalWorld.new()
var _shadow := MeshInstance3D.new()
var _model: KeyframedFighterModel
var _data: FighterData
var _place := Rect2()
## Around its joints while it stands.
var _box := AABB()
var _act := _Act.IDLE
var _at := 0.0
var _clock := 0.0
var _next := 0.0
var _hopped := 0.0
var _poked := 0.0
var _landed := true
var _squash := Spring.new(330.0, 11.0)


func _init() -> void:
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_world.largest = 1000
	var blot := QuadMesh.new()
	blot.orientation = PlaneMesh.FACE_Y
	var soft := GradientTexture2D.new()
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(1.0, 0.5)
	soft.width = 64
	soft.height = 64
	soft.gradient = Gradient.new()
	soft.gradient.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	soft.gradient.colors = PackedColorArray([Color(Look.INK, 0.62), Color(Look.INK, 0.40), Color(Look.INK, 0.0)])
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.albedo_texture = soft
	_shadow.mesh = blot
	_shadow.material_override = paint
	_shadow.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_world.add_child(_shadow)


func _ready() -> void:
	add_child(_world)
	resized.connect(_world.fit.bind(self))
	get_viewport().size_changed.connect(_world.fit.bind(self))
	if _data:
		_meet()


## Its feet are at the bottom of [param place], and it's as large as fits there.
func stand_in(place: Rect2) -> void:
	_place = place
	_lay_out()


## Shows [param data], who hops in.
func show_animal(data: FighterData) -> void:
	if data == _data:
		return
	_data = data
	# Models can only be posed in the tree, and the game may be closing.
	if is_node_ready() and is_inside_tree():
		_meet()


func _meet() -> void:
	if _model:
		_model.queue_free()
	_model = null
	var made := _data.model_scene.instantiate() if _data.model_scene else null
	if made is KeyframedFighterModel:
		_model = made
		_model.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		_world.add_child(_model)
		_model.perform(&"idle", 0.0, 0.0, _yaw())
		_box = _model.bounds()
		texture = _world.get_texture()
		flip_h = false
	else:
		if made:
			made.free()
		texture = _data.hero
		flip_h = to_left and _data.hero_mirrors
	_lay_out()
	hop_in()


func hop_in() -> void:
	_act = _Act.IDLE
	_at = 0.0
	_poked = 0.0
	_hopped = 0.0
	_landed = false
	_wait()
	modulate.a = 0.0


## Shows off.
func cheer() -> void:
	_act = _Act.CHEER
	_at = 0.0
	_squash.speed -= 2.6


## Boop.
func poke() -> void:
	_poked = _POKED
	_squash.speed -= 5.0
	_next = minf(_next, _clock + _POKED)


func _process(delta: float) -> void:
	if not _data or not is_visible_in_tree():
		return
	var frames := minf(delta * 60.0, 6.0)
	_clock += frames
	modulate.a = minf(modulate.a + frames / 7.0, 1.0)
	if not _model:
		return
	_at += frames
	_poked = maxf(_poked - frames, 0.0)
	if _act == _Act.IDLE and _clock >= _next:
		_act = _Act.FIDGET
		_at = 0.0
	elif _act != _Act.IDLE and _at >= _model.length_of(_clip()):
		_act = _Act.IDLE
		_at = 0.0
		_wait()
	_model.perform(_clip(), _at, _lids_closed(), _yaw(), _BLEND)
	_bounce(delta, frames)


func _bounce(delta: float, frames: float) -> void:
	_hopped += frames
	var t := minf(_hopped / _HOP, 1.0)
	if t >= 1.0 and not _landed:
		_landed = true
		_squash.speed -= 5.5
	var tall := Units.to_meters(_data.stats.height)
	var squash := clampf(_squash.step(delta), -0.4, 0.4)
	_model.position.y = tall * 0.42 * (1.0 - t * t)
	_model.scale = Vector3(1.0 - squash * 0.5, 1.0 + squash, 1.0 - squash * 0.5)
	(_shadow.material_override as StandardMaterial3D).albedo_color.a = lerpf(0.35, 1.0, t)


func _yaw() -> float:
	return PI + _YAW if to_left else -_YAW


func _clip() -> StringName:
	return [&"idle", &"fidget", &"flourish"][_act]


func _lids_closed() -> float:
	if _poked > _POKED - 16.0:
		return 1.0
	# Two of them shouldn't blink at the same time.
	return 1.0 if KeyframedFighterModel.blinks(int(_clock) + (190 if to_left else 40)) else 0.0


func _wait() -> void:
	_next = _clock + randf_range(_PATIENCE.x, _PATIENCE.y)


func _lay_out() -> void:
	if _place.size.x < 2.0 or _place.size.y < 2.0 or not _data:
		return
	if not _model:
		position = _place.position
		size = _place.size
		return
	var side := _ROOM.x * _place.size.x
	position = _place.position - Vector2(side, _ROOM.y * _place.size.y)
	size = _place.size + Vector2(side * 2.0, (_ROOM.y + _ROOM.z) * _place.size.y)
	var stats := _data.stats
	var tall := Units.to_meters(stats.height)
	# Joints end before tails, noses and wings do.
	var wide := _box.size.x + tall * 0.45
	# Meters across the height of its place.
	var span := maxf(tall * 1.28, wide * _place.size.y / _place.size.x)
	var whole := span * size.y / _place.size.y
	var distance := whole * 0.5 / tan(deg_to_rad(AnimalWorld.FOV) * 0.5)
	var middle := whole * (0.5 - _ROOM.z * _place.size.y / size.y)
	# Feet near the bottom, also when there's plenty of room above.
	var look := Vector3(_box.get_center().x, middle - span * 0.04, 0.0)
	_world.camera.position = look + Vector3(0.0, 0.14, 1.0) * distance
	_world.camera.look_at_from_position(_world.camera.position, look)
	(_shadow.mesh as QuadMesh).size = Vector2(_box.size.x + tall * 0.5, tall * 0.6)
	_shadow.position = Vector3(look.x, 0.01, 0.0)
