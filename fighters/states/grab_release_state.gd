class_name GrabReleaseState
extends FighterState
## Pushed apart after a grab ends without a throw. Both fighters are stuck for
## the same time, so neither has the advantage. A victim held past an edge pops
## off into the air instead.

var _away := 1


## [param other]: the fighter on the other side of the grab.
func _init(p_fighter: Fighter, other: Fighter) -> void:
	super(p_fighter)
	_away = 1 if p_fighter.global_position.x >= other.global_position.x else -1


func state_name() -> StringName:
	return &"GrabRelease"


func enter() -> void:
	var f := fighter
	f.input.clear_buffer()
	f.grab_immune_frames = SmashFormulas.GRAB_IMMUNITY_FRAMES
	f.facing = -_away
	if not f.grounded and f.has_ground_below():
		f.grounded = true
		f.jumps_used = 0
	f.velocity_self = Vector2(_away * SmashFormulas.GRAB_RELEASE_SPEED, 0.0)
	if not f.grounded:
		f.velocity_self.y = SmashFormulas.GRAB_RELEASE_POP


func update() -> void:
	if frame > SmashFormulas.GRAB_RELEASE_FRAMES:
		fighter.to_neutral()
	elif fighter.grounded:
		fighter.apply_traction()
	else:
		fighter.apply_gravity()


## The lag runs its full length on the ground or in the air.
func on_landed() -> void:
	pass


func on_left_ground() -> void:
	pass


func stops_at_edges() -> bool:
	return true


func frames_until_actionable() -> int:
	return maxi(SmashFormulas.GRAB_RELEASE_FRAMES - frame, 0) + fighter.hitlag_frames


func save_fields() -> Array:
	return [_away]


func load_fields(fields: Array, _fighters: Array[Fighter]) -> void:
	_away = fields[0]
