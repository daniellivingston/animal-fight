class_name UnlockBadge
extends PanelContainer
## How many animals there are to play with, in a capsule.

var count := Look.title("", 24, Look.AMBER)


func _init() -> void:
	var capsule := Look.box(Color(Look.INK, 0.9), 24, 8)
	capsule.content_margin_left = 16
	capsule.content_margin_right = 16
	capsule.set_border_width_all(1)
	capsule.border_color = Color(Look.AMBER, 0.48)
	capsule.shadow_color = Color(Look.INK, 0.4)
	capsule.shadow_size = 3
	capsule.shadow_offset = Vector2(0, 2)
	add_theme_stylebox_override(&"panel", capsule)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var text := HBoxContainer.new()
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.add_theme_constant_override(&"separation", 8)
	var caption := Look.title("Animals Unlocked:", 21)
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	text.add_child(caption)
	text.add_child(count)
	add_child(text)


## Counts [param animals] of [param all].
func show_count(animals: int, all: int) -> void:
	count.text = "%d/%d" % [animals, all]
