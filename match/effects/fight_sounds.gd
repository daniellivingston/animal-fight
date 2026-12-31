class_name FightSounds
extends Node
## What a fight sounds like. Works like [FightEffects], and never touches the
## simulation either: hits and knockouts come from [Fighter]'s signals, once each even
## when online play replays frames. The rest is found by comparing with the last tick.

## Knockback from which a hit makes the animal cry out.
const _BIG_FORCE := 135.0
## How often a hit that only knocks it over does.
const _CRY := 0.35
## Ticks between two calls of the same animal.
const _BREATH := 100
## A correction online can shift something by a few frames. That isn't a second one.
const _SAME := 6
## The swing is heard this long before the move can hit.
const _LEAD := 2
## Parts of a move closer than this are one swing.
const _SWING_GAP := 5
const _CHEER := 24
const _NEVER := -1000

var _simulation: FightSimulation
var _fighters: Array[Fighter] = []
var _states: Array[FighterState] = []
var _entered: Array[int] = []
var _jumps: Array[int] = []
var _falling: Array[float] = []
## The last frame of the current move that has been heard. Charging holds a move back.
var _heard: Array[int] = []
var _called: Array[int] = []
var _cheered: Array[bool] = []
var _crate: Array[int] = []
## When each fighter last made each sound.
var _made: Array[Dictionary] = []
var _swings: Dictionary[MoveData, PackedInt32Array] = {}
var _phase := FightSimulation.Phase.COUNTDOWN
var _number := 0
var _warned := false
var _striking := false
var _closing := false
var _ticks := 0


func _init() -> void:
	name = "FightSounds"


## Starts to listen to the fighters of [param simulation].
func setup(simulation: FightSimulation) -> void:
	_simulation = simulation
	_fighters = simulation.fighters.duplicate()
	for list: Array in [_states, _entered, _jumps, _falling, _heard, _called, _cheered, _crate, _made]:
		list.resize(_fighters.size())
	for i in _fighters.size():
		_fighters[i].hit_taken.connect(_on_hit.bind(i))
		_fighters[i].knocked_out.connect(_on_knocked_out.bind(i))
	reset()


## A new fight between the same fighters.
func reset() -> void:
	for i in _fighters.size():
		_remember(i)
		_heard[i] = 0
		_called[i] = _NEVER
		_cheered[i] = false
		_crate[i] = -1
		_made[i] = {}
	_phase = _simulation.phase
	_number = 0
	_warned = false
	_striking = false
	_closing = false


## Once per drawn step of the simulation.
func tick() -> void:
	_ticks += 1
	for i in _fighters.size():
		var fighter := _fighters[i]
		if fighter.state_entered > _entered[i] or fighter.state.get_script() != _states[i].get_script():
			_heard[i] = 0
			_on_changed(fighter, _states[i], i)
		if not fighter.grounded and fighter.jumps_used > maxi(_jumps[i], 1) and fighter.state is AirState:
			_make(&"jump", i, 0.0, 1.18)
		_listen_to_move(fighter, i)
		_listen_to_arrival(fighter, i)
		if fighter.cheering >= _CHEER and not _cheered[i]:
			_cheered[i] = true
			Sounds.call_of(fighter.data, 3.0)
		_remember(i)
	_listen_to_match()
	_listen_to_hazard()


func _remember(i: int) -> void:
	var fighter := _fighters[i]
	_states[i] = fighter.state
	_entered[i] = fighter.state_entered
	_jumps[i] = fighter.jumps_used
	_falling[i] = absf((fighter.velocity_self + fighter.velocity_knockback).y)


## Plays [param sound] for fighter [param i], unless it's the same one again.
func _make(sound: StringName, i: int, louder: float = 0.0, pitch: float = 1.0) -> void:
	if _ticks - (_made[i].get(sound, _NEVER) as int) < _SAME:
		return
	_made[i][sound] = _ticks
	Sounds.play(sound, louder, pitch)


func _cry(i: int, always: bool = false) -> void:
	if always or _ticks - _called[i] >= _BREATH:
		_called[i] = _ticks
		Sounds.call_of(_fighters[i].data)


#region Hits

func _on_hit(info: HitInfo, i: int) -> void:
	if info.shielded:
		Sounds.play(&"shield_hit", remap(clampf(info.damage, 2.0, 16.0), 2.0, 16.0, -6.0, 2.0))
		return
	var weak := remap(clampf(info.damage, 1.0, 12.0), 1.0, 12.0, -7.0, 0.0)
	if info.knockback >= _BIG_FORCE:
		Sounds.play(&"hit_heavy", 2.0, 0.86)
		_cry(i)
	elif info.tumble:
		Sounds.play(&"hit_heavy", weak * 0.5 - 1.0, 1.08)
		if randf() < _CRY:
			_cry(i)
	else:
		Sounds.play(&"hit_light", weak)


func _on_knocked_out(_fighter: Fighter, i: int) -> void:
	Sounds.play(&"knockout")
	_cry(i, true)

#endregion


#region Moves

func _on_changed(fighter: Fighter, before: FighterState, i: int) -> void:
	var state := fighter.state
	if state is KnockdownState:
		_make(&"slam", i)
	elif state is LandingState:
		if _falling[i] > 0.7:
			_make(&"land", i, remap(clampf(_falling[i], 0.7, 2.5), 0.7, 2.5, -5.0, 2.0))
	elif state is AirState and before is JumpSquatState:
		_make(&"jump", i)
	elif state is ShieldBreakState:
		if not before is ShieldBreakState:
			_make(&"shield_break", i)
	elif state is DodgeState or state is AirDodgeState:
		_make(&"dodge", i)
	elif state is GrabHoldState and not before is HoldingState:
		_make(&"hit_light", i, -5.0, 0.75)
	elif state is LedgeHangState:
		_make(&"land", i, -4.0, 1.35)
	elif state is AttackState and Moveset.is_special((state as AttackState).slot):
		_make(&"special", i)


## A swing before each part of a move that can hit. Specials have a sound of their own.
func _listen_to_move(fighter: Fighter, i: int) -> void:
	var attack := fighter.current_attack()
	if not attack or attack.frame <= _heard[i]:
		return
	if not Moveset.is_special(attack.slot):
		for at in _swings_of(attack.move):
			if at > _heard[i] and at <= attack.frame:
				# The slower the move, the deeper.
				_make(&"swing", i, 0.0, remap(clampf(at, 2.0, 20.0), 2.0, 20.0, 1.15, 0.8))
	_heard[i] = attack.frame


func _swings_of(move: MoveData) -> PackedInt32Array:
	if not _swings.has(move):
		var starts: Array[int] = []
		for hitbox in move.hitboxes:
			starts.append(maxi(hitbox.start_frame - _LEAD, 1))
		starts.sort()
		var swings := PackedInt32Array()
		for at in starts:
			if swings.is_empty() or at - swings[-1] >= _SWING_GAP:
				swings.append(at)
		_swings[move] = swings
	return _swings[move]


## The crate hits the ground (see [Delivery]).
func _listen_to_arrival(fighter: Fighter, i: int) -> void:
	if fighter.arriving < 0:
		return
	var frame := Delivery.arrival(fighter)
	if frame >= Delivery.FALL and _crate[i] < Delivery.FALL:
		_make(&"slam", i, -3.0, 1.1)
	_crate[i] = frame

#endregion


#region The match and its stage

func _listen_to_match() -> void:
	var number := Announcer.number(_simulation)
	if number > 0 and number != _number:
		Sounds.play(&"countdown")
	_number = number
	var phase := _simulation.phase
	if phase != _phase:
		_phase = phase
		match phase:
			FightSimulation.Phase.FIGHT:
				if not _simulation.rules.is_endless():
					Sounds.play(&"go")
			FightSimulation.Phase.BREAK, FightSimulation.Phase.OVER:
				Sounds.play(&"go", 0.0, 0.8)
	var closing := _simulation.sudden_death and phase == FightSimulation.Phase.FIGHT \
			and _simulation.phase_frame >= SmashFormulas.SUDDEN_DEATH_CLOSES_AFTER
	if closing and not _closing:
		Sounds.play(&"hazard_warning")
	_closing = closing


func _listen_to_hazard() -> void:
	var hazard := _simulation.stage.hazard
	var warned := hazard != null and hazard.warned_for() >= 0
	var striking := hazard != null and hazard.danger_in() == 0
	if warned and not _warned and not striking:
		Sounds.play(&"hazard_warning")
	if striking and not _striking:
		Sounds.play(&"hazard_strike")
	_warned = warned
	_striking = striking

#endregion
