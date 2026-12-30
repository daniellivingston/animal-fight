class_name FightSimulation
extends RefCounted
## The rules of a fight, one frame at a time: advances every fighter, resolves
## hits between them, lets the stage's hazard act, pushes overlapping fighters
## apart and KOs those outside the blast zone. No visuals, no input devices.
##
## The whole state can be saved and loaded, so online play ([RollbackSession])
## can go back a few frames and play them again with the right inputs.

## Push between overlapping grounded fighters, units/frame.
const SEPARATION_SPEED := 0.4

var stage: Stage
## Everyone fighting, in player order ([member Fighter.player_slot] is the index plus 1).
var fighters: Array[Fighter] = []


func _init(p_stage: Stage, p_fighters: Array[Fighter]) -> void:
	stage = p_stage
	fighters = p_fighters


## Simulates one Smash frame. Fighters read their controllers.
func step() -> void:
	for fighter in fighters:
		fighter.tick()
	var damage_ratio := SmashFormulas.ONE_ON_ONE_DAMAGE if fighters.size() == 2 else 1.0
	HitResolver.resolve(fighters, damage_ratio)
	if stage.hazard:
		stage.hazard.step(fighters, damage_ratio)
	_separate_fighters()
	for fighter in fighters:
		if not fighter.state is KOState and fighter.is_outside_blast_zone(stage.blast_zone):
			fighter.knock_out()


## A snapshot as plain values: one array per fighter, then the hazard's (empty
## on stages without one).
func save_state() -> Array:
	var state: Array = []
	for fighter in fighters:
		state.append(fighter.save_state())
	state.append(stage.hazard.save_state() if stage.hazard else [])
	return state


func load_state(state: Array) -> void:
	for i in fighters.size():
		fighters[i].load_state(state[i], fighters)
	if stage.hazard:
		stage.hazard.load_state(state[fighters.size()])


## A number that two copies of a match agree on while their snapshots do.
## Positions and speeds are rounded to 1/100 unit: devices can differ in a
## float's last digit, which doesn't matter until it adds up.
static func checksum(state: Array) -> int:
	var values: Array[int] = []
	for fighter: Array in state.slice(0, -1):
		var position: Vector3 = fighter[4]
		var speed: Vector2 = fighter[7] + fighter[8]
		values.append_array([fighter[0], fighter[1], fighter[6], fighter[12], fighter[16], fighter[17],
				fighter[20], fighter[21], roundi(position.x * 1000.0), roundi(position.y * 1000.0),
				roundi(speed.x * 100.0), roundi(speed.y * 100.0), roundi(fighter[14] * 100.0), roundi(fighter[15] * 100.0),
				fighter[41]])
		for shot: Array in fighter[40]:
			var at: Vector2 = shot[4]
			values.append_array([shot[3], shot[6], roundi(at.x * 100.0), roundi(at.y * 100.0)])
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
