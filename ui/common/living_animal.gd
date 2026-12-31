class_name LivingAnimal
extends TextureRect
## An animal on a menu that isn't a picture: it hops in, breathes, blinks, finds
## something to do while it waits, enjoys being chosen, and minds being poked.
## Without a [KeyframedFighterModel] it's the painted picture after all.
##
## When it has something to celebrate, it dances to the victory music ([method dance]).
## It can also wait out of sight and come with a leap ([method hide_away], [method leap]).

## It has come down from its leap.
signal landed

enum _Act { IDLE, FIDGET, CHEER, LEAP, DANCE }

## Every dance goes on for so many beats before it starts again, and has so many
## frames for each (tools/game_art/dances.py).
const DANCE_BEATS := 8
const BEAT_FRAMES := 28.0

const _YAW := 0.44
## Around the place where it stands, there's room for tails, wings and jumps: left and
## right, above, and below, as shares of the place's size.
const _ROOM := Vector3(0.22, 0.50, 0.10)
## Frames until it can't wait any longer.
const _PATIENCE := Vector2(130.0, 330.0)
const _HOP := 13.0
const _POKED := 46.0
const _BLEND := 0.14
## Once in so many rounds of the dance there's a flourish instead.
const _ENCORE := 3
## Beats until the dance starts: about as long as the music needs.
const _UPBEAT := 0.9
const _LEAP := 27.0

## Whether it faces left instead of right.
var to_left := false
## How far it's turned to whoever is watching, in radians.
var turned := _YAW
## The beat it's dancing to. Below 0 it's still waiting for the first.
var beat := 0.0
## Whether it gets the room its dance takes, which can be a lot more than it needs to stand.
var is_dancer := false

var _world := AnimalWorld.new()
var _shadow := MeshInstance3D.new()
var _model: KeyframedFighterModel
var _data: FighterData
var _place := Rect2()
var _within := Rect2()
## What the picture shows of its world, in meters, at the depth where it stands.
var _view := Rect2()
var _sprites: EffectSprites
var _dancing := false
var _is_shown := true
## Around its joints while it stands, and while it dances.
var _box := AABB()
var _dance_box := AABB()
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


## Its feet are at the bottom of [param place], and it's as large as fits there. The
## picture reaches a little further, or as far as [param within] for things that fly about.
func stand_in(place: Rect2, within := Rect2()) -> void:
	_place = place
	_within = within
	_lay_out()


## As sharp as this many pixels along the longer side, at most.
func sharpen(pixels: int) -> void:
	_world.largest = pixels


## The painted bits that fly about in its world.
func sprites() -> EffectSprites:
	if not _sprites:
		_sprites = EffectSprites.new()
		_world.add_child(_sprites)
	return _sprites


## What there is to see of its world, in meters: empty while it's only a picture.
func view() -> Rect2:
	return _view


## The middle of its body, in the space of the parent.
func middle() -> Vector2:
	if not _view.has_area():
		return _place.get_center()
	var at := Vector2(_dance_box.get_center().x, Units.to_meters(_data.stats.height) * 0.5)
	return position + Vector2(at.x - _view.position.x, _view.end.y - at.y) / _view.size * size


## Where [param point], in the space of the parent, is in its world.
func spot(point: Vector2) -> Vector3:
	var at := (point - position) / size.max(Vector2.ONE)
	return Vector3(_view.position.x + at.x * _view.size.x, _view.end.y - at.y * _view.size.y, 0.0)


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
		_dance_box = _measure_dance() if is_dancer else _box
		texture = _world.get_texture()
		flip_h = false
	else:
		if made:
			made.free()
		texture = _data.hero
		flip_h = to_left and _data.hero_mirrors
	_lay_out()
	hop_in()


## Its feet stay near one place, so the middle of all poses is where it dances.
func _measure_dance() -> AABB:
	var box := _box
	var middle := 0.0
	for i in DANCE_BEATS * 2:
		_model.perform(&"dance", i * BEAT_FRAMES * 0.5, 0.0, _yaw())
		var pose := _model.bounds(true)
		box = box.merge(pose)
		middle += pose.get_center().x / (DANCE_BEATS * 2)
	_model.perform(&"idle", 0.0, 0.0, _yaw())
	var half := maxf(box.end.x - middle, middle - box.position.x)
	return AABB(Vector3(middle - half, box.position.y, box.position.z), Vector3(half * 2.0, box.size.y, box.size.z))


func hop_in() -> void:
	_act = _Act.IDLE
	_at = 0.0
	_poked = 0.0
	_hopped = 0.0
	_landed = false
	_dancing = false
	_show_model(true)
	_wait()
	modulate.a = 0.0


## Shows off.
func cheer() -> void:
	_act = _Act.CHEER
	_at = 0.0
	_squash.speed -= 2.6


## Celebrates until it's told something else, to the victory music if that's playing.
func dance() -> void:
	_dancing = true
	_act = _Act.DANCE
	_at = 0.0
	beat = -_UPBEAT
	_show_model(true)


## Out of sight until [method leap].
func hide_away() -> void:
	_act = _Act.IDLE
	_dancing = false
	_landed = true
	_hopped = _HOP
	_show_model(false)


## Jumps out of wherever it was, shows off, and starts to dance.
func leap() -> void:
	_show_model(true)
	_act = _Act.LEAP
	_at = 0.0
	_hopped = 0.0
	_landed = false
	_squash.speed += 5.0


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
	if _is_shown:
		modulate.a = minf(modulate.a + frames / 7.0, 1.0)
	if _dancing:
		_keep_time(delta)
	if not _model:
		return
	_at += frames
	_poked = maxf(_poked - frames, 0.0)
	if _act == _Act.IDLE and _clock >= _next:
		_act = _Act.FIDGET
		_at = 0.0
	elif _act in [_Act.FIDGET, _Act.CHEER] and _at >= _model.length_of(_clip()):
		_act = _Act.DANCE if _dancing else _Act.IDLE
		_at = 0.0
		_wait()
	_model.perform(_clip(), _frame(), _lids_closed(), _yaw(), _BLEND)
	_bounce(delta, frames)


func _bounce(delta: float, frames: float) -> void:
	_hopped += frames
	var leaping := _act == _Act.LEAP
	var t := minf(_hopped / (_LEAP if leaping else _HOP), 1.0)
	if t >= 1.0 and not _landed:
		_landed = true
		_squash.speed -= 7.5 if leaping else 5.5
		if leaping:
			cheer()
			_dancing = true
			beat = -_UPBEAT
			landed.emit()
	var tall := Units.to_meters(_data.stats.height)
	var squash := clampf(_squash.step(delta), -0.4, 0.4)
	_model.position.y = tall * (0.2 * (1.0 - t) + 1.5 * t * (1.0 - t) if leaping else 0.42 * (1.0 - t * t))
	_model.scale = Vector3(1.0 - squash * 0.5, 1.0 + squash, 1.0 - squash * 0.5)
	var firm := lerpf(0.35, 1.0, t)
	if _act == _Act.DANCE:
		# Its feet leave the ground now and then.
		firm = clampf(1.0 - (_model.bounds().position.y - _box.position.y) / tall, 0.35, 1.0)
	(_shadow.material_override as StandardMaterial3D).albedo_color.a = firm


## Counts the beats by itself, and stays with the music while that plays.
func _keep_time(delta: float) -> void:
	beat += delta * Sounds.VICTORY_TEMPO / 60.0
	var heard := Sounds.beat()
	if heard < 0.0:
		return
	# Where in the dance doesn't matter to the music, but where in the bar does.
	var late := wrapf(heard - beat, -DANCE_BEATS * 0.5, DANCE_BEATS * 0.5)
	beat += late if absf(late) > 0.6 else late * minf(delta * 5.0, 1.0)


func _show_model(shown: bool) -> void:
	_is_shown = shown
	_shadow.visible = shown
	if _model:
		_model.visible = shown
		# Whatever else is in its world stays in the picture.
		modulate.a = 1.0
	else:
		modulate.a = 1.0 if shown else 0.0


func _yaw() -> float:
	return PI + turned if to_left else -turned


func _clip() -> StringName:
	if _act == _Act.DANCE:
		if beat < 0.0:
			return &"idle"
		return &"flourish" if _is_encore() else &"dance"
	return [&"idle", &"fidget", &"flourish", &"jump"][_act]


## The frame of [method _clip].
func _frame() -> float:
	if _act != _Act.DANCE or beat < 0.0:
		return _at
	return fposmod(beat, DANCE_BEATS) * BEAT_FRAMES


func _is_encore() -> bool:
	return int(beat / DANCE_BEATS) % _ENCORE == _ENCORE - 1 and fposmod(beat, DANCE_BEATS) * BEAT_FRAMES < _model.length_of(&"flourish")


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
	var around := _within
	if not around.has_area():
		var side := _ROOM.x * _place.size.x
		around = _place.grow_individual(side, _ROOM.y * _place.size.y, side, _ROOM.z * _place.size.y)
	position = around.position
	size = around.size
	var stats := _data.stats
	var tall := Units.to_meters(stats.height)
	# Joints end before tails, noses and wings do.
	var wide := maxf(_box.size.x + tall * 0.45, _dance_box.size.x * 0.85)
	# Meters across the height of its place, and per pixel.
	var span := maxf(maxf(tall * 1.28, _dance_box.end.y * 1.04), wide * _place.size.y / _place.size.x)
	var unit := span / _place.size.y
	var whole := size * unit
	var distance := whole.y * 0.5 / tan(deg_to_rad(AnimalWorld.FOV) * 0.5)
	# Feet near the bottom, also when there's plenty of room above.
	var off := (_place.get_center().x - around.get_center().x) * unit
	var look := Vector3(_dance_box.get_center().x - off, (_place.end.y - around.get_center().y) * unit - span * 0.04, 0.0)
	_view = Rect2(Vector2(look.x, look.y) - whole * 0.5, whole)
	_world.camera.position = look + Vector3(0.0, 0.14, 1.0) * distance
	_world.camera.look_at_from_position(_world.camera.position, look)
	(_shadow.mesh as QuadMesh).size = Vector2(_box.size.x + tall * 0.5, tall * 0.6)
	_shadow.position = Vector3(_box.get_center().x, 0.01, 0.0)
