class_name ThrowState
extends HoldingState
## Throwing the held fighter. The throw's last hitbox gives the release frame
## ([member HitboxData.start_frame]), damage and launch; those before it hurt
## without letting go. Their shapes are unused, since a throw can't miss. The
## thrower is invincible until the release, and the victim can't escape anymore.

var slot: StringName
var move: MoveData


func _init(p_fighter: Fighter, p_victim: Fighter, p_slot: StringName, p_move: MoveData) -> void:
	super(p_fighter, p_victim)
	slot = p_slot
	move = p_move


func state_name() -> StringName:
	return StringName(move.display_name) if not move.display_name.is_empty() else slot


func update() -> void:
	var f := fighter
	if move.is_in_motion(frame):
		# Off with it.
		f.velocity_self = move.launch_velocity(f.facing, Vector2.ZERO)
	elif f.grounded:
		f.apply_traction()
	else:
		f.velocity_self.x = move_toward(f.velocity_self.x, 0.0, f.stats.air_friction)
		f.velocity_self.y = maxf(f.velocity_self.y - f.stats.gravity, -SmashFormulas.THROW_SINK_SPEED)
	_pending_hit = _hit()
	if frame > move.total_frames:
		fighter.to_neutral()


## Some throws take off with whoever they hold.
func on_left_ground() -> void:
	if not move.is_in_motion(frame):
		super()


func release_frame() -> int:
	return move.release().start_frame


## A special's catch pulls the victim in during the first frames, like a grab.
func pull_frames() -> int:
	return SmashFormulas.GRAB_PULL_FRAMES if slot == Moveset.SPECIAL_THROW else 0


## Back throws swing the victim overhead, so it leaves from behind the thrower.
func victim_offset() -> Vector2:
	var offset := super()
	if not move.release().reverse or not move.held_path.is_empty():
		return offset
	var angle := PI * clampf(float(frame) / release_frame(), 0.0, 1.0)
	return Vector2(offset.x * cos(angle), fighter.stats.height * 0.8 * sin(angle))


func held_pose() -> PackedFloat32Array:
	return move.held_at(frame) if not move.held_path.is_empty() else super()


func is_intangible() -> bool:
	return victim != null


func frames_until_actionable() -> int:
	return maxi(move.total_frames - frame, 0) + fighter.hitlag_frames


func intangible_frames_left() -> int:
	return maxi(release_frame() - frame, 0) if victim else 0


func save_fields() -> Array:
	return super() + [slot]


func load_fields(fields: Array, fighters: Array[Fighter]) -> void:
	slot = fields[4]
	move = fighter.moveset.get_move(slot)
	super(fields, fighters)


func _hit() -> HitboxData:
	return move.throw_hit(frame)
