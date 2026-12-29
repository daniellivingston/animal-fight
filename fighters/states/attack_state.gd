class_name AttackState
extends FighterState
## Performing a [MoveData]: ground attacks, smash attacks (with charge),
## aerials and specials.

## Moveset slot the move came from; also its id in the stale-move queue.
var slot: StringName
var move: MoveData
## Hitboxes placed in the world this frame (see [method place_hitboxes]).
var active_hitboxes: Array[ActiveHitbox] = []

var _charge_frames := 0
var _charging := false
var _started_in_air := false
# Who has been hit, with a bit for each group of hitboxes that did.
var _victims: Dictionary[Fighter, int] = {}
# Staleness when the move first connected; its later hits use the same. Below 0 before.
var _stale := -1.0
# Where the stick pointed when an aimed motion began.
var _aim := Vector2.ZERO
var _previous_centers: Dictionary[HitboxData, Vector2] = {}


func _init(p_fighter: Fighter, p_slot: StringName, p_move: MoveData) -> void:
	super(p_fighter)
	slot = p_slot
	move = p_move


func state_name() -> StringName:
	return StringName(move.display_name) if not move.display_name.is_empty() else slot


func enter() -> void:
	_started_in_air = not fighter.grounded


func update() -> void:
	var f := fighter
	if _update_charge():
		return
	if move.reverse_frame == frame and f.input.current.stick.x * f.facing <= -InputTracker.PRESS_THRESHOLD:
		f.facing = -f.facing
		f.velocity_self.x = -f.velocity_self.x
	if frame == move.refill_frame:
		f.supply_used = 0
	if frame > move.total_frames:
		if move.ends_in_helpless and not f.grounded:
			f.change_state(AirState.new(f, false, true, move.landing_lag))
		else:
			f.to_neutral()
		return

	if move.is_in_motion(frame):
		if frame == move.motion_start and move.motion_aim_speed > 0.0:
			_aim = f.input.current.stick
			if absf(_aim.x) >= InputTracker.STICK_DEADZONE:
				f.facing = 1 if _aim.x > 0.0 else -1
		var motion := move.launch_velocity(f.facing, _aim)
		var speed_x := motion.x + f.input.current.stick.x * move.motion_steer
		if not move.gravity_during_motion or frame == move.motion_start:
			f.velocity_self = Vector2(speed_x, motion.y)
		else:
			f.velocity_self.x = speed_x
			f.apply_gravity()
		f.fast_falling = false
		return
	if frame == move.motion_end + 1 and move.has_motion():
		f.velocity_self *= move.motion_end_speed
	if f.grounded:
		f.apply_traction()
	else:
		f.try_fast_fall()
		f.apply_gravity()
		f.apply_air_drift()


## Smash charge: holding the button at [member MoveData.charge_frame] freezes
## the move for up to 60 frames. Returns true while charging.
func _update_charge() -> bool:
	if move.charge_frame <= 0:
		return false
	var held := fighter.input.current.attack or fighter.input.current.smash
	if frame == move.charge_frame and held and _charge_frames == 0:
		_charging = true
	if not _charging:
		return false
	if held and _charge_frames < SmashFormulas.SMASH_CHARGE_MAX_FRAMES:
		_charge_frames += 1
		frame -= 1
		fighter.apply_traction()
		return true
	_charging = false
	return false


## Damage multiplier from the smash charge (1.0 to 1.4).
func charge_multiplier() -> float:
	var t := float(_charge_frames) / SmashFormulas.SMASH_CHARGE_MAX_FRAMES
	return lerpf(1.0, SmashFormulas.SMASH_CHARGE_FULL, t)


func is_charging() -> bool:
	return _charging


## Direction of an aimed motion (see [member MoveData.motion_aim_speed]) while it lasts, or zero.
func aimed() -> Vector2:
	if move.motion_aim_speed <= 0.0 or frame < move.motion_start:
		return Vector2.ZERO
	return move.launch_velocity(fighter.facing, _aim) / move.motion_aim_speed


## Places this frame's active hitboxes in the world, sweeping each from where
## it was last frame, and fires its projectiles. Called by the fighter after it moves.
func place_hitboxes() -> void:
	active_hitboxes.clear()
	var centers: Dictionary[HitboxData, Vector2] = {}
	if not _charging:
		var feet := Units.point_to_units(fighter.global_position)
		for hitbox in move.active_hitboxes(frame):
			var center := feet + Vector2(hitbox.offset.x * fighter.facing, hitbox.offset.y)
			active_hitboxes.append(ActiveHitbox.new(hitbox, _previous_centers.get(hitbox, center), center))
			centers[hitbox] = center
		for i in move.projectiles.size():
			if move.projectiles[i].spawn_frame == frame:
				fighter.fire(slot, i, charge_multiplier())
	_previous_centers = centers


## Whether a hitbox of [param group] has hit [param victim] already.
func has_hit(victim: Fighter, group: int = 0) -> bool:
	return _victims.get(victim, 0) & (1 << group) != 0


func mark_hit(victim: Fighter, group: int = 0) -> void:
	_victims[victim] = _victims.get(victim, 0) | (1 << group)


## The staleness multiplier for this hit. The first one counts as a use of the
## move ([param on_shield]: less so); the rest of a move that hits several times doesn't.
func use_staleness(on_shield: bool) -> float:
	if _stale < 0.0:
		_stale = fighter.stale_queue.multiplier(slot)
		fighter.stale_queue.push(slot, on_shield)
	return _stale


func on_landed() -> void:
	if move.continues_on_landing:
		return
	if not _started_in_air and move.landing_lag <= 0:
		return
	if move.autocancels(frame):
		fighter.land()
	else:
		fighter.change_state(LandingState.new(fighter, move.landing_lag))


func on_left_ground() -> void:
	pass


func stops_at_edges() -> bool:
	# An aimed dash goes wherever it was aimed, off the ground included.
	if move.motion_aim_speed > 0.0:
		return not move.is_in_motion(frame)
	return move.motion_velocity.y <= 0.0


func can_grab_ledge() -> bool:
	return move.ledge_grab_frame > 0 and frame >= move.ledge_grab_frame


func grabs_ledge_while_rising() -> bool:
	return can_grab_ledge()


func frames_until_actionable() -> int:
	var left := maxi(move.total_frames - frame, 0) + fighter.hitlag_frames
	if move.ends_in_helpless and not fighter.grounded:
		left += move.landing_lag + 1
	return left


func save_fields() -> Array:
	var victims: Array = []
	for victim: Fighter in _victims:
		victims.append_array([victim.player_slot, _victims[victim]])
	var active: Array = []
	for hitbox in active_hitboxes:
		active.append_array([move.hitboxes.find(hitbox.data), hitbox.from, hitbox.to])
	var centers: Array = []
	for hitbox: HitboxData in _previous_centers:
		centers.append_array([move.hitboxes.find(hitbox), _previous_centers[hitbox]])
	return [slot, _charge_frames, _charging, _started_in_air, victims, active, centers, _stale, _aim]


func load_fields(fields: Array, fighters: Array[Fighter]) -> void:
	slot = fields[0]
	move = fighter.moveset.get_move(slot)
	_charge_frames = fields[1]
	_charging = fields[2]
	_started_in_air = fields[3]
	var victims: Array = fields[4]
	for i in range(0, victims.size(), 2):
		_victims[Fighter.in_slot(fighters, victims[i])] = victims[i + 1]
	var active: Array = fields[5]
	for i in range(0, active.size(), 3):
		active_hitboxes.append(ActiveHitbox.new(move.hitboxes[active[i]], active[i + 1], active[i + 2]))
	var centers: Array = fields[6]
	for i in range(0, centers.size(), 2):
		_previous_centers[move.hitboxes[centers[i]]] = centers[i + 1]
	_stale = fields[7]
	_aim = fields[8]
