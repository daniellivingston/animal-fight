class_name StageHazard
extends Node3D
## Base for the part of a stage that joins the fight: an animal, a geyser, a
## train. Put one under a [Stage]; it is found automatically and stepped by
## [FightSimulation] after the fighters' own hits.
##
## Every hazard gives a warning of 1.5-2 seconds first, and players can switch
## hazards off. The simulation part has to be deterministic: no [code]randf()[/code], and
## everything that changes goes through [method save_state] and [method load_state],
## because online play replays frames.

## Off: it stays harmless scenery.
var enabled := true


## Back to the start of a fight.
func reset() -> void:
	pass


## Simulates one frame, after the fighters' hits have been resolved.
func step(_fighters: Array[Fighter], _damage_multiplier: float) -> void:
	pass


## What changes during a fight, as integers.
func save_state() -> Array:
	return []


func load_state(_state: Array) -> void:
	pass


## Updates the visuals to the simulation, once per drawn frame.
func sync_visuals() -> void:
	pass


## Where it can hit, in units (position is the bottom-left corner).
func danger_zone() -> Rect2:
	return Rect2()


## Frames since the warning started, or -1 while there's nothing to see.
func warned_for() -> int:
	return -1


## Frames until it can hit, 0 while it does, or -1 when it isn't about to.
func danger_in() -> int:
	return -1
