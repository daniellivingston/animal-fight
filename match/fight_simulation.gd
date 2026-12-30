class_name FightSimulation
extends RefCounted
## The rules of a fight, one frame at a time: advances every fighter, resolves
## hits between them, lets the stage's hazard act, pushes overlapping fighters
## apart, KOs those outside the blast zone and decides who has won ([MatchRules]).
## No visuals, no input devices.
##
## A fight goes from COUNTDOWN to FIGHT to OVER. When nobody is ahead at the
## end, a BREAK leads to sudden death: another countdown, everybody at 300%.
## Training is a FIGHT that never ends.
##
## The whole state can be saved and loaded, so online play ([RollbackSession])
## can go back a few frames and play them again with the right inputs.

## Push between overlapping grounded fighters, units/frame.
const SEPARATION_SPEED := 0.4

enum Phase { COUNTDOWN, FIGHT, BREAK, OVER }

## Length of the countdown ("3, 2, 1"), of the one before sudden death, and of
## the pause in which everybody sees that it's a draw.
const COUNTDOWN_FRAMES := 150
const SHORT_COUNTDOWN_FRAMES := 60
const BREAK_FRAMES := 120

var stage: Stage
## Everyone fighting, in player order ([member Fighter.player_slot] is the index plus 1).
var fighters: Array[Fighter] = []
var rules := MatchRules.endless()

var phase := Phase.FIGHT
## Frames since the phase began.
var phase_frame := 0
## Frames fought, not counting countdowns, breaks and sudden death.
var clock := 0
var sudden_death := false
## Index of who won, or -1 while it's undecided.
var winner := -1

# The stage's own blast zone, before sudden death closes it.
var _blast_zone: Rect2


func _init(p_stage: Stage, p_fighters: Array[Fighter]) -> void:
	stage = p_stage
	fighters = p_fighters
	_blast_zone = stage.blast_zone


## Starts a fight with [param p_rules]: everybody at their spawn point with 0% and no
## falls, and a countdown unless it's training.
func begin(p_rules: MatchRules) -> void:
	rules = p_rules
	clock = 0
	winner = -1
	sudden_death = false
	for fighter in fighters:
		fighter.reset_totals()
	_place_fighters()
	_enter(Phase.FIGHT if rules.is_endless() else Phase.COUNTDOWN)
	_direct()


## Whether the result is in. Fighters no longer listen to their controllers.
func is_over() -> bool:
	return phase == Phase.OVER


## Lives fighter [param index] has left, counting the one it's on. -1 without stocks.
func stocks_left(index: int) -> int:
	if sudden_death:
		return 0 if fighters[index].state is KOState else 1
	return maxi(rules.stocks - fighters[index].falls, 0) if rules.stocks > 0 else -1


## Frames until time is up, or -1 without a clock.
func time_left() -> int:
	return maxi(rules.frames() - clock, 0) if rules.minutes > 0 else -1


## Frames until the countdown ends, or -1 when there's none.
func countdown_left() -> int:
	return _countdown() - phase_frame if phase == Phase.COUNTDOWN else -1


## Simulates one Smash frame. Fighters read their controllers.
func step() -> void:
	_advance_phase()
	for fighter in fighters:
		fighter.locked = phase != Phase.FIGHT
		fighter.out = phase > Phase.FIGHT or sudden_death or rules.stocks > 0 and fighter.falls >= rules.stocks
		fighter.tick()
	var damage_ratio := SmashFormulas.ONE_ON_ONE_DAMAGE if fighters.size() == 2 else 1.0
	HitResolver.resolve(fighters, damage_ratio)
	if stage.hazard:
		stage.hazard.step(fighters, damage_ratio)
	_separate_fighters()
	for fighter in fighters:
		if fighter.state is KOState or not fighter.is_outside_blast_zone(stage.blast_zone):
			continue
		if phase == Phase.FIGHT:
			fighter.knock_out()
		else:
			fighter.leave_stage()
	if phase == Phase.FIGHT:
		_judge()
	_direct()


## Tells the models what the fighters are doing outside of the fight itself: they
## arrive during the countdown, and the winner cheers. Follows from the phase, so it isn't saved.
func _direct() -> void:
	for i in fighters.size():
		fighters[i].arriving = phase_frame if phase == Phase.COUNTDOWN and not sudden_death else -1
		fighters[i].cheering = phase_frame if phase == Phase.OVER and i == winner else -1


#region Phases

func _enter(next: Phase) -> void:
	phase = next
	phase_frame = 0
	_pose_blast_zone()


func _countdown() -> int:
	return SHORT_COUNTDOWN_FRAMES if sudden_death else COUNTDOWN_FRAMES


func _advance_phase() -> void:
	phase_frame += 1
	match phase:
		Phase.COUNTDOWN:
			if phase_frame > _countdown():
				_enter(Phase.FIGHT)
		Phase.FIGHT:
			clock += 0 if sudden_death else 1
			_pose_blast_zone()
		Phase.BREAK:
			if phase_frame > BREAK_FRAMES:
				sudden_death = true
				_place_fighters()
				for fighter in fighters:
					fighter.percent = SmashFormulas.SUDDEN_DEATH_PERCENT
				_enter(Phase.COUNTDOWN)


## Ends the fight when only one fighter has stocks left or time is up. Then the
## fewest falls win. If that's a tie, there is no winner yet.
func _judge() -> void:
	if rules.is_endless() or fighters.size() < 2:
		return
	var standing: Array[int] = []
	for i in fighters.size():
		if stocks_left(i) != 0:
			standing.append(i)
	if standing.size() > 1:
		if sudden_death or time_left() != 0:
			return
		var fewest := fighters[standing[0]].falls
		for i in standing:
			fewest = mini(fewest, fighters[i].falls)
		standing = standing.filter(func(i: int) -> bool: return fighters[i].falls == fewest)
	if standing.size() == 1:
		winner = standing[0]
		_enter(Phase.OVER)
	else:
		_enter(Phase.BREAK)


func _place_fighters() -> void:
	if stage.hazard:
		stage.hazard.reset()
	for i in fighters.size():
		var fighter := fighters[i]
		fighter.spawn(stage.spawn_point(i))
		fighter.facing = 1 if fighter.global_position.x <= 0.0 else -1


## Sudden death doesn't last: after a while the blast zone closes in on the stage.
func _pose_blast_zone() -> void:
	stage.blast_zone = _closing_zone(phase_frame) if sudden_death and phase == Phase.FIGHT else _blast_zone


func _closing_zone(frame: int) -> Rect2:
	var t := clampf(float(frame - SmashFormulas.SUDDEN_DEATH_CLOSES_AFTER) / SmashFormulas.SUDDEN_DEATH_CLOSING, 0.0, 1.0)
	if t == 0.0:
		return _blast_zone
	var low := _blast_zone.position.lerp(stage.inner_zone().position, t)
	return Rect2(low, _blast_zone.end.lerp(stage.inner_zone().end, t) - low)

#endregion


## A snapshot as plain values: one array per fighter, then the hazard's (empty
## on stages without one), then the state of the match.
func save_state() -> Array:
	var state: Array = []
	for fighter in fighters:
		state.append(fighter.save_state())
	state.append(stage.hazard.save_state() if stage.hazard else [])
	state.append([phase, phase_frame, clock, int(sudden_death), winner])
	return state


func load_state(state: Array) -> void:
	for i in fighters.size():
		fighters[i].load_state(state[i], fighters)
	if stage.hazard:
		stage.hazard.load_state(state[fighters.size()])
	var progress: Array = state[fighters.size() + 1]
	phase = progress[0]
	phase_frame = progress[1]
	clock = progress[2]
	sudden_death = progress[3] != 0
	winner = progress[4]
	_pose_blast_zone()
	_direct()


## A number that two copies of a match agree on while their snapshots do.
## Positions and speeds are rounded to 1/100 unit: devices can differ in a
## float's last digit, which doesn't matter until it adds up.
static func checksum(state: Array) -> int:
	var values: Array[int] = []
	for fighter: Array in state.slice(0, -2):
		var position: Vector3 = fighter[4]
		var speed: Vector2 = fighter[7] + fighter[8]
		values.append_array([fighter[0], fighter[1], fighter[6], fighter[12], fighter[16], fighter[17],
				fighter[20], fighter[21], roundi(position.x * 1000.0), roundi(position.y * 1000.0),
				roundi(speed.x * 100.0), roundi(speed.y * 100.0), roundi(fighter[14] * 100.0), roundi(fighter[15] * 100.0),
				fighter[41]])
		for shot: Array in fighter[40]:
			var at: Vector2 = shot[4]
			values.append_array([shot[3], shot[6], roundi(at.x * 100.0), roundi(at.y * 100.0)])
	values.append_array(state[-2])
	values.append_array(state[-1])
	return hash(values) & 0xffffffff


## Grounded fighters standing in each other slowly push apart, as in Smash.
func _separate_fighters() -> void:
	for i in fighters.size():
		for j in range(i + 1, fighters.size()):
			var a := fighters[i]
			var b := fighters[j]
			if not a.grounded or not b.grounded or not a.visible or not b.visible:
				continue
			if _runs_through(a) or _runs_through(b):
				continue
			var dx := Units.to_units(b.global_position.x - a.global_position.x)
			var dy := Units.to_units(absf(b.global_position.y - a.global_position.y))
			var overlap := a.stats.half_width() + b.stats.half_width() - absf(dx)
			if overlap <= 0.0 or dy > a.stats.height * 0.5:
				continue
			var direction := signf(dx) if dx != 0.0 else 1.0
			a.velocity_push.x -= direction * SEPARATION_SPEED
			b.velocity_push.x += direction * SEPARATION_SPEED


static func _runs_through(fighter: Fighter) -> bool:
	var attack := fighter.current_attack()
	return attack != null and attack.move.passes_through and attack.move.is_in_motion(attack.frame)
