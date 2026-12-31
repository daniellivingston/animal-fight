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
## How animals fly when they're launched. One of these is picked per flight.
enum Flight { CARTWHEEL, HELICOPTER, SOMERSAULT, RUNNING }
## Launched harder than this share of the hardest hit, nobody runs in the air anymore.
const _RUN_AWAY := 0.62
## Standing still for this long gets boring, and then again after as many frames.
const FIDGET_AFTER := 420
const _FIDGET_EVERY := 640
## Frames from a victory until the winner shows off.
const CHEER_AFTER := 12
## Clips every model has, besides one per move slot.
const STATE_CLIPS: Array[StringName] = [
	&"idle", &"walk", &"run", &"brake", &"jumpsquat", &"jump", &"air_jump", &"fall", &"helpless", &"land",
	&"crouch", &"shield", &"roll", &"spot_dodge", &"air_dodge", &"hurt1", &"hurt2", &"tumble", &"ko", &"getup",
	&"dizzy", &"ledge_hang", &"ledge_climb", &"hold", &"held", &"fidget", &"flourish", &"dance",
]
const _LOOPS: Array[StringName] = [
	&"idle", &"walk", &"run", &"fall", &"helpless", &"crouch", &"shield", &"tumble", &"dizzy", &"ledge_hang",
	&"hold", &"held", &"dance",
]

## Only for fighters whose special walks off with others (see [CarryState]).
const _CARRY_LOOPS: Array[StringName] = [&"carry", &"carry_walk"]
const _WAIT := "_charge"
## How much of a faded fighter is left to see, and how fast it goes, per frame.
const FADED := 0.18
const FADE_RATE := 0.08
const _OUTLINE := preload("res://fighters/fighter_outline.tres")

## The baked paint. Set here because the .glb carries only the mesh and its clips.
@export var material: Material
## Bones that always show the camera their front, like the numerals of a fighter
## who wants to be read from both sides. They keep the lean the clip gives them.
@export var bones_facing_camera: Array[StringName] = []
## Where the eyes are, and the fur around them (see [FighterEyes]).
@export var eyes: PackedFloat32Array = []
@export var lids: PackedColorArray = []

var _player: AnimationPlayer
var _state_script: Script
var _state_entered := -1
var _hurt_clip := &"hurt1"
var _jumps_used := 0
## Clip and [member Fighter.frame_count] of the latest jump, while rising from it.
var _jump_clip := &""
var _jump_frame := 0
var _visuals: Array[MoveVisual] = []
## The loops for moves that wait, by slot.
var _waits: Dictionary[StringName, StringName] = {}
var _skeleton: Skeleton3D
var _presence := 1.0
var _outlined_material: Material
var _ghost: StandardMaterial3D
var _face: FighterEyes
var _head := -1
## Middle between the eyes, from the joint of the head.
var _eye_level := Vector3(0.0, 0.2, 0.0)
var _flight := Flight.CARTWHEEL
var _flying := false


func _ready() -> void:
	super()
	_meshes = _meshes.filter(func(mesh: MeshInstance3D) -> bool: return _pivot.is_ancestor_of(mesh))
	for child in get_children():
		if child is MoveVisual:
			_visuals.append(child as MoveVisual)
	_skeleton = _pivot.find_children("*", "Skeleton3D", true, false).front() as Skeleton3D
	_outlined_material = material
	var paint := material as StandardMaterial3D
	if paint and paint.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED and not paint.next_pass:
		_outlined_material = paint.duplicate() as Material
		_outlined_material.next_pass = _OUTLINE
	for mesh in _meshes:
		mesh.material_override = _outlined_material
		# Clips reach far beyond the pose the mesh's bounds were measured in.
		mesh.extra_cull_margin = 4.0
	_player = _pivot.find_children("*", "AnimationPlayer", true, false).front() as AnimationPlayer
	assert(_player, "KeyframedFighterModel needs an AnimationPlayer in its model")
	_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	for clip in _LOOPS + _CARRY_LOOPS:
		if clip in _LOOPS or _player.has_animation(clip):
			_player.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	for clip in _player.get_animation_list():
		if clip.ends_with(_WAIT):
			_player.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
			_waits[StringName(clip.trim_suffix(_WAIT))] = StringName(clip)
	_player.play(&"idle")
	_head = _skeleton.find_bone(&"head")
	if not eyes.is_empty() and _head >= 0:
		_face = FighterEyes.new(eyes, lids)
		_face.bone_name = &"head"
		_skeleton.add_child(_face)
		_eye_level = Vector3(eyes[0], eyes[1], 0.0)


func head_position() -> Vector3:
	if _head < 0:
		return super()
	return _skeleton.global_transform * (_skeleton.get_bone_global_pose(_head) * _eye_level)


## Where [param offset] from the joint of [param bone] is in the world, in the current pose.
func bone_point(bone: StringName, offset := Vector3.ZERO) -> Vector3:
	return _skeleton.global_transform * (_skeleton.get_bone_global_pose(_skeleton.find_bone(bone)) * offset)


## Acts without a fight: shows [param frame] of [param clip], turned by [param yaw]
## from facing right. Once per picture. A new clip fades in over [param blend] seconds.
func perform(clip: StringName, frame: float, lids_closed := 0.0, yaw := 0.0, blend := 0.0) -> void:
	if not _player.has_animation(clip):
		clip = &"idle"
	for visual in _visuals:
		visual.visible = false
	var fresh := _player.assigned_animation != clip
	if _player.get_animation(clip).loop_mode == Animation.LOOP_LINEAR:
		frame = fposmod(frame, _frames(clip))
	_place(clip, frame, blend, fresh)
	_pivot.transform = Transform3D(Basis(Vector3.UP, yaw), Vector3.ZERO)
	for bone in bones_facing_camera:
		_face_camera(bone)
	if _face:
		_face.close(lids_closed)


## Length of [param clip] in frames, or 0 if there's none.
func length_of(clip: StringName) -> float:
	return _frames(clip) if _player.has_animation(clip) else 0.0


## Turns the head to look [param forward] with its crown [param up], both in the
## space of this node. After [method perform].
func look_along(forward: Vector3, up: Vector3) -> void:
	var index := _skeleton.find_bone(&"head")
	var here := global_basis.orthonormalized().inverse() * _skeleton.global_basis.orthonormalized()
	var parent := here * _skeleton.get_bone_global_pose(_skeleton.get_bone_parent(index)).basis.orthonormalized()
	# At rest it looks along x.
	var wanted := Basis(forward, up, forward.cross(up)) * here * _skeleton.get_bone_global_rest(index).basis.orthonormalized()
	_skeleton.set_bone_pose_rotation(index, (parent.inverse() * wanted).get_rotation_quaternion())


## The box around its joints as it stands now, in the space of this node. The last joint
## is in the head: [param to_nose] adds what's in front of it, which is a lot of a crocodile.
func bounds(to_nose := false) -> AABB:
	var here := _skeleton.transform
	var node := _skeleton.get_parent_node_3d()
	while node and node != self:
		here = node.transform * here
		node = node.get_parent_node_3d()
	var box := AABB(here * _skeleton.get_bone_global_pose(0).origin, Vector3.ZERO)
	for i in _skeleton.get_bone_count():
		box = box.expand(here * _skeleton.get_bone_global_pose(i).origin)
	if to_nose and _head >= 0 and not _meshes.is_empty():
		# The mesh was made in the pose of rest, looking along x.
		var rest := _skeleton.get_bone_global_rest(_head)
		var nose := Vector3(_meshes[0].get_aabb().end.x, rest.origin.y, rest.origin.z)
		box = box.expand(here * _skeleton.get_bone_global_pose(_head) * (rest.affine_inverse() * nose))
	return box


## For a double that isn't really there.
func stop_shadows() -> void:
	for mesh in _meshes:
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _pose(fighter: Fighter) -> void:
	var state := fighter.state
	var script := state.get_script() as Script
	var entered := fighter.state_entered != _state_entered or script != _state_script
	_state_script = script
	_state_entered = fighter.state_entered
	if entered and state is HitstunState:
		_hurt_clip = &"hurt2" if _hurt_clip == &"hurt1" else &"hurt1"
	_track_jump(fighter, entered)
	_take_off(fighter)

	if state is AttackState:
		if not _wait(fighter, state as AttackState):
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
		if _flight == Flight.RUNNING and _flying:
			_loop(fighter, &"run", 2.4, 0.03)
		else:
			_loop(fighter, &"tumble", 1.0, 0.03)
	elif state is AirState:
		if (state as AirState).helpless:
			_loop(fighter, &"helpless", 1.0, FALL_BLEND)
		elif not _jump_clip.is_empty():
			_place(_jump_clip, fighter.frame_count - _jump_frame, 0.03, _jump_frame == fighter.frame_count)
		else:
			_loop(fighter, &"fall", 1.0, FALL_BLEND)
	elif not _finish_recovery(fighter) and not _show_off(fighter):
		_loop(fighter, &"idle", 1.0, 0.14)

	# Tumbling spins about the middle of the body, not the feet. So does an aimed
	# dash: its clip flies forward, and the body turns to where the stick pointed.
	var spin := _tumble_angle(fighter) if _flight != Flight.HELICOPTER else 0.0
	var attack := state as AttackState
	var aim := attack.aimed() if attack else Vector2.ZERO
	if aim != Vector2.ZERO:
		_yaw = _yaw_toward(fighter.facing if is_zero_approx(aim.x) else signi(roundi(signf(aim.x))))
		spin = atan2(aim.y, absf(aim.x))
	var middle := Vector3(0.0, Units.to_meters(fighter.stats.height) * 0.5, 0.0)
	# Setting the rotation alone would keep the last frame's stretch.
	_pivot.basis = Basis.from_euler(Vector3(0.0, _yaw, spin))
	if _flying and _flight == Flight.HELICOPTER:
		# Lies in the air and whirls about its own middle.
		_pivot.basis = Basis(Vector3.RIGHT, 0.5) * Basis(Vector3.UP, _yaw + _tumble_angle(fighter) * 1.25)
	_pivot.position = middle - _pivot.basis * middle
	if state is GrabbedState:
		_lie_in_grip(fighter, (state as GrabbedState).grabber, middle)
	_pivot.visible = true
	_come_out(fighter)
	var stretch := BodySquash.measure(fighter)
	if stretch.z != 0.0:
		_pivot.transform = BodySquash.about(Vector3.ZERO if fighter.grounded else middle, stretch) * _pivot.transform
	_pivot.position += _hitlag_shake(fighter)
	if _face:
		_face.close(_lids_closed(fighter))
	for visual in _visuals:
		if visual.sync(fighter, attack, _yaw):
			_pivot.visible = false
	for bone in bones_facing_camera:
		_face_camera(bone)
	_fade(fighter)


## Thins out while it can hardly be seen (see [member Fighter.fade_left]).
func _fade(fighter: Fighter) -> void:
	var before := _presence
	_presence = move_toward(_presence, FADED if fighter.fade_left > 0 else 1.0, FADE_RATE)
	if _presence == before:
		return
	if not _ghost:
		_ghost = material.duplicate() as StandardMaterial3D
		_ghost.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
		_ghost.rim_enabled = false
	var gone := (1.0 - _presence) / (1.0 - FADED)
	_ghost.albedo_color = Color(1.0 - 0.7 * gone, 1.0 - 0.65 * gone, 1.0 - 0.4 * gone, _presence)
	for mesh in _meshes:
		mesh.material_override = _outlined_material if _presence == 1.0 else _ghost
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if _presence > 0.5 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## While a move waits for its button to be let go: its own loop, if the model has
## one ([code]<slot>_charge[/code]). Returns whether it does.
func _wait(fighter: Fighter, attack: AttackState) -> bool:
	if not attack.is_charging() or not _waits.has(attack.slot):
		return false
	var pace := 1.0
	if attack.move.charge_speed > 0.0:
		pace = minf(absf(fighter.velocity_self.x) / attack.move.charge_speed, 1.0)
	_loop(fighter, _waits[attack.slot], pace)
	return true


## Held by a special move: placed by the middle, and tipped and rolled the way it has it.
func _lie_in_grip(fighter: Fighter, grabber: Fighter, middle: Vector3) -> void:
	var holding := (grabber.state if grabber else null) as HoldingState
	var pose := holding.held_pose() if holding else PackedFloat32Array()
	if pose.is_empty():
		return
	var side := grabber.facing
	var tilt := deg_to_rad(pose[3])
	if tilt != 0.0:
		_yaw = _yaw_toward(side)
		if fighter.stats.body_length > 0.0:
			tilt = 0.0
	_pivot.basis = Basis(Vector3.RIGHT, deg_to_rad(pose[4])) * Basis(Vector3.BACK, tilt * side) * Basis(Vector3.UP, _yaw)
	var held := grabber.global_position + Units.to_meters(1.0) * Vector3(pose[0] * side, pose[1], pose[2])
	var drawn_in := clampf(float(holding.frame + 1) / maxi(holding.pull_frames(), 1), 0.0, 1.0)
	_pivot.position = middle + (held - fighter.global_position - middle) * drawn_in - _pivot.basis * middle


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


## Shows [param frame] of a one-shot clip, fading in when it starts. It never runs
## by itself, so it keeps still while the next clip fades in over it.
func _place(clip: StringName, frame: float, blend: float, restart: bool) -> void:
	if restart and _player.assigned_animation == clip:
		_player.stop(true)
	if restart or _player.assigned_animation != clip:
		_player.play(clip, blend, 0.0)
	# Just short of the end, where the player would stop.
	var at := clampf(frame * FRAME, 0.0, _player.get_animation(clip).length - 0.0005)
	var step := at - _player.current_animation_position
	_player.seek(at)
	_player.advance(step if step >= 0.0 and step <= FRAME * 3.0 else 0.0)


func _loop(fighter: Fighter, clip: StringName, speed: float = 1.0, blend: float = BLEND) -> void:
	if _player.assigned_animation != clip or not _player.is_playing():
		_player.play(clip, blend)
	_player.advance(FRAME * speed if fighter.hitlag_frames == 0 else 0.0)


## Chooses how to fly when a flight begins.
func _take_off(fighter: Fighter) -> void:
	var flying := fighter.is_tumbling() and not fighter.grounded
	if flying and not _flying:
		_spin = 0.0
		_flight = (fighter.state_entered % Flight.size()) as Flight
		if _flight == Flight.RUNNING and BodySquash.force(fighter.last_hit) > _RUN_AWAY:
			_flight = Flight.CARTWHEEL
	_flying = flying


## The faster it flies, the faster it turns.
func _tumble_angle(fighter: Fighter) -> float:
	if not _flying:
		_spin = 0.0
	elif fighter.hitlag_frames == 0:
		var speed := fighter.velocity_self + fighter.velocity_knockback
		var rate := TUMBLE_RATE * clampf(0.55 + speed.length() * 0.16, 0.6, 1.7)
		# Heels over head, away from the hit. Somersaults go the other way round.
		var way := -signf(speed.x) if absf(speed.x) > 0.3 else 1.0
		if _flight == Flight.RUNNING:
			return -way * 0.25 * signf(cos(_yaw))
		_spin += rate * (-way if _flight == Flight.SOMERSAULT else way)
	# Turned round, a body spins the other way on the screen.
	return _spin * signf(cos(_yaw)) if _flight != Flight.HELICOPTER else _spin


## Out of the crate with a hop, stretched like a cork from a bottle (see [Delivery]).
func _come_out(fighter: Fighter) -> void:
	var out := Delivery.out_for(fighter)
	if out > 200:
		return
	if out < 0:
		_pivot.visible = false
		return
	var tall := Units.to_meters(fighter.stats.height)
	var hop := 0.0
	if fighter.state is RespawnState:
		hop = Delivery.height(fighter)
		if fighter.stats.body_length > 0.0:
			# The long ones sit up in their crate.
			var ahead := 0.26 * Units.to_meters(fighter.stats.body_length) * fighter.facing
			_pivot.transform = Transform3D(Basis(Vector3.BACK, 0.62 * fighter.facing), Vector3(ahead, 0.0, 0.0)) * _pivot.transform
	var t := out / 16.0
	hop += tall * 0.55 * 4.0 * t * (1.0 - t) if t < 1.0 else 0.0
	_pivot.position.y += hop
	var pop := 0.55 * exp(-out / 7.0) * cos(out * 0.55)
	_pivot.transform = BodySquash.about(Vector3(0.0, hop, 0.0), Vector3(0.0, 1.0, pop)) * _pivot.transform


## What there's time for while nothing happens: a bow on arrival, a victory lap
## on the spot, and something to pass the time. Returns whether it does any of it.
func _show_off(fighter: Fighter) -> bool:
	if not fighter.state is IdleState and not fighter.state is RespawnState:
		return false
	var clip := &"flourish"
	var at := -1.0
	if fighter.cheering >= 0:
		at = fmod(maxf(fighter.cheering - CHEER_AFTER, 0.0), _frames(clip) + 26.0)
	elif fighter.arriving >= 0 or fighter.state is RespawnState:
		at = Delivery.out_for(fighter) - 6.0
	elif fighter.state is IdleState and fighter.state.frame >= FIDGET_AFTER:
		clip = &"fidget"
		at = (fighter.state.frame - FIDGET_AFTER) % _FIDGET_EVERY
	if at < 0.0 or at >= _frames(clip):
		return false
	_place(clip, at, 0.12, at < 1.0)
	return true


## How far its eyes are closed: it winces, blinks, and can hardly stay awake when it's dizzy.
func _lids_closed(fighter: Fighter) -> float:
	var state := fighter.state
	if state is HitstunState:
		return 1.0 if fighter.hitlag_frames > 0 or state.frame < 14 else 0.0
	if state is KnockdownState or state is GrabReleaseState or state.state_name() == &"ShieldStun":
		return 1.0
	if state is ShieldBreakState and fighter.grounded:
		return 0.6 + 0.4 * sin(state.frame * 0.09)
	if state is GrabbedState:
		return 1.0 if fighter.hitlag_frames > 0 else 0.0
	if state is IdleState or state is CrouchState or state is RespawnState:
		return 1.0 if blinks(fighter.frame_count + fighter.player_slot * 71) else 0.0
	return 0.0


## Whether an animal at ease has its eyes closed on this frame. Now and then it blinks twice.
static func blinks(frame: int) -> bool:
	var at := frame % 460
	return at < 7 or at >= 170 and at < 177 or at >= 186 and at < 192 or at >= 330 and at < 338


## Length of a clip in frames.
func _frames(clip: StringName) -> float:
	return roundf(_player.get_animation(clip).length / FRAME)
