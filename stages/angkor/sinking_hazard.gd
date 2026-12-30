class_name SinkingHazard
extends TimedHazard
## Angkor's causeway stands in the water, and two of its paving stones have
## worked loose. They tremble for 1.75 seconds, then one (now and then both)
## sinks knee deep with whoever is on it. A trap to be caught in, not a wound.

const DEPTH := 9.0
## Frames going down, in all, and coming back up at the end of that.
const SINK := 40
const DOWN := 420
const RISE := 80

@export var stone_left: StagePiece
@export var stone_right: StagePiece
## The water over each stone, seen only while it's down: at rest it would show in the joints.
@export var water_left: Array[MeshInstance3D] = []
@export var water_right: Array[MeshInstance3D] = []
@export var bubbles_left: Spray
@export var bubbles_right: Spray


func _ready() -> void:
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


## How far down the stones of this visit are, in units.
func depth() -> float:
	var at := strike_frame()
	if at < 0:
		return 0.0
	var down := smoothstep(0.0, SINK, at) * (1.0 - smoothstep(DOWN - RISE, DOWN, at))
	return roundf(DEPTH * down * 100.0) / 100.0


func pose(riders: Array[Fighter]) -> void:
	stone_left.place(Vector2(0.0, -depth() if takes(-1) else 0.0), false, riders)
	stone_right.place(Vector2(0.0, -depth() if takes(1) else 0.0), false, riders)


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
	var at := strike_frame() if enabled else -WARNING - 1
	for side: int in [-1, 1]:
		var piece := stone_left if side < 0 else stone_right
		var bubbles := bubbles_left if side < 0 else bubbles_right
		var moving := takes(side) and at >= -WARNING
		if moving and at < 0:
			var shake := smoothstep(-WARNING, 0.0, at)
			piece.visual.position = Vector3(0.02 * sin(at * 1.9), 0.018 * sin(at * 1.3), 0.0) * shake
		elif not moving:
			piece.visual.position = Vector3(piece.offset.x, piece.offset.y, 0.0) / Units.PER_METER
		for water in (water_left if side < 0 else water_right):
			water.visible = piece.offset.y < 0.0
		bubbles.show_at(at + WARNING if moving else -1, WARNING + SINK)
