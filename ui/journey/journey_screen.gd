class_name JourneyScreen
extends MenuPage
## Map, team selection and the final team portrait share a grid.

const ROUTE := JourneyProgress.DATA

var _content := Control.new()
var _scene := TextureRect.new()
var _poster := JourneyPoster.new()
var _unlock_badge := PanelContainer.new()
var _unlock_count := Look.title("", 24, Look.AMBER)
var _action := SlantButton.new(SlantButton.Sign.NONE, _confirm, true, 30)
var _grid: LeanGrid
var _target: ChoiceTile
var _on_map := true
var _stop := 0
var _story := false
var _champions := false
var _preview: ChoiceTile
var pick := -1
var ending_view := false


func _build() -> void:
	_scene.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_scene.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_scene.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(Look.fill(_scene))
	_root.move_child(_scene, 0)
	_shade.color = Color(Look.INK, 0.21)
	var dusk := GradientTexture2D.new()
	dusk.fill_to = Vector2.DOWN
	dusk.gradient = Gradient.new()
	dusk.gradient.offsets = PackedFloat32Array([0.0, 0.27, 0.65, 1.0])
	dusk.gradient.colors = PackedColorArray([Color(Look.INK, 0.6), Color(Look.INK, 0), Color(Look.INK, 0.35), Look.INK])
	var veil := TextureRect.new()
	veil.texture = dusk
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(Look.fill(veil))
	_root.move_child(veil, 1)
	var capsule := Look.box(Color(Look.INK, 0.9), 24, 8)
	capsule.content_margin_left = 16
	capsule.content_margin_right = 16
	capsule.set_border_width_all(1)
	capsule.border_color = Color(Look.AMBER, 0.48)
	capsule.shadow_color = Color(Look.INK, 0.4)
	capsule.shadow_size = 3
	capsule.shadow_offset = Vector2(0, 2)
	_unlock_badge.add_theme_stylebox_override(&"panel", capsule)
	_unlock_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_unlock_badge.size_flags_horizontal = Control.SIZE_SHRINK_END
	_unlock_badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var badge_text := HBoxContainer.new()
	badge_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge_text.add_theme_constant_override(&"separation", 8)
	var caption := Look.title("Animals Unlocked:", 21)
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	badge_text.add_child(caption)
	badge_text.add_child(_unlock_count)
	_unlock_badge.add_child(badge_text)
	_heading.get_parent().add_child(_unlock_badge)
	_body.add_child(_content)
	_content.add_child(_poster)
	_content.add_child(_action)
	_action.focus_mode = Control.FOCUS_NONE
	_content.resized.connect(_arrange)
	_story = not _match.progress.visited
	if _story:
		_match.progress.visited = true
		_match.save_settings()
	_stop = mini(_match.progress.wins.size(), ROUTE.fights.size() - 1)
	if ending_view:
		show_ending()
	elif pick >= 0:
		show_team(pick)
	else:
		_map()


func _first() -> Control:
	return _target


func go_back() -> void:
	if _on_map:
		leave()
	else:
		_map()


func _reset_grid(heading: String) -> void:
	if _grid:
		_content.remove_child(_grid)
		_grid.queue_free()
	_heading.text = heading
	_unlock_count.text = "%d/%d" % [ROUTE.starters.size() + _match.progress.wins.size(), _match.roster.size()]
	_grid = LeanGrid.new(1)
	_content.add_child(_grid)


func _map() -> void:
	_on_map = true
	_champions = false
	var won := _match.progress.wins.size()
	_reset_grid("Campaign")
	for i in ROUTE.fights.size():
		var stop := ROUTE.fights[i]
		var tile := ChoiceTile.new(stop.stage.picture, Color.WHITE, Look.LEAN, Vector2(stop.stage.glimpse, 0.5))
		tile.locked = i > won
		tile.marked = i == won
		var caption := "%02d" % (i + 1)
		if i <= won:
			caption += "  WON" if i < won else "  NEXT"
		_add(tile, caption, _describe.bind(i))
		tile.pressed.connect(_select_stop.bind(i))
		if i == _stop:
			_target = tile
	_describe(_stop)
	_link()


func _describe(index: int) -> void:
	var won := _match.progress.wins.size()
	_preview = _grid.get_child(index)
	_scene.texture = ROUTE.fights[index].stage.picture
	_poster.preview(index, null, false, _story)
	if index > won:
		_action.text = "Locked   ·   Go to fight %d" % (won + 1)
	else:
		_action.text = "Replay fight" if index < won else "Choose animal"


func _confirm() -> void:
	if _on_map and _preview.locked:
		_target = _grid.get_child(_match.progress.wins.size())
		_target.grab_focus()
		_describe(_target.get_index())
		_target.pop()
	else:
		_preview.pressed.emit()


func _select_stop(index: int) -> void:
	if index > _match.progress.wins.size():
		_describe(index)
	else:
		show_team(index)


## Pick an unlocked animal to face this rival.
func show_team(index: int) -> void:
	_stop = index
	_story = false
	_animals(false)


## Celebrate the full roster at Fenway Bark.
func show_ending() -> void:
	_stop = ROUTE.fights.size() - 1
	_animals(true)


func _animals(ending: bool) -> void:
	_on_map = false
	_champions = ending
	_reset_grid("World Champions" if ending else "Choose your animal")
	var stop := ROUTE.fights[_stop]
	_scene.texture = stop.stage.picture
	_action.text = "Back to map" if ending else "Fight!"
	for animal in _match.roster:
		if not _match.progress.is_unlocked(animal):
			continue
		var tile := ChoiceTile.new(animal.head, animal.color, Look.LEAN)
		_add(tile, animal.display_name, _meet.bind(tile, animal))
		if ending:
			tile.pressed.connect(go_back)
		else:
			tile.pressed.connect(_match.start_journey.bind(stop, animal))
		if animal == _match.progress.last:
			_target = tile
	_meet(_target, _match.progress.last)
	_link()


func _meet(tile: ChoiceTile, animal: FighterData) -> void:
	_preview = tile
	_poster.preview(_stop, animal, _champions, false)


func _add(tile: ChoiceTile, caption: String, describe: Callable) -> void:
	_grid.add_child(tile)
	tile.refresh()
	var label := Look.title(caption, 21, Look.AMBER if tile.marked else Look.CREAM, 6)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	tile.add_child(Look.fill(label))
	label.offset_bottom = -8
	tile.resized.connect(func() -> void:
		var width := tile.size.x - _grid.lean * tile.size.y * 1.7 - 10
		var needed := Look.FONT.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
		label.add_theme_font_size_override(&"font_size", clampi(floori(24 * width / needed), 13, 24)))
	tile.focus_entered.connect(describe)
	tile.mouse_entered.connect(func() -> void:
		if GameInput.device != GameInput.Device.TOUCH:
			tile.grab_focus())


func _link() -> void:
	_fit_page()
	_grid.enter()
	_wake()


func _layout_page(portrait: bool) -> void:
	var header := _heading.get_parent()
	var badge_parent := _body.get_parent() if portrait else header
	if _unlock_badge.get_parent() != badge_parent:
		_unlock_badge.reparent(badge_parent, false)
		if portrait:
			badge_parent.move_child(_unlock_badge, _body.get_index())
	var count := _grid.get_child_count()
	if _on_map:
		_grid.columns = 3 if portrait else 9
	elif portrait:
		_grid.columns = 4
	else:
		_grid.columns = count if count <= 8 else ceili(count / 2.0)
	_grid.lean = 0.08 if portrait else Look.LEAN
	for tile: ChoiceTile in _grid.get_children():
		tile.set_lean(_grid.lean)
	_grid.queue_sort()
	_arrange()
	var cols := _grid.columns
	var last := _grid.get_child_count() - 1
	for i in last + 1:
		var tile := _grid.get_child(i) as Control
		tile.focus_neighbor_left = tile.get_path_to(_grid.get_child(maxi(0, i - 1)))
		tile.focus_neighbor_right = tile.get_path_to(_grid.get_child(mini(last, i + 1)))
		tile.focus_neighbor_top = tile.get_path_to(_back if i < cols else _grid.get_child(i - cols))
		tile.focus_neighbor_bottom = tile.get_path_to(_grid.get_child(i + cols if i + cols <= last else i))
	_back.focus_neighbor_bottom = _back.get_path_to(_target)


func _arrange() -> void:
	var area := _content.size
	if area.x < 1 or area.y < 1:
		return
	var zoom := minf(area.x / 720.0, area.y / 1150.0) if area.y > area.x else minf(area.x / 1232.0, area.y / 624.0)
	var rows := ceili(float(_grid.get_child_count()) / _grid.columns)
	var height := minf(area.y * 0.43, rows * 150.0 * zoom)
	_grid.scale = Vector2.ONE * zoom
	_grid.size = Vector2(area.x, height) / zoom
	_grid.position = Vector2(0, area.y - height)
	_action.scale = Vector2.ONE * zoom
	_action.size = Vector2(360, 70)
	var center := 0.26 if _on_map and area.y - height - 104 * zoom <= area.x else 0.5
	_action.position = Vector2(area.x * center - 180 * zoom, _grid.position.y - 92 * zoom)
	_poster.size = Vector2(area.x, _action.position.y - 12 * zoom)
