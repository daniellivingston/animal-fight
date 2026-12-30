class_name MoveData
extends Resource
## An attack: its duration, hitboxes, landing lag, charge window and any motion
## it applies to the fighter. Grabs use grab boxes ([member HitboxData.grab]);
## pummels and throws use one hitbox, whose first active frame is when it hits
## or releases. Frame numbers follow ultimateframedata.com
## conventions (frame 1 is the frame the move starts).

const _HELD_VALUES := 6

@export var display_name := ""
## Frames the move lasts. The fighter can act again on frame [code]total_frames + 1[/code].
@export var total_frames := 30
@export var hitboxes: Array[HitboxData] = []
## The move is meant to miss opponents standing on the ground next to the
## fighter. The move-reach test fails any other grounded move that misses one.
@export var anti_air_only := false
## What the move sends flying.
@export var projectiles: Array[ProjectileData] = []
## Landing doesn't end the move: it carries on standing.
@export var continues_on_landing := false
## How much bigger the fighter's hurtbox is from [member grown_from] to [member grown_to].
@export var grown := 1.0
@export var grown_from := 0
@export var grown_to := 0
## How flat the fighter lies from [member low_from] to [member low_to]: the hurtbox's
## share of its standing height. High attacks go over it.
@export var low := 1.0
@export var low_from := 0
@export var low_to := 0
## Nothing touches the fighter on these frames (0 = none).
@export var intangible_from := 0
@export var intangible_to := 0
## The stretches of a move that goes on only while its button is pressed again. Empty: all in one go.
@export var parts: Array[MovePart] = []
## From [member boost_frame] on, the fighter's next hit is this much harder,
## whenever it lands (see [member Fighter.boost]).
@export var boost := 1.0
@export var boost_frame := 0
## A hit (not on a shield) ends the move there and then: the fighter can act at once.
@export var act_on_hit := false

@export_group("Condition")
## The move hurts its owner by this much on [member condition_frame], where the rest here starts, too.
@export var self_damage := 0.0
@export var condition_frame := 0
## Frames for which the fighter can hardly be seen: until its next hit lands or it
## is hit. A [member boost] of the same move is gone by then, too.
@export var fade := 0
## Frames for which it is beside itself: this much faster and hitting this much harder.
@export var rage := 0
@export var rage_speed := 1.0
@export var rage_power := 1.0
## Damage taken from [member weak_from] to [member weak_to], as a multiple.
@export var weak := 1.0
@export var weak_from := 0
@export var weak_to := 0

@export_group("Armor")
## Hits that land on these frames do their damage, but don't launch or
## interrupt (0 = none): this many of them. Grabs still work.
@export var armor_from := 0
@export var armor_to := 0
@export var armor_hits := 1

@export_group("Counter")
## A hit on these frames (0 = none) doesn't launch or interrupt either: the move
## goes on at [member counter_frame], facing whoever it was. Give the move two
## [member parts], the wait and the answer. Grabs still work.
@export var counter_from := 0
@export var counter_to := 0
@export var counter_frame := 0
## Share of that hit's damage it takes.
@export var counter_takes := 1.0
## The answer does at least this share of that hit's damage.
@export var counter_power := 0.0

@export_group("Throw")
## In a throw: where the held fighter is, 6 numbers a key: the frame; x, y and z of
## its middle in units from the thrower's feet, +x forward and +z toward the
## camera; how far it's tipped over backward (only somebody upright: an animal on
## four legs lies well as it is) and rolled about the x axis, in degrees.
## Straight lines in between. Empty: held in front.
@export var held_path := PackedFloat32Array()
## Above 0, in the special throw: the fighter first walks around with whoever it
## caught, this fast at most (units/frame), until it presses a button (see [CarryState]).
@export var carry_speed := 0.0

@export_group("Aerial")
## In the air the move's motion works only once, until the fighter lands, grabs a
## ledge or is hit. Otherwise a lunge would be a way to fly.
@export var one_motion_in_air := false
## Landing lag when landing during the move (aerials, specials).
@export var landing_lag := 0
## Landing before this frame uses a normal landing instead of the landing lag.
@export var autocancel_before := 0
## Landing on or after this frame uses a normal landing (0 = never).
@export var autocancel_after := 0

@export_group("Supply")
## How often the move works before it needs a refill (0 = no limit). Then
## [member Moveset.refill] comes out instead.
@export var supply := 0
## In a refill: the frame on which everything is full again.
@export var refill_frame := 0

@export_group("Charge")
## Frame where holding the button starts a charge (0 = can't charge). The move
## waits there, up to [member charge_max] frames.
@export var charge_frame := 0
@export var charge_max := SmashFormulas.SMASH_CHARGE_MAX_FRAMES
## Damage of a fully charged hit, as a multiple.
@export var charge_power := SmashFormulas.SMASH_CHARGE_FULL
## How fast the stick moves the fighter along the ground meanwhile, in units/frame.
@export var charge_speed := 0.0
## A trap: a circle (x, y, radius) in units from the feet, +x forward. The charge
## ends by itself when somebody touches it.
@export var charge_trigger := Vector3.ZERO
## How much further a full charge makes the move's motions carry, as a multiple.
@export var charge_reach := 1.0
## Stays where it is in the air while charging.
@export var charge_hover := false

@export_group("Loop")
## After [member loop_to] the move goes back to [member loop_from] as long as the
## button is held or tapped, for up to [member charge_max] frames, and those count
## as its charge. After a full round, letting go ends it, and so does hitting something
## at any time: it carries on after [member loop_to].
@export var loop_from := 0
@export var loop_to := 0
## Each round hits again. It ends only after a full one, and hitting doesn't end it.
@export var loop_rehits := false
## Heals 1% every so many frames of the loop (0 = none; see [constant SmashFormulas.HEAL_LIMIT]).
@export var heal_every := 0

@export_group("Motion")
## First and last frame of the move's own motion (0 = none).
@export var motion_start := 0
@export var motion_end := 0
## Velocity during the motion frames in units/frame. +x is the facing direction.
@export var motion_velocity := Vector2.ZERO
## Extra horizontal speed from the stick during the motion (steerable recoveries).
@export var motion_steer := 0.0
## Whether gravity still applies during the motion frames.
@export var gravity_during_motion := false
## Above 0: the motion is a dash at this speed wherever the stick points on its
## first frame (up without one), instead of [member motion_velocity].
@export var motion_aim_speed := 0.0
## Where that dash goes without the stick. The stick aims only to this side of the fighter.
@export var motion_aim_default := Vector2(0.0, 1.0)
## Share of the speed left when the motion ends.
@export var motion_end_speed := 1.0
## What follows, or comes first.
@export var more_motions: Array[MoveMotion] = []
## Begun in the air, the move starts on this frame (it needs no leap, then).
@export var air_from := 0
## Runs right through others instead of pushing them along.
@export var passes_through := false

@export_group("Recovery")
## The fighter enters helpless (special fall) when the move ends in the air.
@export var ends_in_helpless := false
## Frame from which the move can grab a ledge (0 = never).
@export var ledge_grab_frame := 0
## Frame on which the stick can turn the fighter around (B-reverse); 0 = never.
@export var reverse_frame := 0


## The hitboxes active on [param frame], lowest id first.
func active_hitboxes(frame: int) -> Array[HitboxData]:
	var result: Array[HitboxData] = []
	for hitbox in hitboxes:
		if hitbox.is_active(frame):
			result.append(hitbox)
	result.sort_custom(func(a: HitboxData, b: HitboxData) -> bool: return a.id < b.id)
	return result


## Whether the move catches fighters instead of hitting them.
func is_grab() -> bool:
	return not hitboxes.is_empty() and hitboxes[0].grab


## A throw's hitbox that lands on [param frame], or null. All but the last keep hold of the fighter.
func throw_hit(frame: int) -> HitboxData:
	for hitbox in hitboxes:
		if hitbox.start_frame == frame:
			return hitbox
	return null


## The throw's last hit, which lets go.
func release() -> HitboxData:
	return hitboxes.back()


## Last frame if the button isn't pressed again.
func first_end() -> int:
	return parts[0].last_frame if not parts.is_empty() else total_frames


func is_armored(frame: int) -> bool:
	return armor_from > 0 and frame >= armor_from and frame <= armor_to


func is_intangible(frame: int) -> bool:
	return intangible_from > 0 and frame >= intangible_from and frame <= intangible_to


## Whether a hit on [param frame] is answered (see [member counter_from]).
func is_countering(frame: int) -> bool:
	return counter_from > 0 and frame >= counter_from and frame <= counter_to


func loops() -> bool:
	return loop_from > 0


func is_looping(frame: int) -> bool:
	return loop_from > 0 and frame >= loop_from and frame <= loop_to


func is_weak(frame: int) -> bool:
	return weak != 1.0 and frame >= weak_from and frame <= weak_to


## The one of [member more_motions] on [param frame], or null.
func extra_motion(frame: int) -> MoveMotion:
	for motion in more_motions:
		if motion.is_active(frame):
			return motion
	return null


func is_low(frame: int) -> bool:
	return low < 1.0 and frame >= low_from and frame <= low_to


## How a throw holds the other fighter on [param frame]: x, y, z, tilt and roll (see [member held_path]).
func held_at(frame: int) -> PackedFloat32Array:
	var next := 0
	while next + _HELD_VALUES < held_path.size() and held_path[next] < frame:
		next += _HELD_VALUES
	var before := maxi(next - _HELD_VALUES, 0)
	var t := clampf((frame - held_path[before]) / maxf(held_path[next] - held_path[before], 1.0), 0.0, 1.0)
	var pose := PackedFloat32Array()
	for i in range(1, _HELD_VALUES):
		pose.append(lerpf(held_path[before + i], held_path[next + i], t))
	return pose


func has_motion() -> bool:
	return motion_start > 0 and motion_end >= motion_start


func is_in_motion(frame: int) -> bool:
	return has_motion() and frame >= motion_start and frame <= motion_end


## Whether the fighter's hurtbox is bigger on [param frame].
func is_grown(frame: int) -> bool:
	return grown != 1.0 and frame >= grown_from and frame <= grown_to


## The velocity of the motion for a fighter facing [param facing] with its stick at [param aim].
func launch_velocity(facing: int, aim: Vector2) -> Vector2:
	if motion_aim_speed <= 0.0:
		return Vector2(motion_velocity.x * facing, motion_velocity.y)
	var fallback := Vector2(motion_aim_default.x * facing, motion_aim_default.y).normalized()
	var aimed := aim.length() >= InputTracker.STICK_DEADZONE and (motion_aim_default.y > 0.0 or aim.normalized().dot(fallback) > 0.3)
	return (aim.normalized() if aimed else fallback) * motion_aim_speed


## Whether landing on [param frame] uses a normal landing instead of landing lag.
func autocancels(frame: int) -> bool:
	return frame < autocancel_before or (autocancel_after > 0 and frame >= autocancel_after)
