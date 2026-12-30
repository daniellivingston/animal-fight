class_name StampedeHazard
extends TimedHazard
## The Serengeti's migration takes a short cut over the kopje. Dust rises at
## one edge and the rumble grows for 1.75 seconds, then six wildebeest leap up
## and run across in two packs. Jump or shield the first, then use the pocket
## before the second catches up.

const PACK_COUNT := 2
const PACK_SIZE := 3
const HERD := PACK_COUNT * PACK_SIZE
## Units between two animals, and units they run per frame.
const SPACING := 22.0
## The last animal in the first pack to the first in the second pack.
const PACK_GAP := 98.0
const SPEED := 2.6
## Where the first one starts and the last one is gone, in units from the middle.
const REACH := 150.0
## Half the deck: beyond it they are in the middle of the leap.
const DECK := 85.0
const KICK_HALF := 6.0
const KICK_RADIUS := 7.5
const HIT_HEIGHT := 9.0
## Room to react in front of each pack (ten running frames).
const LOOK_AHEAD := 10.0 * SPEED
const DUST_MARGIN := 12.0
const DUST_LENGTH := ceili((2.0 * (DECK + DUST_MARGIN) + SPACING * (PACK_SIZE - 1)) / SPEED)

## The running animal, modelled once; [member animals] are its places in the herd.
@export var model: MeshInstance3D
@export var animals: Array[MeshInstance3D] = []
@export var dust_left: Spray
@export var dust_right: Spray
@export var dust_packs: Array[Spray] = []

var _kick := HitboxData.new()


func _init() -> void:
	_kick.damage = 9.0
	_kick.angle = 58
	_kick.base_knockback = 50.0
	_kick.knockback_growth = 70.0
	_kick.radius = KICK_RADIUS


func _ready() -> void:
	model.visible = false
	for animal in animals:
		animal.mesh = model.mesh
	sync_visuals()


func strike_length() -> int:
	return ceili((REACH - place_of(HERD - 1, 0)) / SPEED)


## Which way they run this time.
func direction() -> int:
	return 1 if visit % 2 == 0 else -1


## Where animal [param index] is on frame [param at] of the strike, in units
## along the way it runs, from the middle.
static func place_of(index: int, at: int) -> float:
	var extra := PACK_GAP - SPACING if index >= PACK_SIZE else 0.0
	return -REACH + SPEED * at - SPACING * index - extra


func strike(at: int, fighters: Array[Fighter], damage_multiplier: float) -> void:
	var way := direction()
	for i in HERD:
		var x := place_of(i, at)
		if absf(x) < DECK + 8.0:
			hit_all(_kick, Vector2((x - KICK_HALF) * way, HIT_HEIGHT), Vector2((x + KICK_HALF) * way, HIT_HEIGHT), way,
					"Stampede", fighters, damage_multiplier)


func danger_zones() -> Array[Rect2]:
	var zones: Array[Rect2] = []
	if warned_for() < 0:
		return zones
	var at := strike_frame()
	if at < 0:
		return [_rect_along_run(-DECK, -DECK + 34.0)]
	var half := KICK_HALF + KICK_RADIUS
	for pack in PACK_COUNT:
		var first := pack * PACK_SIZE
		var tail := maxf(place_of(first + PACK_SIZE - 1, at) - half, -DECK)
		var head := minf(place_of(first, at) + half + LOOK_AHEAD, DECK)
		if tail < head:
			zones.append(_rect_along_run(tail, head))
	return zones


func _rect_along_run(tail: float, head: float) -> Rect2:
	return Rect2(tail if direction() > 0 else -head, 0.0, head - tail, HIT_HEIGHT + KICK_RADIUS)


func sync_visuals() -> void:
	draw_debug()
	var at := strike_frame() if enabled else -WARNING - 1
	var way := direction()
	for i in animals.size():
		var animal := animals[i]
		var x := place_of(i, at)
		animal.visible = at >= 0 and absf(x) < REACH
		if not animal.visible:
			continue
		var past := maxf(absf(x) - DECK + 6.0, 0.0) / Units.PER_METER
		animal.position = Vector3(x * way / Units.PER_METER, 1.1 * sin(minf(past, 1.6) * 1.9) - 0.16 * past * past, 0.35 * sin(i * 2.4))
		animal.rotation = Vector3(0.0, 0.0 if way > 0 else PI, 0.0)
		(animal.material_override as ShaderMaterial).set_shader_parameter(&"stride", at * 0.42 + i * 1.7)
	var warned := at + WARNING
	(dust_left if way > 0 else dust_right).show_at(warned, WARNING + 23)
	(dust_right if way > 0 else dust_left).show_at(-1, 1)
	for pack in dust_packs.size():
		var first := pack * PACK_SIZE
		var dust := dust_packs[pack]
		var start := ceili((-DECK - DUST_MARGIN - place_of(first, 0)) / SPEED)
		dust.position.x = place_of(first + 1, at) * way / Units.PER_METER
		dust.show_at(at - start, DUST_LENGTH)
