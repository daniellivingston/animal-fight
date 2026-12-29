class_name CrumbleHazard
extends TimedHazard
## The Himalayan ridge's two high ledges are only ice. One of them shakes and
## sheds snow for 1.75 seconds, breaks off, and freezes back a few seconds later.

## Frames a ledge stays away.
const GONE := 420
## Frames it takes to freeze over again, at the end of that.
const REFREEZE := 70

@export var left: SoftPlatform
@export var right: SoftPlatform
@export var crumbs: Spray
@export var burst: Spray
@export var frost: Spray


func _ready() -> void:
	sync_visuals()


## The ledge this visit takes.
func ledge() -> SoftPlatform:
	return right if (visit * 5 + 1) % 3 > 0 else left


func strike_length() -> int:
	return GONE


func danger_length() -> int:
	return 1


func blockable() -> bool:
	return false


func pose(riders: Array[Fighter]) -> void:
	var broken := strike_frame() >= 0
	left.place(Vector2.ZERO, broken and ledge() == left, riders)
	right.place(Vector2.ZERO, broken and ledge() == right, riders)


func danger_zone() -> Rect2:
	var rect := ledge().get_rect()
	return Rect2(rect.position.x, rect.end.y - 1.0, rect.size.x, 16.0)


func sync_visuals() -> void:
	draw_debug()
	var at := strike_frame() if enabled else -WARNING - 1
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
			elif at < GONE - REFREEZE:
				var t := at / 60.0
				var side := -1.0 if platform == left else 1.0
				pose_now = Transform3D(Basis(Vector3(0.0, 0.0, 1.0), -side * 0.9 * t * t).rotated(Vector3(1.0, 0.0, 0.0), 0.5 * t),
						Vector3(side * 0.4 * t, -9.0 * t * t, 0.0))
				size = 1.0 if t < 1.6 else 0.0
			else:
				size = smoothstep(0.0, 1.0, float(at - GONE + REFREEZE) / REFREEZE)
		mesh.visible = size > 0.0
		if mesh.visible:
			var basis_now := pose_now.basis.scaled(Vector3(size, size, size))
			mesh.transform = Transform3D(basis_now, pivot + pose_now.origin - basis_now * pivot)
	var at_ledge := taken.get_rect().get_center() / Units.PER_METER
	for spray: Spray in [crumbs, burst, frost]:
		spray.position = Vector3(at_ledge.x, at_ledge.y, 0.0)
	crumbs.show_at(at + WARNING, WARNING)
	burst.show_at(at, 8)
	frost.show_at(at - GONE + REFREEZE, REFREEZE)
