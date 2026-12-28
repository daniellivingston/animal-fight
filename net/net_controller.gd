class_name NetController
extends FighterController
## Plays the input [RollbackSession] chose for this frame: the local player's
## (after the input delay), or the other player's, received or predicted.

## This frame's input, packed by [InputCodec].
var packed := InputCodec.NEUTRAL


func poll(_fighter: Fighter) -> InputFrame:
	return InputCodec.unpack(packed)
