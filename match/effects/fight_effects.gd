class_name FightEffects
extends Node3D
## Everything that puffs, sparkles and flies about around the fighters: impacts,
## trails, dust, broken shields, crates with animals in them, and knockouts.
##
## Purely visual. What happens once (a hit, a knockout) comes from signals that a
## fighter sends only once per frame of the fight, and other changes are seen by
## comparing states after each tick, so rollbacks repeat nothing. What lasts (stars
## around a head, a crate) is drawn anew every tick from the state.

const _DUST := Color(0.95, 0.89, 0.78)
const _STAR := Color(1.0, 0.83, 0.25)
const _SPLINTERS: Array[StringName] = [&"plank_a", &"plank_b"]
const _PUFFS: Array[StringName] = [&"puff_a", &"puff_b"]
const _BURSTS: Array[StringName] = [&"burst_a", &"burst_b"]
const _SHARDS: Array[StringName] = [&"shard_a", &"shard_b"]
## From a tap to a wallop.
const _HEAT: Array[Color] = [Color(1.0, 0.87, 0.36), Color(1.0, 0.62, 0.18), Color(1.0, 0.32, 0.18)]
const _WATER := Color(0.66, 0.93, 0.85)
## Wading at least this fast (units/frame) makes ripples, once in so many ticks.
const _WADE_SPEED := 0.3
const _WADE_TICKS := 9
const _VENOM := Color(0.62, 0.86, 0.2)
## Knockback from which the world holds its breath.
const _BIG_FORCE := 135.0
## Launched faster than this (units/frame), a fighter trails clouds.
const _TRAIL_SPEED := 1.9
## A crate, in meters.
const _CRATE := Vector2(2.1, 1.05)
const _FRONT := 0.62
const _BACK := -0.75
const _BALLOONS: Array[Vector2] = [Vector2(-1.35, 2.5), Vector2(-0.75, 3.0), Vector2(0.8, 3.05), Vector2(1.4, 2.45)]

var sprites := EffectSprites.new()

var _camera: FightCamera
var _stage: Stage
var _fighters: Array[Fighter] = []
var _doubles: Array[KnockoutDouble] = []
var _lines := ImpactLines.new()
## What each fighter was doing at the last tick.
var _states: Array[FighterState] = []
var _entered: Array[int] = []
var _airborne: Array[bool] = []
var _jumps: Array[int] = []
var _landing: Array[float] = []
var _arrived: Array[int] = []
var _wet: Array[bool] = []
var _ticks := 0


func _init() -> void:
	name = "FightEffects"
	add_child(sprites)
	add_child(_lines)


## Starts to follow [param fighters]. [param camera] can be null: then nothing
## shakes and nobody flies off into the distance.
func setup(fighters: Array[Fighter], stage: Stage, camera: FightCamera) -> void:
	clear()
	_fighters = fighters.duplicate()
	_stage = stage
	_camera = camera
	for double in _doubles:
		double.queue_free()
	_doubles.clear()
	for list: Array in [_states, _entered, _airborne, _jumps, _landing, _arrived, _wet]:
		list.resize(fighters.size())
	for i in fighters.size():
		fighters[i].hit_taken.connect(_on_hit.bind(i))
		fighters[i].knocked_out.connect(_on_knocked_out.bind(i))
		if camera:
			var double := KnockoutDouble.new(fighters[i].data)
			_doubles.append(double)
			add_child(double)
	reset()


## A new fight between the same fighters.
func reset() -> void:
	clear()
	for i in _fighters.size():
		_remember(i)
		_arrived[i] = -1


func clear() -> void:
	sprites.clear()
	_lines.stop()
	for double in _doubles:
		double.stop()


## Once per drawn step of the simulation, after the fighters' [method Fighter.sync_visuals].
func tick() -> void:
	_ticks += 1
	sprites.clear_stills()
	for i in _fighters.size():
		var fighter := _fighters[i]
		if fighter.state_entered > _entered[i] or fighter.state.get_script() != _states[i].get_script():
			_on_changed(fighter, _states[i])
		if not fighter.grounded and _airborne[i] and fighter.jumps_used > maxi(_jumps[i], 1) and fighter.state is AirState:
			_puff_ring(_feet(fighter), 0.9)
		_show_crate(fighter, i)
		_show_halo(fighter)
		_show_trail(fighter)
		_show_worries(fighter)
		_show_water(fighter, i)
		_remember(i)


func _remember(i: int) -> void:
	var fighter := _fighters[i]
	_states[i] = fighter.state
	_entered[i] = fighter.state_entered
	_airborne[i] = not fighter.grounded
	_jumps[i] = fighter.jumps_used
	_landing[i] = (fighter.velocity_self + fighter.velocity_knockback).y
	_wet[i] = _in_water(fighter)


#region Hits

func _on_hit(info: HitInfo, i: int) -> void:
	var victim := _fighters[i]
	var at := _middle(victim) if info.at == Vector2.INF else Vector3(info.at.x, info.at.y, 0.0) / Units.PER_METER
	at.z = 0.9
	if info.shielded:
		_block(info, victim, at)
		return
	var force := info.knockback
	var tier := 2 if force >= _BIG_FORCE else 1 if info.tumble else 0
	var color := _VENOM if victim.poison > 0 and victim.last_hit == info and info.damage < 8.0 and tier == 0 else _HEAT[tier]
	var way := Vector2.from_angle(deg_to_rad(info.angle)) if force > 0.0 else Vector2(-victim.facing, 0.6).normalized()
	# The burst stays for as long as both are frozen.
	var hold := info.hitlag / 60.0 + 0.13
	var width := [1.15, 2.3, 3.7][tier] as float
	width *= remap(clampf(info.damage, 2.0, 22.0), 2.0, 22.0, 0.75, 1.2)
	# The big ones go off behind the victim, so its face can be seen.
	var burst := sprites.toss(_any(_BURSTS), at if tier == 0 else at - Vector3(0.0, 0.0, 1.9), Vector3.ZERO, width, hold, color)
	burst.angle = randf() * TAU
	burst.fall = 0.35
	burst.spin = 0.6
	for k: int in [3, 5, 8][tier]:
		var streak := _spray(&"streak", at, way, 0.9, Vector2(9.0, 16.0) * (1.0 + 0.3 * tier), Vector2(0.55, 1.0) * (1.0 + 0.45 * tier), 0.24, color)
		streak.along = true
		streak.drag = 7.0
		streak.size.y *= 0.8
	for k: int in [2, 4, 7][tier]:
		var star := _spray(&"star", at, way, 1.3, Vector2(3.0, 8.0) * (1.0 + 0.25 * tier), Vector2(0.20, 0.36), 0.62, _STAR)
		star.gravity = 13.0
		star.spin = randf_range(-9.0, 9.0)
	if tier > 0:
		_expanding_ring(at, width * 1.1, 0.22, Look.CREAM)
	if tier > 1:
		_expanding_ring(at - Vector3(0.0, 0.0, 1.9), width * 1.7, 0.34, color.lightened(0.3)).later(hold - 0.13)
		for k in 6:
			_spray(_any(_PUFFS), at - Vector3(0.0, 0.0, 1.7), way, 1.5, Vector2(3.0, 8.0), Vector2(0.7, 1.2), 0.5, _DUST).later(hold - 0.12).drag = 4.0
		if _camera:
			_lines.show_at(_camera, at, hold + 0.14)
			_camera.punch(0.05)


## A hit on a shield: it rings, and sparks slide off.
func _block(info: HitInfo, victim: Fighter, at: Vector3) -> void:
	var away := Vector2(signf(at.x - victim.global_position.x), 0.35)
	var tint := _team(victim).lightened(0.45)
	var strong := clampf(info.damage / 14.0, 0.3, 1.4)
	sprites.toss(&"twinkle", at, Vector3.ZERO, 0.6 + 0.6 * strong, 0.2, Look.CREAM).spin = 5.0
	for k in 3 + int(4.0 * strong):
		var chip := _spray(_any(_SHARDS), at, away, 1.2, Vector2(3.0, 8.0), Vector2(0.16, 0.30), 0.45, tint)
		chip.gravity = 14.0
		chip.spin = randf_range(-12.0, 12.0)
	for k in 3:
		var streak := _spray(&"streak", at, away, 1.4, Vector2(8.0, 13.0), Vector2(0.4, 0.7), 0.2, Look.CREAM)
		streak.along = true
		streak.drag = 8.0

#endregion


#region Changes of state

func _on_changed(fighter: Fighter, before: FighterState) -> void:
	var state := fighter.state
	var feet := _feet(fighter)
	if before is RespawnState and not state is KOState:
		_break_crate(fighter, true)
	if state is KnockdownState:
		_thud(fighter)
	elif state is LandingState:
		var speed := absf(_landing[_fighters.find(fighter)])
		if speed > 0.7:
			_kick_up(feet, 0.0, 2 if speed < 1.9 else 4, clampf(speed / 2.4, 0.5, 1.1))
	elif state is DashState:
		_kick_up(feet, -fighter.facing, 3, 0.7)
	elif state is RunBrakeState:
		_kick_up(feet, fighter.facing, 3, 0.6)
	elif state is AirState and before is JumpSquatState:
		_kick_up(feet, 0.0, 2, 0.65)
	elif state is ShieldBreakState:
		_shatter(fighter)
	elif state is DodgeState and String(state.state_name()).begins_with("Tech"):
		_expanding_ring(feet + Vector3(0.0, 0.25, 0.6), 2.2, 0.28, Look.CREAM)
		sprites.toss(&"twinkle", _middle(fighter) + Vector3(0.0, 0.0, 0.8), Vector3.ZERO, 1.7, 0.26, Look.CREAM).spin = 6.0
		_kick_up(feet, 0.0, 4, 0.8)
	elif state is LedgeHangState:
		sprites.toss(&"twinkle", feet + Vector3(0.0, Units.to_meters(fighter.stats.height), 0.6), Vector3.ZERO, 0.9, 0.25, Look.CREAM)


## Flat on the ground after a flight: dust to both sides, and a few stars.
func _thud(fighter: Fighter) -> void:
	var feet := _feet(fighter)
	var speed := absf(_landing[_fighters.find(fighter)])
	_kick_up(feet, 0.0, 7, 1.15)
	_expanding_ring(feet + Vector3(0.0, 0.1, 0.5), 3.0, 0.3, Look.CREAM).size.y *= 0.3
	for k in 4:
		var star := sprites.toss(&"star", feet + Vector3(randf_range(-0.6, 0.6), 0.3, 0.7), Vector3(randf_range(-3.0, 3.0), randf_range(4.0, 7.0), 0.0),
				randf_range(0.2, 0.32), 0.6, _STAR)
		star.gravity = 16.0
		star.spin = randf_range(-8.0, 8.0)
	if _camera and speed > 2.0:
		_camera.shake(0.07)


## A shield bursts: shards, two rings and a pop.
func _shatter(fighter: Fighter) -> void:
	var at := _middle(fighter) + Vector3(0.0, 0.0, 0.5)
	var tint := _team(fighter).lightened(0.25)
	var radius := Units.to_meters(fighter.stats.shield_radius)
	for k in 18:
		var angle := TAU * k / 18.0 + randf_range(-0.15, 0.15)
		var way := Vector3(cos(angle), sin(angle), 0.0)
		var shard := sprites.toss(_any(_SHARDS), at + way * radius * 0.7, way * randf_range(5.0, 12.0) + Vector3.UP * 2.0, randf_range(0.35, 0.7),
				randf_range(0.6, 0.95), tint if k % 3 else Look.CREAM)
		shard.gravity = 15.0
		shard.drag = 1.5
		shard.angle = randf() * TAU
		shard.spin = randf_range(-11.0, 11.0)
	_expanding_ring(at, radius * 4.4, 0.4, Look.CREAM)
	_expanding_ring(at, radius * 3.2, 0.32, tint)
	if _camera:
		_camera.shake(0.16)

#endregion


#region Things that last

## Clouds behind whoever is launched hard, and now and then a star.
func _show_trail(fighter: Fighter) -> void:
	if fighter.hitlag_frames > 0 or not fighter.is_tumbling() or fighter.grounded or fighter.state is KOState:
		return
	var speed := (fighter.velocity_self + fighter.velocity_knockback)
	if speed.length() < _TRAIL_SPEED:
		return
	var hard := clampf((speed.length() - _TRAIL_SPEED) / 4.0, 0.0, 1.0)
	var at := _middle(fighter) + Vector3(randf_range(-0.15, 0.15), randf_range(-0.15, 0.15), -0.5)
	if _ticks % 2 == 0 or hard > 0.6:
		var puff := sprites.toss(_any(_PUFFS), at, Vector3(speed.x, speed.y, 0.0) * 0.6, lerpf(0.65, 1.5, hard) * randf_range(0.8, 1.15),
				lerpf(0.32, 0.6, hard), _DUST.lerp(fighter.data.color.lightened(0.5), 0.35 * hard))
		puff.drag = 5.0
		puff.angle = randf() * TAU
		puff.fall = 0.75
	if hard > 0.45 and _ticks % 5 == 0:
		var star := sprites.toss(&"star", at, Vector3(randf_range(-2.0, 2.0), randf_range(0.0, 3.0), 0.0), 0.3, 0.6, _STAR)
		star.gravity = 9.0
		star.spin = randf_range(-9.0, 9.0)


## What a dizzy animal sees: its own favourite things and stars, going round and round.
func _show_halo(fighter: Fighter) -> void:
	var strength := 0.0
	var state := fighter.state
	if state.state_name() == &"Dizzy":
		strength = clampf(minf(state.frame / 12.0, state.frames_until_actionable() / 20.0), 0.0, 1.0)
	elif state is HitstunState and (state as HitstunState).is_dazed():
		strength = clampf(minf(state.frame / 6.0, ((state as HitstunState).duration - state.frame) / 10.0), 0.0, 1.0)
	elif state is KnockdownState:
		strength = clampf(minf(state.frame / 6.0, (46.0 - state.frame) / 12.0), 0.0, 1.0)
	if strength <= 0.0 or not fighter.model:
		return
	var head := fighter.model.head_position() + Vector3(0.0, 0.52, 0.0)
	var many := 5 if state is ShieldBreakState else 3
	for k in many:
		var angle := TAU * k / many + fighter.frame_count * 0.085
		var at := head + Vector3(cos(angle) * 0.62, sin(angle * 2.0) * 0.05 + sin(angle) * -0.13, sin(angle) * 0.62)
		var near := 0.86 + 0.18 * sin(angle)
		var tile := fighter.data.trinket if k % 2 == 0 and not fighter.data.trinket.is_empty() else &"star"
		sprites.draw(tile, at, (0.44 if tile != &"star" else 0.27) * near * strength, 0.25 * sin(fighter.frame_count * 0.11 + k),
				_STAR if tile == &"star" else Color.WHITE)


## Sweat behind a shield that won't last, and what poison does.
func _show_worries(fighter: Fighter) -> void:
	if fighter.is_shielding() and fighter.shield_hp < SmashFormulas.SHIELD_MAX * 0.45 and _ticks % 9 == 0 and fighter.model:
		var side := randf_range(-1.0, 1.0)
		var bead := sprites.toss(&"drop", fighter.model.head_position() + Vector3(side * 0.2, 0.25, 0.9), Vector3(side * 2.4, 3.2, 0.0), 0.24, 0.5, Color(0.55, 0.82, 0.98))
		bead.gravity = 13.0
		bead.angle = -side * 0.7
	if fighter.poison > 0 and fighter.poison_bites_in() == SmashFormulas.POISON_INTERVAL - 1 and not fighter.state is KOState:
		for k in 3:
			var fume := sprites.toss(_any(_PUFFS), _middle(fighter) + Vector3(randf_range(-0.5, 0.5), randf_range(0.0, 0.5), 0.6),
					Vector3(randf_range(-0.4, 0.4), randf_range(0.9, 1.7), 0.0), randf_range(0.25, 0.42), 0.8, _VENOM)
			fume.angle = randf() * TAU


## Splashes on the way into the water and out of it, and ripples around whoever wades.
func _show_water(fighter: Fighter, i: int) -> void:
	# Knockouts and new lives move a fighter without passing the surface.
	if fighter.state is KOState or fighter.state is RespawnState or _states[i] is KOState or _states[i] is RespawnState:
		return
	var wet := _in_water(fighter)
	var at := _feet(fighter)
	if wet != _wet[i]:
		# Whoever comes out leaves the water that was over it a tick ago.
		var surface := _stage.water_at(at.x)
		if surface > -INF:
			var speed := maxf(absf((fighter.velocity_self + fighter.velocity_knockback).y), absf(_landing[i]))
			_splash(Vector3(at.x, surface, 0.5), _girth(fighter), clampf(speed / 2.4, 0.0, 1.5) * (1.0 if wet else 0.6))
	elif wet and fighter.grounded and absf(fighter.velocity_self.x) > _WADE_SPEED and _ticks % _WADE_TICKS == 0:
		_splash(Vector3(at.x, _stage.water_at(at.x), 0.5), _girth(fighter), 0.12)


## Water thrown up at [param at], on its surface, by something [param wide] meters across.
## [param force] goes from 0 (a ripple) to 1.5.
func _splash(at: Vector3, wide: float, force: float) -> void:
	for k in 1 if force < 0.3 else 2:
		var ripple := _expanding_ring(at, wide * (1.3 + 0.7 * force), 0.45 + 0.2 * force, _WATER)
		# Seen from the side, and all of it above the surface.
		ripple.angle = 0.0
		ripple.size.y *= 0.16
		ripple.at.y += ripple.size.y * ripple.growth * 0.4
		ripple.later(0.14 * k)
	for k in int(22.0 * force):
		var drop := _spray(&"drop", at + Vector3(randf_range(-0.4, 0.4) * wide, 0.05, randf_range(-0.3, 0.3)), Vector2(0.0, 1.0), 0.6,
				Vector2(3.5, 9.5) * (0.4 + 0.6 * force), Vector2(0.18, 0.40) * (0.7 + 0.3 * wide), 0.75, _WATER)
		drop.gravity = 15.0
		drop.along = true
		drop.tilt = PI / 2.0
	for k in int(4.0 * force):
		var mist := sprites.toss(_any(_PUFFS), at + Vector3(randf_range(-0.35, 0.35) * wide, 0.1, -0.2), Vector3(randf_range(-1.0, 1.0), randf_range(1.5, 3.5) * force, 0.0),
				randf_range(0.5, 0.8) * wide, 0.4, Color(_WATER, 0.3))
		mist.drag = 3.0
		mist.angle = randf() * TAU
		mist.fades = true


## The crate an animal arrives in: at the start of a fight, and after a knockout.
func _show_crate(fighter: Fighter, i: int) -> void:
	var out := Delivery.out_for(fighter)
	var arriving := fighter.arriving >= 0
	if arriving:
		var frame := Delivery.arrival(fighter)
		if frame == Delivery.FALL and _arrived[i] != frame:
			_kick_up(_feet(fighter), 0.0, 7, 1.2)
			if _camera:
				_camera.shake(0.10)
		if out == 0 and _arrived[i] != frame:
			_break_crate(fighter, false)
			_puff_ring(_feet(fighter) + Vector3(0.0, 0.5, 0.0), 1.2)
		_arrived[i] = frame
		if out >= 0 or frame < 0:
			return
	elif not fighter.state is RespawnState:
		return
	var tall := Units.to_meters(fighter.stats.height)
	var feet := _feet(fighter) + Vector3(0.0, Delivery.height(fighter), 0.0)
	var lean := Delivery.lean(fighter)
	var bottom := _sunk(tall) if not arriving else 0.0
	var middle := feet + Vector3(0.0, bottom + _CRATE.y * 0.5, 0.0)
	if not arriving:
		if fighter.state.frame == Delivery.RESPAWN_OPEN and _arrived[i] != fighter.falls:
			_arrived[i] = fighter.falls
			_open_lid(middle + Vector3(0.0, _CRATE.y * 0.5, 0.0), fighter)
		_show_balloons(fighter, middle, lean)
	sprites.draw(&"crate_back", middle + Vector3(0.0, 0.10, _BACK), _CRATE.x, lean)
	if out < 0:
		var lifted := 0.06 * absf(lean) / 0.1
		sprites.draw(&"lid", middle + Vector3(0.0, _CRATE.y * 0.5 + 0.06 + lifted, _FRONT - 0.1), _CRATE.x * 1.04, lean * 1.6, Color.WHITE, 0.62)
	sprites.draw(&"crate_front", middle + Vector3(0.0, 0.0, _FRONT), _CRATE.x, lean)


## Where the bottom of a floating crate is, below the feet of an animal [param tall] meters high: it looks over the rim.
static func _sunk(tall: float) -> float:
	return minf(tall * 0.42, 0.8) - _CRATE.y


func _show_balloons(fighter: Fighter, middle: Vector3, lean: float) -> void:
	for k in _BALLOONS.size():
		var knot := middle + Vector3(signf(_BALLOONS[k].x) * _CRATE.x * 0.46, _CRATE.y * 0.42, _BACK - 0.05)
		var at := _balloon(fighter, middle, k)
		var string := at + Vector3(0.0, -0.42, 0.0) - knot
		sprites.draw(&"streak", knot + string * 0.5, string.length(), atan2(string.y, string.x), Look.INK, 0.035 / string.length() * 4.0)
		sprites.draw(&"balloon", at, 0.98, lean + 0.10 * sin(fighter.frame_count * 0.05 + k * 1.7), _balloon_color(fighter, k))


func _balloon(fighter: Fighter, middle: Vector3, k: int) -> Vector3:
	var sway := sin(fighter.frame_count * 0.045 + k * 2.1)
	return middle + Vector3(_BALLOONS[k].x + 0.10 * sway, _BALLOONS[k].y - 0.35 + 0.06 * cos(fighter.frame_count * 0.06 + k), _BACK - 0.1 - 0.02 * k)


func _balloon_color(fighter: Fighter, k: int) -> Color:
	return _team(fighter) if k % 2 == 0 else fighter.data.color.lightened(0.25)


func _open_lid(at: Vector3, fighter: Fighter) -> void:
	var lid := sprites.toss(&"lid", at + Vector3(0.0, 0.1, _FRONT), Vector3(6.0 * -fighter.facing, 12.0, 0.0), _CRATE.x, 0.9)
	lid.size.y *= 0.62
	lid.gravity = 26.0
	lid.spin = 9.0 * fighter.facing
	lid.rise = 0.0
	_puff_ring(at, 0.8)


## The crate falls to pieces: when it was thrown open on the ground, or when whoever stood in it has left.
func _break_crate(fighter: Fighter, floating: bool) -> void:
	var tall := Units.to_meters(fighter.stats.height)
	var middle := _feet(fighter) + Vector3(0.0, _CRATE.y * 0.5 + (_sunk(tall) if floating else 0.0), 0.0)
	for k in 9:
		var x := randf_range(-0.9, 0.9)
		var plank := sprites.toss(_any(_SPLINTERS), middle + Vector3(x, randf_range(-0.4, 0.4), _FRONT if k % 2 == 0 else _BACK),
				Vector3(x * 5.0 + randf_range(-1.5, 1.5), randf_range(1.0, 6.0) if floating else randf_range(4.0, 9.0), 0.0), randf_range(0.8, 1.35), randf_range(0.7, 1.0))
		plank.gravity = 20.0
		plank.angle = randf_range(-0.5, 0.5)
		plank.spin = randf_range(-9.0, 9.0)
		plank.rise = 0.0
	for k in 4:
		_spray(_any(_PUFFS), middle + Vector3(0.0, 0.0, 0.4), Vector2(0.0, 1.0), 3.0, Vector2(1.5, 4.0), Vector2(0.6, 1.0), 0.45, _DUST).drag = 4.0
	if not floating:
		_open_lid(middle + Vector3(0.0, _CRATE.y * 0.5, 0.0), fighter)
		return
	for k in _BALLOONS.size():
		var balloon := sprites.toss(&"balloon", _balloon(fighter, middle, k), Vector3(_BALLOONS[k].x * 0.6, randf_range(2.6, 4.2), 0.0), 0.98, 2.6, _balloon_color(fighter, k))
		balloon.gravity = -3.0
		balloon.spin = randf_range(-0.35, 0.35)
		balloon.rise = 0.0
		balloon.fall = 0.15

#endregion


#region Knockouts

func _on_knocked_out(fighter: Fighter, i: int) -> void:
	var zone := _stage.blast_zone
	var bounds := _stage.camera_bounds
	var p := fighter.global_position
	var at := Vector3(clampf(p.x, bounds.position.x, bounds.end.x), clampf(p.y, bounds.position.y, bounds.end.y), 1.0)
	# Back toward the fight from the side it left on.
	var inward := Vector2(0.0, 1.0)
	if p.y > zone.position.y:
		inward = Vector2(0.0, -1.0) if p.y >= zone.end.y else Vector2(-signf(p.x - zone.get_center().x), 0.12).normalized()
	var upward := inward.y < -0.5
	var color := fighter.data.color.lightened(0.12)
	if _camera:
		_camera.shake(FightCamera.KNOCKOUT_SHAKE)
	if upward and i < _doubles.size():
		# Every other time the glass is in the way.
		if fighter.falls % 2 == 0:
			_doubles[i].hit_the_glass(_camera, sprites)
		else:
			_doubles[i].fly_away(_camera, at, sprites, color)
		return
	_flare(at, inward, color)
	_shower(fighter, at, inward)


## A fan of painted light from the edge of the picture.
func _flare(at: Vector3, inward: Vector2, color: Color) -> void:
	var base := inward.angle()
	for k in 9:
		var spread := (k - 4) * 0.17 + randf_range(-0.04, 0.04)
		var length := randf_range(8.0, 13.0) * (1.0 - 0.45 * absf(spread))
		var way := Vector2.from_angle(base + spread)
		var ray := sprites.toss(&"streak", at + Vector3(way.x, way.y, 0.0) * length * 0.36, Vector3(way.x, way.y, 0.0) * 5.0, length, randf_range(0.45, 0.7),
				color if k % 2 == 0 else Look.CREAM)
		ray.angle = base + spread
		ray.size.y = randf_range(0.9, 1.7)
		ray.rise = 0.09
		ray.fall = 0.7
		ray.later(absf(spread) * 0.06)
	var blot := sprites.toss(&"splat", at, Vector3.ZERO, 6.5, 0.62, color)
	blot.angle = randf() * TAU
	blot.fall = 0.45
	var burst := sprites.toss(&"burst_a", at + Vector3(0.0, 0.0, 0.1), Vector3.ZERO, 4.6, 0.42, _HEAT[1])
	burst.spin = 1.4
	_expanding_ring(at, 9.0, 0.5, Look.CREAM)


## Everything it held dear, and stars.
func _shower(fighter: Fighter, at: Vector3, inward: Vector2) -> void:
	var trinket := fighter.data.trinket
	for k in 16:
		var mine := k % 2 == 0 and not trinket.is_empty()
		var bit := _spray(trinket if mine else &"star", at, (inward + Vector2(0.0, 0.35)).normalized(), 1.5, Vector2(7.0, 17.0),
				Vector2(0.6, 0.95) if mine else Vector2(0.3, 0.55), randf_range(1.0, 1.5), Color.WHITE if mine else _STAR)
		bit.gravity = 15.0
		bit.drag = 0.7
		bit.spin = randf_range(-7.0, 7.0)
		bit.fall = 0.25
	for k in 7:
		_spray(_any(_PUFFS), at, inward, 1.6, Vector2(2.0, 8.0), Vector2(1.2, 2.2), 0.8, _DUST).drag = 3.0

#endregion


#region Building blocks

## One bit thrown from [param at] about the way of [param way], up to [param spread] radians off.
func _spray(tile: StringName, at: Vector3, way: Vector2, spread: float, speed: Vector2, size: Vector2, life: float, color: Color) -> EffectSprites.Bit:
	var to := way.rotated(randf_range(-spread, spread)) * randf_range(speed.x, speed.y)
	var bit := sprites.toss(tile, at + Vector3(to.x, to.y, 0.0) * 0.02, Vector3(to.x, to.y, 0.0), randf_range(size.x, size.y), life * randf_range(0.8, 1.15), color)
	bit.angle = randf() * TAU
	return bit


func _expanding_ring(at: Vector3, width: float, life: float, color: Color) -> EffectSprites.Bit:
	var ring := sprites.toss(&"ring", at + Vector3(0.0, 0.0, -0.1), Vector3.ZERO, width * 0.45, life, color)
	ring.growth = 2.2
	ring.angle = randf() * TAU
	ring.fades = true
	ring.fall = 0.7
	return ring


## Dust from the feet: to both sides, or to the one of [param side].
func _kick_up(feet: Vector3, side: float, many: int, size: float) -> void:
	if feet.y < _stage.water_at(feet.x):
		return
	for k in many:
		var way := side if side != 0.0 else (-1.0 if k % 2 == 0 else 1.0)
		var puff := sprites.toss(_any(_PUFFS), feet + Vector3(way * randf_range(0.1, 0.5), 0.12, randf_range(-0.3, 0.8)),
				Vector3(way * randf_range(1.6, 4.6) * size, randf_range(0.4, 1.7) * size, 0.0), randf_range(0.45, 0.8) * size, randf_range(0.30, 0.5), _DUST)
		puff.drag = 4.5
		puff.angle = randf() * TAU
		puff.spin = -way * 2.0
		puff.fall = 0.7


## A flat ring of puffs: something to push off from in the air.
func _puff_ring(at: Vector3, size: float) -> void:
	for k in 7:
		var angle := TAU * k / 7.0
		var puff := sprites.toss(_any(_PUFFS), at + Vector3(cos(angle) * 0.35 * size, sin(angle) * 0.07, sin(angle) * 0.35), Vector3(cos(angle) * 3.2 * size, sin(angle) * 0.6 - 0.4, 0.0),
				0.42 * size, 0.34, _DUST)
		puff.drag = 5.0
		puff.angle = randf() * TAU


## The colour of whoever plays it.
static func _team(fighter: Fighter) -> Color:
	return Look.PLAYERS[(fighter.player_slot - 1) % Look.PLAYERS.size()]


func _in_water(fighter: Fighter) -> bool:
	var feet := _feet(fighter)
	return feet.y < _stage.water_at(feet.x)


## How wide a splash it makes, in meters.
func _girth(fighter: Fighter) -> float:
	return clampf(Units.to_meters(fighter.stats.radius) * 2.0, 0.8, 2.0)


func _feet(fighter: Fighter) -> Vector3:
	return fighter.global_position + fighter.visual_offset


func _middle(fighter: Fighter) -> Vector3:
	return _feet(fighter) + Vector3(0.0, Units.to_meters(fighter.stats.height) * 0.5, 0.0)


static func _any(tiles: Array[StringName]) -> StringName:
	return tiles[randi() % tiles.size()]

#endregion
