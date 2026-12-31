class_name Confetti
## What rains down on winners: scraps of paint, stars, and the winner's trinket
## ([member FighterData.trinket]), thrown into the world of a [LivingAnimal]. Sizes and
## speeds are in pixels, whatever size the animal has.

const _SCRAPS: Array[StringName] = [&"shard_a", &"shard_b", &"shard_a", &"shard_b", &"star"]


## Two cannons from the lower corners of [param area], which is part of [param animal]'s parent.
static func burst(animal: LivingAnimal, data: FighterData, area: Rect2, count: int = 30) -> void:
	var unit := animal.view().size.y / maxf(animal.size.y, 1.0)
	if unit <= 0.0:
		return
	for side: float in [-1.0, 1.0]:
		var from := animal.spot(Vector2(area.get_center().x + side * area.size.x * 0.5, area.end.y))
		for i in count:
			var way := Vector2(-side * randf_range(60.0, 620.0) * clampf(area.size.x / 760.0, 0.5, 1.3), randf_range(620.0, 1450.0))
			_scrap(animal, data, from, way * unit, unit, i % 6 == 0, 540.0, 1.1, randf_range(2.0, 3.2)).later(randf_range(0.0, 0.1))


## A few scraps from above. Call it with every beat.
static func rain(animal: LivingAnimal, data: FighterData, area: Rect2, count: int = 5) -> void:
	var unit := animal.view().size.y / maxf(animal.size.y, 1.0)
	if unit <= 0.0:
		return
	for i in count:
		var from := animal.spot(Vector2(randf_range(area.position.x, area.end.x), area.position.y - 30.0))
		_scrap(animal, data, from, Vector2(randf_range(-50.0, 50.0), -randf_range(60.0, 130.0)) * unit, unit, randf() < 0.14, 60.0, 0.35, 6.0).later(randf_range(0.0, 0.4))


static func _scrap(animal: LivingAnimal, data: FighterData, at: Vector3, velocity: Vector2, unit: float, keepsake: bool, gravity: float, drag: float, life: float) -> EffectSprites.Bit:
	var trinket := keepsake and not data.trinket.is_empty()
	var tile: StringName = data.trinket if trinket else _SCRAPS.pick_random()
	var color: Color = Color.WHITE if trinket else [data.color.lightened(0.25), Look.AMBER, Look.CREAM, Look.PLAYERS[0], Look.PLAYERS[1]].pick_random()
	# Some fall in front of the animal, most behind it.
	at.z = randf_range(-260.0, 120.0) * unit
	var bit := animal.sprites().toss(tile, at, Vector3(velocity.x, velocity.y, 0.0), (randf_range(44.0, 58.0) if trinket else randf_range(20.0, 34.0)) * unit, life, color)
	bit.gravity = gravity * unit
	bit.drag = drag
	bit.angle = randf() * TAU
	bit.spin = randf_range(-3.5, 3.5)
	bit.flutter = 0.0 if trinket or tile == &"star" else randf_range(3.0, 8.0)
	bit.fall = 0.15
	return bit
