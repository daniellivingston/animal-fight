class_name MoveVisual
extends Node3D
## A prop or an effect that belongs to one move: a toaster, the rings of a bark,
## another body. A child of a [KeyframedFighterModel], which shows it on the
## right frames. Visual only, and placed by the move's frame like the clips, so
## hitlag and rollbacks need no care.
##
## What hangs below it can be a mesh with a shader (its [code]progress[/code]
## parameter runs from 0 to 1), a rigged model with a clip named after
## [member slot], or both.

## Numbers per frame in [member path].
const VALUES := 7
const _PROGRESS := &"progress"

## The move it belongs to, and the frames it's visible on.
@export var slot := &""
@export var first_frame := 1
@export var last_frame := 20
## Where it is on each of those frames, 7 numbers a frame: x, y, z in units from
## the fighter's feet (+x is forward), pitch, yaw, roll in degrees, size.
@export var path: PackedFloat32Array = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1.0]
## Stays where the fighter was on the first frame instead of moving along.
@export var stays := false
## Turns around with the fighter. Otherwise it always shows the camera the same
## side, and only its place is mirrored.
@export var turns := true
## Something the fighter holds: placed in the space of the body, turned with it.
@export var on_body := false
## Turned toward where an aimed move goes, too.
@export var aims := false
## Hides the fighter's own body meanwhile.
@export var replaces_body := false
## For a model below it that brings no material of its own.
@export var material: Material
## Covers the whole picture, below the HUD.
@export var screen_material: ShaderMaterial

var _anchor := Vector3.ZERO
var _shaders: Array[ShaderMaterial] = []
var _player: AnimationPlayer
var _screen: CanvasLayer


func _ready() -> void:
	visible = false
	for node in find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if material:
			mesh.material_override = material
			mesh.extra_cull_margin = 4.0
		elif mesh.material_override is ShaderMaterial:
			# Its own copy: two of the same fighter can use the move at once.
			mesh.material_override = mesh.material_override.duplicate() as ShaderMaterial
			_shaders.append(mesh.material_override as ShaderMaterial)
	for node in find_children("*", "AnimationPlayer", true, false):
		_player = node as AnimationPlayer
		_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	if screen_material:
		_add_screen()


## Shows the frame [param attack] is on, or nothing. [param yaw] is how the body
## is turned. Returns whether this stands in for the body.
func sync(fighter: Fighter, attack: AttackState, yaw: float) -> bool:
	var shown := attack != null and attack.slot == slot and attack.frame >= first_frame and attack.frame <= last_frame
	var fresh := shown and not visible
	visible = shown
	if _screen:
		_screen.visible = shown
	if not shown:
		return false
	if fresh or not stays:
		_anchor = fighter.global_position + fighter.visual_offset
	_place(attack.frame, fighter, attack.aimed() if aims else Vector2.ZERO, yaw)
	var progress := float(attack.frame - first_frame) / maxi(last_frame - first_frame, 1)
	for shader in _shaders:
		shader.set_shader_parameter(_PROGRESS, progress)
	if _player and _player.has_animation(slot):
		if _player.assigned_animation != slot:
			_player.play(slot)
		_player.seek(minf(attack.frame * KeyframedFighterModel.FRAME, _player.get_animation(slot).length - 0.0005), true)
	if fresh:
		reset_physics_interpolation()
	return replaces_body


func _place(frame: int, fighter: Fighter, aim: Vector2, yaw: float) -> void:
	var i := mini(frame - first_frame, path.size() / VALUES - 1) * VALUES
	var offset := Vector3(path[i], path[i + 1], path[i + 2]) / Units.PER_METER
	var turn := Basis.from_euler(Vector3(deg_to_rad(path[i + 5]), deg_to_rad(path[i + 4]), deg_to_rad(path[i + 3])), EULER_ORDER_YZX)
	var side := fighter.facing
	if aim != Vector2.ZERO:
		# Pitched toward the aim about the middle of the body, like the model itself.
		side = fighter.facing if is_zero_approx(aim.x) else -1 if aim.x < 0.0 else 1
		var pitch := Basis(Vector3.BACK, atan2(aim.y, absf(aim.x)))
		var middle := Vector3(0.0, Units.to_meters(fighter.stats.height) * 0.5, 0.0)
		offset = middle + pitch * (offset - middle)
		turn = pitch * turn
	if on_body:
		offset = Basis(Vector3.UP, yaw) * offset
		turn = Basis(Vector3.UP, yaw) * turn
	else:
		offset.x *= side
		if side < 0 and (turns or aims):
			turn = Basis(Vector3.UP, PI) * turn
	global_transform = Transform3D(turn.scaled(Vector3.ONE * maxf(path[i + 6], 0.001)), _anchor + offset)


func _add_screen() -> void:
	_screen = CanvasLayer.new()
	_screen.layer = -1
	_screen.visible = false
	var cover := ColorRect.new()
	cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cover.material = screen_material.duplicate() as ShaderMaterial
	_shaders.append(cover.material as ShaderMaterial)
	_screen.add_child(cover)
	add_child(_screen)
