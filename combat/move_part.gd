class_name MovePart
extends Resource
## One stretch of a move that goes on only while its button is pressed again:
## a headbutt, and another, and another (see [member MoveData.parts]). A part
## starts where the one before it ends. Left alone, it plays to its last frame,
## which is where its own recovery belongs, and the move is over.

## Last frame of this part, recovery included.
@export var last_frame := 30
## Pressing the button again between these frames leads on: on [member press_to]
## the move jumps to the next part. 0 for the last part.
@export var press_from := 0
@export var press_to := 0
## Pressing too early spoils it, so mashing doesn't work: the press has to be on the beat.
@export var on_the_beat := false
