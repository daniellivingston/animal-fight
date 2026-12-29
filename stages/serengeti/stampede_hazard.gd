class_name StampedeHazard
extends TimedHazard
## The Serengeti's migration takes a short cut over the kopje. Dust rises at
## one edge and the rumble grows for 1.75 seconds, then six wildebeest leap up
## and run across, hip high: jump, shield or stand above them.

const HERD := 6
## Units between two animals, and units they run per frame.
const SPACING := 22.0
const SPEED := 2.6
## Where the first one starts and the last one is gone, in units from the middle.
const REACH := 150.0
## Half the deck: beyond it they are in the middle of the leap.
const DECK := 85.0

## The running animal, modelled once; [member animals] are its places in the herd.
@export var model: MeshInstance3D
@export var animals: Array[MeshInstance3D] = []
@export var dust_left: Spray
@export var dust_right: Spray
@export var dust_trail: Spray

var _kick := HitboxData.new()
var _stride := 0.0


func _init() -> void:
	_kick.damage = 11.0
	_kick.angle = 58
	_kick.base_knockback = 52.0
	_kick.knockback_growth = 70.0
	_kick.radius = 7.5


func _ready() -> void:
	model.visible = false
	for animal in animals:
		animal.mesh = model.mesh
	sync_visuals()


func strike_length() -> int:
	return ceili((REACH * 2.0 + SPACING * (HERD - 1)) / SPEED)


## Which way they run this time.
func direction() -> int:
	return 1 if visit % 2 == 0 else -1


## Where animal [param index] is on frame [param at] of the strike, in units
## along the way it runs, from the middle.
static func place_of(index: int, at: int) -> float:
	return -REACH + SPEED * at - SPACING * index


func strike(at: int, fighters: Array[Fighter], damage_multiplier: float) -> void:
	for i in HERD:
		var x := place_of(i, at)
		if absf(x) < DECK + 8.0:
			hit_all(_kick, Vector2((x - 6.0) * direction(), 9.0), Vector2((x + 6.0) * direction(), 9.0), direction(),
					"Stampede", fighters, damage_multiplier)


func danger_zone() -> Rect2:
	# Along the run: the edge they come over, then the herd and the stretch ahead of it.
	var from := -DECK
	var to := -DECK + 34.0
	var at := strike_frame()
	if at >= 0:
		to = clampf(place_of(0, at) + 40.0, -DECK + 34.0, DECK)
		from = clampf(place_of(HERD - 1, at) - 10.0, -DECK, DECK)
	if direction() < 0:
		return Rect2(-to, 0.0, to - from, 17.0)
	return Rect2(from, 0.0, to - from, 17.0)


func sync_visuals() -> void:
	draw_debug()
	var at := strike_frame() if enabled else -WARNING - 1
	var running := at >= 0
	_stride += 0.42
	for i in animals.size():
		var animal := animals[i]
		animal.visible = running and absf(place_of(i, at)) < REACH
		if not animal.visible:
			continue
		var x := place_of(i, at)
		var past := maxf(absf(x) - DECK + 6.0, 0.0) / Units.PER_METER
		animal.position = Vector3(x * direction() / Units.PER_METER, 1.1 * sin(minf(past, 1.6) * 1.9) - 0.16 * past * past, 0.35 * sin(i * 2.4))
		animal.rotation = Vector3(0.0, 0.0 if direction() > 0 else PI, 0.0)
		(animal.material_override as ShaderMaterial).set_shader_parameter(&"stride", _stride + i * 1.7)
	var warned := at + WARNING
	(dust_left if direction() > 0 else dust_right).show_at(warned, WARNING + 60)
	(dust_right if direction() > 0 else dust_left).show_at(-1, 1)
	dust_trail.show_at(at - 25, 110)
