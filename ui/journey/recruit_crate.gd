class_name RecruitCrate
extends Control
## The crate a new teammate comes in. It falls from above, and what's inside wants out:
## it rocks and hops, the lid jumps, and light gets through the gaps.
##
## The control is as large as the crate, which stands on its lower edge.

## Hits the ground, with how hard (1 is the fall).
signal landed(force: float)

const FALL := 0.34

const _BOX := preload("res://ui/journey/art/crate.webp")
const _LID := preload("res://ui/journey/art/crate_lid.webp")
## The crate's shape: width by height, and what of the height is the lid.
const SHAPE := Vector2(424.0, 276.0)
const _LID_HEIGHT := 46.0
## Where the gaps between the boards are, from the top of the box.
const _GAPS: Array[float] = [0.262, 0.498, 0.737]
const _LIGHT := Color(1.0, 0.74, 0.3)
const _CORE := Color(1.0, 0.93, 0.62)

## How much light gets out, 0 to 1.
var glow := 0.0
## How hard it trembles, 0 to 1.
var tremble := 0.0

var _soft := GradientTexture2D.new()
var _time := 0.0
var _height := 0.0
var _speed := 0.0
var _in_air := false
var _fresh := true
var _pull := 0.0
var _tilt := Spring.new(420.0, 9.0)
var _squash := Spring.new(520.0, 13.0)
var _lift := Spring.new(380.0, 10.0)


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_soft.fill = GradientTexture2D.FILL_RADIAL
	_soft.fill_from = Vector2(0.5, 0.5)
	_soft.fill_to = Vector2(1.0, 0.5)
	_soft.width = 128
	_soft.height = 128
	_soft.gradient = Gradient.new()
	_soft.gradient.offsets = PackedFloat32Array([0.0, 0.4, 1.0])
	_soft.gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.42), Color(1, 1, 1, 0.0)])


## Lets it fall from [param from] above, in heights of the crate. It takes [constant FALL] seconds.
func drop(from: float) -> void:
	_height = from
	_pull = 2.0 * from / (FALL * FALL)
	_speed = 0.0
	_in_air = true
	_fresh = true


## Something inside throws itself at a wall: to the left for -1, to the right for 1.
func kick(side: float, force: float) -> void:
	_tilt.speed += side * 2.6 * force
	_lift.speed += 5.5 * force
	_height = maxf(_height, 0.001)
	_speed = 1.5 * force
	_in_air = true


func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	if _in_air:
		_speed -= (_pull if _fresh else 12.0) * delta
		_height += _speed * delta
		if _height <= 0.0:
			_height = 0.0
			_in_air = false
			var force := 1.0 if _fresh else 0.35
			_squash.speed -= 6.5 * force
			_lift.speed += 3.0 * force
			_fresh = false
			landed.emit(force)
	_tilt.step(delta)
	_squash.step(delta)
	_lift.step(delta)
	queue_redraw()


func _draw() -> void:
	var unit := size.x / SHAPE.x
	var near := clampf(1.0 - _height * 0.35, 0.0, 1.0)
	# The shadow stays on the ground.
	draw_set_transform(Vector2(size.x * 0.5, size.y), 0.0, Vector2(1.0, 0.16))
	var wide := size.x * (0.35 + 0.35 * near)
	draw_texture_rect(_soft, Rect2(-wide, -wide, wide * 2.0, wide * 2.0), false, Color(Look.INK, 0.9 * near))
	if glow > 0.0:
		draw_set_transform(size * Vector2(0.5, 0.5))
		var far := size.x * (0.5 + 0.35 * glow)
		draw_texture_rect(_soft, Rect2(-far, -far * 0.8, far * 2.0, far * 1.6), false, Color(_LIGHT, 0.75 * glow))
	var shiver := Vector2(sin(_time * 91.0), sin(_time * 117.0) * 0.5) * tremble * 5.0 * unit
	var squash := clampf(_squash.value, -0.3, 0.3)
	var tilt := clampf(_tilt.value, -0.3, 0.3) + sin(_time * 73.0) * 0.022 * tremble
	# It rocks on the corner it leans to.
	var foot := Vector2(size.x * (0.5 + 0.42 * clampf(tilt * 12.0, -1.0, 1.0)), size.y)
	var pose := Transform2D(tilt, foot + shiver - Vector2(0.0, _height * size.y)) * Transform2D(0.0, Vector2(1.0 - squash * 0.6, 1.0 + squash), 0.0, Vector2.ZERO)
	draw_set_transform_matrix(pose)
	var top := (_LID_HEIGHT - 6.0) * unit
	var box := Rect2(Vector2(22.0 * unit, top) - foot, Vector2(380.0 * unit, size.y - top))
	draw_texture_rect(_BOX, box, false)
	if glow > 0.0:
		for gap in _GAPS:
			var y := box.position.y + box.size.y * gap
			var inset := 27.0 * unit
			draw_line(Vector2(box.position.x + inset, y), Vector2(box.end.x - inset, y), Color(_LIGHT, 0.5 * glow), 22.0 * unit * glow, true)
			draw_line(Vector2(box.position.x + inset, y), Vector2(box.end.x - inset, y), Color(_CORE, minf(glow * 1.6, 1.0)), 8.0 * unit * sqrt(glow), true)
	var lift := maxf(_lift.value, 0.0) * 60.0 * unit + 14.0 * unit * glow
	if glow > 0.0:
		var y := box.position.y + 2.0 * unit - lift * 0.5
		draw_line(Vector2(box.position.x + 6.0 * unit, y), Vector2(box.end.x - 6.0 * unit, y), Color(_CORE, minf(glow * 1.6, 1.0)), lift + 6.0 * unit)
	draw_set_transform_matrix(pose * Transform2D(clampf(-_tilt.value * 0.5 + sin(_time * 61.0) * 0.012 * tremble, -0.15, 0.15), Vector2(size.x * 0.5 - foot.x, -foot.y + _LID_HEIGHT * unit * 0.5 - lift)))
	draw_texture_rect(_LID, Rect2(-size.x * 0.5, -_LID_HEIGHT * unit * 0.5, size.x, _LID_HEIGHT * unit), false)
