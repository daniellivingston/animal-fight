class_name HazardSituation
extends CpuSituation
## The stage's hazard has given its warning and the CPU stands where it will
## strike: get out toward the middle of the stage, or shield if it's too late.
## Low levels often don't notice, once per warning. The zone and its timing come
## from [StageHazard], so this works on any stage (rule R7).

## Extra room kept around the zone, in units.
const MARGIN := 6.0
## With less time than this (frames), shield.
const TOO_LATE := 9

var _warned := false
var _noticed := false


func situation_name() -> StringName:
	return &"Hazard"


func applies(cpu: CpuController) -> bool:
	if cpu.hazard_in < 0:
		_warned = false
		return false
	if not _warned:
		_warned = true
		_noticed = cpu.rng.randf() < lerpf(0.25, 1.0, cpu.skill)
	return _noticed and cpu.can_act() and not cpu.fighter.state is LedgeHangState and _in_zone(cpu)


func update(cpu: CpuController) -> void:
	if not cpu.can_replan():
		return
	var zone := cpu.world.hazard.danger_zone()
	cpu.plan.clear()
	cpu.tactic = &"leave hazard"
	cpu.plan.label = "leave hazard"
	if cpu.fighter.grounded and cpu.hazard_in <= TOO_LATE:
		cpu.plan.shield(TOO_LATE)
		return
	var inward := 1 if zone.get_center().x < cpu.stage.center_x() else -1
	cpu.plan.hold(2, Vector2(inward, 0.0))


static func _in_zone(cpu: CpuController) -> bool:
	var zone := cpu.world.hazard.danger_zone().grow_individual(MARGIN, 0.0, MARGIN, 0.0)
	var half := cpu.me.hurt_half_width()
	var feet := cpu.me.position
	return feet.x + half > zone.position.x and feet.x - half < zone.end.x and feet.y < zone.end.y
