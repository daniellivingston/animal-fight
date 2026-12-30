class_name GeyserHazard
extends TimedHazard
## The hot spring in the middle of Yellowstone's terrace. It bubbles and steams
## for 1.75 seconds, then a jet of boiling water sends whoever is over it
## through the top platform and beyond. After the water falls, rising steam
## carries airborne fighters up through the crown without hitting them.

const JET := 70
## Frames until the jet is at its full height, and how high that is in units.
const RISE := 8
const HEIGHT := 78.0
const COLLAPSED := JET + 24
const AFTERSTEAM_LENGTH := 120
## Enough to carry a fighter from just above the bowl to the crown in under a second.
const LIFT_SPEED := 1.35

@export var jet: MeshInstance3D
@export var bubbles: Spray
@export var drops: Spray
@export var steam: Spray
@export var aftersteam: MeshInstance3D

var _boil := HitboxData.new()


func _init() -> void:
	_boil.damage = 7.0
	_boil.angle = 90
	_boil.base_knockback = 82.0
	_boil.knockback_growth = 46.0
	_boil.radius = 11.0


func _ready() -> void:
	sync_visuals()


func strike_length() -> int:
	return COLLAPSED + AFTERSTEAM_LENGTH


func danger_length() -> int:
	return JET


## The jet's height on frame [param at] of the strike, in units.
static func height(at: int) -> float:
	if at < 0:
		return 0.0
	return HEIGHT * minf(float(at + 1) / RISE, 1.0) * (1.0 - smoothstep(JET, COLLAPSED, at))


func strike(at: int, fighters: Array[Fighter], damage_multiplier: float) -> void:
	if at < JET:
		var vent := Units.point_to_units(global_position)
		hit_all(_boil, vent + Vector2(0.0, 6.0), vent + Vector2(0.0, maxf(height(at) - 11.0, 6.0)),
				1, "Geyser", fighters, damage_multiplier)


func danger_zone() -> Rect2:
	return Rect2(Units.point_to_units(global_position) - Vector2(12.0, 0.0), Vector2(24.0, HEIGHT))


func pose(_riders: Array[Fighter]) -> void:
	var at := strike_frame()
	if _has_aftersteam(at):
		var size := (aftersteam.mesh as QuadMesh).size * Units.PER_METER
		stage.updraft_zone = Rect2(Units.point_to_units(aftersteam.global_position) - size * 0.5, size)
		stage.updraft_speed = LIFT_SPEED
		stage.updraft_frames = COLLAPSED + AFTERSTEAM_LENGTH - at
	else:
		stage.updraft_zone = Rect2()
		stage.updraft_speed = 0.0
		stage.updraft_frames = 0


func _has_aftersteam(at: int) -> bool:
	return enabled and at >= COLLAPSED and at < COLLAPSED + AFTERSTEAM_LENGTH


func sync_visuals() -> void:
	draw_debug()
	var at := strike_frame() if enabled else -WARNING - 1
	jet.visible = at >= 0 and height(at) > 1.0
	if jet.visible:
		var size := (jet.mesh as QuadMesh).size.y
		(jet.material_override as ShaderMaterial).set_shader_parameter(&"level", height(at) / Units.PER_METER / size)
	bubbles.show_at(at + WARNING, WARNING)
	drops.show_at(at - 4, JET)
	steam.show_at(at + 50, 26)
	aftersteam.visible = _has_aftersteam(at)
	if aftersteam.visible:
		var age := at - COLLAPSED
		var material := aftersteam.material_override as ShaderMaterial
		material.set_shader_parameter(&"age", float(age) / Units.FRAMES_PER_SECOND)
		material.set_shader_parameter(&"strength", lerpf(0.4, 1.0, smoothstep(0.0, 9.0, age))
				* lerpf(0.45, 1.0, smoothstep(0.0, 15.0, AFTERSTEAM_LENGTH - age)))
