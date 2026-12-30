class_name KnockoutDouble
extends Node3D
## Stands in for a fighter knocked out over the top: it either twinkles away in
## the distance, or lands on the inside of the screen and slides down the glass.
## The real one is out of the picture meanwhile. Takes less than the second until
## it comes back.

enum _Act { NONE, AWAY, GLASS }

## Seconds.
const _AWAY := 0.80
const _HIT := 0.16
const _SLIDE := 0.50
const _GONE := 0.98
## In front of the camera, in meters.
const _GLASS := 3.0
## Behind the stage, in meters.
const _SKY := -6.0
const _NEAR := 1.6

var _data: FighterData
var _model: KeyframedFighterModel
var _act := _Act.NONE
var _age := 0.0
var _camera: FightCamera
var _sprites: EffectSprites
var _color := Color.WHITE
## Where it leaves the picture, from its left to its right edge: 0 to 1.
var _from := 0.5
var _struck := false


func _init(data: FighterData) -> void:
	_data = data
	visible = false
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func _ready() -> void:
	_model = _data.model_scene.instantiate() as KeyframedFighterModel
	if _model:
		add_child(_model)
		_model.stop_shadows()


## Off into the sky behind the stage, smaller and smaller, until there's only a twinkle.
func fly_away(camera: FightCamera, at: Vector3, sprites: EffectSprites, color: Color) -> void:
	_start(_Act.AWAY, camera, sprites)
	_color = color
	var view := camera.view_at(_SKY)
	_from = clampf((at.x - view.position.x) / view.size.x, 0.2, 0.8)


## Splat.
func hit_the_glass(camera: FightCamera, sprites: EffectSprites) -> void:
	_start(_Act.GLASS, camera, sprites)


func stop() -> void:
	_act = _Act.NONE
	visible = false


func _start(act: _Act, camera: FightCamera, sprites: EffectSprites) -> void:
	if not _model:
		return
	_act = act
	_age = 0.0
	_struck = false
	_camera = camera
	_sprites = sprites
	visible = true


func _process(delta: float) -> void:
	if _act == _Act.NONE:
		return
	_age += delta
	if _act == _Act.AWAY:
		_fly()
	else:
		_splat()


func _fly() -> void:
	# The picture moves on without it: it keeps its place there, not above the stage.
	var view := _camera.view_at(_SKY)
	if _age >= _AWAY:
		# In front of anything that stands about behind the stage.
		var near := _camera.view_at(_NEAR)
		var last := near.position + near.size * _spot(1.0)
		var at := Vector3(last.x, last.y, _NEAR)
		_sprites.toss(&"twinkle", at, Vector3.ZERO, 2.8 * near.size.y / 11.0, 0.55, Look.CREAM).spin = 3.0
		_sprites.toss(&"twinkle", at, Vector3.ZERO, 1.4 * near.size.y / 11.0, 0.45, _color.lightened(0.3)).spin = -5.0
		stop()
		return
	var t := _age / _AWAY
	var small := lerpf(1.5, 0.03, 1.0 - pow(1.0 - t, 1.3)) * view.size.y / 13.0
	var tall := Units.to_meters(_data.stats.height)
	var spot := _spot(t)
	position = Vector3(view.position.x + view.size.x * spot.x, view.position.y + view.size.y * spot.y, _SKY)
	transform.basis = (Basis(Vector3.BACK, _age * 17.0) * Basis(Vector3.UP, -0.5)).scaled(Vector3.ONE * small)
	position -= transform.basis * Vector3(0.0, tall * 0.5, 0.0)
	_model.perform(&"tumble", _age * 60.0)
	if randf() < 0.5:
		var star := _sprites.toss(&"star", position, Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), 0.0), 0.36 * small + 0.06, 0.4, Color(1.0, 0.83, 0.25))
		star.spin = randf_range(-8.0, 8.0)


## Its way over the picture for t from 0 to 1.
func _spot(t: float) -> Vector2:
	return Vector2(lerpf(_from, 0.5, 0.35 * t), 1.05 - 0.27 * sin(t * PI * 0.62))


func _splat() -> void:
	if _age >= _GONE:
		stop()
		return
	var tall := Units.to_meters(_data.stats.height)
	var long := Units.to_meters(_data.stats.body_length)
	var four_legged := long > 0.0
	# Belly or face to the glass.
	var pose := Basis(Vector3(0.0, 1.0, 0.0), Vector3(0.0, 0.0, -1.0), Vector3(-1.0, 0.0, 0.0)) if four_legged else Basis(Vector3.UP, -PI * 0.5)
	var extent := maxf(long * 1.1, tall)
	var view := 2.0 * _GLASS * tan(deg_to_rad(_camera.fov) * 0.5)
	var size := view * 0.74 / extent
	var flat := 1.0
	var spread := 1.0
	var down := 0.0
	var tilt := -0.16
	var far := 0.0
	if _age < _HIT:
		var t := _age / _HIT
		far = 26.0 * (1.0 - t) * (1.0 - t)
		tilt += (1.0 - t) * 5.0
	else:
		var since := _age - _HIT
		flat = 0.30 + 0.12 * exp(-since * 9.0) * cos(since * 40.0)
		spread = 1.12 + 0.16 * exp(-since * 8.0) * cos(since * 34.0)
		if _age > _SLIDE:
			# Holds on for a moment, squeaks down, lets go.
			var s := (_age - _SLIDE) / (_GONE - _SLIDE)
			down = 0.16 * s + 1.5 * pow(maxf(s - 0.45, 0.0) / 0.55, 2.0)
			tilt += 0.10 * sin(s * 5.0)
	var center := Vector3(0.0, tall * 0.5, 0.0)
	var basis := Basis(Vector3.BACK, tilt) * Basis.from_scale(Vector3(spread, spread, flat)) * pose
	basis = Basis.from_scale(Vector3.ONE * size) * basis
	var at := Vector3(0.0, -down * view * 0.5, -_GLASS - far)
	transform = _camera.transform * Transform3D(basis, at - basis * center)
	_model.perform(&"ko" if four_legged else &"tumble", 29.0 if four_legged else 8.0, 0.0 if _age < _HIT else 1.0)
	# Nose first.
	_model.look_along(pose.inverse() * Vector3.BACK, pose.inverse() * Vector3.UP)
	if _age >= _HIT:
		var crack := _camera.transform * Vector3(0.0, 0.0, -_GLASS - 0.55)
		_sprites.draw_now(&"crack", crack, view * 1.75, 0.4, Color(0.97, 0.99, 1.0, clampf((_GONE - _age) / 0.25, 0.0, 1.0)))
		if not _struck:
			_struck = true
			_camera.shake(0.05)
