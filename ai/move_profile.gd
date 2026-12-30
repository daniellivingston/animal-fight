class_name MoveProfile
extends RefCounted
## What a CPU knows about one move, derived from its [MoveData] (Smash's ATKD
## files, built automatically): when its hitboxes come out and end, where they
## reach, how the move carries the fighter, how safe it is and how hard it hits.
## Reach and offsets are relative to the feet with +x forward, in units.

enum Category { JAB, TILT, DASH_ATTACK, SMASH, AERIAL, SPECIAL, GRAB, THROW }

const AERIAL_SLOTS: Array[StringName] = [Moveset.NEUTRAL_AIR, Moveset.FORWARD_AIR, Moveset.BACK_AIR,
		Moveset.UP_AIR, Moveset.DOWN_AIR]
const SMASH_SLOTS: Array[StringName] = [Moveset.FORWARD_SMASH, Moveset.UP_SMASH, Moveset.DOWN_SMASH]
const TILT_SLOTS: Array[StringName] = [Moveset.FORWARD_TILT, Moveset.UP_TILT, Moveset.DOWN_TILT]
const SPECIAL_SLOTS: Array[StringName] = [Moveset.NEUTRAL_SPECIAL, Moveset.SIDE_SPECIAL,
		Moveset.UP_SPECIAL, Moveset.DOWN_SPECIAL]
const THROW_SLOTS: Array[StringName] = [Moveset.FORWARD_THROW, Moveset.BACK_THROW,
		Moveset.UP_THROW, Moveset.DOWN_THROW]

var slot: StringName
var move: MoveData
var category := Category.JAB
## First and last active frame.
var startup := 0
var active_end := 0
var total := 0
var landing_lag := 0
## Bounding box of every hitbox.
var reach := Rect2()
## Active hitboxes per move frame (index = frame), lowest id first.
var hitboxes_by_frame: Array[Array] = []
## The fighter's displacement from the move's own motion at each frame (index =
## frame), starting from standing still, without gravity.
var displacement := PackedVector2Array()
var is_aerial := false
var is_smash := false
var is_special := false
## Catches instead of hitting, through shields. [MoveBook] sets its damage to the best throw's.
var is_grab := false
## The stick sets facing when the move starts (forward tilt, forward smash, side special).
var turns_to_stick := false
var chargeable := false
var ends_in_helpless := false
var ledge_grab_frame := 0
## Sends projectiles flying.
var shoots := false
## Has a hitbox that sends projectiles back.
var reflects := false
## Only hits fighters who are looking at the attacker.
var only_if_watching := false
## Only hits fighters who are standing on the ground.
var only_grounded := false
## A trap: waits with the button held until somebody touches it (see [member MoveData.charge_trigger]).
var is_trap := false
## Creeps along while the button is held.
var creeps := false
## Gets the fighter away untouched instead of hitting.
var evades := false
## Answers a hit on certain frames (see [member MoveData.counter_from]).
var counters := false
## Goes round and round while the button is held.
var loops := false
## Pushes others along without hitting them.
var blows := false
## The hardest-hitting hitbox (most knockback at 100%).
var strongest: HitboxData
## Largest hitbox damage, added up over the groups of a move that hits several times.
var damage := 0.0
## What the further parts of a move add for whoever presses on (see [member MoveData.parts]).
var follow_up := 0.0
## Furthest any hitbox gets from the starting feet horizontally, motion included.
var max_extent := 0.0
## Frames of endlag after the last active frame.
var whiff_lag := 0
## Frame advantage when the move is shielded, after its last hit (negative: the
## attacker recovers later than the shielder).
var shield_advantage := 0


func _init(p_slot: StringName, p_move: MoveData) -> void:
	slot = p_slot
	move = p_move
	is_aerial = AERIAL_SLOTS.has(slot)
	is_smash = SMASH_SLOTS.has(slot)
	is_special = SPECIAL_SLOTS.has(slot)
	is_grab = move.is_grab()
	turns_to_stick = slot == Moveset.FORWARD_TILT or slot == Moveset.FORWARD_SMASH or slot == Moveset.SIDE_SPECIAL
	if is_aerial:
		category = Category.AERIAL
	elif is_smash:
		category = Category.SMASH
	elif is_special:
		category = Category.SPECIAL
	elif is_grab:
		category = Category.GRAB
	elif THROW_SLOTS.has(slot):
		category = Category.THROW
	elif TILT_SLOTS.has(slot):
		category = Category.TILT
	elif slot == Moveset.DASH_ATTACK:
		category = Category.DASH_ATTACK
	total = move.first_end()
	landing_lag = move.landing_lag
	chargeable = move.charge_frame > 0
	ends_in_helpless = move.ends_in_helpless
	ledge_grab_frame = move.ledge_grab_frame
	is_trap = move.charge_trigger.z > 0.0
	creeps = move.charge_speed > 0.0
	evades = move.intangible_from > 0 and move.hitboxes.is_empty()
	counters = move.counter_from > 0
	loops = move.loops()

	startup = 1 << 20
	var last_group := -1
	var last_damage := 0.0
	var last_start := 0
	var strongest_knockback := -1.0
	# What comes when the button is pressed again is a bonus (see [method CpuController.build_attack]).
	var hitboxes: Array[HitboxData] = move.hitboxes
	if not move.parts.is_empty():
		hitboxes = hitboxes.filter(func(hitbox: HitboxData) -> bool: return hitbox.start_frame <= total)
	only_if_watching = not hitboxes.is_empty()
	only_grounded = not hitboxes.is_empty()
	# Group -> (damage, first frame) of a swing.
	var swings: Dictionary[int, Vector2] = {}
	for hitbox in hitboxes:
		var box := Rect2(hitbox.offset - Vector2.ONE * hitbox.radius, Vector2.ONE * hitbox.radius * 2.0)
		reach = box if reach.size == Vector2.ZERO else reach.merge(box)
		startup = mini(startup, hitbox.start_frame)
		active_end = maxi(active_end, hitbox.end_frame)
		if hitbox.wind != Vector2.ZERO:
			blows = true
			reflects = reflects or hitbox.reflects
			continue
		var swing: Vector2 = swings.get(hitbox.group, Vector2(0.0, 1 << 20))
		if hitbox.start_frame < swing.y:
			swing.y = hitbox.start_frame
			last_damage = hitbox.damage if hitbox.group >= last_group else last_damage
			last_start = hitbox.start_frame if hitbox.group >= last_group else last_start
			last_group = maxi(last_group, hitbox.group)
		swing.x = maxf(swing.x, hitbox.damage)
		swings[hitbox.group] = swing
		reflects = reflects or hitbox.reflects
		only_if_watching = only_if_watching and hitbox.only_if_watching
		only_grounded = only_grounded and hitbox.only_grounded
		var knockback := SmashFormulas.knockback(100.0, hitbox.damage, 100.0, hitbox.knockback_growth,
				hitbox.base_knockback, hitbox.set_knockback)
		if knockback > strongest_knockback:
			strongest_knockback = knockback
			strongest = hitbox
	for group in swings:
		damage += swings[group].x
	# A counter's second part isn't there for the pressing.
	if not counters:
		var later: Dictionary[int, float] = {}
		for hitbox in move.hitboxes:
			if hitbox.start_frame > total:
				later[hitbox.group] = maxf(later.get(hitbox.group, 0.0), hitbox.damage)
		for group in later:
			follow_up += later[group]
	for shot in move.projectiles:
		if shot.decoy:
			continue
		var hit := shot.hit
		shoots = true
		if move.hitboxes.is_empty():
			var box := Rect2(shot.offset - Vector2.ONE * hit.radius, Vector2.ONE * hit.radius * 2.0)
			reach = box if reach.size == Vector2.ZERO else reach.merge(box)
		startup = mini(startup, shot.spawn_frame)
		active_end = maxi(active_end, shot.spawn_frame)
		damage += hit.damage + hit.poison
		last_damage = hit.damage
		last_start = maxi(last_start, shot.spawn_frame)
		if not strongest:
			strongest = hit
	if hitboxes.is_empty() and not shoots:
		startup = 0
	hitboxes_by_frame.resize(active_end + 1)
	for f in range(startup, active_end + 1):
		hitboxes_by_frame[f] = move.active_hitboxes(f).filter(func(hitbox: HitboxData) -> bool: return hitbox.wind == Vector2.ZERO)
	whiff_lag = total - active_end
	shield_advantage = SmashFormulas.shieldstun_frames(last_damage) - (total - last_start)

	# After the motion, grounded moves slide to a stop and rising ones arc
	# down, with Mario's traction, gravity and fall speed standing in for the
	# fighter's own (movesets are shared).
	var defaults := FighterStats.new()
	displacement.resize(total + 1)
	var offset := Vector2.ZERO
	var velocity := Vector2.ZERO
	var airborne := false
	for f in range(2, total + 1):
		if move.is_in_motion(f):
			velocity = move.launch_velocity(1, Vector2.ZERO)
			airborne = velocity.y > 0.0
		elif move.extra_motion(f):
			var extra := move.extra_motion(f)
			if not extra.gravity or f == extra.start_frame:
				velocity = extra.velocity
			else:
				velocity.y -= defaults.gravity
			airborne = airborne or velocity.y > 0.0
		elif move.has_motion() and f == move.motion_end + 1 and move.motion_end_speed != 1.0:
			velocity *= move.motion_end_speed
		elif airborne:
			velocity.x = move_toward(velocity.x, 0.0, defaults.air_friction)
			velocity.y = maxf(velocity.y - defaults.gravity, -defaults.fall_speed)
		else:
			velocity.x = move_toward(velocity.x, 0.0, defaults.traction)
		offset += velocity
		if airborne and offset.y <= 0.0 and velocity.y < 0.0:
			offset.y = 0.0
			airborne = false
		displacement[f] = offset
	var travel := 0.0
	for f in range(startup, mini(active_end, total) + 1):
		travel = maxf(travel, absf(displacement[f].x))
	max_extent = maxf(absf(reach.position.x), absf(reach.end.x)) + travel
	for shot in move.projectiles:
		if shot.decoy:
			continue
		max_extent = maxf(max_extent, travel + absf(shot.offset.x) + absf(shot.velocity.x) * shot.lifetime + shot.hit.radius)


## Whether it can hit anyone, with a hitbox or a projectile.
func has_hitboxes() -> bool:
	return strongest != null


## Frames the move takes on whiff, including landing lag for aerials.
func commitment() -> int:
	return total + (landing_lag if is_aerial else 0)


## Knockback of [member strongest] on a target with [param weight] at
## [param percent] (before the hit), with stale multiplier [param stale].
func knockback_at(percent: float, weight: float, stale: float = 1.0, charge: float = 1.0,
		damage_ratio: float = SmashFormulas.ONE_ON_ONE_DAMAGE) -> float:
	var hitbox := strongest
	var base := hitbox.damage * charge
	var dealt := base * stale * damage_ratio
	var knockback_damage := base * (1.0 + (stale - 1.0) * SmashFormulas.STALENESS_KNOCKBACK_SHARE)
	return SmashFormulas.knockback(percent + dealt, knockback_damage, weight, hitbox.knockback_growth,
			hitbox.base_knockback, hitbox.set_knockback)


## Launch angle of [member strongest] in degrees, for an attacker facing [param facing].
func launch_angle(knockback: float, target_grounded: bool, facing: int) -> float:
	var angle := float(strongest.angle)
	if strongest.angle == SmashFormulas.SAKURAI_ANGLE:
		angle = SmashFormulas.sakurai_angle(knockback, target_grounded)
	if facing * (-1 if strongest.reverse else 1) < 0:
		angle = 180.0 - angle
	return angle


## Whether the move's strongest hit would KO [param target] from where it is,
## without DI. Uses [Predict] to follow the launch to the blast zone.
func kills(target: FighterSnapshot, facing: int, stage: StageModel, stale: float = 1.0, charge: float = 1.0) -> bool:
	if not has_hitboxes():
		return false
	var knockback := knockback_at(target.percent, target.stats.weight, stale, charge)
	# Cheap reject: even with no gravity the launch can't cover the distance.
	var speed := knockback * SmashFormulas.LAUNCH_SPEED_PER_KNOCKBACK
	if speed * speed / (2.0 * SmashFormulas.LAUNCH_DECAY) < stage.blast_margin(target.position) - 5.0 \
			and speed * speed / (2.0 * SmashFormulas.LAUNCH_DECAY) < stage.blast_zone.end.y - target.position.y - 5.0:
		return false
	var angle := launch_angle(knockback, target.grounded, facing)
	var tumble := SmashFormulas.is_tumble(knockback)
	var launch := Predict.launch_velocity(knockback, angle, Vector2.ZERO, tumble)
	if target.grounded and launch.y < 0.0:
		launch.y = -launch.y * Fighter.BOUNCE_DAMPING if tumble else 0.0
	return Predict.launch_margin(target.stats, target.position, launch, SmashFormulas.hitstun_frames(knockback), stage) < 0.0


## The first frame (counted from now) on which a hitbox of this move touches
## the target, or -1. The move starts after [param delay] frames; the attacker's
## feet are at [param attacker_path][t] on frame t if given, otherwise at
## [param origin] plus the move's own motion. [param target_path][t] is the
## target's feet on frame t, and [param hurt] its hurtbox pill
## ([method FighterStats.hurt_pill]).
func first_contact(origin: Vector2, attacker_path: PackedVector2Array, facing: int, delay: int,
		target_path: PackedVector2Array, hurt: Vector3, edge_left: float = -INF, edge_right: float = INF) -> int:
	if not has_hitboxes():
		return -1
	if shoots:
		var shot_at := _first_shot_contact(origin, attacker_path, facing, delay, target_path, hurt)
		if shot_at >= 0 or move.hitboxes.is_empty():
			return shot_at
	var bottom_offset := hurt.z
	var top_offset := maxf(hurt.y - hurt.z, hurt.z)
	for f in range(startup, active_end + 1):
		var t := delay + f
		if t < 1:
			continue
		if t >= target_path.size():
			return -1
		var feet: Vector2
		if not attacker_path.is_empty():
			feet = attacker_path[mini(t, attacker_path.size() - 1)]
		else:
			var shift := displacement[f]
			feet = Vector2(clampf(origin.x + shift.x * facing, edge_left, edge_right), origin.y + shift.y)
		var target := target_path[t]
		for hitbox: HitboxData in hitboxes_by_frame[f]:
			var center := feet + Vector2(hitbox.offset.x * facing, hitbox.offset.y)
			var dy := center.y - clampf(center.y, target.y + bottom_offset, target.y + top_offset)
			var dx := maxf(absf(center.x - target.x) - hurt.x, 0.0)
			var reach_sum := hitbox.radius + hurt.z
			if dx * dx + dy * dy <= reach_sum * reach_sum:
				return t
	return -1


## [method first_contact] for the move's projectiles: the first frame one of them touches the target, or -1.
func _first_shot_contact(origin: Vector2, attacker_path: PackedVector2Array, facing: int, delay: int,
		target_path: PackedVector2Array, hurt: Vector3) -> int:
	var first := -1
	for shot in move.projectiles:
		var fired := delay + shot.spawn_frame
		if fired < 0:
			continue
		var feet := origin + Vector2(displacement[shot.spawn_frame].x * facing, displacement[shot.spawn_frame].y)
		if not attacker_path.is_empty():
			feet = attacker_path[mini(fired, attacker_path.size() - 1)]
		var start := feet + Vector2(shot.offset.x * facing, shot.offset.y)
		var touch := shot.hit.radius + hurt.z
		var flight := shot.path(start, Vector2(shot.velocity.x * facing, shot.velocity.y),
				clampi(target_path.size() - fired, 0, shot.lifetime), feet.y)
		for k in flight.size():
			var t := fired + k
			if t >= target_path.size() or first >= 0 and t >= first:
				break
			if t < 1:
				continue
			var at := flight[k]
			var target := target_path[t]
			var dx := maxf(absf(at.x - target.x) - hurt.x, 0.0)
			var dy := at.y - clampf(at.y, target.y + hurt.z, target.y + maxf(hurt.y - hurt.z, hurt.z))
			if dx * dx + dy * dy <= touch * touch:
				first = t
				break
	return first
