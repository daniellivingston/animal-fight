class_name GrabbedSituation
extends CpuSituation
## Held by an opponent: mash out, and DI the throw. Levels 1-2 don't mash, as in
## Smash; the rest press different buttons about every
## [member CpuDifficulty.Params.mash_interval] frames, starting one reaction
## time after the grab. The DI for a throw comes from the thrower's perceived
## throw (rule R1), so fast throws can be over before it's held. The training
## modes don't mash and use the dummy's DI.

const _MASH_BUTTONS: Array[int] = [InputPlan.ATTACK, InputPlan.SPECIAL, InputPlan.JUMP]

## Mash intervals above this mean the level doesn't mash.
const NEVER := 30.0

var _next_mash := 0
var _button := 0
var _di := Vector2.ZERO
var _di_for := -1


func situation_name() -> StringName:
	return &"Grabbed"


func takes_over() -> bool:
	return true


func applies(cpu: CpuController) -> bool:
	return cpu.fighter.state is GrabbedState or cpu.fighter.state is GrabReleaseState


func enter(cpu: CpuController) -> void:
	_next_mash = cpu.frame + cpu.params.reaction_frames
	_di_for = -1


func exit(cpu: CpuController) -> void:
	if not cpu.fighter.state is HitstunState:
		cpu.telemetry.escapes += 1


func update(cpu: CpuController) -> void:
	cpu.plan.clear()
	var throw_profile := _perceived_throw(cpu)
	if throw_profile:
		cpu.plan.hold(1, _throw_di(cpu, throw_profile))
		return
	if cpu.mode != CpuController.Mode.FIGHT or cpu.params.mash_interval > NEVER or cpu.frame < _next_mash \
			or not cpu.fighter.state is GrabbedState:
		cpu.plan.hold(1)
		return
	_next_mash = cpu.frame + maxi(roundi(cpu.params.mash_interval * cpu.rng.randf_range(0.85, 1.15)), 2)
	# A different button each time, so even a short interval releases them all.
	_button = (_button + cpu.rng.randi_range(1, _MASH_BUTTONS.size() - 1)) % _MASH_BUTTONS.size()
	cpu.plan.hold(1, Vector2.ZERO, _MASH_BUTTONS[_button])


func _perceived_throw(cpu: CpuController) -> MoveProfile:
	if not cpu.fighter.state is GrabbedState or not cpu.has_target() \
			or cpu.target.activity != FighterSnapshot.Activity.THROW:
		return null
	return cpu.target_book.get_profile(cpu.target.move_slot)


## The stick to hold through the release, chosen once per throw.
func _throw_di(cpu: CpuController, throw_profile: MoveProfile) -> Vector2:
	if _di_for == cpu.target.state_started:
		return _di
	_di_for = cpu.target.state_started
	_di = Vector2.ZERO
	var x := cpu.fighter.global_position.x
	var knockback := throw_profile.knockback_at(cpu.me.percent, cpu.me.stats.weight)
	var launch := Vector2.from_angle(deg_to_rad(throw_profile.launch_angle(knockback, false, cpu.target.facing)))
	if cpu.mode != CpuController.Mode.FIGHT:
		_di = AiDi.fixed(cpu.dummy_di, launch, x)
	elif cpu.params.di_quality > 0.0:
		if cpu.rng.randf() >= cpu.params.di_quality:
			_di = Vector2.from_angle(cpu.rng.randf() * TAU)
		else:
			var margin := Predict.launch_margin(cpu.me.stats, cpu.me.position,
					SmashFormulas.launch_velocity(knockback, launch.angle()), SmashFormulas.hitstun_frames(knockback), cpu.stage, 20)
			# In danger, or below situational DI: live longer. Otherwise get away from follow-ups.
			_di = AiDi.fixed(AiDi.Mode.SURVIVAL, launch, x) if margin < 80.0 or cpu.params.di_quality < 0.8 \
					else AiDi.away(cpu.fighter, cpu.target.position.x)
	return _di
