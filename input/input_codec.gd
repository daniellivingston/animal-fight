class_name InputCodec
## Packs an [InputFrame] into 24 bits, for sending over the network and for
## saving in a rollback snapshot.
##
## The sticks lose precision: the control stick is rounded to 32nds (which
## [Vector2] holds exactly, so both sides of a match compute with the same
## numbers), and the C-stick to its direction. Online, every fighter plays from
## packed inputs, the local one too. Coarser sticks also change less often, so
## fewer of the other player's inputs are predicted wrong.
##
## Bits, lowest first: stick x (7), stick y (7), C-stick direction (3), then one
## each for attack, special, jump, shield, grab, smash and tap jump.

const BITS := 24
const NEUTRAL := (_STICK_STEPS << 0) | (_STICK_STEPS << 7)
## The bits of every button that acts when it's pressed (all but tap jump, a setting).
const BUTTONS := _ATTACK | _SPECIAL | _JUMP | _SHIELD | _GRAB | _SMASH

const _STICK_STEPS := 32
const _ATTACK := 1 << 17
const _SPECIAL := 1 << 18
const _JUMP := 1 << 19
const _SHIELD := 1 << 20
const _GRAB := 1 << 21
const _SMASH := 1 << 22
const _TAP_JUMP := 1 << 23
const _CSTICK: Array[Vector2] = [Vector2(0, 0), Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]


static func pack(frame: InputFrame) -> int:
	var bits := _pack_axis(frame.stick.x) | _pack_axis(frame.stick.y) << 7
	var c := frame.cstick
	if c.length() >= InputTracker.FLICK_TO:
		var direction := (1 if c.x > 0.0 else 2) if absf(c.x) >= absf(c.y) else (3 if c.y > 0.0 else 4)
		bits |= direction << 14
	if frame.attack:
		bits |= _ATTACK
	if frame.special:
		bits |= _SPECIAL
	if frame.jump:
		bits |= _JUMP
	if frame.shield:
		bits |= _SHIELD
	if frame.grab:
		bits |= _GRAB
	if frame.smash:
		bits |= _SMASH
	if frame.tap_jump:
		bits |= _TAP_JUMP
	return bits


static func unpack(bits: int) -> InputFrame:
	var frame := InputFrame.new()
	frame.stick = Vector2(_unpack_axis(bits), _unpack_axis(bits >> 7))
	frame.cstick = _CSTICK[mini((bits >> 14) & 7, 4)]
	frame.attack = bits & _ATTACK != 0
	frame.special = bits & _SPECIAL != 0
	frame.jump = bits & _JUMP != 0
	frame.shield = bits & _SHIELD != 0
	frame.grab = bits & _GRAB != 0
	frame.smash = bits & _SMASH != 0
	frame.tap_jump = bits & _TAP_JUMP != 0
	return frame


static func _pack_axis(value: float) -> int:
	return clampi(roundi(value * _STICK_STEPS), -_STICK_STEPS, _STICK_STEPS) + _STICK_STEPS


static func _unpack_axis(bits: int) -> float:
	return clampf(float((bits & 127) - _STICK_STEPS) / _STICK_STEPS, -1.0, 1.0)
