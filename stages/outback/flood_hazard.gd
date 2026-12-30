class_name FloodHazard
extends TimedHazard
## A flash flood comes down the Outback gorge. The river below churns for 1.75
## seconds, then the gap between the cliffs fills to the brim: it throws out
## whoever is down there and floats the log toward one bank.

const FLOOD := 190
## Frames it takes to rise and to drain.
const SURGE := 9
const DRAIN := 40
## The same fighter is thrown again after this many frames.
const AGAIN := 60
## Height of the river at rest and of the flood, in units.
const LOW := -78.0
const HIGH := 5.0
## Distance the log drifts toward a bank, and how long it takes to get there.
const FERRY_REACH := 18.0
const FERRY_OUT := 36

@export var water: MeshInstance3D
@export var spray: Spray
@export var bubbles: Spray
@export var current: Spray
@export var log_bridge: SoftPlatform

var _wave := HitboxData.new()


func _init() -> void:
	_wave.damage = 9.0
	_wave.angle = 80
	_wave.base_knockback = 72.0
	_wave.knockback_growth = 48.0
	_wave.radius = 16.0


func _ready() -> void:
	sync_visuals()


func strike_length() -> int:
	return FLOOD


func danger_length() -> int:
	return FLOOD - DRAIN


func blockable() -> bool:
	return false


func _flow_direction() -> int:
	return 1 if visit % 2 == 0 else -1


## The water's height on frame [param at] of the strike, in units.
static func level(at: int) -> float:
	if at < 0:
		return LOW + 14.0 * smoothstep(-WARNING, 0.0, at)
	if at < SURGE:
		return lerpf(LOW + 14.0, HIGH, float(at + 1) / SURGE)
	return lerpf(HIGH, LOW, smoothstep(FLOOD - DRAIN, FLOOD, at))


func strike(at: int, fighters: Array[Fighter], damage_multiplier: float) -> void:
	if at >= FLOOD - DRAIN:
		return
	if at % AGAIN == AGAIN - 1:
		struck = 0
	var top := level(at) - _wave.radius
	hit_all(_wave, Vector2(0.0, minf(-140.0, top)), Vector2(0.0, top), _flow_direction(), "Flash flood", fighters, damage_multiplier)


func pose(riders: Array[Fighter]) -> void:
	var at := strike_frame()
	var drift := 0.0
	if enabled:
		var outbound := smoothstep(SURGE - 1, SURGE + FERRY_OUT, at)
		var homeward := smoothstep(FLOOD - DRAIN, FLOOD, at)
		drift = FERRY_REACH * _flow_direction() * outbound * (1.0 - homeward)
	log_bridge.place(Vector2(drift, 0.0), false, riders)


func danger_zone() -> Rect2:
	return Rect2(-19.0, -150.0, 38.0, 150.0 + HIGH)


func sync_visuals() -> void:
	draw_debug()
	var at := strike_frame() if enabled else -WARNING - 1
	var height := (level(at) if at >= -WARNING else LOW) / Units.PER_METER
	# The quad reaches from its lower edge (level 0) to its upper one (level 1).
	var size := (water.mesh as QuadMesh).size.y
	(water.material_override as ShaderMaterial).set_shader_parameter(&"level", (height - water.position.y) / size + 0.5)
	(water.material_override as ShaderMaterial).set_shader_parameter(&"speed", 1.2 if at < -WARNING else 5.0)
	bubbles.show_at(at + WARNING, WARNING)
	spray.show_at(at - 3, FLOOD - DRAIN - 10)
	var direction := _flow_direction()
	current.position.x = -1.55 * direction
	(current.material_override as ShaderMaterial).set_shader_parameter(&"throw", Vector3(5.8 * direction, 0.6, 0.0))
	current.show_at(at + WARNING, WARNING + SURGE)
