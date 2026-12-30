class_name FighterModel
extends Node3D
## A fighter's visuals, kept separate from gameplay. Root of each character's
## model scene (fighters/roster/<name>/<name>_model.tscn).
##
## Everything sits under a [code]Pivot[/code] node (origin at the feet, nose
## toward +X). [method sync] turns it toward the fighter's facing, poses it in
## [method _pose] and applies the hit-flash / intangibility overlays. The base
## [method _pose] squashes, leans and spins the primitive placeholder models so
## states read clearly without animations; [KeyframedFighterModel] places a rigged
## model's clips instead.

## How quickly the model turns toward its facing direction (fraction per frame).
const TURN_RATE := 0.45
## How far a model usually turns toward the camera, in radians, so it reads in 3D.
const CAMERA_TILT := 0.35
const HITLAG_SHAKE := 0.06
const TUMBLE_SPIN_SPEED := 0.35
## The glow of a boosted fighter comes and goes this often, in frames.
const BOOST_PULSE := 40
## Frames a poisoned fighter shows green each time the poison bites.
const POISON_BLINK := 9
## The red of a raging fighter comes and goes this often, in frames.
const RAGE_PULSE := 24

## How far this model turns toward the camera, in radians.
@export var camera_tilt := CAMERA_TILT

var _meshes: Array[MeshInstance3D] = []
var _flash_frames := 0
var _yaw := 0.0
var _spin := 0.0
var _flash_material := _overlay_material(Color(1.0, 1.0, 1.0, 0.75))
var _intangible_material := _overlay_material(Color(0.55, 0.8, 1.0, 0.55))
var _charge_material := _overlay_material(Color(1.0, 0.9, 0.3, 0.5))
var _helpless_material := _overlay_material(Color(0.0, 0.0, 0.0, 0.35))
var _poison_material := _overlay_material(Color(0.45, 0.85, 0.1, 0.5))
var _rage_material := _overlay_material(Color(1.0, 0.10, 0.04, 0.3))
var _boost_material := _overlay_material(Color(1.0, 0.72, 0.2, 0.3))

@onready var _pivot: Node3D = %Pivot


func _ready() -> void:
	_yaw = _yaw_toward(1)
	for node in find_children("*", "MeshInstance3D", true, false):
		_meshes.append(node as MeshInstance3D)


## Flashes white for a few frames (when hit).
func flash() -> void:
	_flash_frames = 4


## Where the head is in the world, for whatever goes around it.
func head_position() -> Vector3:
	return _pivot.global_position + Vector3(0.0, 1.5, 0.0)


## Poses the model for the fighter's current frame. Called once per simulation frame.
func sync(fighter: Fighter) -> void:
	_yaw = lerp_angle(_yaw, _yaw_toward(fighter.facing), TURN_RATE)
	_pose(fighter)
	_apply_overlay(fighter)


func _yaw_toward(facing: int) -> float:
	return -camera_tilt if facing > 0 else PI + camera_tilt


## Poses [code]Pivot[/code] for this frame. Placeholder models squash, lean and spin.
func _pose(fighter: Fighter) -> void:
	var state := fighter.state
	var squash := 1.0
	var tilt := 0.0
	if state is JumpSquatState or state is LandingState:
		squash = 0.8
	elif state is CrouchState:
		squash = fighter.stats.crouch_height_ratio
	elif state is DashState or state is RunState:
		tilt = -0.2
	elif state is RunBrakeState:
		tilt = 0.25
	elif state is KnockdownState:
		tilt = -PI / 2.0
	elif state is GrabHoldState or state is ThrowState or state is CarryState:
		tilt = 0.15
	elif state is PummelState:
		tilt = -0.25
	elif state is GrabbedState:
		tilt = 0.25 + sin(fighter.frame_count * 0.6) * 0.1
	elif state is ShieldBreakState:
		tilt = sin(fighter.frame_count * 0.2) * 0.3

	var spin := _tumble_spin(fighter)
	if spin != 0.0:
		tilt = spin

	var widen := 1.0 + (1.0 - squash) * 0.5
	_pivot.rotation = Vector3(0.0, _yaw, tilt)
	_pivot.scale = Vector3(widen, squash, widen)
	_pivot.position = _hitlag_shake(fighter)


## Tumble spin angle for this frame (0 when not tumbling in the air).
func _tumble_spin(fighter: Fighter) -> float:
	if fighter.is_tumbling() and not fighter.grounded:
		_spin += TUMBLE_SPIN_SPEED
	else:
		_spin = 0.0
	return _spin


## Rattles to and fro along the hit while [param fighter] is frozen by it, less and less.
func _hitlag_shake(fighter: Fighter) -> Vector3:
	var info := fighter.last_hit
	if fighter.hitlag_frames <= 0 or not info or not (fighter.state is HitstunState or info.shielded and fighter.is_shielding()):
		return Vector3.ZERO
	var way := Vector2.RIGHT if info.shielded else Vector2.from_angle(deg_to_rad(info.angle))
	var left := clampf(float(fighter.hitlag_frames) / maxi(info.hitlag, 1), 0.0, 1.0)
	var side := 1.0 if fighter.hitlag_frames % 4 < 2 else -1.0
	return Vector3(way.x, way.y, 0.0) * side * left * HITLAG_SHAKE * (0.7 + 2.0 * BodySquash.force(info))


func _apply_overlay(fighter: Fighter) -> void:
	var overlay: Material = null
	var attack := fighter.current_attack()
	if _flash_frames > 0:
		_flash_frames -= 1
		overlay = _flash_material
	elif fighter.is_intangible() and not fighter.state is RespawnState:
		# Blink during long invincibility (after respawning).
		if fighter.intangible_frames < 30 or fighter.frame_count % 8 < 5:
			overlay = _intangible_material
	elif attack and attack.is_charging() and fighter.frame_count % 10 < 5:
		overlay = _charge_material
	elif fighter.state is AirState and (fighter.state as AirState).helpless:
		overlay = _helpless_material
	elif fighter.poison > 0 and fighter.poison_bites_in() > SmashFormulas.POISON_INTERVAL - POISON_BLINK:
		overlay = _poison_material
	elif fighter.rage_left > 0 and (fighter.rage_left > 60 or fighter.rage_left % 10 < 6):
		# Blinks before it's over.
		_rage_material.albedo_color.a = 0.16 + 0.24 * absf(sin(PI * fighter.frame_count / RAGE_PULSE))
		overlay = _rage_material
	elif fighter.boost > 1.0 and fighter.fade_left == 0:
		_boost_material.albedo_color.a = 0.12 + 0.2 * absf(sin(PI * fighter.frame_count / BOOST_PULSE))
		overlay = _boost_material
	for mesh in _meshes:
		mesh.material_overlay = overlay


static func _overlay_material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = color
	return material
