class_name ImpactLines
extends CanvasLayer
## Comic lines around the spot of a very hard hit, below the HUD. They stand still
## and fade: nothing here flickers.

const _SHADER := preload("res://match/effects/impact_lines.gdshader")

var _cover := ColorRect.new()
var _material := ShaderMaterial.new()
var _age := 0.0
var _life := 0.0


func _init() -> void:
	layer = -1
	visible = false
	_material.shader = _SHADER
	_cover.material = _material
	_cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_cover)


## Points them at [param at] in the world for [param life] seconds.
func show_at(camera: Camera3D, at: Vector3, life: float) -> void:
	var size := camera.get_viewport().get_visible_rect().size
	_material.set_shader_parameter(&"center", camera.unproject_position(at) / size)
	_material.set_shader_parameter(&"aspect", size.x / maxf(size.y, 1.0))
	_material.set_shader_parameter(&"seed", randf() * 10.0)
	_age = 0.0
	_life = life
	visible = true


func stop() -> void:
	visible = false


func _process(delta: float) -> void:
	if not visible:
		return
	_age += delta
	visible = _age < _life
	_material.set_shader_parameter(&"strength", clampf(_age / 0.04, 0.0, 1.0) * clampf((_life - _age) / maxf(_life * 0.6, 0.01), 0.0, 1.0))
