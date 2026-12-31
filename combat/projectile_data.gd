class_name ProjectileData
extends Resource
## Something a move sends flying: a slice of butter, a splash of coffee. The
## simulation of one in flight is a [Projectile].

## Move frame on which it appears.
@export var spawn_frame := 10
## Where it appears, relative to the fighter's feet, in units. +x is the facing direction.
@export var offset := Vector2(8.0, 8.0)
## Speed in units/frame. +x is the facing direction.
@export var velocity := Vector2(3.0, 0.0)
## Downward acceleration in units/frame².
@export var gravity := 0.0
## Frames it flies at most. It also ends on solid ground.
@export var lifetime := 40
## How many of its maker's projectiles can be in the air at once (0 = any
## number). At the limit the move comes out without one.
@export var max_alive := 0
## Share of its damage left at the end of its life; it weakens steadily.
@export_range(0.0, 1.0) var end_strength := 1.0
## Share of its speed lost each frame.
@export var drag := 0.0
## How often it bounces off the ground, and the share of its speed that's left then.
@export var bounces := 0
@export var bounce := 0.6
## Runs along the ground, [member offset]'s height above it, and falls where there is none.
@export var rolls := false
## Above 0: it isn't used up by hitting, but hits everybody again after this many frames.
@export var rehit := 0
## Above 0: a boomerang. It slows down for this many frames (or until it meets
## solid ground), then flies back to whoever it belongs to, through everything,
## and is caught. Use it with a long [member rehit]: it hits everybody once on each way.
## Gravity, drag and bounces don't count.
@export var returns_after := 0
## Whether attacks can knock it out of the air. Not a smell.
@export var solid := true
## Whether a reflecting hitbox can send it back.
@export var reflectable := true
## An empty skin, say: it touches nobody, but an attack that meets it hits it
## instead of a fighter, and stops for a moment (see [constant SmashFormulas.DECOY_HITLAG]).
@export var decoy := false
## What it does to whoever it touches: the radius and the values under Hit and
## Shield. Its frames and offset are unused.
@export var hit: HitboxData
## How it looks. The root is turned the way it flies.
@export var scene: PackedScene


## Every position in flight from [param start] at [param speed], for [param frames]
## frames, with level ground at the height [param floor_y]: what CPUs expect (see [method Projectile.advance]).
## It has flown for [param age] frames, and one that returns goes to [param home].
func path(start: Vector2, speed: Vector2, frames: int, floor_y: float, age: int, home: Vector2) -> PackedVector2Array:
	var points: PackedVector2Array = [start]
	var left := bounces
	for i in frames:
		if is_caught(start, age + i, home):
			break
		speed = next_velocity(start, speed, age + i + 1, home)
		if start.y + speed.y < floor_y and left > 0:
			speed = Vector2(speed.x, -speed.y) * bounce
			left -= 1
		else:
			start += speed
		points.append(start)
	return points


## Its velocity on frame [param age] of its flight, from [param at] and with [param speed] the frame before.
func next_velocity(at: Vector2, speed: Vector2, age: int, home: Vector2) -> Vector2:
	if returns_after == 0:
		return (speed - Vector2(0.0, gravity)) * (1.0 - drag)
	var pace := velocity.length() / returns_after
	if age <= returns_after:
		return speed.move_toward(Vector2.ZERO, pace)
	return (home - at).limit_length(minf(pace * (age - returns_after), velocity.length()))


## Where one that returns goes: where [param owner] would fire it from now.
func home_of(owner: Fighter) -> Vector2:
	return Units.point_to_units(owner.global_position) + Vector2(offset.x * owner.facing, offset.y)


## Whether one that returns is back at [param home].
func is_caught(at: Vector2, age: int, home: Vector2) -> bool:
	return returns_after > 0 and age > returns_after and at.distance_squared_to(home) < 0.01


## How far it gets from where it's fired, at most.
func distance() -> float:
	return absf(velocity.x) * (returns_after * 0.5 if returns_after > 0 else float(lifetime))


## Share of its damage left after [param frames] frames in flight.
func strength_after(frames: int) -> float:
	return lerpf(1.0, end_strength, clampf(float(frames) / maxi(lifetime, 1), 0.0, 1.0))
