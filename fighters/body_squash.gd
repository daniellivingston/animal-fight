class_name BodySquash
## Makes bodies of rubber: how much a fighter is squashed or stretched right now,
## and along which direction. Visual only. It follows from the state and its frame,
## so hitlag and rollbacks need no care.

## A hit with this knockback deforms the most.
const FULL_FORCE := 170.0


## The share of the strongest hit that [param info] was, from 0 to 1.
static func force(info: HitInfo) -> float:
	return clampf(info.knockback / FULL_FORCE, 0.0, 1.0) if info else 0.0


## (x, y) is the direction, z how much: 0.1 is about a tenth longer along it and
## thinner across, negative is squashed.
static func measure(fighter: Fighter) -> Vector3:
	var state := fighter.state
	var frame := float(state.frame)
	if state is HitstunState or state is GrabbedState and fighter.hitlag_frames > 0:
		return _struck(fighter, frame)
	if fighter.is_tumbling() and not fighter.grounded:
		return _flying(fighter)
	if state is KnockdownState:
		# Flat as a pancake, then it wobbles.
		return _upright(-0.55 * _wobble(frame, 6.0, 0.62))
	if state is LandingState:
		return _upright(-(0.10 + 0.02 * minf((state as LandingState).duration, 8.0)) * _wobble(frame, 4.0, 0.6))
	if state is JumpSquatState:
		return _upright(-0.05 * frame)
	if state is ShieldState:
		var hit := fighter.last_hit
		if state.state_name() == &"ShieldStun" and hit:
			return Vector3(1.0, 0.0, -(0.10 + 0.20 * minf(hit.damage / 18.0, 1.0)) * absf(cos(frame * 1.3)))
		return _upright(-0.10 * _wobble(frame, 5.0, 0.7))
	if state is ShieldBreakState and not fighter.grounded:
		return _upright(0.45 * _wobble(frame, 14.0, 0.5))
	if state is AirState and fighter.velocity_self.y > 0.0 and frame < 14.0:
		return _upright(0.14 * _wobble(frame, 5.0, 0.35))
	return Vector3.ZERO


## The transform for [param stretch] (see [method measure]) about [param center].
static func about(center: Vector3, stretch: Vector3) -> Transform3D:
	var along := exp(stretch.z)
	var across := exp(-stretch.z * 0.5)
	var turn := Basis(Vector3.BACK, atan2(stretch.y, stretch.x))
	var basis := turn * Basis.from_scale(Vector3(along, across, across)) * turn.inverse()
	return Transform3D(basis, center - basis * center)


## Frozen by the hit: pressed together where it went in, trembling. Then it snaps out.
static func _struck(fighter: Fighter, frame: float) -> Vector3:
	var info := fighter.last_hit
	var power := force(info)
	if not info:
		return Vector3.ZERO
	if fighter.hitlag_frames > 0:
		var way := Vector2.from_angle(deg_to_rad(info.angle))
		var since := float(info.hitlag - fighter.hitlag_frames)
		return Vector3(way.x, way.y, -(0.16 + 0.36 * power) * (0.72 + 0.28 * cos(since * 2.1)))
	var speed := fighter.velocity_knockback
	if speed.length() < 0.2 or fighter.grounded:
		return _upright((0.10 + 0.18 * power) * _wobble(frame, 6.0, 0.55))
	return Vector3(speed.x, speed.y, (0.12 + 0.40 * power) * _wobble(frame, 9.0, 0.42) + _flying(fighter).z)


static func _flying(fighter: Fighter) -> Vector3:
	var speed := fighter.velocity_self + fighter.velocity_knockback
	return Vector3(speed.x, speed.y, 0.16 * clampf(speed.length() / 6.0, 0.0, 1.0))


static func _upright(amount: float) -> Vector3:
	return Vector3(0.0, 1.0, amount)


static func _wobble(frame: float, fade: float, pace: float) -> float:
	return exp(-frame / fade) * cos(frame * pace)
