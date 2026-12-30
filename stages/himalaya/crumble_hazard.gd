class_name CrumbleHazard
extends TimedHazard
## Frost marks both tips, then one cornice shakes for 1.75 seconds and breaks.
## An ice fragment lands inboard while the cornice is gone.

## Frames a ledge stays away.
const GONE := 420
## Frames it takes to freeze over again, at the end of that.
const REFREEZE := 70
## Frames both tips can be claimed before the normal warning.
const CLAIM_WINDOW := 150
## Consecutive frames a fighter must hold the tip.
const CLAIM_HOLD := 24
const _TIP_WIDTH := 12.0
## How long the fragment is in flight, with no collision.
const FRAGMENT_FALL := 30
const _SKID := 18
## When the fragment crumbles and the old cornice begins to refreeze.
const STEP_END := GONE - REFREEZE

@export var left: SoftPlatform
@export var right: SoftPlatform
@export var step_piece: SoftPlatform
@export var shoulder: MeshInstance3D
@export var fragment: Node3D
@export var fragment_mesh: MeshInstance3D
@export var claim_left: MeshInstance3D
@export var claim_right: MeshInstance3D
@export var crumbs: Spray
@export var burst: Spray
@export var frost: Spray
@export var landing: Spray

# -1 west, 1 east, 0 if unclaimed. Hold lengths are signed by tip, indexed by slot.
var _choice := 0
var _holds := PackedInt32Array()


func _ready() -> void:
	var source := right.visual as MeshInstance3D
	var shoulder_box := shoulder.get_parent() as CollisionShape3D
	var width := (shoulder_box.shape as BoxShape3D).size.x
	_fit_shelf(shoulder, source, Vector3(width, 1.55, 4.3))
	_fit_shelf(fragment_mesh, source, Vector3(Units.to_meters(step_piece.get_rect().size.x), 0.46, 1.8))
	reset()
	sync_visuals()


func _fit_shelf(target: MeshInstance3D, source: MeshInstance3D, dimensions: Vector3) -> void:
	target.mesh = source.mesh
	target.material_override = source.material_override
	var box := target.get_aabb()
	var top := box.get_center()
	top.y = box.end.y
	target.scale = dimensions / box.size
	target.position -= top * target.scale


func reset() -> void:
	_clear_claims()
	super.reset()


func step(fighters: Array[Fighter], damage_multiplier: float) -> void:
	if not enabled:
		reset()
		return
	var next := strike_frame() + 1
	if _choice == 0 and next >= -WARNING - CLAIM_WINDOW and next < -WARNING:
		_claim(fighters)
	if next >= GONE:
		_clear_claims()
	super.step(fighters, damage_multiplier)


func _clear_claims() -> void:
	_choice = 0
	_holds.clear()


func _claim(fighters: Array[Fighter]) -> void:
	var previous := _holds
	_holds = PackedInt32Array()
	var winner := 0
	for fighter in fighters:
		if fighter.locked or fighter.out:
			continue
		var side := _tip_under(fighter)
		if side == 0:
			continue
		var slot := fighter.player_slot
		if slot >= _holds.size():
			_holds.resize(slot + 1)
		var held := previous[slot] * side if slot < previous.size() else 0
		_holds[slot] = side * (maxi(held, 0) + 1)
		# The lower player slot wins a tie, regardless of iteration order.
		if absi(_holds[slot]) >= CLAIM_HOLD and (winner == 0 or slot < winner):
			winner = slot
	if winner > 0:
		_choice = signi(_holds[winner])


func _tip_under(fighter: Fighter) -> int:
	var x := Units.to_units(fighter.global_position.x)
	var west := left.get_rect().position.x
	var east := right.get_rect().end.x
	if x >= west and x <= west + _TIP_WIDTH and left.carries(fighter):
		return -1
	if x <= east and x >= east - _TIP_WIDTH and right.carries(fighter):
		return 1
	return 0


func save_state() -> Array:
	# Snapshot validation expects a fixed number of fields throughout the round.
	return super.save_state() + [_choice, _holds.duplicate()]


func load_state(state: Array) -> void:
	if not enabled:
		reset()
		return
	_choice = state[4] if state.size() > 4 else 0
	var saved_holds: PackedInt32Array = state[5] if state.size() > 5 else PackedInt32Array()
	_holds = saved_holds.duplicate()
	super.load_state(state)


## The ledge this visit takes.
func ledge() -> SoftPlatform:
	if _choice != 0:
		return left if _choice < 0 else right
	return right if (visit * 5 + 1) % 3 > 0 else left


func strike_length() -> int:
	return GONE


func danger_length() -> int:
	return 1


func blockable() -> bool:
	return false


func pose(riders: Array[Fighter]) -> void:
	var at := strike_frame()
	var broken := enabled and at >= 0 and at < GONE
	left.place(Vector2.ZERO, broken and ledge() == left, riders)
	right.place(Vector2.ZERO, broken and ledge() == right, riders)
	var present := broken and at >= FRAGMENT_FALL and at < STEP_END
	step_piece.place(_fragment_top(at) if present else Vector2.ZERO, not present, riders)


## From the lip to a low step above the deck. The only movement with collision
## is the small inboard slide after landing, which carries whoever is on it.
func _fragment_top(at: int) -> Vector2:
	var taken := ledge()
	var side := -1.0 if taken == left else 1.0
	var impact := Vector2(side * 46.0, 10.0 if side < 0.0 else 18.0)
	if at >= FRAGMENT_FALL:
		var skid := smoothstep(0.0, float(_SKID), float(at - FRAGMENT_FALL))
		return impact - Vector2(side * 4.0 * skid, 0.0)
	var rect := taken.get_rect()
	var t := float(at) / FRAGMENT_FALL
	return Vector2(lerpf(rect.get_center().x, impact.x, 1.0 - pow(1.0 - t, 3.0)),
			lerpf(rect.end.y, impact.y, t * t))


func danger_zone() -> Rect2:
	var rect := ledge().get_rect()
	return Rect2(rect.position.x, rect.end.y - 1.0, rect.size.x, 16.0)


func sync_visuals() -> void:
	draw_debug()
	var at := strike_frame() if enabled else -WARNING - CLAIM_WINDOW - 1
	var taken := ledge()
	for platform: SoftPlatform in [left, right]:
		var mesh := platform.visual
		var middle := platform.get_rect().get_center() / Units.PER_METER
		var pivot := Vector3(middle.x, middle.y, 0.0)
		var pose_now := Transform3D()
		var size := 1.0
		if platform == taken and at >= -WARNING:
			if at < 0:
				var shake := smoothstep(-WARNING, 0.0, at)
				pose_now = Transform3D(Basis(Vector3(0.0, 0.0, 1.0), 0.02 * shake * sin(at * 1.3)),
						Vector3(0.03 * shake * sin(at * 2.1), 0.025 * shake * sin(at * 1.7), 0.0))
			elif at < STEP_END:
				var t := at / 60.0
				var side := -1.0 if platform == left else 1.0
				pose_now = Transform3D(Basis(Vector3(0.0, 0.0, 1.0), -side * 0.9 * t * t).rotated(Vector3(1.0, 0.0, 0.0), 0.5 * t),
						Vector3(side * 0.4 * t, -9.0 * t * t, 0.0))
				size = 1.0 if t < 1.6 else 0.0
			else:
				size = smoothstep(0.0, 1.0, float(at - STEP_END) / REFREEZE)
		mesh.visible = size > 0.0
		if mesh.visible:
			var basis_now := pose_now.basis.scaled(Vector3(size, size, size))
			mesh.transform = Transform3D(basis_now, pivot + pose_now.origin - basis_now * pivot)
	_sync_claim(claim_left, -1, at)
	_sync_claim(claim_right, 1, at)
	fragment.visible = at >= 0 and at < STEP_END
	if fragment.visible:
		var top := _fragment_top(at) / Units.PER_METER
		fragment.position = Vector3(top.x, top.y, 0.0)
		var spin := sin(PI * float(at) / FRAGMENT_FALL) if at < FRAGMENT_FALL else 0.0
		fragment.rotation.z = (0.30 if taken == left else -0.30) * spin
	# A puff on impact, and loose snow just before the step goes away.
	var puff_frame := FRAGMENT_FALL if at < STEP_END - 12 else STEP_END - 12
	var puff_at := _fragment_top(puff_frame) / Units.PER_METER
	landing.position = Vector3(puff_at.x, puff_at.y, 0.0)
	landing.show_at(at - puff_frame, 7)
	var at_ledge := taken.get_rect().get_center() / Units.PER_METER
	for spray: Spray in [crumbs, burst, frost]:
		spray.position = Vector3(at_ledge.x, at_ledge.y, 0.0)
	crumbs.show_at(at + WARNING, WARNING)
	burst.show_at(at, 8)
	frost.show_at(at - STEP_END, REFREEZE)


func _sync_claim(marker: MeshInstance3D, side: int, at: int) -> void:
	var taking_claims := at >= -WARNING - CLAIM_WINDOW and at < -WARNING and _choice == 0
	var locked := (left if side < 0 else right) == ledge() and (_choice != 0 or at >= -WARNING)
	marker.visible = enabled and (taking_claims or (locked and at < 0))
	if not marker.visible:
		return
	var hold := 0
	for streak in _holds:
		hold = maxi(hold, streak * side)
	var material := marker.material_override as ShaderMaterial
	material.set_shader_parameter(&"phase", float(clock) / 60.0)
	material.set_shader_parameter(&"progress", float(hold) / CLAIM_HOLD)
	material.set_shader_parameter(&"locked", locked)
