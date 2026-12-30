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
# The fighter's boost, used up when the move first connects. Below 0 before.
var _boost := -1.0
var _hits_absorbed := 0
# Which of the move's parts it's in, whether the button has been pressed for the
# next one, and whether an early press has spoiled that.
var _part := 0
var _goes_on := false
var _off_beat := false
# The motion has been used up in the air already (see [member MoveData.one_motion_in_air]).
var _motion_spent := false
# Whether it has hit something: 0 nothing, 1 a shield, 2 somebody.
var _contact := 0
# In a looping move: frames for which the last tap still counts, and whether it's over.
var _tapped := 0
var _loop_over := false
# Damage of the hit this move answers (see [member MoveData.counter_from]).
var _taken := 0.0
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
	if _started_in_air and move.air_from > 0:
		frame = move.air_from - 1
	if _started_in_air and move.one_motion_in_air:
		_motion_spent = fighter.air_motion_used
		fighter.air_motion_used = true


func update() -> void:
	var f := fighter
	if move.act_on_hit and _contact == 2:
		f.to_neutral()
		return
	if _update_charge():
		return
	if move.loops():
		_update_loop()
	if move.reverse_frame == frame and f.input.current.stick.x * f.facing <= -InputTracker.PRESS_THRESHOLD:
		f.facing = -f.facing
		f.velocity_self.x = -f.velocity_self.x
	if frame == move.refill_frame:
		f.supply_used = 0
	if frame == move.boost_frame:
		f.boost = move.boost
	if move.condition_frame > 0 and frame == move.condition_frame:
		_change_condition()
	_update_parts()
	if frame > _last_frame():
		if move.ends_in_helpless and not f.grounded:
			f.change_state(AirState.new(f, false, true, move.landing_lag))
		else:
			f.to_neutral()
		return

	if move.is_in_motion(frame) and not _motion_spent:
		if frame == move.motion_start and move.motion_aim_speed > 0.0:
			_aim = f.input.current.stick
			if absf(_aim.x) >= InputTracker.STICK_DEADZONE:
				f.facing = 1 if _aim.x > 0.0 else -1
		var motion := move.launch_velocity(f.facing, _aim) * charge_reach()
		var speed_x := motion.x + f.input.current.stick.x * move.motion_steer
		if not move.gravity_during_motion or frame == move.motion_start:
			f.velocity_self = Vector2(speed_x, motion.y)
		else:
			f.velocity_self.x = speed_x
			if f.grounded:
				f.velocity_self.y = 0.0
			else:
				f.apply_gravity()
		f.fast_falling = false
		return
	var extra := move.extra_motion(frame)
	if extra and not _motion_spent:
		f.fast_falling = false
		if not extra.gravity or frame == extra.start_frame:
			f.velocity_self = Vector2(extra.velocity.x * f.facing, extra.velocity.y) * charge_reach()
		else:
			f.velocity_self.x = extra.velocity.x * f.facing * charge_reach()
			f.apply_gravity()
		return
	if frame == move.motion_end + 1 and move.has_motion() and not _motion_spent:
		f.velocity_self *= move.motion_end_speed
	if f.grounded:
		f.apply_traction()
	else:
		f.try_fast_fall()
		f.apply_gravity()
		f.apply_air_drift()


## Charge: holding the button at [member MoveData.charge_frame] freezes the move
## for up to [member MoveData.charge_max] frames. Returns true while charging.
func _update_charge() -> bool:
	if move.charge_frame <= 0:
		return false
	var held := _holds_button()
	if frame == move.charge_frame and held and _charge_frames == 0:
		_charging = true
	if not _charging:
		return false
	if held and _charge_frames < move.charge_max:
		_charge_frames += 1
		frame -= 1
		if move.charge_hover and not fighter.grounded:
			fighter.velocity_self = fighter.velocity_self.move_toward(Vector2.ZERO, SmashFormulas.HOVER_BRAKE)
		elif not fighter.grounded:
			fighter.apply_gravity()
			fighter.apply_air_drift()
		elif move.charge_speed > 0.0:
			fighter.approach_ground_speed(fighter.input.current.stick.x * move.charge_speed, fighter.traction() * 2.0)
		else:
			fighter.apply_traction()
		return true
	_charging = false
	return false


func _holds_button() -> bool:
	var held := fighter.input.current
	return held.special if Moveset.is_special(slot) else held.attack or held.smash


## Damage multiplier from the charge (1.0 to [member MoveData.charge_power]).
func charge_multiplier() -> float:
	return lerpf(1.0, move.charge_power, float(_charge_frames) / move.charge_max)


func charge_reach() -> float:
	return lerpf(1.0, move.charge_reach, float(_charge_frames) / move.charge_max)


## Base damage of [param hitbox] now, with the charge or the blow this answers in it.
func damage_of(hitbox: HitboxData) -> float:
	return maxf(hitbox.damage * charge_multiplier(), _taken * move.counter_power)


func is_charging() -> bool:
	return _charging


func listen() -> void:
	if not move.parts.is_empty() or move.loops():
		_hear_button()


## A press for the next part or another round. The freeze of a hit, when many
## people press, is no time to be deaf.
func _hear_button() -> void:
	var button := InputTracker.Btn.SPECIAL if Moveset.is_special(slot) else InputTracker.Btn.ATTACK
	if not fighter.input.just_pressed(button):
		return
	if move.loops():
		_tapped = SmashFormulas.LOOP_PRESS_FRAMES
		fighter.input.consume(button)
		return
	var part := move.parts[_part]
	if in_press_window():
		_goes_on = true
		fighter.input.consume(button)
	elif part.on_the_beat and frame < part.press_from:
		_off_beat = true
		fighter.input.consume(button)


## Goes round again at the end of the loop, or out of it (see [member MoveData.loop_from]).
func _update_loop() -> void:
	_tapped = maxi(_tapped - 1, 0)
	_hear_button()
	if _loop_over or frame < move.loop_from or frame > move.loop_to + 1:
		return
	_charge_frames = mini(_charge_frames + 1, move.charge_max)
	if move.heal_every > 0 and _charge_frames % move.heal_every == 0:
		fighter.heal()
	var going := (_holds_button() or _tapped > 0) and _charge_frames < move.charge_max and (move.loop_rehits or _contact == 0)
	if frame == move.loop_to + 1:
		if going:
			frame = move.loop_from
			if move.loop_rehits:
				_victims.clear()
		else:
			_loop_over = true
	elif not going and not move.loop_rehits and (_contact > 0 or _charge_frames > move.loop_to - move.loop_from):
		_loop_over = true
		frame = move.loop_to + 1


func _change_condition() -> void:
	if move.self_damage > 0.0:
		fighter.percent = minf(fighter.percent + move.self_damage, 999.0)
	if move.fade > 0:
		fighter.disappear(move.fade)
	if move.rage > 0:
		fighter.enrage(move.rage)


## Called when a hit of this move lands.
func connected(on_shield: bool) -> void:
	_contact = maxi(_contact, 1 if on_shield else 2)


## Whether a hit right now is answered (see [member MoveData.counter_from]).
func is_countering() -> bool:
	return move.is_countering(frame)


## [param attacker] has just hit it for [param damage]: the answer comes next.
func answer(damage: float, attacker: Fighter) -> void:
	_taken = damage
	_part = 1
	frame = move.counter_frame - 1
	_victims.clear()
	active_hitboxes.clear()
	if attacker.global_position.x != fighter.global_position.x:
		fighter.facing = 1 if attacker.global_position.x > fighter.global_position.x else -1


## Where somebody has to be to spring this trap (see [member MoveData.charge_trigger]):
## (x, y, radius) in units. The radius is 0 unless it's waiting.
func trigger_circle() -> Vector3:
	var circle := move.charge_trigger
	if not _charging or circle.z <= 0.0:
		return Vector3.ZERO
	var feet := Units.point_to_units(fighter.global_position)
	return Vector3(feet.x + circle.x * fighter.facing, feet.y + circle.y, circle.z)


## The trap springs: the move carries on next frame.
func spring() -> void:
	_charging = false


## Moves on to the next part on its beat if the button was pressed for it.
func _update_parts() -> void:
	if move.parts.is_empty():
		return
	var part := move.parts[_part]
	_hear_button()
	if _goes_on and frame >= part.press_to:
		_part += 1
		_goes_on = false
		_off_beat = false
		frame = part.last_frame + 1


## Whether pressing the button now leads on to the move's next part.
func in_press_window() -> bool:
	if move.parts.is_empty() or _goes_on or _off_beat:
		return false
	var part := move.parts[_part]
	return part.press_to > 0 and frame >= part.press_from and frame <= part.press_to


## Where the move ends if the button isn't pressed again.
func _last_frame() -> int:
	return move.parts[_part].last_frame if not move.parts.is_empty() else move.total_frames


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


## How much harder this hit is than usual (see [member Fighter.boost]). Used up by
## the first one that connects; the rest of the same move keeps it.
func use_boost() -> float:
	if _boost < 0.0:
		_boost = fighter.boost
		fighter.boost = 1.0
		fighter.appear()
	return _boost


## Whether a hit right now does its damage and nothing else (see [member MoveData.armor_from]).
func is_armored() -> bool:
	return move.is_armored(frame) and _hits_absorbed < move.armor_hits


func absorb_hit() -> void:
	_hits_absorbed += 1


func is_intangible() -> bool:
	return move.is_intangible(frame)


func intangible_frames_left() -> int:
	return move.intangible_to - frame if is_intangible() else 0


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
	if move.motion_aim_speed > 0.0 and move.is_in_motion(frame):
		return false
	var extra := move.extra_motion(frame)
	if extra:
		return extra.velocity.y <= 0.0
	return move.motion_velocity.y <= 0.0 or _charging


func can_grab_ledge() -> bool:
	return move.ledge_grab_frame > 0 and frame >= move.ledge_grab_frame


func grabs_ledge_while_rising() -> bool:
	return can_grab_ledge()


func frames_until_actionable() -> int:
	var left := maxi(_last_frame() - frame, 0) + fighter.hitlag_frames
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
	return [slot, _charge_frames, _charging, _started_in_air, victims, active, centers, _stale, _aim,
			_boost, _hits_absorbed, _part, _goes_on, _off_beat, _motion_spent, _contact, _tapped, _loop_over, _taken]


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
	_boost = fields[9]
	_hits_absorbed = fields[10]
	_part = fields[11]
	_goes_on = fields[12]
	_off_beat = fields[13]
	_motion_spent = fields[14]
	_contact = fields[15]
	_tapped = fields[16]
	_loop_over = fields[17]
	_taken = fields[18]
