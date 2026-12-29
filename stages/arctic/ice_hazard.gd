class_name IceHazard
extends TimedHazard
## The ice shelf has two moods. First the ice cracks in the middle and a slab of
## it goes under: whoever drops into the freezing water is thrown back out, hurt.
## Next time a gust blows along the shelf, which has little grip as it is.
## The floes on both sides never stop drifting.

const HOLE := 330
const GUST := 230
## How far the slab sinks, in units, and how long it takes to go and to come back.
const DEPTH := 10.0
const SINK := 14
const RISE := 45
## Half the width of the hole.
const HALF := 15.0
## The water throws out the same fighter again after this many frames.
const AGAIN := 50
const WIND := 0.42

@export var slab: StagePiece
@export var floe_left: StagePiece
@export var floe_right: StagePiece
@export var splash: Spray
@export var chips: Spray
@export var cracks: MeshInstance3D
@export var snow: MeshInstance3D

var _water := HitboxData.new()
var _blown := 0.0


func _init() -> void:
	_water.damage = 8.0
	_water.angle = 82
	_water.base_knockback = 74.0
	_water.knockback_growth = 38.0
	_water.radius = 4.0


func _ready() -> void:
	sync_visuals()


## Whether this visit opens the hole; the others are gusts.
func opens_hole() -> bool:
	return visit % 2 == 0


func strike_length() -> int:
	return HOLE if opens_hole() else GUST


func danger_length() -> int:
	return HOLE - RISE if opens_hole() else GUST


func blockable() -> bool:
	return false


func strike(at: int, fighters: Array[Fighter], damage_multiplier: float) -> void:
	if not opens_hole() or at < SINK or at >= HOLE - RISE:
		return
	if at % AGAIN == 0:
		struck = 0
	hit_all(_water, Vector2(-HALF + 4.0, -9.0), Vector2(HALF - 4.0, -9.0), 1 if visit % 4 == 0 else -1, "Freezing water", fighters, damage_multiplier)


func pose(riders: Array[Fighter]) -> void:
	var at := strike_frame()
	var down := 0.0
	if opens_hole() and at >= 0:
		down = minf(float(at) / SINK, 1.0) if at < HOLE - RISE else maxf(float(HOLE - at) / RISE, 0.0)
	slab.place(Vector2(0.0, roundf(-DEPTH * down * 100.0) / 100.0), false, riders)
	floe_left.place(Vector2(9.0 * sin(clock * TAU / 660.0), 1.5 * sin(clock * TAU / 250.0)), false, riders)
	floe_right.place(Vector2(9.0 * sin(clock * TAU / 580.0), 1.5 * sin(clock * TAU / 280.0)), false, riders)
	stage.wind = Vector2(gust(), 0.0)


## The wind now, in units/frame: it swells and dies down over half a second.
func gust() -> float:
	var at := strike_frame()
	if opens_hole() or at < 0 or at >= GUST:
		return 0.0
	return WIND * clampf(minf(at, GUST - at) / 30.0, 0.0, 1.0) * (1.0 if visit % 4 == 1 else -1.0)


func danger_zone() -> Rect2:
	# There's no way around the wind.
	return Rect2(-HALF, -10.0, HALF * 2.0, 14.0) if opens_hole() else Rect2(0.0, -10000.0, 0.0, 0.0)


func sync_visuals() -> void:
	draw_debug()
	var at := strike_frame() if enabled else -WARNING - 1
	var hole := opens_hole()
	cracks.visible = hole and at >= -WARNING and at < SINK
	if cracks.visible:
		(cracks.material_override as ShaderMaterial).set_shader_parameter(&"open", clampf(float(at + WARNING) / WARNING, 0.0, 1.0))
	chips.show_at(at + 60 if hole else -1, 66)
	splash.show_at(at - 4 if hole else -1, 14)
	# Snow streaks show the wind coming before it bites.
	var breeze := 0.0
	if not hole and at >= -WARNING and at < GUST:
		breeze = (1.0 if visit % 4 == 1 else -1.0) * smoothstep(-WARNING, 0.0, at) * (1.0 - smoothstep(GUST - 30.0, GUST, at))
	_blown += breeze * 0.32
	var flakes := snow.material_override as ShaderMaterial
	flakes.set_shader_parameter(&"blown", _blown)
	flakes.set_shader_parameter(&"stretch", 1.0 + 11.0 * absf(breeze))
	flakes.set_shader_parameter(&"heading", Vector2(breeze, -0.12))
