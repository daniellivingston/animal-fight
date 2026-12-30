class_name StageHazard
extends Node3D
## Base for the part of a stage that joins the fight: an animal, a geyser, a
## train. Put one under a [Stage]; it is found automatically and stepped by
## [FightSimulation] after the fighters' own hits. Most extend [TimedHazard].
##
## Every hazard gives a warning of 1.5-2 seconds first, and players can switch
## hazards off. The simulation part has to be deterministic: no [code]randf()[/code], and
## everything that changes goes through [method save_state] and [method load_state],
## because online play replays frames.

## Off: it stays harmless scenery, and the stage keeps still.
var enabled := true
## The stage it belongs to (set by [Stage]).
var stage: Stage


## Back to the start of a fight.
func reset() -> void:
	pass


## Simulates one frame, after the fighters' hits have been resolved.
func step(_fighters: Array[Fighter], _damage_multiplier: float) -> void:
	pass


## Puts the stage's moving pieces, wind and so on where the state says, and
## nothing else. Runs after every step, reset and load; fighters standing on a
## piece in [param riders] go along with it.
func pose(_riders: Array[Fighter]) -> void:
	pass


## What changes during a fight, as integers.
func save_state() -> Array:
	return []


func load_state(_state: Array) -> void:
	pass


## Updates the visuals to the simulation, once per drawn frame.
func sync_visuals() -> void:
	pass


## Height of the water it lets in at [param _x], in meters, or -INF. See [method Stage.water_at].
func water_at(_x: float) -> float:
	return -INF


## Where it can hit, in units (position is the bottom-left corner).
func danger_zone() -> Rect2:
	return Rect2()


## Separate threatened areas, in units. Most hazards have just one.
func danger_zones() -> Array[Rect2]:
	var zone := danger_zone()
	return [zone] if zone.has_area() else []


## Frames since the warning started, or -1 while there's nothing to see.
func warned_for() -> int:
	return -1


## Frames until it can hit, 0 while it does, or -1 when it isn't about to.
func danger_in() -> int:
	return -1


## Whether a shield helps against it. If not, CPUs leave the zone instead.
func blockable() -> bool:
	return true
