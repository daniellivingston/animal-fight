class_name PaintBackdrop
extends ColorRect
## The painted wall behind the select and results screens, in the colours of the
## two fighters. Colours and the torn edge between them move when they change.

const _SHADER := preload("res://ui/common/paint_backdrop.gdshader")

var _tween: Tween
var _left := Color(0.4, 0.3, 0.22)
var _right := Color(0.4, 0.3, 0.22)
var _split := 0.5


func _init() -> void:
	var paint := ShaderMaterial.new()
	paint.shader = _SHADER
	material = paint
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _ready() -> void:
	resized.connect(_fit)
	_fit()


## Repaints it. [param split] is where the two meet: 1 leaves only [param left].
func paint(left: Color, right: Color, split: float = 0.5, seconds: float = 0.3) -> void:
	if _tween:
		_tween.kill()
	if seconds <= 0.0:
		_set_paint(1.0, left, right, split, left, right, split)
		return
	_tween = create_tween()
	_tween.tween_method(_set_paint.bind(_left, _right, _split, left, right, split), 0.0, 1.0, seconds).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)


func _set_paint(t: float, left: Color, right: Color, split: float, to_left: Color, to_right: Color, to_split: float) -> void:
	_left = left.lerp(to_left, t)
	_right = right.lerp(to_right, t)
	_split = lerpf(split, to_split, t)
	var paint := material as ShaderMaterial
	paint.set_shader_parameter(&"left_color", _left)
	paint.set_shader_parameter(&"right_color", _right)
	paint.set_shader_parameter(&"split", _split)


func _fit() -> void:
	(material as ShaderMaterial).set_shader_parameter(&"aspect", size.x / maxf(size.y, 1.0))
