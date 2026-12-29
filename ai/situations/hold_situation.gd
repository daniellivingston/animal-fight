class_name HoldSituation
extends CpuSituation
## Holding a grabbed opponent: pummel a few times when its percent makes the
## hold long enough, then throw. Throws are scored by damage, KOs, sending the
## opponent toward the nearer blast zone, and leaving a follow-up at low
## knockback; the softmax keeps the choice from being fixed (rule R2). Carrying
## somebody, walk to the nearer edge first and throw from there, before it breaks free.

var _decided := false


func situation_name() -> StringName:
	return &"Hold"


func takes_over() -> bool:
	return true


func applies(cpu: CpuController) -> bool:
	return cpu.fighter.state is HoldingState


func enter(cpu: CpuController) -> void:
	_decided = false
	cpu.telemetry.catches += 1


func update(cpu: CpuController) -> void:
	if cpu.fighter.state is ThrowState:
		return
	if cpu.fighter.state is CarryState:
		_carry(cpu)
		return
	if _decided and not cpu.plan.is_empty():
		return
	if cpu.book.throws.is_empty() or not cpu.has_target():
		return
	_decided = true
	# Low levels take a moment to decide, and often lose the grab to it.
	var hesitation := cpu.rng.randi_range(0, roundi((1.0 - cpu.skill) * 30.0))
	var pummels := 0
	if cpu.params.move_pool >= 3 and cpu.fighter.moveset.pummel:
		pummels = cpu.rng.randi_range(0, clampi(floori(cpu.target.percent / 40.0), 0, 3))
	var chosen := cpu.pick(_throw_tactics(cpu))
	cpu.plan.clear()
	cpu.plan.wait(hesitation)
	cpu.plan.pummel(pummels)
	chosen.build.call(cpu.plan)
	cpu.plan.label = chosen.name
	cpu.plan.committed = true
	cpu.tactic = chosen.name
	cpu.tactic_score = chosen.utility
	cpu.remember(chosen.name)
	cpu.telemetry.count_move(StringName(chosen.name.trim_prefix("throw ")))


func _carry(cpu: CpuController) -> void:
	if not cpu.plan.is_empty():
		return
	var x := cpu.me.position.x
	var direction := 1 if x >= cpu.stage.center_x() else -1
	var room := cpu.stage.edge_distance_toward(x, direction)
	var held := cpu.target.actionable_in if cpu.target.activity == FighterSnapshot.Activity.GRABBED else 60
	var patience := roundi(lerpf(20.0, 34.0, cpu.skill)) + cpu.rng.randi_range(0, 10)
	cpu.plan.clear()
	if room > 14.0 and held > patience:
		cpu.plan.hold(2, Vector2(direction, 0.0))
	else:
		# Turned toward the edge first.
		cpu.plan.hold(1, Vector2(direction * 0.5, 0.0))
		cpu.plan.hold(1, Vector2.ZERO, InputPlan.ATTACK)
		cpu.plan.hold(1)
		cpu.telemetry.count_move(Moveset.SPECIAL_THROW)
	cpu.plan.label = "carry off"
	cpu.plan.committed = true
	cpu.tactic = &"carry off"


func _throw_tactics(cpu: CpuController) -> Array[CpuSituation.Tactic]:
	var tactics: Array[CpuSituation.Tactic] = []
	var t := cpu.target
	var facing := cpu.me.facing
	for profile in cpu.book.throws:
		var knockback := profile.knockback_at(t.percent, t.stats.weight)
		var launch := Vector2.from_angle(deg_to_rad(profile.launch_angle(knockback, false, facing)))
		var value := profile.damage * 0.35 + (cpu.profile.move_bias(profile.slot) if cpu.profile else 0.0)
		if profile.kills(t, facing, cpu.stage):
			value += 8.0
		# Toward the closer side: up to +2 at the edge, for edgeguards.
		var side := signf(cpu.me.position.x - cpu.stage.center_x())
		var half := maxf((cpu.stage.main_right - cpu.stage.main_left) * 0.5, 1.0)
		value += launch.x * side * 2.0 * clampf(absf(cpu.me.position.x - cpu.stage.center_x()) / half, 0.0, 1.0)
		# Popped up close by: a combo starter.
		if cpu.params.combo_depth > 0 and launch.y > 0.8 and not SmashFormulas.is_tumble(knockback):
			value += 1.5
		var slot := profile.slot
		tactics.append(Tactic.new(StringName("throw " + slot), value,
				func(p: InputPlan) -> void: p.throw_held(slot, facing)))
	return tactics
