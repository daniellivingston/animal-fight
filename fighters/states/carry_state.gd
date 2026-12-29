class_name CarryState
extends HoldingState
## Walking off with whoever a special caught (see [member MoveData.carry_speed]):
## the stick walks and turns, any attack button throws. The victim gets away by
## mashing, as from a grab, and the carrier stops at edges.

## The special throw this ends in.
var move: MoveData


func _init(p_fighter: Fighter, p_victim: Fighter) -> void:
	super(p_fighter, p_victim)
	move = p_fighter.moveset.special_throw


func state_name() -> StringName:
	return &"Carry"


func enter() -> void:
	# The press that caught doesn't throw.
	fighter.input.clear_buffer()


func update() -> void:
	var f := fighter
	if frame > SmashFormulas.GRAB_PULL_FRAMES:
		for button: InputTracker.Btn in [InputTracker.Btn.ATTACK, InputTracker.Btn.SPECIAL, InputTracker.Btn.GRAB]:
			if f.input.buffered(button):
				f.input.clear_buffer()
				hand_over(ThrowState.new(f, victim, Moveset.SPECIAL_THROW, move))
				return
	if not f.grounded:
		f.apply_gravity()
		f.apply_air_drift()
		return
	var x := f.input.current.stick.x
	if absf(x) < InputTracker.STICK_DEADZONE:
		f.apply_traction()
		return
	f.facing = 1 if x > 0.0 else -1
	f.approach_ground_speed(x * move.carry_speed, f.stats.walk_acceleration)


## Coming down with somebody under the arm is no landing.
func on_landed() -> void:
	pass


func victim_offset() -> Vector2:
	var at := move.held_at(1)
	return Vector2(at.x * fighter.facing, at.y)


func pull_frames() -> int:
	return SmashFormulas.GRAB_PULL_FRAMES


func frames_until_actionable() -> int:
	return maxi(SmashFormulas.GRAB_PULL_FRAMES - frame, 0) + fighter.hitlag_frames
