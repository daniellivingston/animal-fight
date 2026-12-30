class_name MenuPanel
## The look of the menus that open on top of the game.


## Dims the screen behind [param layer] and adds a centred panel to fill, which
## scrolls when it's taller than the screen.
static func add_to(layer: CanvasLayer) -> PanelContainer:
	var dim := ColorRect.new()
	dim.color = Color(Look.INK, 0.72)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(dim)

	var safe := SafeArea.new()
	dim.add_child(safe)
	var scroll := ScrollContainer.new()
	scroll.follow_focus = true
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	safe.add_child(scroll)
	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(center)

	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override(&"panel", Look.box(Color(0.165, 0.125, 0.1), 20, 26.0))
	center.add_child(panel)
	return panel
