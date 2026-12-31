class_name MenuPage
extends CanvasLayer
## A page of the main menu that fills the screen: the field guide, the options, the
## credits. The slice of the [MainMenu] it was opened from shows through behind it.
## It works with every device like the other menus, fades in and out, and frees
## itself once it's left.
##
## Pages override [method _build], and [method _first] for where the focus starts.

## The player goes back. The page is still fading out then.
signal left

const FADE := 0.18
const _MARGIN := 24

var _match: Match
var _root := Control.new()
var _shade := ColorRect.new()
var _heading: Label
var _back: Button
## Below the heading, for the page to fill.
var _body := MarginContainer.new()
var _input_device := MenuInput.new(1)
var _leaving := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 32


## Shows the page. [param over_menu]: on the picture of the main menu, or else on top of a fight.
func open(match_node: Match, over_menu: bool) -> void:
	_match = match_node
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(Look.fill(_root))
	_shade.color = Color(Look.INK, _shade_over_menu() if over_menu else 0.88)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(Look.fill(_shade))
	var safe := SafeArea.new()
	safe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(safe)
	var margins := MarginContainer.new()
	margins.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side: StringName in [&"margin_left", &"margin_right"]:
		margins.add_theme_constant_override(side, _MARGIN)
	for side: StringName in [&"margin_top", &"margin_bottom"]:
		margins.add_theme_constant_override(side, 14)
	safe.add_child(Look.fill(margins))
	var rows := VBoxContainer.new()
	rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rows.add_theme_constant_override(&"separation", 10)
	margins.add_child(rows)
	var bar := HBoxContainer.new()
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.custom_minimum_size.y = 58.0
	bar.add_theme_constant_override(&"separation", 18)
	rows.add_child(bar)
	_back = Look.back_button(go_back)
	bar.add_child(_back)
	_heading = Look.title("", 38, Look.CREAM, 12)
	_heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_heading.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.add_child(_heading)
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rows.add_child(_body)
	_build()
	get_viewport().size_changed.connect(_fit_page)
	_fit_page()
	_wake()
	_root.modulate.a = 0.0
	create_tween().tween_property(_root, ^"modulate:a", 1.0, FADE)


func _fit_page() -> void:
	var screen := get_viewport().get_visible_rect().size
	var portrait := screen.y > screen.x
	_back.custom_minimum_size.y = 72.0 if portrait else 54.0
	_layout_page(portrait)


## Pages can reflow existing controls here, keeping the current focus and view.
func _layout_page(_portrait: bool) -> void:
	pass


## Leaves the page. Pages with more than one view override it to go back to the first.
func go_back() -> void:
	leave()


func leave() -> void:
	if _leaving:
		return
	_leaving = true
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left.emit()
	var fade := create_tween()
	fade.tween_property(_root, ^"modulate:a", 0.0, FADE)
	fade.tween_callback(queue_free)


## Fills [member _body].
func _build() -> void:
	pass


## How much the picture of the main menu is darkened.
func _shade_over_menu() -> float:
	return 0.5


## Where a keyboard or gamepad starts. Fingers need no focus.
func _first() -> Control:
	return _back


## A step of the stick that [param focused] uses itself. Returns whether it did.
func _adjust(_focused: Control, _direction: Vector2i) -> bool:
	return false


## Takes the focus, when the page or another view of it opens.
func _wake() -> void:
	_input_device.reset(true)
	if GameInput.device == GameInput.Device.TOUCH:
		get_viewport().gui_release_focus()
	else:
		_first().grab_focus.call_deferred()


func _process(delta: float) -> void:
	if _leaving:
		return
	var direction := _input_device.poll(delta)
	if direction == Vector2i.ZERO:
		return
	var focused := get_viewport().gui_get_focus_owner()
	if not focused or not focused.is_visible_in_tree():
		_first().grab_focus()
		return
	if _adjust(focused, direction):
		return
	var side: Side = SIDE_LEFT if direction.x < 0 else SIDE_RIGHT if direction.x > 0 else SIDE_TOP if direction.y < 0 else SIDE_BOTTOM
	var next := focused.find_valid_focus_neighbor(side)
	if next:
		next.grab_focus()


func _input(event: InputEvent) -> void:
	if _leaving or not MenuInput.is_control(event):
		return
	get_viewport().set_input_as_handled()
	match _input_device.press(event):
		MenuInput.Press.CHOOSE:
			var focused := get_viewport().gui_get_focus_owner() as Button
			if focused and focused.is_visible_in_tree():
				if not focused.disabled:
					focused.pressed.emit()
			else:
				_first().grab_focus()
		MenuInput.Press.BACK:
			Sounds.back()
			go_back()


## A dark panel to put things on.
static func _panel(margin: float = 22.0) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override(&"panel", Look.box(Color(Look.INK, 0.86), 18, margin))
	return panel
