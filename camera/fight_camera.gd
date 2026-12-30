class_name FightCamera
extends Camera3D
## Smash-style camera: frames every fighter, zooms out as they spread apart and
## keeps the playable area within the stage's camera bounds. In portrait
## the scenery continues behind the HUD and touch buttons.

## How far a knockout shakes the picture, in meters, and how the shaking dies down (per second).
const KNOCKOUT_SHAKE := 0.32
const _SHAKE_FADE := 7.0
## Hits that launch at least this hard shake it too, up to the most.
const _HARD_HIT := 90.0
const _HARDEST_HIT := 220.0
const _HIT_SHAKE := Vector2(0.05, 0.22)

## Half the portrait view width at unit distance. The closest shot is
## 9.6 metres wide regardless of how tall the phone is.
const _PHONE_HALF_WIDTH := 0.32
const _PHONE_MARGIN := 2.7

## Space kept around the fighters, in meters (x: sides, y: above and below).
@export var margin := Vector2(3.8, 2.4)
@export var min_distance := 15.0
@export var max_distance := 38.0
## Downward tilt in degrees.
@export var pitch_degrees := 5.0
## How quickly the camera catches up (higher is snappier).
@export var smoothing := 5.0

var _wide_fov := 30.0
var _stage: Stage
var _targets: Array[Fighter] = []
var _center := Vector2(0.0, 2.0)
var _distance := 18.0
var _shake := 0.0
var _shake_time := 0.0
var _punch := 0.0


func _ready() -> void:
	# Moved in _process from interpolated positions, so it must not be interpolated again.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_wide_fov = fov
	get_viewport().size_changed.connect(_frame_screen)
	_frame_screen()


## Open up vertically on phones. Merely dollying back would make the
## fighters disappear past the sides at the camera's distance limit.
func _frame_screen() -> void:
	var screen := get_viewport().get_visible_rect().size
	fov = _wide_fov
	if screen.y > screen.x:
		fov = rad_to_deg(2.0 * atan(_PHONE_HALF_WIDTH * screen.y / maxf(screen.x, 1.0)))


func setup(stage: Stage, targets: Array[Fighter]) -> void:
	_stage = stage
	_targets = targets
	var goal := _goal()
	_center = Vector2(goal.x, goal.y)
	_distance = goal.z
	_shake = 0.0
	_punch = 0.0
	_apply()


## Shakes the picture by up to [param strength] meters, unless the player doesn't want that.
func shake(strength: float) -> void:
	if GameOptions.screen_shake:
		_shake = maxf(_shake, strength)


## Jumps closer by the share [param strength] for a moment. Counts as shaking.
func punch(strength: float) -> void:
	if GameOptions.screen_shake:
		_punch = maxf(_punch, strength)


## What it sees at the depth [param z], in meters.
func view_at(z: float) -> Rect2:
	var half := tan(deg_to_rad(fov) / 2.0) * (_distance - z)
	var picture := get_viewport().get_visible_rect().size
	var size := Vector2(half * 2.0 * picture.x / maxf(picture.y, 1.0), half * 2.0)
	# It looks down a little, so what's farther away is lower.
	return Rect2(Vector2(_center.x, _center.y + tan(deg_to_rad(pitch_degrees)) * z) - size / 2.0, size)


## Shakes with a hard hit. For [signal Fighter.hit_taken].
func feel_hit(info: HitInfo) -> void:
	if not info.shielded and info.knockback >= _HARD_HIT:
		shake(remap(minf(info.knockback, _HARDEST_HIT), _HARD_HIT, _HARDEST_HIT, _HIT_SHAKE.x, _HIT_SHAKE.y))


func _process(delta: float) -> void:
	if not _stage:
		return
	var goal := _goal()
	var t := 1.0 - exp(-smoothing * delta)
	_center = _center.lerp(Vector2(goal.x, goal.y), t)
	_distance = lerpf(_distance, goal.z, t)
	_shake *= exp(-_SHAKE_FADE * delta)
	_punch *= exp(-_SHAKE_FADE * delta)
	_shake_time += delta
	_apply()


## Target framing as (center x, center y, distance).
func _goal() -> Vector3:
	var low := Vector2(INF, INF)
	var high := Vector2(-INF, -INF)
	for fighter in _targets:
		if not is_instance_valid(fighter) or not fighter.visible:
			continue
		var p := fighter.get_global_transform_interpolated().origin
		low = low.min(Vector2(p.x, p.y))
		high = high.max(Vector2(p.x, p.y + Units.to_meters(fighter.stats.height)))
	if low.x == INF:
		low = Vector2(-2.0, 0.0)
		high = Vector2(2.0, 2.0)
	var bounds := _stage.camera_bounds
	var screen := get_viewport().get_visible_rect().size
	var aspect := screen.x / maxf(screen.y, 1.0)
	var half_tan := tan(deg_to_rad(fov) / 2.0)
	var padding := margin
	var top := 0.0
	var bottom := 0.0
	var limit := max_distance
	if screen.y > screen.x:
		padding.x = _PHONE_MARGIN
		# Frame the fighters in the space between the meters and the
		# player's thumbs. Allow the whole stage width when separated.
		top = 230.0 / screen.y
		bottom = minf(0.42, 320.0 * GameOptions.touch_scale / screen.y)
		limit = maxf(limit, bounds.size.x * 0.5 / _PHONE_HALF_WIDTH)
	var frame := Vector2(aspect, 1.0 - top - bottom) * half_tan
	var size := (high - low + 2.0 * padding).min(bounds.size)
	var distance := maxf(size.y / (2.0 * frame.y), size.x / (2.0 * frame.x))
	distance = clampf(distance, min_distance, limit)

	# Keep the playable area inside the camera bounds.
	var half_view := frame * distance
	var center := (low + high) / 2.0
	center.x = _clamp_axis(center.x, bounds.position.x, bounds.end.x, half_view.x)
	center.y = _clamp_axis(center.y, bounds.position.y, bounds.end.y, half_view.y)
	center.y += (top - bottom) * half_tan * distance
	return Vector3(center.x, center.y, distance)


func _apply() -> void:
	var pitch := deg_to_rad(pitch_degrees)
	var jolt := Vector2(sin(_shake_time * 83.0), cos(_shake_time * 67.0)) * _shake
	var distance := _distance * (1.0 - _punch)
	position = Vector3(_center.x + jolt.x, _center.y + jolt.y + sin(pitch) * distance, cos(pitch) * distance)
	rotation = Vector3(-pitch, 0.0, 0.0)


static func _clamp_axis(value: float, low: float, high: float, half_view: float) -> float:
	if high - low <= half_view * 2.0:
		return (low + high) / 2.0
	return clampf(value, low + half_view, high - half_view)
