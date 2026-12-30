class_name IceHazard
extends TimedHazard
## The center slab sinks into freezing water, then refreezes and jacks up into
## high ground. On the next visit a gust blows along the shelf. The two floes
## take turns sailing out from their docks independently of those visits.

const HOLE := 330
const GUST := 230
## How far the slab sinks, in units, and how long it takes to go and to come back.
const DEPTH := 10.0
const SINK := 14
const RISE := 45
const JACK_WARNING := 105
const JACK_WARN_AT := HOLE - RISE
const JACK_START := JACK_WARN_AT + JACK_WARNING
const JACK_LIFT := 42
const JACK_TOP := 120
const JACK_LOWER := 50
const JACK_END := JACK_START + JACK_LIFT + JACK_TOP + JACK_LOWER
const JACK_HEIGHT := 16.0
## Half the width of the hole.
const HALF := 15.0
## The water throws out the same fighter again after this many frames.
const AGAIN := 50
const WIND := 0.42

const FERRY_TRAVEL := 105
const FERRY_WAIT := 120
const FERRY_TRIP := FERRY_TRAVEL * 2 + FERRY_WAIT
const WEST_IN := Vector2(19.0, -1.0)
const WEST_OUT := Vector2(-22.0, -4.0)
const EAST_IN := Vector2(-18.0, 9.0)
const EAST_OUT := Vector2(23.0, 13.0)

@export var slab: StagePiece
@export var floe_left: StagePiece
@export var floe_right: StagePiece
@export var splash: Spray
@export var chips: Spray
@export var cracks: MeshInstance3D
@export var frost: MeshInstance3D
@export var frost_mist: Spray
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
	_place_ferries(_NOBODY)
	sync_visuals()


## Whether this visit opens the hole; the others are gusts.
func opens_hole() -> bool:
	return visit % 2 == 0


func strike_length() -> int:
	return JACK_END if opens_hole() else GUST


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
	var height := _slab_height()
	var on_plug: Array[Fighter] = []
	if height != slab.offset.y:
		for rider in riders:
			var feet := Units.point_to_units(rider.global_position)
			# A rider hanging over the raised lip can come down with it, but feet
			# on the fixed shoulder shouldn't follow it below the deck.
			if absf(feet.x) < HALF or feet.y > 0.3 and slab.offset.y > 0.0:
				on_plug.append(rider)
			elif height > maxf(slab.offset.y, 0.0) and rider.grounded and absf(feet.y) < 0.2:
				# Clear the rising lip on the deck side before it catches a capsule's corner.
				var clearance := HALF + rider.stats.radius + 0.02
				if absf(feet.x) < clearance:
					rider.global_position.x = signf(feet.x) * Units.to_meters(clearance)
	slab.place(Vector2(0.0, height), false, on_plug)
	# A rewind can step again in this engine frame; don't wait to move the collider.
	slab.force_update_transform()
	# The cap stays at the collision surface; the sides grow from the shelf as it rises.
	slab.visual.scale.y = 1.0 + maxf(height, 0.0) / Units.PER_METER
	_place_ferries(riders)
	stage.wind = Vector2(gust(), 0.0)


func _slab_height() -> float:
	var at := strike_frame()
	if not enabled or not opens_hole() or at < 0:
		return 0.0
	if at < HOLE:
		var down := minf(at / float(SINK), 1.0 - smoothstep(HOLE - RISE, HOLE, at))
		return snappedf(-DEPTH * down, 0.01)
	var up := smoothstep(JACK_START, JACK_START + JACK_LIFT, at)
	var down := smoothstep(JACK_END - JACK_LOWER, JACK_END, at)
	return snappedf(JACK_HEIGHT * (up - down), 0.01)


func _place_ferries(riders: Array[Fighter]) -> void:
	var phase := clock % (2 * FERRY_TRIP) if enabled else 0
	floe_left.place(WEST_IN.lerp(WEST_OUT, _sail(phase)), false, riders)
	floe_right.place(EAST_IN.lerp(EAST_OUT, _sail(phase - FERRY_TRIP)), false, riders)
	floe_left.force_update_transform()
	floe_right.force_update_transform()


func _sail(phase: int) -> float:
	return smoothstep(0.0, FERRY_TRAVEL, phase) - smoothstep(FERRY_TRIP - FERRY_TRAVEL, FERRY_TRIP, phase)


## The wind now, in units/frame: it swells and dies down over half a second.
func gust() -> float:
	var at := strike_frame()
	if not enabled or opens_hole() or at < 0 or at >= GUST:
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
	frost.visible = hole and at >= JACK_WARN_AT and at <= JACK_END - JACK_LOWER
	if frost.visible:
		var progress := clampf(float(at - JACK_WARN_AT) / JACK_WARNING, 0.0, 1.0)
		(frost.material_override as ShaderMaterial).set_shader_parameter(&"strength", progress)
	frost_mist.show_at(at - JACK_WARN_AT if hole else -1, JACK_WARNING)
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
