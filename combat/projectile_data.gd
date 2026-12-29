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


## Position after [param frames] frames in flight, from [param start], flying toward [param facing].
func position_after(frames: int, start: Vector2, facing: int) -> Vector2:
	# Gravity counts before each step, as in Projectile.advance().
	return start + Vector2(velocity.x * facing * frames, velocity.y * frames - gravity * frames * (frames + 1) * 0.5)


## Share of its damage left after [param frames] frames in flight.
func strength_after(frames: int) -> float:
	return lerpf(1.0, end_strength, clampf(float(frames) / maxi(lifetime, 1), 0.0, 1.0))
