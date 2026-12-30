class_name HoldingState
extends FighterState
## Base for the states of a fighter that has grabbed another: holding
## ([GrabHoldState]), pummeling ([PummelState]) and throwing ([ThrowState]).
##
## The victim is in [GrabbedState] and is carried along by [method place_victim].
## Leaving these states in any way other than [method hand_over] or
## [method let_go] (being hit, KO'd, reset) drops the victim, so neither fighter
## can end up holding nobody or being held by nobody.

var victim: Fighter

## Hit to apply this frame, for [HitResolver] (see [method take_hit]).
var _pending_hit: HitboxData
# A throw needs a direction pressed after the grab connected: the stick still
# held from a dash grab doesn't throw.
var _stale_direction := Vector2i.ZERO
var _throw_direction := Vector2i.ZERO


func _init(p_fighter: Fighter, p_victim: Fighter) -> void:
	super(p_fighter)
	victim = p_victim


func exit() -> void:
	if victim:
		var dropped := let_go()
		dropped.change_state(GrabReleaseState.new(dropped, fighter))


## The victim escaped: both fighters are pushed apart.
func release() -> void:
	fighter.change_state(GrabReleaseState.new(fighter, victim))


## Moves to another holding state with the same victim.
func hand_over(next: HoldingState) -> void:
	next._stale_direction = _stale_direction
	next._throw_direction = _throw_direction
	victim = null
	fighter.change_state(next)


## Ends the hold on both sides without choosing the victim's next state.
## Returns the victim, which is still in [GrabbedState] until its caller moves it on.
func let_go() -> Fighter:
	var held := victim
	victim = null
	var grabbed := held.state as GrabbedState
	if grabbed:
		grabbed.grabber = null
	held.grab_immune_frames = SmashFormulas.GRAB_IMMUNITY_FRAMES
	return held


## The pummel or throw that lands on this frame, once, or null.
func take_hit() -> HitboxData:
	var hit := _pending_hit
	_pending_hit = null
	return hit


## Where the victim's feet are held, relative to the holder's, in units.
func victim_offset() -> Vector2:
	var pose := held_pose()
	if not pose.is_empty():
		# By its middle, but not through the floor.
		var feet := pose[1] - victim.stats.height * 0.5
		return Vector2(pose[0] * fighter.facing, maxf(feet, 0.0) if fighter.grounded else feet)
	return Vector2((fighter.stats.half_width() + victim.stats.half_width()) * fighter.facing, 0.0)


## How a special hold has the victim: x, y, z, tilt and roll (see [method MoveData.held_at]), or empty.
func held_pose() -> PackedFloat32Array:
	return PackedFloat32Array()


## Carries the victim along. Called by the fighter after it moves.
func place_victim() -> void:
	if not victim:
		return
	var from := victim.global_position
	var offset := victim_offset()
	victim.global_position = fighter.global_position + Vector3(offset.x, offset.y, 0.0) / Units.PER_METER
	if frame < pull_frames():
		victim.global_position = from.lerp(victim.global_position, 1.0 / (pull_frames() - frame + 1))


## Frames in which the victim is drawn in from where it was caught.
func pull_frames() -> int:
	return 0


func stops_at_edges() -> bool:
	return true


## Remembers the last throw direction pressed since the grab connected, so a
## direction tapped during the pull or a pummel still throws.
func _track_throw_input() -> void:
	var direction := _direction(fighter.input.current)
	if direction != _stale_direction:
		_stale_direction = direction
		if direction != Vector2i.ZERO:
			_throw_direction = direction


func save_fields() -> Array:
	return [victim.player_slot if victim else 0, _pending_hit != null, _stale_direction, _throw_direction]


func load_fields(fields: Array, fighters: Array[Fighter]) -> void:
	victim = Fighter.in_slot(fighters, fields[0])
	_pending_hit = _hit() if fields[1] else null
	_stale_direction = fields[2]
	_throw_direction = fields[3]


## The hitbox this state applies to the victim, or null if it doesn't hit.
func _hit() -> HitboxData:
	return null


static func _direction(input: InputFrame) -> Vector2i:
	var stick := input.cstick if input.cstick.length() >= InputTracker.PRESS_THRESHOLD else input.stick
	if stick.length() < InputTracker.PRESS_THRESHOLD:
		return Vector2i.ZERO
	if absf(stick.x) >= absf(stick.y):
		return Vector2i(int(signf(stick.x)), 0)
	return Vector2i(0, int(signf(stick.y)))
