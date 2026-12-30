class_name MoveMotion
extends Resource
## One more stretch of motion in a move, besides the one [MoveData] has of its
## own: the second hop, the dive after the leap (see [member MoveData.more_motions]).

@export var start_frame := 1
@export var end_frame := 10
## Velocity in units/frame. +x is the facing direction.
@export var velocity := Vector2.ZERO
## [member velocity] is only the push it starts with; gravity does the rest.
@export var gravity := false


func is_active(frame: int) -> bool:
	return frame >= start_frame and frame <= end_frame
