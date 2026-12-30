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


func situation_name() -> StringName:
	return &"Hazard"


func applies(cpu: CpuController) -> bool:
	if cpu.hazard_in < 0:
		_warned = false
		cpu.hazard_noticed = false
		return false
	if not _warned:
		_warned = true
		cpu.hazard_noticed = cpu.rng.randf() < lerpf(0.25, 1.0, cpu.skill)
	return cpu.hazard_noticed and cpu.can_act() and not cpu.fighter.state is LedgeHangState and _overlapping_zone(cpu).has_area()


func update(cpu: CpuController) -> void:
	if not cpu.can_replan():
		return
	var zone := _overlapping_zone(cpu)
	cpu.plan.clear()
	cpu.tactic = &"leave hazard"
	cpu.plan.label = "leave hazard"
	if cpu.fighter.grounded and cpu.hazard_in <= TOO_LATE and cpu.world.hazard.blockable():
		cpu.plan.shield(TOO_LATE)
		return
	cpu.plan.hold(2, Vector2(_way_out(cpu, zone.get_center().x), 0.0))


## Which way to leave a zone around [param middle]: over the middle of the
## ground, straight out when the zone is there itself, and back over the ground
## it stands on when the zone is beside it.
static func _way_out(cpu: CpuController, middle: float) -> int:
	var x := cpu.me.position.x
	if cpu.stage.edge_distance(middle) < 0.0:
		return 1 if x < cpu.stage.home_center(x) else -1
	var home := cpu.stage.home_center(middle)
	if absf(middle - home) < 12.0:
		return 1 if x >= middle else -1
	return 1 if middle < home else -1


## Units it can walk toward [param direction] before it's in the way of a hazard
## it has noticed (INF without one on its way).
static func room_before(cpu: CpuController, direction: int) -> float:
	var zone := zone_ahead(cpu, direction)
	if not zone.has_area():
		return INF
	var x := cpu.me.position.x
	var room := zone.position.x - x if direction > 0 else x - zone.end.x
	return maxf(room - cpu.me.hurt_half_width(), 0.0)


## The first noticed hazard zone ahead at the CPU's height, or an empty rect.
static func zone_ahead(cpu: CpuController, direction: int) -> Rect2:
	if cpu.hazard_in < 0 or not cpu.hazard_noticed:
		return Rect2()
	var feet := cpu.me.position
	var nearest := Rect2()
	var best := INF
	for zone in cpu.world.hazard.danger_zones():
		var room := zone.position.x - feet.x if direction > 0 else feet.x - zone.end.x
		if feet.y < zone.end.y and room > 0.0 and room < best:
			nearest = zone
			best = room
	return nearest


static func _overlapping_zone(cpu: CpuController) -> Rect2:
	var reach := cpu.me.hurt_half_width() + MARGIN
	var feet := cpu.me.position
	for zone in cpu.world.hazard.danger_zones():
		if feet.x + reach > zone.position.x and feet.x - reach < zone.end.x and feet.y < zone.end.y:
			return zone
	return Rect2()
