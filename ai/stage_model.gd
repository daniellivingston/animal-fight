class_name StageModel
extends RefCounted
## What CPUs know about a stage, built from any [Stage]: solid ground,
## soft platforms, ledges, blast zone and respawn point, plus the queries the
## AI needs (is there ground below, how far offstage, how close to the edge).
## [method refresh] follows the pieces, the wind and the grip as they change.
##
## A stage has one or more grounds, each with a ledge at both ends and gaps in
## between. "Home" for a point is the nearest of them.
## No per-stage scripts: all stage knowledge comes from here (fairness rule R7).
##
## Everything is in units with y up. Solid ground is read from the collision
## shapes of the stage's [StaticBody3D]s on the world layer, as boxes.

## Solid boxes: position is the bottom-left corner, end the top-right.
var solids: Array[Rect2] = []
## Soft platforms as (left, right, top).
var platforms: PackedVector3Array = PackedVector3Array()
var ledge_points: PackedVector2Array = PackedVector2Array()
## -1 for a left edge, 1 for a right edge, per ledge.
var ledge_sides: PackedInt32Array = PackedInt32Array()
## Every ground as (left, right, top), from left to right (from the ledges).
var grounds := PackedVector3Array()
## The outer edges of the grounds, and the highest one's top.
var main_left := -80.0
var main_right := 80.0
var main_top := 0.0
## Blast zone: position is the bottom-left corner.
var blast_zone := Rect2()
var respawn_point := Vector2.ZERO
## Everything solid or soft, in one box: bodies well outside it can't touch anything.
var bounds := Rect2()
## Every surface that can be landed on, solid or soft, as (left, right, top).
var surfaces := PackedVector3Array()
var center := 0.0
## Units/frame everyone is pushed.
var wind := Vector2.ZERO
## Multiplies traction.
var grip := 1.0
## Local current last seen on the stage, in units and units/frame.
var updraft_zone := Rect2()
var updraft_speed := 0.0
var updraft_frames := 0

# The stage, and its pieces that can move with their place in solids or
# platforms and in surfaces.
var _stage: Stage
var _pieces: Array[StagePiece] = []
var _piece_index := PackedInt32Array()
var _grip_patches: Array[Rect2] = []


func _init(stage: Stage) -> void:
	_stage = stage
	_grip_patches = stage.grip_patches.duplicate()
	for node in stage.find_children("*", "StaticBody3D", true, false):
		var body := node as StaticBody3D
		if body is SoftPlatform:
			continue
		if body is StagePiece:
			_pieces.append(body as StagePiece)
			_piece_index.append(solids.size())
			solids.append((body as StagePiece).get_rect())
			continue
		if (body.collision_layer & PhysicsLayers.WORLD) == 0:
			continue
		for child in body.get_children():
			var shape := child as CollisionShape3D
			if shape and shape.shape and not shape.disabled:
				solids.append(_shape_rect(shape))
	for platform in stage.soft_platforms:
		var rect := platform.get_rect()
		_pieces.append(platform)
		_piece_index.append(platforms.size())
		platforms.append(Vector3(rect.position.x, rect.end.x, rect.end.y))
	for ledge in stage.ledges:
		ledge_points.append(Units.point_to_units(ledge.global_position))
		ledge_sides.append(ledge.side)
	_find_grounds()
	if stage.ledges.is_empty() and not solids.is_empty():
		var widest := solids[0]
		for rect in solids:
			if rect.size.x > widest.size.x:
				widest = rect
		grounds.append(Vector3(widest.position.x, widest.end.x, widest.end.y))
	if not grounds.is_empty():
		main_left = grounds[0].x
		main_right = grounds[-1].y
		main_top = grounds[0].z
		for ground in grounds:
			main_top = maxf(main_top, ground.z)
	_follow_blast_zone()
	respawn_point = Units.point_to_units(stage.respawn_point())
	for rect in solids:
		bounds = rect if bounds.size == Vector2.ZERO else bounds.merge(rect)
	for platform in platforms:
		var top := Rect2(platform.x, platform.z - 1.0, platform.y - platform.x, 1.0)
		bounds = top if bounds.size == Vector2.ZERO else bounds.merge(top)
	center = (main_left + main_right) * 0.5
	for rect in solids:
		surfaces.append(Vector3(rect.position.x, rect.end.x, rect.end.y))
	surfaces.append_array(platforms)
	refresh()


## Catches up with the stage's moving pieces, wind and grip.
func refresh() -> void:
	_follow_blast_zone()
	wind = _stage.wind
	grip = _stage.grip
	for i in _pieces.size():
		var piece := _pieces[i]
		var rect := piece.get_rect()
		if piece.gone:
			# Out of everyone's reach.
			rect.position = Vector2(1.0e6, -1.0e6)
		else:
			bounds = bounds.merge(rect)
		var index := _piece_index[i]
		var top := Vector3(rect.position.x, rect.end.x, rect.end.y)
		if piece is SoftPlatform:
			platforms[index] = top
			surfaces[solids.size() + index] = top
		else:
			solids[index] = rect
			surfaces[index] = top
	updraft_zone = _stage.updraft_zone
	updraft_speed = _stage.updraft_speed
	updraft_frames = _stage.updraft_frames


## The traction multiplier at [param feet], in units.
func grip_at(feet: Vector2) -> float:
	return Stage.surface_grip(feet, grip, _grip_patches)


## The stage's blast zone, which closes in during sudden death.
func _follow_blast_zone() -> void:
	var zone := _stage.blast_zone
	blast_zone = Rect2(zone.position * Units.PER_METER, zone.size * Units.PER_METER)


## Pairs the ledges up from left to right: a left edge starts a ground, the next right edge ends it.
func _find_grounds() -> void:
	var order := range(ledge_points.size())
	order.sort_custom(func(a: int, b: int) -> bool: return ledge_points[a].x < ledge_points[b].x)
	var left := 0.0
	for i: int in order:
		if ledge_sides[i] < 0:
			left = ledge_points[i].x
		else:
			grounds.append(Vector3(left, ledge_points[i].x, ledge_points[i].y))


## The ground at [param x], or the nearest one, as (left, right, top).
func ground_at(x: float) -> Vector3:
	var best := grounds[0] if not grounds.is_empty() else Vector3(main_left, main_right, main_top)
	var best_distance := INF
	for ground in grounds:
		var distance := maxf(maxf(ground.x - x, x - ground.y), 0.0)
		if distance < best_distance:
			best_distance = distance
			best = ground
	return best


## The middle of the ground at or nearest to [param x].
func home_center(x: float) -> float:
	var ground := ground_at(x)
	return (ground.x + ground.y) * 0.5


## The next ground from [param x] in [param direction] (1 or -1), past the edge
## of the one there, as (left, right, top); Vector3.INF when there is none.
func ground_beyond(x: float, direction: int) -> Vector3:
	var here := ground_at(x)
	var best := Vector3.INF
	for ground in grounds:
		if direction > 0 and ground.x > here.y and (best == Vector3.INF or ground.x < best.x) \
				or direction < 0 and ground.y < here.x and (best == Vector3.INF or ground.y > best.y):
			best = ground
	return best


## Top of the highest ground at or below [param point] (solid, and soft
## platforms unless [param solid_only]), or -INF over a pit.
func ground_below(point: Vector2, solid_only: bool = false) -> float:
	var best := -INF
	for rect in solids:
		if point.x >= rect.position.x and point.x <= rect.end.x and rect.end.y <= point.y + 0.5:
			best = maxf(best, rect.end.y)
	if not solid_only:
		for platform in platforms:
			if point.x >= platform.x and point.x <= platform.y and platform.z <= point.y + 0.5:
				best = maxf(best, platform.z)
	return best


## Whether a wall higher than a step starts within [param reach] of
## [param feet] in [param direction] (1 or -1): the side of a pit, for one.
func wall_ahead(feet: Vector2, direction: int, reach: float) -> bool:
	for rect in solids:
		var gap := rect.position.x - feet.x if direction > 0 else feet.x - rect.end.x
		if gap > -0.5 and gap <= reach and rect.end.y > feet.y + 2.0 and rect.position.y < feet.y + 4.0:
			return true
	return false


func is_over_ground(x: float) -> bool:
	for rect in solids:
		if x >= rect.position.x and x <= rect.end.x:
			return true
	return false


## Horizontal distance past the nearest ground's edges, 0 above one.
func distance_offstage(point: Vector2) -> float:
	var ground := ground_at(point.x)
	return maxf(maxf(ground.x - point.x, point.x - ground.y), 0.0)


## Distance from [param x] to the nearer edge of the ground there (negative
## when it's over none).
func edge_distance(x: float) -> float:
	var ground := ground_at(x)
	return minf(x - ground.x, ground.y - x)


## Distance from [param x] to the edge of the ground there in [param direction] (1 or -1).
func edge_distance_toward(x: float, direction: int) -> float:
	var ground := ground_at(x)
	return ground.y - x if direction > 0 else x - ground.x


## Whether a fighter at [param point] has to recover: nothing under it, and
## beside the outer edges or below the top of the nearest ground.
func is_offstage(point: Vector2) -> bool:
	if point.x >= main_left and point.x <= main_right and point.y >= ground_at(point.x).z - 1.0:
		return false
	return ground_below(point) == -INF


## Distance to the nearest side or bottom blast zone line.
func blast_margin(point: Vector2) -> float:
	return minf(minf(point.x - blast_zone.position.x, blast_zone.end.x - point.x),
			point.y - blast_zone.position.y)


func is_outside_blast_zone(point: Vector2, in_hitstun: bool) -> bool:
	if point.x < blast_zone.position.x or point.x > blast_zone.end.x or point.y < blast_zone.position.y:
		return true
	return in_hitstun and point.y > blast_zone.end.y


## Index of the ledge nearest to [param point], or -1.
func nearest_ledge(point: Vector2) -> int:
	var best := -1
	var best_distance := INF
	for i in ledge_points.size():
		var distance := ledge_points[i].distance_squared_to(point)
		if distance < best_distance:
			best_distance = distance
			best = i
	return best


## The ledge to recover to from [param point]: the nearest one across, or -1.
func ledge_toward(point: Vector2) -> int:
	var best := -1
	var best_distance := INF
	for i in ledge_points.size():
		var distance := absf(ledge_points[i].x - point.x)
		if distance < best_distance:
			best_distance = distance
			best = i
	return best


## The middle of the whole stage.
func center_x() -> float:
	return center


## Which way to drift to get home from [param point] (a body [param radius]
## wide): below the ledge, toward a spot just outside the nearer edge, so the
## body clears the stage's lip and can rise to the ledge (out from under the
## stage, in from beside it); once level with the top, toward the center. The
## recovery planner simulates the same rule.
func home_direction(point: Vector2, radius: float) -> float:
	var ground := ground_at(point.x)
	var side := -1.0 if point.x < (ground.x + ground.y) * 0.5 else 1.0
	var edge := ground.x if side < 0.0 else ground.y
	if point.y >= ground.z - 1.0:
		# Over the edge already, or about to be: head for the middle.
		if (point.x - edge) * side < radius * 2.0 + 4.0:
			return -side
	# The middle of the band where the body clears the lip and can still reach
	# the ledge (Fighter.LEDGE_GRAB_REACH past its radius); no steering inside it.
	var reach := Fighter.LEDGE_GRAB_REACH * 0.5
	var target := edge + side * (radius + reach)
	var offset := target - point.x
	if absf(offset) < reach - 0.5:
		return 0.0
	return signf(offset)


## Pushes a body (feet at [param feet], half width [param radius], height
## [param height]) out of solid ground, as the physics would. Returns which
## way it collided: 1 floor, -1 ceiling, 2 wall, 0 none. [param previous] is
## where the feet were last frame.
func collide(feet: Vector2, previous: Vector2, radius: float, height: float) -> Vector3:
	# A floor counts before the sides of the boxes next to it.
	var blocked := Vector3(feet.x, feet.y, 0.0)
	for rect in solids:
		if feet.x + radius <= rect.position.x or feet.x - radius >= rect.end.x:
			continue
		if feet.y >= rect.end.y or feet.y + height <= rect.position.y:
			continue
		if previous.y >= rect.end.y - 0.01:
			# The capsule stands on a corner only while its rounded bottom is
			# nearly over it; further out it slides off the side. (A falling,
			# drifting capsule slides off sooner than a resting one would.)
			var corner := radius * 0.3
			if feet.x >= rect.position.x - corner and feet.x <= rect.end.x + corner:
				return Vector3(feet.x, rect.end.y, 1.0)
			var outside := rect.position.x - radius if feet.x < rect.position.x else rect.end.x + radius
			blocked = Vector3(outside, feet.y, 2.0)
		elif previous.y + height <= rect.position.y + 0.01:
			blocked = Vector3(feet.x, rect.position.y - height, -1.0)
		else:
			var x := rect.position.x - radius if previous.x < (rect.position.x + rect.end.x) * 0.5 else rect.end.x + radius
			blocked = Vector3(x, feet.y, 2.0)
	return blocked


func _shape_rect(shape: CollisionShape3D) -> Rect2:
	var aabb := shape.shape.get_debug_mesh().get_aabb()
	var xform := shape.global_transform
	var rect := Rect2()
	for i in 8:
		var corner := Units.point_to_units(xform * aabb.get_endpoint(i))
		rect = Rect2(corner, Vector2.ZERO) if i == 0 else rect.expand(corner)
	return rect
