class_name FighterState
extends RefCounted
## Base class for fighter states (Smash "actions" such as idle, dash, jumpsquat
## or hitstun).
##
## A state runs one frame per [method update]. It reads [member Fighter.input],
## sets [member Fighter.velocity_self] and changes state through
## [method Fighter.change_state]. The fighter moves after [method update].
## Overrides below tell the fighter how to treat the state (edge behaviour,
## ledge grabs, intangibility).

var fighter: Fighter
## Frame number within the state. Frame 1 is the frame the state was entered;
## [method update] first runs with frame 2.
var frame := 1


func _init(p_fighter: Fighter) -> void:
	fighter = p_fighter


func state_name() -> StringName:
	return &"State"


func enter() -> void:
	pass


func exit() -> void:
	pass


## One frame of logic.
func update() -> void:
	pass


## Called instead of [method update] while hitlag freezes the fighter: a button
## pressed then would be missed otherwise.
func listen() -> void:
	pass


## The fighter touched the ground this frame.
func on_landed() -> void:
	fighter.land()


## The fighter left the ground without jumping (walked or got pushed off).
func on_left_ground() -> void:
	fighter.change_state(AirState.new(fighter))


## Grounded states that shouldn't slide off platform edges return true.
func stops_at_edges() -> bool:
	return false


func can_grab_ledge() -> bool:
	return false


## Whether the state can grab a ledge while moving upward (recovery moves).
func grabs_ledge_while_rising() -> bool:
	return false


## States that place the fighter directly (ledge, KO) skip the physics move.
func controls_position() -> bool:
	return false


func is_intangible() -> bool:
	return false


## Frames left before the fighter can act on its own: 0 means it acts on its
## next frame. Hitlag counts. Airborne states that end on landing only count
## what's known so far (the landing lag, not the fall). Shown in the training
## overlay as frame advantage, and read by CPUs for punish windows.
func frames_until_actionable() -> int:
	return 0


## Frames of intangibility left from this state (not counting ledge or respawn
## intangibility, see [member Fighter.intangible_frames]).
func intangible_frames_left() -> int:
	return 0


## The state's own fields as plain values (numbers, vectors, names, arrays), for
## [method Fighter.save_state]. Other fighters are saved as their player slot,
## moves and hitboxes as their moveset slot and index. States with fields
## override this and [method load_fields]; [member frame] is saved for them.
func save_fields() -> Array:
	return []


## Restores what [method save_fields] returned. [param fighters] is everyone in
## the match, in player order. Must not touch the fighter: it has its own save.
func load_fields(_fields: Array, _fighters: Array[Fighter]) -> void:
	pass
