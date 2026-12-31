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

var _bounces := 0
# Player slot -> age when it last hit that fighter, for one that hits again (see [member ProjectileData.rehit]).
var _hit_at: Dictionary[int, int] = {}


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
## out of the stage, or caught by [param owner].
func advance(stage: Stage, space: PhysicsDirectSpaceState3D, owner: Fighter) -> bool:
	age += 1
	previous = position
	var home := data.home_of(owner)
	velocity = data.next_velocity(position, velocity, age, home)
	if data.returns_after > 0 and age == data.returns_after + 1:
		# On its way back it hits everybody again.
		_hit_at.clear()
	if data.rolls:
		_follow_ground(space)
	position += velocity
	if age > data.lifetime:
		return false
	var to := Vector3(position.x, position.y, 0.0) / Units.PER_METER
	if stage and not stage.blast_zone.has_point(Vector2(to.x, to.y)):
		return false
	if data.returns_after > 0 and age > data.returns_after:
		return not data.is_caught(position, age, home)
	# Soft platforms only stop what falls on them.
	var ground := _touch(space, previous, position, velocity.y < 0.0)
	if ground.is_empty():
		return true
	if data.returns_after > 0:
		age = data.returns_after
		position = previous
		return true
	if _bounces >= data.bounces:
		return false
	_bounces += 1
	var normal: Vector3 = ground["normal"]
	velocity = velocity.bounce(Vector2(normal.x, normal.y).normalized()) * data.bounce
	position = previous
	return true


## What lies between two points: [param falling] onto soft platforms, too.
static func _touch(space: PhysicsDirectSpaceState3D, from: Vector2, to: Vector2, falling: bool) -> Dictionary:
	_ray.from = Vector3(from.x, from.y, 0.0) / Units.PER_METER
	_ray.to = Vector3(to.x, to.y, 0.0) / Units.PER_METER
	_ray.collision_mask = PhysicsLayers.WORLD | (PhysicsLayers.PLATFORM if falling else 0)
	return space.intersect_ray(_ray)


## Up and down with the ground, or falling where there is none.
func _follow_ground(space: PhysicsDirectSpaceState3D) -> void:
	var next := position + Vector2(velocity.x, 0.0)
	var below := _touch(space, next + Vector2(0.0, 2.0), next - Vector2(0.0, data.offset.y + 3.0), true)
	if below.is_empty():
		velocity.y -= SmashFormulas.ROLL_GRAVITY
	else:
		velocity.y = Units.to_units((below["position"] as Vector3).y) + data.offset.y - position.y


## Whether it may hit [param victim] now.
func can_hit(victim: Fighter) -> bool:
	return data.rehit == 0 or age - _hit_at.get(victim.player_slot, -data.rehit) >= data.rehit


func mark_hit(victim: Fighter) -> void:
	_hit_at[victim.player_slot] = age


## Which way it knocks people.
func direction() -> int:
	return -1 if velocity.x < 0.0 else 1


## Damage right now, before staleness.
func damage() -> float:
	return data.hit.damage * strength * data.strength_after(age)


## Sends it back the way [param facing] points, stronger and with its whole life ahead.
func reflect(facing: int) -> void:
	# A boomerang may be about to turn around: it gets going again.
	var speed := absf(data.velocity.x if data.returns_after > 0 else velocity.x)
	velocity = Vector2(speed * REFLECT_SPEED * facing, maxf(velocity.y, 0.0))
	_hit_at.clear()
	strength = minf(strength * REFLECT_STRENGTH, MAX_STRENGTH)
	age = 0


## As plain values, for [method Fighter.save_state].
func save_state() -> Array:
	return [maker.player_slot, slot, index, id, position, velocity, age, strength, _bounces, _hit_at.keys(), _hit_at.values()]


static func from_state(saved: Array, fighters: Array[Fighter]) -> Projectile:
	var shot := Projectile.new()
	shot._identify(Fighter.in_slot(fighters, saved[0]), saved[1], saved[2])
	shot.id = saved[3]
	shot.position = saved[4]
	shot.previous = shot.position
	shot.velocity = saved[5]
	shot.age = saved[6]
	shot.strength = saved[7]
	shot._bounces = saved[8]
	for i in saved[9].size():
		shot._hit_at[saved[9][i]] = saved[10][i]
	return shot
