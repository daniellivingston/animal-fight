class_name MenuPanel
## The look the full-screen menus share.


## Dims the screen behind [param layer] and adds a centred panel to fill, which
## scrolls when it's taller than the screen.
static func add_to(layer: CanvasLayer) -> PanelContainer:
	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.0, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(dim)

	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	dim.add_child(scroll)
	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(center)

	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.11, 0.16, 0.96)
	style.set_corner_radius_all(14)
	style.set_content_margin_all(24.0)
	panel.add_theme_stylebox_override(&"panel", style)
	center.add_child(panel)
	return panel
