class_name NeonHazard
extends TimedHazard
## Rain gets into one of Tokyo's neon signs. It flickers and spits sparks for
## 1.75 seconds, then arcs over to the scaffold next to it. The beam on the
## crane swings over the middle roof the whole time.

const ARC := 26
## Middle and half width of the scaffold, and the height the arc runs at, in units.
const SCAFFOLD := 34.0
const HALF := 17.0
const HEIGHT := 33.0

@export var beam: StagePiece
@export var sign_left: MeshInstance3D
@export var sign_right: MeshInstance3D
@export var arc: MeshInstance3D
@export var sparks: Spray

var _shock := HitboxData.new()


func _init() -> void:
	_shock.damage = 10.0
	_shock.angle = 72
	_shock.base_knockback = 50.0
	_shock.knockback_growth = 68.0
	_shock.radius = 6.5


func _ready() -> void:
	sync_visuals()


func strike_length() -> int:
	return ARC + 20


func danger_length() -> int:
	return ARC


## Which sign goes: 1 the right one, -1 the left one.
func side() -> int:
	return 1 if (visit * 5 + 1) % 3 > 0 else -1


func strike(at: int, fighters: Array[Fighter], damage_multiplier: float) -> void:
	if at < ARC:
		var middle := SCAFFOLD * side()
		hit_all(_shock, Vector2(middle - HALF + 5.0, HEIGHT), Vector2(middle + HALF - 5.0, HEIGHT), -side(), "Neon sign", fighters, damage_multiplier)


func pose(riders: Array[Fighter]) -> void:
	beam.place(Vector2(30.0 * sin(clock * TAU / 840.0), 0.0), false, riders)


func danger_zone() -> Rect2:
	return Rect2(SCAFFOLD * side() - HALF, 26.0, HALF * 2.0, 16.0)


func sync_visuals() -> void:
	draw_debug()
	var at := strike_frame() if enabled else -WARNING - 1
	for which: int in [-1, 1]:
		var glow := 1.0
		if which == side() and at >= -WARNING and at < ARC + 20:
			# Flickers faster and faster, flares while it arcs, and comes back on.
			var speed := lerpf(0.25, 1.1, smoothstep(-WARNING, 0.0, at))
			glow = (0.25 if sin(at * speed) + 0.5 * sin(at * speed * 2.7) > 0.4 else 1.0) if at < 0 else (1.6 if at < ARC else 0.3)
		((sign_left if which < 0 else sign_right).material_override as ShaderMaterial).set_shader_parameter(&"glow", glow)
	arc.visible = at >= 0 and at < ARC
	arc.scale.x = side()
	(arc.material_override as ShaderMaterial).set_shader_parameter(&"step_now", float(at / 3))
	sparks.position.x = absf(sparks.position.x) * side()
	sparks.show_at(at + WARNING, WARNING + ARC)
