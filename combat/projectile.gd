class_name Projectile
extends RefCounted
## A [ProjectileData] in flight. It belongs to a fighter ([member Fighter.projectiles]),
## whose tick moves it and who gets the credit for its hit. A reflected one
## changes hands. [HitResolver] decides what it touches.

## Attacks at most this much weaker than a projectile still knock it out of the
## air (SmashWiki, Priority: attacks within 9% of each other cancel out).
const PRIORITY_RANGE := 9.0
## A reflected projectile hits this much harder, up to [constant MAX_STRENGTH].
const REFLECT_STRENGTH := 1.2
const REFLECT_SPEED := 1.2
const MAX_STRENGTH := 2.0

static var _ray := PhysicsRayQueryParameters3D.new()

var data: ProjectileData
## Who fired it with which move ([member slot], [member index] in its projectiles).
var maker: Fighter
var slot: StringName
var index := 0
## Tells projectiles apart, the same after a rollback.
var id := 0
## Center in units, last frame and now. A hit sweeps between the two.
var previous := Vector2.ZERO
var position := Vector2.ZERO
var velocity := Vector2.ZERO
## Frames in flight.
var age := 0
## Damage multiplier from a smash charge and from being reflected.
var strength := 1.0


## Fired by [param p_maker]'s move in [param p_slot], from its feet.
static func fire(p_maker: Fighter, p_slot: StringName, p_index: int, p_strength: float) -> Projectile:
	var shot := Projectile.new()
	shot._identify(p_maker, p_slot, p_index)
	shot.id = p_maker.frame_count * 64 + p_maker.player_slot * 8 + p_index
	var feet := Units.point_to_units(p_maker.global_position)
	shot.position = feet + Vector2(shot.data.offset.x * p_maker.facing, shot.data.offset.y)
	shot.previous = shot.position
	shot.velocity = Vector2(shot.data.velocity.x * p_maker.facing, shot.data.velocity.y)
	shot.strength = p_strength
	return shot


func _identify(p_maker: Fighter, p_slot: StringName, p_index: int) -> void:
	maker = p_maker
	slot = p_slot
	index = p_index
	data = maker.moveset.get_move(slot).projectiles[index]


## Flies one frame. Returns false when that ends it: too old, into the ground,
## or out of the stage.
func advance(stage: Stage, space: PhysicsDirectSpaceState3D) -> bool:
	age += 1
	previous = position
	velocity.y -= data.gravity
	position += velocity
	if age > data.lifetime:
		return false
	var to := Vector3(position.x, position.y, 0.0) / Units.PER_METER
	if stage and not stage.blast_zone.has_point(Vector2(to.x, to.y)):
		return false
	_ray.from = Vector3(previous.x, previous.y, 0.0) / Units.PER_METER
	_ray.to = to
	# Soft platforms only stop what falls on them.
	_ray.collision_mask = PhysicsLayers.WORLD | (PhysicsLayers.PLATFORM if velocity.y < 0.0 else 0)
	return space.intersect_ray(_ray).is_empty()


## Which way it knocks people.
func direction() -> int:
	return -1 if velocity.x < 0.0 else 1


## Damage right now, before staleness.
func damage() -> float:
	return data.hit.damage * strength * data.strength_after(age)


## Sends it back the way [param facing] points, stronger and with its whole life ahead.
func reflect(facing: int) -> void:
	velocity = Vector2(absf(velocity.x) * REFLECT_SPEED * facing, maxf(velocity.y, 0.0))
	strength = minf(strength * REFLECT_STRENGTH, MAX_STRENGTH)
	age = 0


## As plain values, for [method Fighter.save_state].
func save_state() -> Array:
	return [maker.player_slot, slot, index, id, position, velocity, age, strength]


static func from_state(saved: Array, fighters: Array[Fighter]) -> Projectile:
	var shot := Projectile.new()
	shot._identify(Fighter.in_slot(fighters, saved[0]), saved[1], saved[2])
	shot.id = saved[3]
	shot.position = saved[4]
	shot.previous = shot.position
	shot.velocity = saved[5]
	shot.age = saved[6]
	shot.strength = saved[7]
	return shot
