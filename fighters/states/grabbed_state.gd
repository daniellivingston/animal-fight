class_name GrabbedState
extends FighterState
## Held by another fighter ([HoldingState]), which decides the position. The
## hold runs out faster the more the victim mashes: every button press or new
## stick direction takes frames off (see [method SmashFormulas.grab_frames]).
## Time and mashing stop during pummel hitlag, and once a throw has started.

var grabber: Fighter
## Hold time left, in frames.
var time_left := 0.0

var _last_mash := InputTracker.NO_MASH
var _mash_age := SmashFormulas.MASH_INTERVAL_OTHER


func _init(p_fighter: Fighter, p_grabber: Fighter) -> void:
	super(p_fighter)
	grabber = p_grabber
	time_left = SmashFormulas.grab_frames(p_fighter.percent)


func state_name() -> StringName:
	return &"Grabbed"


func enter() -> void:
	var f := fighter
	f.velocity_self = Vector2.ZERO
	f.velocity_knockback = Vector2.ZERO
	f.fast_falling = false
	f.grounded = false
	f.jumps_used = 1
	f.air_dodge_used = false
	f.air_motion_used = false
	f.facing = -grabber.facing


## Leaving any way other than through the holder (being hit by someone else,
## reset) releases the holder too.
func exit() -> void:
	fighter.input.clear_buffer()
	if grabber:
		var holder := grabber
		(holder.state as HoldingState).let_go()
		holder.change_state(GrabReleaseState.new(holder, fighter))


func update() -> void:
	if being_thrown():
		return
	time_left -= 1.0
	_mash()


## Whether the hold has run out. [HitResolver] then releases both fighters.
func has_escaped() -> bool:
	return time_left <= 0.0 and frame >= SmashFormulas.GRAB_MIN_FRAMES and not being_thrown()


func being_thrown() -> bool:
	return grabber != null and grabber.state is ThrowState


func controls_position() -> bool:
	return true


func frames_until_actionable() -> int:
	return maxi(ceili(time_left), SmashFormulas.GRAB_MIN_FRAMES - frame) \
			+ SmashFormulas.GRAB_RELEASE_FRAMES + fighter.hitlag_frames


func _mash() -> void:
	_mash_age += 1
	var action := fighter.input.mash_action()
	if action == InputTracker.NO_MASH:
		return
	var interval := SmashFormulas.MASH_INTERVAL_SAME if action == _last_mash else SmashFormulas.MASH_INTERVAL_OTHER
	if _mash_age < interval:
		return
	_mash_age = 0
	_last_mash = action
	time_left -= SmashFormulas.MASH_STICK_FRAMES if action == InputTracker.STICK_MASH else SmashFormulas.MASH_BUTTON_FRAMES


func save_fields() -> Array:
	return [grabber.player_slot if grabber else 0, time_left, _last_mash, _mash_age]


func load_fields(fields: Array, fighters: Array[Fighter]) -> void:
	grabber = Fighter.in_slot(fighters, fields[0])
	time_left = fields[1]
	_last_mash = fields[2]
	_mash_age = fields[3]
