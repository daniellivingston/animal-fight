class_name GeyserHazard
extends TimedHazard
## The hot spring in the middle of Yellowstone's terrace. It bubbles and steams
## for 1.75 seconds, then a jet of boiling water sends whoever is over it
## through the top platform and beyond.

const JET := 70
## Frames until the jet is at its full height, and how high that is in units.
const RISE := 8
const HEIGHT := 78.0

@export var jet: MeshInstance3D
@export var bubbles: Spray
@export var drops: Spray
@export var steam: Spray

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
	return JET + 30


func danger_length() -> int:
	return JET


## The jet's height on frame [param at] of the strike, in units.
static func height(at: int) -> float:
	if at < 0:
		return 0.0
	return HEIGHT * minf(float(at + 1) / RISE, 1.0) * (1.0 - smoothstep(JET, JET + 24.0, at))


func strike(at: int, fighters: Array[Fighter], damage_multiplier: float) -> void:
	if at < JET:
		hit_all(_boil, Vector2(0.0, 6.0), Vector2(0.0, maxf(height(at) - 11.0, 6.0)), 1, "Geyser", fighters, damage_multiplier)


func danger_zone() -> Rect2:
	return Rect2(-12.0, 0.0, 24.0, HEIGHT)


func sync_visuals() -> void:
	draw_debug()
	var at := strike_frame() if enabled else -WARNING - 1
	jet.visible = at >= 0 and height(at) > 1.0
	if jet.visible:
		var size := (jet.mesh as QuadMesh).size.y
		(jet.material_override as ShaderMaterial).set_shader_parameter(&"level", height(at) / Units.PER_METER / size)
	bubbles.show_at(at + WARNING, WARNING)
	drops.show_at(at - 4, JET)
	steam.show_at(at + 50, JET + 60)
