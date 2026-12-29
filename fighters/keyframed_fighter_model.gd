class_name KeyframedFighterModel
extends FighterModel
## A rigged model with its own clip for every state and every move, made by
## tools/game_art. Attack clips are named after the move's slot, last as long as
## the move, and show the hit on its first active frame.
##
## A one-shot clip is placed by the state's frame rather than played: frame 12
## of a move always shows frame 12 of its clip. Hitlag, smash charge and
## rollbacks need no special care that way. Loops run on their own clock.

const FRAME := 1.0 / 60.0
## Cross-fades in seconds. Attacks come in fast so the wind-up isn't blended away.
const BLEND := 0.10
const ATTACK_BLEND := 0.04
const FALL_BLEND := 0.18
## How fast walking and running clips play at the fighter's top speed.
const WALK_PACE := 1.6
const RUN_PACE := 1.0
## Hitstun shows this much of the hurt clip at normal speed (the recoil), and
## spreads the recovery over the rest of the stun.
const RECOIL_FRAMES := 6.0
## Rising slower than this (units/frame) starts the falling clip.
const FALL_SPEED := 0.3
const TUMBLE_RATE := 0.26
## Clips every model has, besides one per move slot.
const STATE_CLIPS: Array[StringName] = [
	&"idle", &"walk", &"run", &"brake", &"jumpsquat", &"jump", &"air_jump", &"fall", &"helpless", &"land",
	&"crouch", &"shield", &"roll", &"spot_dodge", &"air_dodge", &"hurt1", &"hurt2", &"tumble", &"ko", &"getup",
	&"dizzy", &"ledge_hang", &"ledge_climb", &"hold", &"held",
]
const _LOOPS: Array[StringName] = [
	&"idle", &"walk", &"run", &"fall", &"helpless", &"crouch", &"shield", &"tumble", &"dizzy", &"ledge_hang",
	&"hold", &"held",
]

## Only for fighters whose special walks off with others (see [CarryState]).
const _CARRY_LOOPS: Array[StringName] = [&"carry", &"carry_walk"]

## The baked paint. Set here because the .glb carries only the mesh and its clips.
@export var material: Material
## Bones that always show the camera their front, like the numerals of a fighter
## who wants to be read from both sides. They keep the lean the clip gives them.
@export var bones_facing_camera: Array[StringName] = []

var _player: AnimationPlayer
var _state_script: Script
var _state_entered := -1
var _hurt_clip := &"hurt1"
var _jumps_used := 0
## Clip and [member Fighter.frame_count] of the latest jump, while rising from it.
var _jump_clip := &""
var _jump_frame := 0
var _visuals: Array[MoveVisual] = []
var _skeleton: Skeleton3D


func _ready() -> void:
	super()
	_meshes = _meshes.filter(func(mesh: MeshInstance3D) -> bool: return _pivot.is_ancestor_of(mesh))
	for child in get_children():
		if child is MoveVisual:
			_visuals.append(child as MoveVisual)
	_skeleton = _pivot.find_children("*", "Skeleton3D", true, false).front() as Skeleton3D
	for mesh in _meshes:
		mesh.material_override = material
		# Clips reach far beyond the pose the mesh's bounds were measured in.
		mesh.extra_cull_margin = 4.0
	_player = _pivot.find_children("*", "AnimationPlayer", true, false).front() as AnimationPlayer
	assert(_player, "KeyframedFighterModel needs an AnimationPlayer in its model")
	_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	for clip in _LOOPS + _CARRY_LOOPS:
		if clip in _LOOPS or _player.has_animation(clip):
			_player.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	_player.play(&"idle")


func _pose(fighter: Fighter) -> void:
	var state := fighter.state
	var script := state.get_script() as Script
	var entered := fighter.state_entered != _state_entered or script != _state_script
	_state_script = script
	_state_entered = fighter.state_entered
	if entered and state is HitstunState:
		_hurt_clip = &"hurt2" if _hurt_clip == &"hurt1" else &"hurt1"
	_track_jump(fighter, entered)

	if state is AttackState:
		_place((state as AttackState).slot, state.frame, ATTACK_BLEND, entered)
	elif state is ThrowState:
		_place((state as ThrowState).slot, state.frame, ATTACK_BLEND, entered)
	elif state is PummelState:
		_place(Moveset.PUMMEL, state.frame, ATTACK_BLEND, entered)
	elif state is CarryState:
		var pace := absf(fighter.velocity_self.x) / (state as CarryState).move.carry_speed
		_loop(fighter, &"carry" if pace < 0.1 else &"carry_walk", 1.0 if pace < 0.1 else clampf(pace, 0.4, 1.2))
	elif state is GrabHoldState:
		_loop(fighter, &"hold")
	elif state is GrabbedState:
		_loop(fighter, &"held")
	elif state is WalkState:
		_loop(fighter, &"walk", WALK_PACE * clampf(absf(fighter.velocity_self.x) / fighter.stats.walk_speed, 0.35, 1.2))
	elif state is DashState or state is RunState:
		_loop(fighter, &"run", RUN_PACE * clampf(absf(fighter.velocity_self.x) / fighter.stats.run_speed, 0.6, 1.2))
	elif state is RunBrakeState:
		_place(&"brake", state.frame, BLEND, entered)
	elif state is JumpSquatState:
		_place(&"jumpsquat", state.frame, 0.02, entered)
	elif state is LandingState:
		# Longer lag stretches the clip; a quick landing keeps recovering in idle.
		var lag := (state as LandingState).duration
		_place(&"land", state.frame * minf(_frames(&"land") / maxf(lag, 1.0), 1.0), 0.03, entered)
	elif state is CrouchState:
		_loop(fighter, &"crouch")
	elif state is ShieldState:
		_loop(fighter, &"shield", 1.0, 0.05)
	elif state is DodgeState:
		_pose_dodge(state as DodgeState, entered)
	elif state is AirDodgeState:
		_place(&"air_dodge", state.frame * _frames(&"air_dodge") / fighter.stats.air_dodge_frames, ATTACK_BLEND, entered)
	elif state is LedgeHangState:
		_loop(fighter, &"ledge_hang", 1.0, 0.04)
	elif state is LedgeActionState:
		var left := state.frames_until_actionable()
		_place(&"ledge_climb", state.frame * _frames(&"ledge_climb") / maxf(state.frame + left, 1.0), ATTACK_BLEND, entered)
	elif state is ShieldBreakState:
		_loop(fighter, &"dizzy")
	elif state is KnockdownState:
		_place(&"ko", state.frame + 6.0, 0.05, entered)
	elif state is GrabReleaseState:
		_place(&"hurt1", state.frame, 0.03, entered)
	elif state is HitstunState and not fighter.is_tumbling():
		_place(_hurt_clip, _hurt_frame(state as HitstunState), 0.0, entered)
	elif fighter.is_tumbling():
		_loop(fighter, &"tumble", 1.0, 0.03)
	elif state is AirState:
		if (state as AirState).helpless:
			_loop(fighter, &"helpless", 1.0, FALL_BLEND)
		elif not _jump_clip.is_empty():
			_place(_jump_clip, fighter.frame_count - _jump_frame, 0.03, _jump_frame == fighter.frame_count)
		else:
			_loop(fighter, &"fall", 1.0, FALL_BLEND)
	elif not _finish_recovery(fighter):
		_loop(fighter, &"idle", 1.0, 0.14)

	# Tumbling spins about the middle of the body, not the feet. So does an aimed
	# dash: its clip flies forward, and the body turns to where the stick pointed.
	var spin := _tumble_angle(fighter)
	var attack := state as AttackState
	var aim := attack.aimed() if attack else Vector2.ZERO
	if aim != Vector2.ZERO:
		_yaw = _yaw_toward(fighter.facing if is_zero_approx(aim.x) else signi(roundi(signf(aim.x))))
		spin = atan2(aim.y, absf(aim.x))
	var middle := Vector3(0.0, Units.to_meters(fighter.stats.height) * 0.5, 0.0)
	_pivot.rotation = Vector3(0.0, _yaw, spin)
	_pivot.position = middle - _pivot.basis * middle + _hitlag_shake(fighter)
	_pivot.visible = true
	for visual in _visuals:
		if visual.sync(fighter, attack, _yaw):
			_pivot.visible = false
	for bone in bones_facing_camera:
		_face_camera(bone)


## Turns [param bone]'s front (+Z) to the camera. Its top keeps pointing where the clip has it on the screen.
func _face_camera(bone: StringName) -> void:
	var index := _skeleton.find_bone(bone)
	var parent := _skeleton.global_basis * _skeleton.get_bone_global_pose(_skeleton.get_bone_parent(index)).basis
	var top := (_skeleton.global_basis * _skeleton.get_bone_global_pose(index).basis).y.normalized()
	# Pointing at the camera, it has no direction on the screen: lean on straight up.
	var up := Vector3(top.x, top.y + 0.3 * absf(top.z), 0.0).normalized()
	_skeleton.set_bone_pose_rotation(index, (parent.inverse() * Basis(up.cross(Vector3.BACK), up, Vector3.BACK)).get_rotation_quaternion())


func _pose_dodge(dodge: DodgeState, entered: bool) -> void:
	var length := float(dodge.frame + dodge.frames_until_actionable())
	var progress := dodge.frame / maxf(length, 1.0)
	match dodge.state_name():
		&"SpotDodge", &"Tech":
			_place(&"spot_dodge", progress * _frames(&"spot_dodge"), 0.03, entered)
		&"Getup":
			_place(&"getup", progress * _frames(&"getup"), BLEND, entered)
		_:
			var backward := dodge.moves_backward()
			_place(&"roll", (1.0 - progress if backward else progress) * _frames(&"roll"), 0.03, entered)


## The recoil at full speed, then the recovery stretched over the stun left.
func _hurt_frame(stun: HitstunState) -> float:
	if stun.frame <= RECOIL_FRAMES or stun.duration <= RECOIL_FRAMES:
		return stun.frame
	var recovery := (stun.frame - RECOIL_FRAMES) / (stun.duration - RECOIL_FRAMES)
	return lerpf(RECOIL_FRAMES, _frames(_hurt_clip), clampf(recovery, 0.0, 1.0))


## Double jumps don't change the state, so watch the jump count too.
func _track_jump(fighter: Fighter, entered: bool) -> void:
	var rising := fighter.state is AirState and not fighter.grounded and fighter.velocity_self.y > FALL_SPEED
	if not rising:
		_jump_clip = &""
	elif fighter.jumps_used > maxi(_jumps_used, 1):
		_jump_clip = &"air_jump"
		_jump_frame = fighter.frame_count
	elif entered:
		_jump_clip = &"jump"
		_jump_frame = fighter.frame_count
	_jumps_used = fighter.jumps_used


## Lets a landing or a stop play out while standing. Returns false when there's none.
func _finish_recovery(fighter: Fighter) -> bool:
	var clip := _player.assigned_animation
	if clip != &"land" and clip != &"brake" or not fighter.state is IdleState:
		return false
	var at := _player.current_animation_position / FRAME + 1.0
	if at >= _frames(clip):
		return false
	_place(clip, at, 0.0, false)
	return true


## Shows [param frame] of a one-shot clip, fading in when it starts.
func _place(clip: StringName, frame: float, blend: float, restart: bool) -> void:
	if restart and _player.assigned_animation == clip:
		_player.stop(true)
	if restart or _player.assigned_animation != clip:
		_player.play(clip, blend)
	# Just short of the end, where the player would stop.
	var at := clampf(frame * FRAME, 0.0, _player.get_animation(clip).length - 0.0005)
	var step := at - _player.current_animation_position
	if step < 0.0 or step > FRAME * 3.0:
		_player.seek(at)
		step = 0.0
	_player.advance(step)


func _loop(fighter: Fighter, clip: StringName, speed: float = 1.0, blend: float = BLEND) -> void:
	if _player.assigned_animation != clip or not _player.is_playing():
		_player.play(clip, blend)
	_player.advance(FRAME * speed if fighter.hitlag_frames == 0 else 0.0)


func _tumble_angle(fighter: Fighter) -> float:
	if fighter.is_tumbling() and not fighter.grounded:
		if fighter.hitlag_frames == 0:
			_spin += TUMBLE_RATE
	else:
		_spin = 0.0
	return _spin


## Length of a clip in frames.
func _frames(clip: StringName) -> float:
	return roundf(_player.get_animation(clip).length / FRAME)
