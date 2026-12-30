class_name Delivery
## How animals arrive: in a crate. For a fight it drops out of the sky onto the
## stage and rattles until its lid flies off; after a knockout it comes down on
## balloons, and the animal stands in it until it jumps. This is the timetable
## that the model and the effects share. Visual only: in the simulation the
## fighter has been standing there all along.

## Frames of the countdown: the crate falls, lies there, rattles, and is open.
const FALL := 22
const RATTLE := Vector2i(32, 54)
const OPEN := 58
## Player 2's comes a little later.
const _STAGGER := 9
## Frames after a knockout until the balloons have brought the crate down, and it's open.
const DESCENT := 11
const RESPAWN_OPEN := 9
## How high the crates come from, in meters.
const _DROP := 13.0
const _FLOAT := 5.5


## Frames since [param fighter] jumped out of its crate: negative while it's still
## shut in, and a large number when it didn't come in one.
static func out_for(fighter: Fighter) -> int:
	if fighter.state is RespawnState:
		return fighter.state.frame - RESPAWN_OPEN
	if fighter.arriving >= 0:
		return arrival(fighter) - OPEN
	return 10000


## The countdown's frame on the clock of [param fighter]'s own crate.
static func arrival(fighter: Fighter) -> int:
	return fighter.arriving - (fighter.player_slot - 1) * _STAGGER


## How far above its place the crate of [param fighter] is, in meters.
static func height(fighter: Fighter) -> float:
	if fighter.state is RespawnState:
		var t := clampf(float(fighter.state.frame) / DESCENT, 0.0, 1.0)
		var bob := 0.07 * sin(fighter.state.frame * 0.07)
		return _FLOAT * pow(1.0 - t, 2.0) + bob * t
	var frame := arrival(fighter)
	if frame < FALL:
		return _DROP * (1.0 - pow(maxf(float(frame), 0.0) / FALL, 2.0))
	# One little bounce.
	var after := float(frame - FALL) / 8.0
	return 0.35 * 4.0 * after * (1.0 - after) if after < 1.0 else 0.0


## How the crate leans, in radians: swinging from its balloons, or rattling.
static func lean(fighter: Fighter) -> float:
	if fighter.state is RespawnState:
		return 0.05 * sin(fighter.state.frame * 0.09)
	var frame := arrival(fighter)
	if frame < FALL:
		return 0.12 * sin(frame * 0.35)
	if frame >= RATTLE.x and frame < RATTLE.y:
		# Twice, harder the second time.
		var t := float(frame - RATTLE.x) / (RATTLE.y - RATTLE.x)
		return 0.13 * (0.5 + t) * sin(frame * 1.5) * absf(sin(t * TAU))
	return 0.0
