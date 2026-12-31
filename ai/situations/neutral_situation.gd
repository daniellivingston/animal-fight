class_name NeutralSituation
extends CpuSituation
## Neither fighter has the advantage. Every decision interval the CPU looks for
## a move that would land from here (the hit query), and otherwise works
## toward a preferred range: just outside the opponent's quick reach and
## inside its own, with spacing error. Approaches by walking, dashing or
## jumping to platforms; waits, retreats, baits with shield or dash dances.
## Never runs off the stage: every move is limited by the room to the edge,
## and gaps between two grounds are jumped.

## Room to the edge from which it jumps across a gap, in units.
const CROSS_ROOM := 24.0
## How much further away a character with projectiles likes to be, at full [member CpuPersonality.zoning].
const ZONING_DISTANCE := 45.0
## The widest hazard it jumps over, in units.
const HOP_OVER := 45.0

var _next_decision := 0


func situation_name() -> StringName:
	return &"Neutral"


func applies(_cpu: CpuController) -> bool:
	return true


func update(cpu: CpuController) -> void:
	if not cpu.can_replan() or not cpu.can_act():
		return
	if not cpu.has_target():
		if cpu.plan.is_empty():
			cpu.plan.wait(10)
		return
	if cpu.frame < _next_decision:
		return
	_next_decision = cpu.frame + cpu.params.decision_interval + cpu.rng.randi_range(0, 2)
	_think(cpu)


func _think(cpu: CpuController) -> void:
	var me := cpu.me
	var t := cpu.target
	var stage := cpu.stage
	var stats := cpu.fighter.stats
	var p := cpu.params
	var aggression := cpu.personality.aggression
	var patience := cpu.personality.patience
	var tactics: Array[CpuSituation.Tactic] = []
	var interval := p.decision_interval

	if t.intangible_left < 8:
		for option in cpu.hit_options(cpu.approaches_now(), maxi(interval, 12) + 6, false):
			var utility := cpu.option_value(option) + 1.0 + aggression * 0.5
			# Low levels lean on dash attacks, like Melee CPUs.
			if option.approach == MoveBook.Approach.DASH and p.move_pool <= 2:
				utility += 1.0
			if not _lands_on_stage(cpu, option) or _runs_into_hazard(cpu, option):
				continue
			tactics.append(Tactic.new(StringName("attack " + option.profile.slot), utility,
					func(plan: InputPlan) -> void: cpu.build_attack(plan, option), true, option))

	var direction := cpu.toward_target()
	var gap := cpu.gap_to_target()
	var zoning := cpu.personality.zoning if cpu.book.shoots else 0.0
	if t.intangible_left < 8 and gap > 20.0:
		for option in cpu.shot_options():
			tactics.append(Tactic.new(StringName("shoot " + option.profile.slot), 0.9 + zoning * 1.2 + cpu.option_value(option) * 0.4,
					func(plan: InputPlan) -> void: cpu.build_attack(plan, option), true, option))
	if cpu.needs_refill() and gap > 35.0 and cpu.fighter.grounded:
		tactics.append(Tactic.new(&"refill", 1.8 + zoning, func(plan: InputPlan) -> void: plan.tilt(cpu.book.supplied.slot, me.facing)))
	_add_specials(cpu, gap, tactics)
	var their_reach := cpu.target_book.quick_reach(12)
	var my_reach := cpu.book.quick_reach(12)
	var ideal := their_reach + 4.0
	if my_reach > their_reach:
		ideal = (my_reach + their_reach) * 0.5 + 2.0
	ideal += cpu.spacing_noise() - aggression * 6.0 + zoning * ZONING_DISTANCE
	if t.is_shielding() and p.move_pool >= CpuController.GRAB_TIER and cpu.book.get_profile(Moveset.GRAB):
		# A shield is an invitation to walk up and grab.
		ideal = minf(ideal, cpu.book.get_profile(Moveset.GRAB).reach.end.x - me.hurt_half_width() - 3.0)
	if t.charging and t.move and t.move.charge_trigger.z > 0.0 and p.move_pool >= CpuController.GRAB_TIER:
		# Open jaws: stay out of them.
		ideal = maxf(ideal, t.move.charge_trigger.x + t.move.charge_trigger.z + 6.0)
	ideal = maxf(ideal, 2.0)
	var hazard_room := HazardSituation.room_before(cpu, direction)
	var room_toward := minf(stage.edge_distance_toward(me.position.x, direction), hazard_room)
	var room_away := stage.edge_distance_toward(me.position.x, -direction)
	var on_main := absf(me.position.y - stage.ground_at(me.position.x).z) < 2.0
	var beyond := stage.ground_beyond(me.position.x, direction)
	var apart := beyond != Vector3.INF and (t.position.x - stage.ground_at(me.position.x).y if direction > 0 else stage.ground_at(me.position.x).x - t.position.x) > 0.0

	if cpu.fighter.grounded:
		var above := t.position.y - me.position.y
		if above > 18.0 and t.grounded and absf(t.position.x - me.position.x) < 50.0:
			tactics.append(Tactic.new(&"jump up", 1.0 + aggression * 0.5,
					func(plan: InputPlan) -> void: plan.full_hop(direction * 0.6, 20), true))
		if not on_main and above < -15.0 and stage.ground_below(me.position - Vector2(0.0, 4.0)) > -INF and (cpu.fighter.state is IdleState or cpu.fighter.state is WalkState):
			tactics.append(Tactic.new(&"drop down", 1.2 + aggression * 0.3, func(plan: InputPlan) -> void: plan.drop_through()))
		if stage.wall_ahead(me.position, direction, stats.radius + 12.0):
			tactics.append(Tactic.new(&"hop out", 1.6 + aggression * 0.6,
					func(plan: InputPlan) -> void: plan.full_hop(direction, 14), true))
		var hazard_ahead := HazardSituation.zone_ahead(cpu, direction)
		if hazard_room < CROSS_ROOM and cpu.hazard_in == 0 and gap > hazard_room + hazard_ahead.size.x \
				and hazard_ahead.size.x < HOP_OVER and hazard_ahead.end.y < 20.0:
			tactics.append(Tactic.new(&"hop over the hazard", 1.4 + aggression * 0.6,
					func(plan: InputPlan) -> void: plan.full_hop(direction, 30), true))
		if apart and room_toward < CROSS_ROOM and hazard_room == INF:
			# Jumping room: over the gap to the ground the opponent is on.
			tactics.append(Tactic.new(&"cross the gap", 1.6 + aggression * 0.8,
					func(plan: InputPlan) -> void: plan.full_hop(direction, 30), true))
		if gap > ideal + 6.0:
			var run_frames := _run_frames(stats, room_toward, interval + 4, stage.grip)
			if gap > ideal + 25.0 and run_frames > 0:
				tactics.append(Tactic.new(&"run in", 1.1 + aggression * 1.2 + (gap - ideal) / 40.0,
						func(plan: InputPlan) -> void: plan.dash(direction, run_frames), true))
			var walk_frames := _walk_frames(stats, room_toward, interval + 2, gap - ideal)
			if walk_frames > 0:
				tactics.append(Tactic.new(&"walk in", 1.0 + aggression * 0.8 + (gap - ideal) / 50.0,
						func(plan: InputPlan) -> void: plan.walk(direction, walk_frames), true))
		elif gap < ideal - 6.0 and not t.is_committed():
			var back_frames := _walk_frames(stats, room_away, interval + 2, ideal - gap)
			if back_frames > 0:
				tactics.append(Tactic.new(&"back off", 0.6 + (ideal - gap) / 20.0 - aggression,
						func(plan: InputPlan) -> void: plan.walk(-direction, back_frames)))
			if p.move_pool >= 2:
				var frames := cpu.rng.randi_range(6, 14)
				tactics.append(Tactic.new(&"shield bait", 0.4 + patience * 0.3,
						func(plan: InputPlan) -> void: plan.shield(frames)))
		if p.move_pool >= 7 and room_toward > 40.0 and room_away > 40.0 and gap < ideal + 30.0:
			var times := cpu.rng.randi_range(2, 3)
			tactics.append(Tactic.new(&"dash dance", 0.7, func(plan: InputPlan) -> void:
				plan.dash_dance(direction, times, stats.dash_frames / 2 + 1)))
		var facing_away := me.facing != direction
		tactics.append(Tactic.new(&"wait", 0.5 + patience * 0.4 - aggression * 0.4, func(plan: InputPlan) -> void:
			if facing_away:
				plan.turn(direction)
			plan.wait(interval)))
	else:
		# Airborne and free: drift toward the opponent, or back over the stage.
		var drift := float(direction)
		if stage.edge_distance(me.position.x) < 10.0 and not apart:
			drift = float(cpu.toward_stage())
		tactics.append(Tactic.new(&"drift", 1.0, func(plan: InputPlan) -> void: plan.hold(interval, Vector2(drift, 0.0))))
		if p.move_pool >= 3 and me.velocity().y <= 0.0 and not me.fast_falling and gap > 20.0 \
				and stage.ground_below(me.position) > -INF:
			tactics.append(Tactic.new(&"fast fall", 0.8 + aggression * 0.5, func(plan: InputPlan) -> void: plan.fast_fall(drift)))
	cpu.use(cpu.pick(tactics))


## Specials that aren't a matter of reach: waiting in a trap for somebody on the
## way in, creeping up on somebody, and getting ready for a harder hit.
func _add_specials(cpu: CpuController, gap: float, tactics: Array[CpuSituation.Tactic]) -> void:
	if cpu.params.move_pool < 3 or not cpu.fighter.grounded:
		return
	var t := cpu.target
	var facing := cpu.toward_target()
	var closing := -signf(t.position.x - cpu.me.position.x) * t.velocity().x
	var trap := cpu.book.trap
	if trap and gap > 6.0 and gap < 75.0 and (closing > 0.3 or not t.grounded):
		var wait := roundi(clampf(gap / maxf(closing, 1.0), 10.0, 60.0)) + cpu.rng.randi_range(10, 30)
		tactics.append(Tactic.new(&"trap", 0.6 + cpu.personality.patience * 0.7, func(plan: InputPlan) -> void:
			if cpu.me.facing != facing:
				plan.turn(facing)
			plan.held_special(InputPlan.special_stick(trap.slot, facing), trap.move.charge_frame + wait)))
	var creep := cpu.book.creep
	if creep and gap > 4.0 and gap < 45.0 and t.grounded:
		# Along the ground until they're over its nose, or it has been long enough.
		var close := creep.reach.end.x - 3.0
		var unseen := func() -> bool: return (cpu.target.position.x - cpu.me.position.x) * facing - cpu.target.hurt_half_width() > close
		tactics.append(Tactic.new(&"creep up", 0.6 + cpu.personality.aggression * 0.3 + cpu.personality.patience * 0.3, func(plan: InputPlan) -> void:
			plan.special(InputPlan.special_stick(creep.slot, facing))
			plan.hold(creep.move.charge_frame, Vector2(facing * InputPlan.WALK_TILT, 0.0), InputPlan.SPECIAL)
			plan.hold_while(unseen, creep.move.charge_max, Vector2(facing, 0.0), InputPlan.SPECIAL), true))
	var booster := cpu.book.booster
	if booster and cpu.fighter.boost <= 1.0 and gap > 45.0:
		tactics.append(Tactic.new(&"power up", 1.5, func(plan: InputPlan) -> void:
			plan.special(InputPlan.special_stick(booster.slot, facing)).wait(booster.total)))


	var pounce := cpu.book.pounce
	if pounce and gap > pounce.reach.end.x and gap < 90.0 and t.grounded:
		# Winding up as long as it takes to get there in one leap.
		var plain := pounce.max_extent - pounce.reach.end.x
		var share := clampf((gap + 6.0 - pounce.reach.end.x) / maxf(plain, 1.0) - 1.0, 0.0, pounce.move.charge_reach - 1.0) / (pounce.move.charge_reach - 1.0)
		var room := cpu.stage.edge_distance_toward(cpu.me.position.x, facing)
		if room > gap + 25.0:
			tactics.append(Tactic.new(&"pounce", 1.0 + cpu.personality.aggression * 0.6, func(plan: InputPlan) -> void:
				if cpu.me.facing != facing:
					plan.turn(facing)
				plan.held_special(InputPlan.special_stick(pounce.slot, facing), pounce.move.charge_frame + roundi(share * pounce.move.charge_max)), true))
	var charge := cpu.book.charge
	if charge and not charge.move.loop_rehits and gap > 25.0 and gap < 95.0 and absf(t.position.y - cpu.me.position.y) < 12.0 \
			and cpu.stage.edge_distance_toward(cpu.me.position.x, facing) > gap + 30.0:
		tactics.append(Tactic.new(&"charge", 1.0 + cpu.personality.aggression * 0.6, func(plan: InputPlan) -> void:
			cpu.build_attack(plan, MoveBook.Option.new(charge, MoveBook.Approach.STAND, facing, charge.startup, 0)), true))
	var fury := cpu.book.fury
	if fury and cpu.fighter.rage_left == 0 and gap > 40.0 and cpu.me.percent < 110.0:
		tactics.append(Tactic.new(&"see red", 1.0 + cpu.personality.risk * 0.8 + t.percent / 100.0, func(plan: InputPlan) -> void:
			plan.special(InputPlan.special_stick(fury.slot, facing)).wait(fury.total)))
	var nap := cpu.book.nap
	if nap and gap > 60.0 and cpu.me.percent > 25.0 and cpu.fighter.healed < SmashFormulas.HEAL_LIMIT:
		var alone := func() -> bool: return cpu.gap_to_target() > 28.0
		tactics.append(Tactic.new(&"nap", 1.3 + cpu.personality.patience * 0.6 + minf(cpu.me.percent / 100.0, 1.0), func(plan: InputPlan) -> void:
			plan.hold(1, InputPlan.special_stick(nap.slot, facing), InputPlan.SPECIAL)
			plan.hold(nap.move.loop_from, Vector2.ZERO, InputPlan.SPECIAL)
			plan.hold_while(alone, nap.move.charge_max, Vector2.ZERO, InputPlan.SPECIAL)
			plan.hold(1)))
	var gust := cpu.book.gust
	if gust and gap < 30.0 and cpu.me.facing == facing \
			and (cpu.stage.is_offstage(t.position) or cpu.stage.edge_distance_toward(t.position.x, facing) < 25.0):
		tactics.append(Tactic.new(&"blow away", 1.2 + cpu.personality.patience * 0.4, func(plan: InputPlan) -> void:
			plan.special(InputPlan.special_stick(gust.slot, facing)).wait(gust.total)))


## Whether a jumping approach comes down on the stage (no accidental trips offstage).
func _lands_on_stage(cpu: CpuController, option: MoveBook.Option) -> bool:
	if option.approach != MoveBook.Approach.SHORT_HOP and option.approach != MoveBook.Approach.FULL_HOP:
		return true
	var path := cpu.path_after(option)
	return not cpu.stage.is_offstage(path[mini(option.delay + option.profile.total + 10, path.size() - 1)])


## Whether an attack would carry it into a hazard it has noticed.
func _runs_into_hazard(cpu: CpuController, option: MoveBook.Option) -> bool:
	var direction := cpu.toward_target()
	var room := HazardSituation.room_before(cpu, direction)
	var busy := option.delay + option.profile.total
	if room == INF or cpu.hazard_in > busy:
		return false
	var path := cpu.path_after(option)
	var travelled := 0.0
	if not path.is_empty():
		travelled = (path[mini(busy, path.size() - 1)].x - cpu.me.position.x) * direction
	elif option.approach == MoveBook.Approach.DASH:
		travelled = cpu.fighter.stats.run_speed * option.delay + option.profile.reach.end.x
	return travelled > room - HazardSituation.MARGIN


## Frames it can hold a dash and run toward an edge [param room] units away
## and still stop on the stage (dash, run, then the skid), up to [param limit].
static func _run_frames(stats: FighterStats, room: float, limit: int, grip: float) -> int:
	var dash := stats.initial_dash_speed * stats.dash_frames
	var skid := stats.run_speed * stats.run_speed / (2.0 * stats.traction * grip)
	var budget := room - 12.0 - dash - skid
	if budget < 0.0:
		return 0
	return mini(stats.dash_frames + floori(budget / stats.run_speed), limit)


## Frames of walking toward an edge [param room] units away, covering at most
## [param wanted] units, up to [param limit].
static func _walk_frames(stats: FighterStats, room: float, limit: int, wanted: float) -> int:
	var speed := stats.walk_speed * InputPlan.WALK_TILT
	var frames := floori(minf(room - 10.0, wanted + 4.0) / speed)
	return clampi(frames, 0, limit)
