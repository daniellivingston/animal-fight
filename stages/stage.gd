class_name Stage
extends Node3D
## Base for stage scenes: the fighting area, its blast zones and camera
## limits, spawn points, soft platforms and ledges.
##
## Stages are built on the XY plane (fighters move in X and Y, Z is depth).
## Put [SoftPlatform]s, [StageLedge]s and at most one [StageHazard] anywhere
## under the stage; they are found automatically. Solid ground is any
## [StaticBody3D] on the world layer; solid ground that moves is a [StagePiece].
## A stage can have several grounds with gaps between them: every ground needs a
## ledge at each end.

## How far sudden death leaves around the ledges, and above them, in meters.
const INNER_MARGIN := Vector2(3.0, 5.0)
const INNER_HEIGHT := 10.0

## Fighters past these bounds (meters) are KO'd. Right and top are the end corner.
@export var blast_zone := Rect2(-24.0, -15.0, 48.0, 37.0)
## The camera never shows anything outside these bounds (meters).
@export var camera_bounds := Rect2(-16.0, -8.0, 32.0, 21.0)
## Spawn points, in player order.
@export var spawn_points: Array[Marker3D] = []
## Where the revival platform appears after a KO.
@export var respawn_marker: Marker3D
## How well feet hold here: multiplies every fighter's traction.
@export_range(0.05, 1.0) var grip := 1.0
## Patches with normal grip, as (x, y, width, height) in meters around the surface.
@export var grip_patches: Array[Rect2] = []
## Height of the water around the ground, in meters, for the splashes. None by default.
@export var water_level := -INF

var soft_platforms: Array[SoftPlatform] = []
var ledges: Array[StageLedge] = []
## What fights back here, or null.
var hazard: StageHazard
## Pushes everyone, in units/frame. Set by the hazard in [method StageHazard.pose].
var wind := Vector2.ZERO
## Airborne lift bounds in units, and the speed of the rising air in units/frame.
## Set by the hazard in [method StageHazard.pose].
var updraft_zone := Rect2()
var updraft_speed := 0.0
## Frames left in the current, derived from the hazard's saved counters.
var updraft_frames := 0:
	get:
		return updraft_frames if hazard and hazard.enabled else 0


func _ready() -> void:
	for node in find_children("*", "SoftPlatform", true, false):
		soft_platforms.append(node as SoftPlatform)
	for node in find_children("*", "StageLedge", true, false):
		ledges.append(node as StageLedge)
	for node in find_children("*", "StageHazard", true, false):
		hazard = node as StageHazard
		hazard.stage = self


## The traction multiplier at [param feet], in units. Shared by fighters and CPU predictions.
static func surface_grip(feet: Vector2, base_grip: float, patches: Array[Rect2]) -> float:
	var meters := feet / Units.PER_METER
	for patch in patches:
		if patch.has_point(meters):
			return 1.0
	return base_grip


## The local current can carry a falling fighter, but never slows an existing
## ascent. It only changes this frame's motion and tapers near the top.
static func updraft_velocity(feet: Vector2, vertical: float, zone: Rect2, speed: float) -> float:
	# Include the ceiling itself: Godot's meter-to-unit round trip can land just above it.
	if feet.x < zone.position.x or feet.x >= zone.end.x or feet.y < zone.position.y or feet.y > zone.end.y + 0.01:
		return vertical
	return maxf(vertical, clampf((zone.end.y - feet.y) * 0.2, 0.0, speed))


## Where the blast zone ends up in sudden death: right behind the outer ledges
## and a good jump above the highest one.
func inner_zone() -> Rect2:
	if ledges.is_empty():
		return blast_zone
	var low := Vector2(INF, INF)
	var high := Vector2(-INF, -INF)
	for ledge in ledges:
		var at := Vector2(ledge.global_position.x, ledge.global_position.y)
		low = low.min(at)
		high = high.max(at)
	low -= INNER_MARGIN
	high += Vector2(INNER_MARGIN.x, INNER_HEIGHT)
	return Rect2(low, high - low)


## Height of the water's surface at [param x], in meters, or -INF where there is none.
## Only for what is seen: water doesn't change how anybody moves.
func water_at(x: float) -> float:
	return maxf(water_level, hazard.water_at(x)) if hazard else water_level


func spawn_point(index: int) -> Vector3:
	if spawn_points.is_empty():
		return Vector3.ZERO
	return spawn_points[index % spawn_points.size()].global_position


func respawn_point() -> Vector3:
	return respawn_marker.global_position if respawn_marker else Vector3(0.0, 6.0, 0.0)
