class_name SinkingHazard
extends TimedHazard
## Angkor's causeway stands in the water, and two of its paving stones have
## worked loose. The pools bubble for 1.75 seconds, then one paver (sometimes
## both) sinks with whoever is on it. A separate step rises over a dry paver.

const DEPTH := 9.0
## Frames going down, in all, and coming back up at the end of that.
const SINK := 40
const DOWN := 420
const RISE := 80
const STEP_LIFT := 16.2
## Keep the one-way surface out of the collision layer until it clears the
## paver, so it can't scoop up someone who is running along the floor.
const STEP_CLEARANCE := 1.2

@export var stone_left: StagePiece
@export var stone_right: StagePiece
@export var step_left: SoftPlatform
@export var step_right: SoftPlatform
## The water over each stone, seen only while it's down: at rest it would show in the joints.
@export var water_left: Array[MeshInstance3D] = []
@export var water_right: Array[MeshInstance3D] = []
@export var bubbles_left: Spray
@export var bubbles_right: Spray
@export var dust_left: Spray
@export var dust_right: Spray


func _ready() -> void:
	reset()
	sync_visuals()


func strike_length() -> int:
	return DOWN


func danger_length() -> int:
	return SINK


func blockable() -> bool:
	return false


## Whether the left (-1) or right (1) stone sinks on this visit.
func takes(side: int) -> bool:
	return visit % 3 == 2 or visit % 3 == (0 if side < 0 else 1)


func step(fighters: Array[Fighter], damage_multiplier: float) -> void:
	if not enabled:
		pose(fighters)
		return
	super.step(fighters, damage_multiplier)


func _travel() -> float:
	var at := strike_frame()
	if not enabled or at < 0:
		return 0.0
	return smoothstep(0.0, SINK, at) * (1.0 - smoothstep(DOWN - RISE, DOWN, at))


func pose(riders: Array[Fighter]) -> void:
	var travel := _travel()
	var depth := roundf(DEPTH * travel * 100.0) / 100.0
	var lift := roundf(STEP_LIFT * travel * 100.0) / 100.0
	stone_left.place(Vector2(0.0, -depth if takes(-1) else 0.0), false, riders)
	stone_right.place(Vector2(0.0, -depth if takes(1) else 0.0), false, riders)
	_place_step(step_left, 0.0 if takes(-1) else lift, riders)
	_place_step(step_right, 0.0 if takes(1) else lift, riders)


func _place_step(platform: SoftPlatform, lift: float, riders: Array[Fighter]) -> void:
	var top := Units.to_units(platform.get_top()) - platform.offset.y + lift
	platform.place(Vector2(0.0, lift), top <= STEP_CLEARANCE, riders)


func water_at(x: float) -> float:
	for side: int in [-1, 1]:
		var piece := stone_left if side < 0 else stone_right
		var rect := piece.get_rect()
		if piece.offset.y < 0.0 and x * Units.PER_METER >= rect.position.x and x * Units.PER_METER <= rect.end.x:
			return (water_left if side < 0 else water_right)[0].global_position.y
	return -INF


func danger_zone() -> Rect2:
	var zone := (stone_left if takes(-1) else stone_right).get_rect()
	if takes(-1) and takes(1):
		zone = zone.merge(stone_right.get_rect())
	return Rect2(zone.position.x, -DEPTH, zone.size.x, DEPTH + 5.0)


func sync_visuals() -> void:
	draw_debug()
	var at := strike_frame() + WARNING if enabled else -1
	for side: int in [-1, 1]:
		var piece := stone_left if side < 0 else stone_right
		var platform := step_left if side < 0 else step_right
		var bubbles := bubbles_left if side < 0 else bubbles_right
		var dust := dust_left if side < 0 else dust_right
		for water in (water_left if side < 0 else water_right):
			water.visible = piece.offset.y < 0.0
		bubbles.show_at(at if takes(side) else -1, WARNING + SINK)
		dust.position.y = maxf(0.05, platform.get_top())
		dust.show_at(-1 if takes(side) else at, WARNING + SINK)
