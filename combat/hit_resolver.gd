class_name HitResolver
## Finds which hitboxes touched which fighters this frame and applies the hits.
##
## Runs once per frame after every fighter has moved. All hits are detected
## before any is applied, so two attacks that connect on the same frame trade.
## Hits beat grabs: grabs are applied last, and only by fighters that weren't
## hit. Pummels and throws go through here too, for the same reason. An attack
## that touches a projectile stops it (or sends it back) before it can hit.


## Detects and applies this frame's hits between [param fighters].
## [param damage_multiplier] is the match's damage ratio (1.2 in 1-on-1).
static func resolve(fighters: Array[Fighter], damage_multiplier: float) -> void:
	var hits: Array[Dictionary] = []
	var grabs: Array[Dictionary] = []
	_spring_traps(fighters)
	_blow(fighters)
	var shots := _touching_projectiles(fighters)
	for attacker in fighters:
		var attack := attacker.current_attack()
		if not attack:
			continue
		var hitboxes := attacker.get_active_hitboxes()
		if hitboxes.is_empty():
			continue
		for victim in fighters:
			if victim == attacker or not victim.can_be_hit():
				continue
			var hit := _first_contact(_able_to_hit(hitboxes, attacker, attack, victim), victim)
			if not hit.is_empty():
				hit["attacker"] = attacker
				hit["attack"] = attack
				hit["victim"] = victim
				if hit["hitbox"].grab:
					grabs.append(hit)
				else:
					hits.append(hit)

	for hit in hits:
		_apply(hit["attacker"], hit["attack"], hit["victim"], hit["hitbox"], hit["shield"], hit["at"], damage_multiplier)
	for shot in shots:
		_apply_projectile(shot["owner"], shot["projectile"], shot["victim"], shot["shield"], damage_multiplier)
	for grab in grabs:
		_apply_grab(grab, grabs, damage_multiplier)
	for fighter in fighters:
		var holding := fighter.state as HoldingState
		if not holding or not holding.victim:
			continue
		var hitbox := holding.take_hit()
		if hitbox:
			_apply_held_hit(fighter, holding, hitbox, damage_multiplier)
		elif (holding.victim.state as GrabbedState).has_escaped():
			# Decided here, not in the victim's tick, so both fighters start their
			# release lag on the same frame whatever order they tick in.
			holding.release()


## A stage's hazard hits [param victim] with [param hitbox], if they touch and it can
## be hit. Shields and dodges work as against fighters. [param facing] is the way
## launch angles point. Returns whether it connected. Nobody gets the credit,
## so a KO still counts for the last fighter who hit the victim.
static func hit_by_stage(hitbox: ActiveHitbox, facing: int, hazard_name: String, victim: Fighter,
		damage_multiplier: float) -> bool:
	if not victim.can_be_hit():
		return false
	var hit := _first_contact([hitbox], victim)
	if hit.is_empty():
		return false
	var data := hitbox.data
	var info := HitInfo.new()
	info.attacker_name = hazard_name
	info.move_name = "hazard"
	info.damage = data.damage * damage_multiplier
	info.at = hit["at"]
	if hit["shield"]:
		info.shielded = true
		info.hitlag = SmashFormulas.hitlag_frames(data.damage, data.hitlag_multiplier, false, true)
		victim.receive_shield_hit(info, data, data.damage, Units.to_meters(hitbox.to.x))
		return true
	_launch_info(info, 0.0, facing, victim, data, data.damage, 1.0)
	victim.receive_hit(info, data, null)
	return true


## Whether an attack of [param fighter] (not a grab, nor just wind) meets a ball of
## [param radius] on its way from [param from] to [param to], in units.
static func attack_touches(fighter: Fighter, from: Vector2, to: Vector2, radius: float) -> bool:
	for hitbox in fighter.get_active_hitboxes():
		if hitbox.data.grab or hitbox.data.wind != Vector2.ZERO:
			continue
		if _segment_distance(hitbox.from, hitbox.to, from, to) <= hitbox.data.radius + radius:
			return true
	return false


## Whoever is waiting with a trap snaps when somebody steps into it. The hit
## itself comes with the move's next frames.
static func _spring_traps(fighters: Array[Fighter]) -> void:
	for owner in fighters:
		var attack := owner.current_attack()
		var circle := attack.trigger_circle() if attack else Vector3.ZERO
		if circle.z <= 0.0:
			continue
		for victim in fighters:
			if victim == owner or not victim.can_be_hit():
				continue
			var hurt := victim.get_hurt_segment()
			if _segment_point_distance(hurt[0], hurt[1], Vector2(circle.x, circle.y)) <= circle.z + victim.get_hurt_radius():
				attack.spring()
				break


## Wind pushes everybody in it, shields or not. It counts from the next frame.
static func _blow(fighters: Array[Fighter]) -> void:
	for attacker in fighters:
		for hitbox in attacker.get_active_hitboxes():
			var wind := hitbox.data.wind
			if wind == Vector2.ZERO:
				continue
			for victim in fighters:
				if victim == attacker or not victim.can_be_hit():
					continue
				var hurt := victim.get_hurt_segment()
				if _segment_distance(hitbox.from, hitbox.to, hurt[0], hurt[1]) <= hitbox.data.radius + victim.get_hurt_radius():
					victim.velocity_push += Vector2(wind.x * attacker.facing, wind.y)


## The hitboxes that may still hit [param victim]: not of a group that already has,
## nor meant for someone who is watching while it looks away, nor shaking the ground with either of them in the air.
static func _able_to_hit(hitboxes: Array[ActiveHitbox], attacker: Fighter, attack: AttackState, victim: Fighter) -> Array[ActiveHitbox]:
	var able: Array[ActiveHitbox] = []
	for hitbox in hitboxes:
		if attack.has_hit(victim, hitbox.data.group):
			continue
		if hitbox.data.only_if_watching and not victim.is_watching(attacker):
			continue
		if hitbox.data.wind != Vector2.ZERO:
			continue
		if hitbox.data.only_grounded and not (victim.grounded and attacker.grounded):
			continue
		able.append(hitbox)
	return able


## Lets attacks knock projectiles away or send them back, and returns what the
## others touch: an owner, a projectile and a victim each.
static func _touching_projectiles(fighters: Array[Fighter]) -> Array[Dictionary]:
	var touching: Array[Dictionary] = []
	for owner in fighters:
		if owner.projectiles.is_empty():
			continue
		for shot: Projectile in owner.projectiles.duplicate():
			if _is_stopped(shot, owner, fighters) or shot.data.decoy:
				continue
			var ball := ActiveHitbox.new(shot.data.hit, shot.previous, shot.position)
			for victim in fighters:
				if victim == owner or not victim.can_be_hit() or not shot.can_hit(victim):
					continue
				var hit := _first_contact([ball], victim)
				if not hit.is_empty():
					touching.append({"owner": owner, "projectile": shot, "victim": victim, "shield": hit["shield"]})
					break
	return touching


## Whether somebody's attack meets [param shot]. It then vanishes, or belongs to whoever sent it back.
static func _is_stopped(shot: Projectile, owner: Fighter, fighters: Array[Fighter]) -> bool:
	for fighter in fighters:
		if fighter == owner:
			continue
		for hitbox in fighter.get_active_hitboxes():
			var data := hitbox.data
			if data.grab or _segment_distance(hitbox.from, hitbox.to, shot.previous, shot.position) > data.radius + shot.data.hit.radius:
				continue
			if shot.data.decoy:
				# Biting into an empty skin.
				owner.projectiles.erase(shot)
				fighter.enter_hitlag(maxi(roundi(SmashFormulas.hitlag_frames(data.damage) * SmashFormulas.DECOY_HITLAG),
						SmashFormulas.DECOY_HITLAG_MIN))
				return true
			if data.reflects and shot.data.reflectable:
				owner.projectiles.erase(shot)
				shot.reflect(fighter.facing)
				fighter.projectiles.append(shot)
				return true
			if shot.data.solid and data.damage + Projectile.PRIORITY_RANGE >= shot.damage():
				owner.projectiles.erase(shot)
				return true
	return false


## The highest-priority hitbox touching [param victim]'s shield or hurtbox.
static func _first_contact(hitboxes: Array[ActiveHitbox], victim: Fighter) -> Dictionary:
	var hurt := victim.get_hurt_segment()
	var hurt_radius := victim.get_hurt_radius()
	var shield := victim.get_shield_circle()
	for hitbox in hitboxes:
		var reach := hitbox.data.radius
		if hitbox.data.grab:
			reach *= 1.0 if victim.grounded else SmashFormulas.GRAB_AIRBORNE_SCALE
			if victim.can_be_grabbed() and _segment_distance(hitbox.from, hitbox.to, hurt[0], hurt[1]) <= reach + hurt_radius:
				return {"hitbox": hitbox.data, "shield": false, "at": hitbox.to}
			continue
		if shield.z > 0.0 and _segment_point_distance(hitbox.from, hitbox.to, Vector2(shield.x, shield.y)) <= reach + shield.z:
			return {"hitbox": hitbox.data, "shield": true, "at": _touching(hitbox, Vector2(shield.x, shield.y), Vector2(shield.x, shield.y), shield.z)}
		if _segment_distance(hitbox.from, hitbox.to, hurt[0], hurt[1]) <= reach + hurt_radius:
			return {"hitbox": hitbox.data, "shield": false, "at": _touching(hitbox, hurt[0], hurt[1], hurt_radius)}
	return {}


## Where [param hitbox] meets the skin of the pill from [param a] to [param b]. Only for show.
static func _touching(hitbox: ActiveHitbox, a: Vector2, b: Vector2, radius: float) -> Vector2:
	var axis := Geometry2D.get_closest_point_to_segment(hitbox.to, a, b)
	return axis + (hitbox.to - axis).limit_length(radius * 0.8)


# The attack is captured at detection time: in a trade, the attacker may already
# be in hitstun from the other hit when this one is applied.
static func _apply(attacker: Fighter, attack: AttackState, victim: Fighter, hitbox: HitboxData,
		on_shield: bool, at: Vector2, damage_multiplier: float) -> void:
	attack.mark_hit(victim, hitbox.group)
	var stale := attack.use_staleness(on_shield)
	var base_damage := attack.damage_of(hitbox) * attack.use_boost() * attacker.power() * victim.frailty()
	attack.connected(on_shield)

	var info := HitInfo.new()
	info.attacker_name = attacker.data.display_name
	info.move_name = attack.move.display_name
	info.slot = attack.slot
	info.at = at
	info.stale_multiplier = stale
	info.damage = base_damage if hitbox.exact_damage else base_damage * stale * damage_multiplier

	if on_shield:
		info.shielded = true
		info.hitlag = SmashFormulas.hitlag_frames(base_damage * stale, hitbox.hitlag_multiplier, false, true)
		attacker.enter_hitlag(info.hitlag)
		victim.receive_shield_hit(info, hitbox, base_damage * stale, attacker.global_position.x)
		return

	var facing := attacker.facing
	if hitbox.away and victim.global_position.x != attacker.global_position.x:
		facing = 1 if victim.global_position.x > attacker.global_position.x else -1
	_launch_info(info, attacker.percent, facing, victim, hitbox, base_damage, stale)
	attacker.enter_hitlag(info.hitlag)
	victim.receive_hit(info, hitbox, attacker)


## A projectile that hits is used up. Only the victim freezes in hitlag. Its own
## maker's staleness counts; sent back, it is always fresh.
static func _apply_projectile(owner: Fighter, shot: Projectile, victim: Fighter, on_shield: bool, damage_multiplier: float) -> void:
	if shot.data.rehit > 0:
		shot.mark_hit(victim)
	else:
		owner.projectiles.erase(shot)
	var own := shot.maker == owner
	var stale := owner.stale_queue.multiplier(shot.slot) if own else 1.0
	var base_damage := shot.damage() * owner.power() * victim.frailty()
	var data := shot.data.hit
	if own:
		owner.stale_queue.push(shot.slot, on_shield)
	var info := HitInfo.new()
	info.attacker_name = owner.data.display_name
	info.move_name = shot.maker.moveset.get_move(shot.slot).display_name
	info.slot = shot.slot if own else &""
	info.at = shot.position
	info.stale_multiplier = stale
	info.damage = base_damage if data.exact_damage else base_damage * stale * damage_multiplier
	if on_shield:
		info.shielded = true
		info.hitlag = SmashFormulas.hitlag_frames(base_damage * stale, data.hitlag_multiplier, false, true)
		victim.receive_shield_hit(info, data, base_damage * stale, Units.to_meters(shot.previous.x))
		return
	_launch_info(info, owner.percent, shot.direction(), victim, data, base_damage, stale)
	victim.receive_hit(info, data, owner)


## Fills [param info]'s knockback, angle, hitstun and hitlag for an unshielded hit.
static func _launch_info(info: HitInfo, attacker_percent: float, facing: int, victim: Fighter, hitbox: HitboxData,
		base_damage: float, stale: float) -> void:
	var crouching := victim.is_crouching()
	var knockback_damage := base_damage * (1.0 + (stale - 1.0) * SmashFormulas.STALENESS_KNOCKBACK_SHARE)
	var percent_after := victim.percent + info.damage
	var knockback := SmashFormulas.knockback(percent_after, knockback_damage, victim.stats.weight,
			hitbox.knockback_growth, hitbox.base_knockback, hitbox.set_knockback,
			SmashFormulas.rage(attacker_percent))
	if crouching:
		knockback *= SmashFormulas.CROUCH_CANCEL_KNOCKBACK
	info.jackpot = hitbox.jackpot_percent >= 0 and floori(victim.percent) == hitbox.jackpot_percent
	if info.jackpot:
		knockback *= hitbox.jackpot

	if hitbox.stun > 0:
		knockback = 0.0

	var angle := float(hitbox.angle)
	if hitbox.angle == SmashFormulas.SAKURAI_ANGLE:
		angle = SmashFormulas.sakurai_angle(knockback, victim.grounded)
	var direction := facing * (-1 if hitbox.reverse else 1)
	if direction < 0:
		angle = 180.0 - angle

	info.knockback = knockback
	info.angle = fposmod(angle, 360.0)
	info.hitstun = hitbox.stun if hitbox.stun > 0 else SmashFormulas.hitstun_frames(knockback)
	info.tumble = SmashFormulas.is_tumble(knockback)
	info.crouch_cancelled = crouching
	info.hitlag = SmashFormulas.hitlag_frames(base_damage * stale, hitbox.hitlag_multiplier, crouching)


## A grab box caught someone. The grabber may have been hit on this frame, or
## the victim hit or caught by someone else; then nothing happens.
static func _apply_grab(grab: Dictionary, grabs: Array[Dictionary], damage_multiplier: float) -> void:
	var attacker: Fighter = grab["attacker"]
	var victim: Fighter = grab["victim"]
	if attacker.state != grab["attack"] or not victim.can_be_grabbed():
		return
	for other in grabs:
		if other["attacker"] == victim and other["victim"] == attacker and victim.state == other["attack"]:
			var damage := SmashFormulas.GRAB_PARRY_DAMAGE * damage_multiplier
			attacker.parry_grab(victim, damage)
			victim.parry_grab(attacker, damage)
			return
	attacker.catch_fighter(victim, grab["hitbox"].special_catch)


## A pummel or throw landing on the held fighter. The hit of a throw that lets
## go has no hitlag and launches at once; any before it are like pummels.
static func _apply_held_hit(attacker: Fighter, holding: HoldingState, hitbox: HitboxData, damage_multiplier: float) -> void:
	var victim := holding.victim
	var throwing := holding as ThrowState
	var releases := throwing != null and hitbox == throwing.move.release()
	var move_id := throwing.slot if throwing else Moveset.PUMMEL
	var stale := attacker.stale_queue.multiplier(move_id)
	var base_damage := hitbox.damage * attacker.power()
	attacker.appear()
	if releases:
		base_damage *= attacker.boost
		attacker.boost = 1.0
	var info := HitInfo.new()
	info.attacker_name = attacker.data.display_name
	info.move_name = holding.state_name()
	info.slot = move_id
	info.stale_multiplier = stale
	info.damage = base_damage * stale * damage_multiplier
	if releases or not throwing:
		attacker.stale_queue.push(move_id)
	if releases:
		_launch_info(info, attacker.percent, attacker.facing, victim, hitbox, base_damage, stale)
		info.hitlag = 0
		holding.let_go()
		victim.receive_hit(info, hitbox, attacker)
	else:
		info.hitlag = SmashFormulas.hitlag_frames(base_damage * stale, hitbox.hitlag_multiplier)
		attacker.enter_hitlag(info.hitlag)
		victim.receive_pummel(info, attacker)


static func _segment_point_distance(a: Vector2, b: Vector2, p: Vector2) -> float:
	var ab := b - a
	var length_squared := ab.length_squared()
	if length_squared == 0.0:
		return a.distance_to(p)
	var t := clampf((p - a).dot(ab) / length_squared, 0.0, 1.0)
	return (a + ab * t).distance_to(p)


static func _segment_distance(a1: Vector2, a2: Vector2, b1: Vector2, b2: Vector2) -> float:
	if _segments_intersect(a1, a2, b1, b2):
		return 0.0
	return minf(
			minf(_segment_point_distance(a1, a2, b1), _segment_point_distance(a1, a2, b2)),
			minf(_segment_point_distance(b1, b2, a1), _segment_point_distance(b1, b2, a2)))


static func _segments_intersect(a1: Vector2, a2: Vector2, b1: Vector2, b2: Vector2) -> bool:
	var d1 := (a2 - a1).cross(b1 - a1)
	var d2 := (a2 - a1).cross(b2 - a1)
	var d3 := (b2 - b1).cross(a1 - b1)
	var d4 := (b2 - b1).cross(a2 - b1)
	return d1 * d2 < 0.0 and d3 * d4 < 0.0
