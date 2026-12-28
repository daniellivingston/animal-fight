class_name PummelState
extends HoldingState
## A pummel: a quick hit on the held fighter. It deals damage and hitlag but no
## knockback, and doesn't stop the victim from escaping.

var move: MoveData


func _init(p_fighter: Fighter, p_victim: Fighter, p_move: MoveData) -> void:
	super(p_fighter, p_victim)
	move = p_move
	if move.hitboxes[0].start_frame <= 1:
		_pending_hit = move.hitboxes[0]


func state_name() -> StringName:
	return &"Pummel"


func update() -> void:
	fighter.apply_traction()
	_track_throw_input()
	if frame == move.hitboxes[0].start_frame:
		_pending_hit = move.hitboxes[0]
	if frame > move.total_frames:
		hand_over(GrabHoldState.new(fighter, victim))
		fighter.state.update()


func frames_until_actionable() -> int:
	return maxi(move.total_frames - frame, 0) + fighter.hitlag_frames


func _hit() -> HitboxData:
	return move.hitboxes[0]
