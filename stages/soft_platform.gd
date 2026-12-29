class_name SoftPlatform
extends StagePiece
## A pass-through platform: fighters jump up through it, land on it from above
## and drop through it by flicking down. Needs a [BoxShape3D] child collision
## shape; the platform's top is the top of that box.
##
## Godot's 3D physics has no one-way collision, so each [Fighter] toggles a
## collision exception with every soft platform each frame
## (see [method Fighter._update_platform_collisions]).


func _layer() -> int:
	return PhysicsLayers.PLATFORM
