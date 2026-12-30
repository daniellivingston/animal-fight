class_name SafeArea
extends Control
## Full-screen container that insets its children away from notches and
## rounded corners on mobile devices. Put on-screen UI inside one of these.


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	get_viewport().size_changed.connect(_apply_safe_area)
	_apply_safe_area()


## A cutout can make a nearly square portrait window's usable area wider
## than it is tall. Match the canvas orientation used by the camera and input.
func is_portrait() -> bool:
	var screen := get_viewport_rect().size
	return screen.y > screen.x


func _apply_safe_area() -> void:
	if OS.has_feature("web"):
		_apply_web_insets()
		return
	if not OS.has_feature("mobile"):
		return
	var window_size := Vector2(get_window().size)
	if window_size.x <= 0.0 or window_size.y <= 0.0:
		return
	# The safe area is in screen pixels; convert it to canvas units.
	var safe := Rect2(DisplayServer.get_display_safe_area())
	var to_canvas := get_viewport_rect().size / window_size
	offset_left = safe.position.x * to_canvas.x
	offset_top = safe.position.y * to_canvas.y
	offset_right = -(window_size.x - safe.end.x) * to_canvas.x
	offset_bottom = -(window_size.y - safe.end.y) * to_canvas.y


## In a fullscreen browser or installed web app, insets are CSS pixels.
## Scale against the CSS viewport, independently of devicePixelRatio.
func _apply_web_insets() -> void:
	var values: Variant = JavaScriptBridge.eval("""
		[window.innerWidth, window.innerHeight,
		 getComputedStyle(document.documentElement).getPropertyValue('--safe').trim()].join(' ')
	""", true)
	if not values is String:
		return
	var parts := (values as String).split(" ", false)
	if parts.size() != 6:
		return
	var viewport := Vector2(parts[0].to_float(), parts[1].to_float())
	if viewport.x <= 0.0 or viewport.y <= 0.0:
		return
	var units := get_viewport_rect().size / viewport
	offset_left = parts[2].to_float() * units.x
	offset_top = parts[3].to_float() * units.y
	offset_right = -parts[4].to_float() * units.x
	offset_bottom = -parts[5].to_float() * units.y
