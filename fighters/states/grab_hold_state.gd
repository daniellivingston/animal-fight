class_name GrabHoldState
extends HoldingState
## Holding a grabbed fighter: attack or grab pummels, a direction throws. The
## hold lasts until the victim escapes (see [GrabbedState]).

## Frames spent pulling the victim in before the holder can act.
var _pull_frames := 0


## [param just_grabbed]: the grab connected now, rather than a pummel ending.
func _init(p_fighter: Fighter, p_victim: Fighter, just_grabbed: bool = false) -> void:
	super(p_fighter, p_victim)
	if just_grabbed:
		_pull_frames = SmashFormulas.GRAB_PULL_FRAMES
		_stale_direction = _direction(p_fighter.input.current)


func state_name() -> StringName:
	return &"GrabHold"


func update() -> void:
	var f := fighter
	f.apply_traction()
	_track_throw_input()
	if frame <= _pull_frames:
		return
	if _throw_direction != Vector2i.ZERO:
		var slot := _throw_slot(_throw_direction)
		_throw_direction = Vector2i.ZERO
		var throw_move := f.moveset.get_move(slot)
		if throw_move:
			f.input.clear_buffer()
			hand_over(ThrowState.new(f, victim, slot, throw_move))
			return
	var pressed := f.input.buffered(InputTracker.Btn.GRAB) \
			or f.input.buffered(InputTracker.Btn.ATTACK) and not f.input.attack_from_cstick
	if pressed and f.moveset.pummel:
		f.input.consume(InputTracker.Btn.GRAB)
		f.input.consume(InputTracker.Btn.ATTACK)
		hand_over(PummelState.new(f, victim, f.moveset.pummel))


func place_victim() -> void:
	if not victim:
		return
	var from := victim.global_position
	super()
	if frame < _pull_frames:
		victim.global_position = from.lerp(victim.global_position, 1.0 / (_pull_frames - frame + 1))


func frames_until_actionable() -> int:
	return maxi(_pull_frames - frame, 0) + fighter.hitlag_frames


func _throw_slot(direction: Vector2i) -> StringName:
	if direction.x != 0:
		return Moveset.FORWARD_THROW if direction.x == fighter.facing else Moveset.BACK_THROW
	return Moveset.UP_THROW if direction.y > 0 else Moveset.DOWN_THROW


func save_fields() -> Array:
	return super() + [_pull_frames]


func load_fields(fields: Array, fighters: Array[Fighter]) -> void:
	super(fields, fighters)
	_pull_frames = fields[4]
