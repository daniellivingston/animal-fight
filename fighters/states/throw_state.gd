class_name ThrowState
extends HoldingState
## Throwing the held fighter. The throw's hitbox gives the release frame
## ([member HitboxData.start_frame]), damage and launch; its shape is unused,
## since a throw can't miss. The thrower is invincible until the release, and
## the victim can't escape anymore.

var slot: StringName
var move: MoveData


func _init(p_fighter: Fighter, p_victim: Fighter, p_slot: StringName, p_move: MoveData) -> void:
	super(p_fighter, p_victim)
	slot = p_slot
	move = p_move


func state_name() -> StringName:
	return StringName(move.display_name) if not move.display_name.is_empty() else slot


func update() -> void:
	fighter.apply_traction()
	if frame == release_frame():
		_pending_hit = move.hitboxes[0]
	if frame > move.total_frames:
		fighter.to_neutral()


func release_frame() -> int:
	return move.hitboxes[0].start_frame


## Back throws swing the victim overhead, so it leaves from behind the thrower.
func victim_offset() -> Vector2:
	var offset := super()
	if not move.hitboxes[0].reverse:
		return offset
	var angle := PI * clampf(float(frame) / release_frame(), 0.0, 1.0)
	return Vector2(offset.x * cos(angle), fighter.stats.height * 0.8 * sin(angle))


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
	return move.hitboxes[0]
