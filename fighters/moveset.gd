class_name Moveset
extends Resource
## A fighter's attacks, one [MoveData] per input slot. Empty slots do nothing.

const JAB := &"jab"
const FORWARD_TILT := &"forward_tilt"
const UP_TILT := &"up_tilt"
const DOWN_TILT := &"down_tilt"
const DASH_ATTACK := &"dash_attack"
const FORWARD_SMASH := &"forward_smash"
const UP_SMASH := &"up_smash"
const DOWN_SMASH := &"down_smash"
const NEUTRAL_AIR := &"neutral_air"
const FORWARD_AIR := &"forward_air"
const BACK_AIR := &"back_air"
const UP_AIR := &"up_air"
const DOWN_AIR := &"down_air"
const NEUTRAL_SPECIAL := &"neutral_special"
const SIDE_SPECIAL := &"side_special"
const UP_SPECIAL := &"up_special"
const DOWN_SPECIAL := &"down_special"
const GRAB := &"grab"
const DASH_GRAB := &"dash_grab"
const PUMMEL := &"pummel"
const FORWARD_THROW := &"forward_throw"
const BACK_THROW := &"back_throw"
const UP_THROW := &"up_throw"
const DOWN_THROW := &"down_throw"
const SPECIAL_THROW := &"special_throw"
const REFILL := &"refill"
## Every slot. Saved states count by this order, so only add at the end.
const SLOTS: Array[StringName] = [
	JAB, FORWARD_TILT, UP_TILT, DOWN_TILT, DASH_ATTACK, FORWARD_SMASH, UP_SMASH, DOWN_SMASH,
	NEUTRAL_AIR, FORWARD_AIR, BACK_AIR, UP_AIR, DOWN_AIR, NEUTRAL_SPECIAL, SIDE_SPECIAL, UP_SPECIAL, DOWN_SPECIAL,
	GRAB, DASH_GRAB, PUMMEL, FORWARD_THROW, BACK_THROW, UP_THROW, DOWN_THROW, SPECIAL_THROW, REFILL,
]

@export_group("Ground")
@export var jab: MoveData
@export var forward_tilt: MoveData
@export var up_tilt: MoveData
@export var down_tilt: MoveData
@export var dash_attack: MoveData

@export_group("Smash")
@export var forward_smash: MoveData
@export var up_smash: MoveData
@export var down_smash: MoveData

@export_group("Aerial")
@export var neutral_air: MoveData
@export var forward_air: MoveData
@export var back_air: MoveData
@export var up_air: MoveData
@export var down_air: MoveData

@export_group("Special")
@export var neutral_special: MoveData
@export var side_special: MoveData
@export var up_special: MoveData
@export var down_special: MoveData
## Comes out instead of a move whose [member MoveData.supply] has run out.
@export var refill: MoveData
## The throw after a special move's catch (see [member HitboxData.special_catch]).
@export var special_throw: MoveData

@export_group("Grab")
@export var grab: MoveData
@export var dash_grab: MoveData
@export var pummel: MoveData
@export var forward_throw: MoveData
@export var back_throw: MoveData
@export var up_throw: MoveData
@export var down_throw: MoveData


## The special that sends the fighter into a rage, or null.
func fury() -> MoveData:
	for special: MoveData in [neutral_special, side_special, down_special]:
		if special and special.rage > 0:
			return special
	return null


static func is_special(slot: StringName) -> bool:
	return slot == NEUTRAL_SPECIAL or slot == SIDE_SPECIAL or slot == UP_SPECIAL or slot == DOWN_SPECIAL


## The move in [param slot] (one of the constants above), or null.
func get_move(slot: StringName) -> MoveData:
	return get(slot) as MoveData
