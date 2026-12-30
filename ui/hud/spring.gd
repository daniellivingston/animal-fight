class_name Spring
extends RefCounted
## A number on a spring: kicked, it swings around where it rests until it calms down.
## For small reactions of the display; nothing in a fight may depend on it.

var value := 0.0
var speed := 0.0
## How quickly it swings, and how quickly that dies down.
var stiffness := 420.0
var damping := 13.0


func _init(p_stiffness := 420.0, p_damping := 13.0) -> void:
	stiffness = p_stiffness
	damping = p_damping


## Moves on by [param delta] seconds and returns the value. It rests at [param rest].
func step(delta: float, rest := 0.0) -> float:
	# In small steps, so that a slow frame doesn't throw it off.
	var steps := clampi(ceili(delta / 0.008), 1, 12)
	var part := minf(delta, 0.1) / steps
	for i in steps:
		speed += ((rest - value) * stiffness - speed * damping) * part
		value += speed * part
	return value


func calm(at := 0.0) -> void:
	value = at
	speed = 0.0
