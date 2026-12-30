class_name FighterRating
## What each fighter is good at, from 0 (the worst of the roster at it) to 1 (the
## best), for the bars in the menus. It's worked out from stats and moves, so it
## stays true when those are tuned.

const TITLES: Array[String] = ["Power", "Speed", "Weight", "Reach", "Air"]

## The attacks everybody has.
const _ATTACKS: Array[StringName] = [
	Moveset.JAB, Moveset.FORWARD_TILT, Moveset.UP_TILT, Moveset.DOWN_TILT, Moveset.DASH_ATTACK,
	Moveset.FORWARD_SMASH, Moveset.UP_SMASH, Moveset.DOWN_SMASH,
	Moveset.NEUTRAL_AIR, Moveset.FORWARD_AIR, Moveset.BACK_AIR, Moveset.UP_AIR, Moveset.DOWN_AIR,
]
const _FORWARD: Array[StringName] = [Moveset.JAB, Moveset.FORWARD_TILT, Moveset.DOWN_TILT, Moveset.FORWARD_SMASH, Moveset.FORWARD_AIR, Moveset.NEUTRAL_SPECIAL]
## Power is measured on a fighter of this weight with this much damage.
const _WEIGHT := 98.0
const _PERCENT := 100.0
## Projectiles that fly further than this many units don't count for more.
const _FAR := 45.0


## The ratings of everybody in [param roster], in the order of [constant TITLES].
static func of_all(roster: Array[FighterData]) -> Array[PackedFloat32Array]:
	var ratings: Array[PackedFloat32Array] = []
	for data in roster:
		ratings.append(PackedFloat32Array())
	var run := _shares(roster, func(data: FighterData) -> float: return data.stats.run_speed)
	var hands := _shares(roster, func(data: FighterData) -> float: return -_startup(data))
	var weight := _shares(roster, func(data: FighterData) -> float: return data.stats.weight)
	var drift := _shares(roster, func(data: FighterData) -> float: return data.stats.air_speed)
	var height := _shares(roster, func(data: FighterData) -> float:
		return data.stats.full_hop_height + data.stats.air_jump_height * (data.stats.jump_count - 1))
	var power := _shares(roster, _power)
	var reach := _shares(roster, _reach)
	for i in roster.size():
		ratings[i].append_array([power[i], (run[i] + hands[i]) * 0.5, weight[i], reach[i], (drift[i] + height[i]) * 0.5])
	return ratings


## Where each fighter's [param value] is between the lowest and the highest.
static func _shares(roster: Array[FighterData], value: Callable) -> PackedFloat32Array:
	var values := PackedFloat32Array()
	for data in roster:
		values.append(value.call(data))
	var sorted := values.duplicate()
	sorted.sort()
	for i in values.size():
		values[i] = inverse_lerp(sorted[0], sorted[-1], values[i]) if sorted[0] < sorted[-1] else 0.5
	return values


## How hard the attacks launch, on average.
static func _power(data: FighterData) -> float:
	var sum := 0.0
	for slot in _ATTACKS:
		var best := 0.0
		for hit in _hits(data.moveset.get_move(slot)):
			best = maxf(best, SmashFormulas.knockback(_PERCENT, hit.damage, _WEIGHT, hit.knockback_growth, hit.base_knockback))
		sum += best
	return sum / _ATTACKS.size()


## Frames until the attacks hit, on average.
static func _startup(data: FighterData) -> float:
	var sum := 0.0
	for slot in _ATTACKS:
		var move := data.moveset.get_move(slot)
		var first := move.total_frames
		for box in move.hitboxes:
			first = mini(first, box.start_frame)
		for shot in move.projectiles:
			first = mini(first, shot.spawn_frame)
		sum += first
	return sum / _ATTACKS.size()


## How far in front of its own body a fighter hits, on average.
static func _reach(data: FighterData) -> float:
	var sum := 0.0
	for slot in _FORWARD:
		var move := data.moveset.get_move(slot)
		var best := 0.0
		for box in move.hitboxes:
			best = maxf(best, box.offset.x + box.radius)
		for shot in move.projectiles:
			best = maxf(best, minf(shot.offset.x + shot.velocity.x * shot.lifetime, _FAR))
		sum += best
	return sum / _FORWARD.size() - data.stats.half_width()


## Everything in [param move] that hurts.
static func _hits(move: MoveData) -> Array[HitboxData]:
	var hits: Array[HitboxData] = []
	for box in move.hitboxes:
		if not box.grab:
			hits.append(box)
	for shot in move.projectiles:
		if shot.hit:
			hits.append(shot.hit)
	return hits
