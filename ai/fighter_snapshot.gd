class_name FighterSnapshot
extends RefCounted
## What a human can see of a fighter on one frame: where it is, how it moves,
## what it's doing and how long until it can act. CPUs see other fighters only
## through snapshots, and only after their reaction delay (see [AiWorld]).
##
## It never holds input: no [InputFrame], [InputTracker] or controller. Positions
## are the feet in units, velocities units/frame, y up.

## What the fighter is doing, as read from its state (its "animation").
enum Activity {
	IDLE, WALK, DASH, RUN, CROUCH, JUMPSQUAT, AIR, HELPLESS, TUMBLE, ATTACK,
	SHIELD, DODGE, AIR_DODGE, LANDING, HITSTUN, KNOCKDOWN, LEDGE, LEDGE_ACTION,
	SHIELD_BREAK, RESPAWN, KO, HOLDING, THROW, GRABBED, GRAB_RELEASE,
}

## A projectile in flight, as seen on one frame.
class Shot:
	var data: ProjectileData
	var id := 0
	var position := Vector2.ZERO
	var velocity := Vector2.ZERO
	var age := 0
	var damage := 0.0
	## Where it goes if it returns.
	var home := Vector2.ZERO

	func _init(shot: Projectile, owner: Fighter) -> void:
		data = shot.data
		id = shot.id
		position = shot.position
		velocity = shot.velocity
		age = shot.age
		damage = shot.damage()
		home = data.home_of(owner)

	## The first frame (counted from now) on which it touches a hurtbox pill
	## [param hurt] with its feet on [param path], or -1. It was seen [param seen_ago] frames ago.
	func first_contact(seen_ago: int, path: PackedVector2Array, hurt: Vector3) -> int:
		var reach := data.hit.radius + hurt.z
		var flight := data.path(position, velocity, mini(seen_ago + path.size(), maxi(data.lifetime - age, 0)), path[0].y, age, home)
		for t in path.size():
			var frames := seen_ago + t
			if frames >= flight.size():
				return -1
			var at := flight[frames]
			var dx := maxf(absf(at.x - path[t].x) - hurt.x, 0.0)
			var dy := at.y - clampf(at.y, path[t].y + hurt.z, path[t].y + maxf(hurt.y - hurt.z, hurt.z))
			if dx * dx + dy * dy <= reach * reach:
				return t
		return -1


## [member AiWorld.frame] this was captured on (-1 = never).
var frame := -1
## Index of the fighter in [member AiWorld.fighters].
var index := 0
var position := Vector2.ZERO
var velocity_self := Vector2.ZERO
var velocity_knockback := Vector2.ZERO
var facing := 1
var grounded := false
var fast_falling := false
## Spinning from a strong hit: lands in a knockdown, or bounces.
var tumbling := false
var activity := Activity.IDLE
var state_name := &""
var state_frame := 0
## [method FighterState.frames_until_actionable].
var actionable_in := 0
## Frames until intangibility ends (state, ledge and respawn intangibility).
var intangible_left := 0
var hitlag := 0
var percent := 0.0
var shield_hp := SmashFormulas.SHIELD_MAX
var jumps_left := 0
var air_dodge_used := false
## Hard to see (see [member Fighter.fade_left]).
var faded := false
## Can't be grabbed right now (just released, lying down, on a ledge, held).
var grab_immune := false
## Current move, while attacking or throwing.
var move: MoveData
var move_slot := &""
var charging := false
## World frame the current state began on. Identifies one move or action.
var state_started := 0
## Side of the held ledge (-1 left, 1 right), 0 when not on a ledge.
var ledge_side := 0
## Index of whoever hit this fighter last (-1 = nobody since respawning).
var last_attacker := -1
## Hurtbox pill in units (see [method FighterStats.hurt_pill]), smaller while
## crouching or lying down.
var hurt := Vector3.ZERO
## Its projectiles in the air.
var shots: Array[Shot] = []
## Character knowledge: what anyone who knows the character can tell.
var stats: FighterStats
var moveset: Moveset


## Fills this snapshot from [param fighter] as it is now.
func capture(fighter: Fighter, p_index: int, p_frame: int, fighters: Array[Fighter]) -> void:
	var state := fighter.state
	frame = p_frame
	index = p_index
	position = Units.point_to_units(fighter.global_position)
	velocity_self = fighter.velocity_self
	velocity_knockback = fighter.velocity_knockback
	facing = fighter.facing
	grounded = fighter.grounded
	fast_falling = fighter.fast_falling
	tumbling = fighter.is_tumbling()
	activity = activity_of(fighter)
	state_name = state.state_name()
	state_frame = state.frame
	actionable_in = state.frames_until_actionable()
	intangible_left = maxi(state.intangible_frames_left(), fighter.intangible_frames)
	hitlag = fighter.hitlag_frames
	grab_immune = fighter.grab_immune_frames > 0 or state is GrabbedState or state is KnockdownState \
			or state is LedgeHangState or state is LedgeActionState
	percent = fighter.percent
	shield_hp = fighter.shield_hp
	jumps_left = maxi(fighter.stats.jump_count - fighter.jumps_used, 0)
	air_dodge_used = fighter.air_dodge_used
	faded = fighter.fade_left > 0
	var attack := fighter.current_attack()
	move = attack.move if attack else null
	move_slot = attack.slot if attack else &""
	var throwing := state as ThrowState
	if throwing:
		move = throwing.move
		move_slot = throwing.slot
	charging = attack != null and attack.is_charging()
	state_started = p_frame - state.frame + 1
	ledge_side = fighter.ledge.side if fighter.ledge else 0
	last_attacker = fighters.find(fighter.last_attacker) if fighter.last_attacker else -1
	hurt = fighter.get_hurt_pill()
	if not shots.is_empty() or not fighter.projectiles.is_empty():
		# A new list: copies share the old one.
		shots = []
		for shot in fighter.projectiles:
			shots.append(Shot.new(shot, fighter))
	stats = fighter.stats
	moveset = fighter.moveset


func copy_from(other: FighterSnapshot) -> void:
	frame = other.frame
	index = other.index
	position = other.position
	velocity_self = other.velocity_self
	velocity_knockback = other.velocity_knockback
	facing = other.facing
	grounded = other.grounded
	fast_falling = other.fast_falling
	tumbling = other.tumbling
	activity = other.activity
	state_name = other.state_name
	state_frame = other.state_frame
	actionable_in = other.actionable_in
	intangible_left = other.intangible_left
	hitlag = other.hitlag
	grab_immune = other.grab_immune
	percent = other.percent
	shield_hp = other.shield_hp
	jumps_left = other.jumps_left
	air_dodge_used = other.air_dodge_used
	faded = other.faded
	move = other.move
	move_slot = other.move_slot
	charging = other.charging
	state_started = other.state_started
	ledge_side = other.ledge_side
	last_attacker = other.last_attacker
	hurt = other.hurt
	shots = other.shots
	stats = other.stats
	moveset = other.moveset


## How far the hurtbox reaches to each side of the feet.
func hurt_half_width() -> float:
	return hurt.x + hurt.z


func velocity() -> Vector2:
	return velocity_self + velocity_knockback


func is_valid() -> bool:
	return frame >= 0


func is_alive() -> bool:
	return activity != Activity.KO and activity != Activity.RESPAWN


func is_shielding() -> bool:
	return activity == Activity.SHIELD and state_name != &"ShieldDrop"


## Committed to something it can't cancel: endlag, lag, getups, stun.
func is_committed() -> bool:
	return actionable_in > 0


static func activity_of(fighter: Fighter) -> Activity:
	var state := fighter.state
	if state is IdleState:
		return Activity.IDLE
	if state is WalkState:
		return Activity.WALK
	if state is DashState:
		return Activity.DASH
	if state is RunState or state is RunBrakeState:
		return Activity.RUN
	if state is CrouchState:
		return Activity.CROUCH
	if state is JumpSquatState:
		return Activity.JUMPSQUAT
	if state is AirState:
		var air := state as AirState
		if air.helpless:
			return Activity.HELPLESS
		return Activity.TUMBLE if air.tumbling else Activity.AIR
	if state is AttackState:
		return Activity.ATTACK
	if state is ShieldState:
		return Activity.SHIELD
	if state is DodgeState:
		return Activity.DODGE
	if state is AirDodgeState:
		return Activity.AIR_DODGE
	if state is LandingState:
		return Activity.LANDING
	if state is HitstunState:
		return Activity.HITSTUN
	if state is KnockdownState:
		return Activity.KNOCKDOWN
	if state is LedgeHangState:
		return Activity.LEDGE
	if state is LedgeActionState:
		return Activity.LEDGE_ACTION
	if state is ShieldBreakState:
		return Activity.SHIELD_BREAK
	if state is RespawnState:
		return Activity.RESPAWN
	if state is ThrowState:
		return Activity.THROW
	if state is HoldingState:
		return Activity.HOLDING
	if state is GrabbedState:
		return Activity.GRABBED
	if state is GrabReleaseState:
		return Activity.GRAB_RELEASE
	return Activity.KO
