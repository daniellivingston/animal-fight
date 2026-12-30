class_name TilePicture
extends Control
## A picture with rounded corners on a painted ground. Brightens when it's [member lit].

const _SHADER := preload("res://ui/common/tile_picture.gdshader")

var texture: Texture2D:
	set(value):
		texture = value
		queue_redraw()
## Colour of the ground behind transparent pictures.
var tint := Color.WHITE:
	set(value):
		tint = value
		queue_redraw()
var lit := true:
	set(value):
		if value != lit:
			lit = value
			(material as ShaderMaterial).set_shader_parameter(&"light", 1.0 if lit else 0.72)


func _init(p_texture: Texture2D = null, p_tint: Color = Color.WHITE, radius: float = 14.0) -> void:
	var rounded := ShaderMaterial.new()
	rounded.shader = _SHADER
	rounded.set_shader_parameter(&"radius", radius)
	material = rounded
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	texture = p_texture
	tint = p_tint


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		(material as ShaderMaterial).set_shader_parameter(&"box", size)


func _draw() -> void:
	if texture:
		draw_texture_rect(texture, Rect2(Vector2.ZERO, size), false, tint)
