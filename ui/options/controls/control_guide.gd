class_name ControlGuide
## What the page about the controls tells: the things a player can do, their colours
## (which are those of the touch buttons) and what's worth knowing about each.

enum Device { KEYBOARD, GAMEPAD, TOUCH }

const MOVE := &"move"
const JUMP := &"jump"
const ATTACK := &"attack"
const SPECIAL := &"special"
const SHIELD := &"shield"
const GRAB := &"grab"
const SMASH := &"smash"
const WALK := &"walk"
const PAUSE := &"pause"

## Those with a card, in order.
const CARDS: Array[StringName] = [MOVE, JUMP, ATTACK, SPECIAL, SHIELD, GRAB, SMASH, WALK]
const NAMES: Dictionary[StringName, String] = {
	MOVE: "Move", JUMP: "Jump", ATTACK: "Attack", SPECIAL: "Special", SHIELD: "Shield", GRAB: "Grab",
	SMASH: "Smash", WALK: "Walk", PAUSE: "Pause",
}
const COLORS: Dictionary[StringName, Color] = {
	MOVE: Color(1.0, 0.92, 0.78), JUMP: Color(0.5, 0.86, 0.48), ATTACK: Color(1.0, 0.47, 0.36), SPECIAL: Color(0.44, 0.68, 1.0),
	SHIELD: Color(0.78, 0.63, 1.0), GRAB: Color(1.0, 0.81, 0.32), SMASH: Color(1.0, 0.5, 0.72), WALK: Color(0.42, 0.84, 0.8),
	PAUSE: Color(0.76, 0.69, 0.6),
}
const _TIPS: Dictionary[StringName, String] = {
	MOVE: "Down in the air falls faster, and on a platform drops through.",
	JUMP: "Again in the air for a second jump.",
	ATTACK: "Every direction is another move, on the ground and in the air.",
	SPECIAL: "Four moves, one per direction. With up, it brings you home.",
	SHIELD: "Add a direction to dodge. Tap it as you crash to land on your feet.",
	GRAB: "Goes through shields. Then a direction throws, attack pummels.",
}
const _SMASH_TIPS: Array[String] = [
	"With a direction, for the hardest hits. Hold it to charge.",
	"The hardest hits. Or flick and attack at once, and hold to charge.",
	"Flick and attack at once, for the hardest hits. Hold to charge.",
]
const _WALK_TIPS: Array[String] = [
	"Hold it to walk instead of run, and for quick, light attacks.",
	"Tilt the stick only a little. That's for light attacks too.",
	"Push the stick only a little. That's for light attacks too.",
]


static func tip(what: StringName, device: Device) -> String:
	match what:
		SMASH:
			return _SMASH_TIPS[device]
		WALK:
			return _WALK_TIPS[device]
	return _TIPS[what]


## The actions in the Input Map behind [param what], for the player of [param by]. Up, left, down and right.
static func actions(what: StringName, by: PlayerActions) -> Array[StringName]:
	match what:
		MOVE:
			return [by.up, by.left, by.down, by.right]
		SMASH:
			return [by.smash, by.cstick_up, by.cstick_left, by.cstick_down, by.cstick_right]
		PAUSE:
			return [InputActions.PAUSE]
	return [StringName("p%d_%s" % [by.slot, what])]
