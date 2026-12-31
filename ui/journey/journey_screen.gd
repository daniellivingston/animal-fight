class_name JourneyScreen
extends MenuPage
## Map, team selection and the final team portrait share a grid.

const ROUTE := JourneyProgress.DATA

var _rows := VBoxContainer.new()
var _grid: LeanGrid
var _detail := Look.title("", 27, Look.AMBER, 7)
var _target: Button
var _on_map := true
var _stop := 0
var _story := false
var pick := -1
var ending_view := false


func _build() -> void:
	_body.add_child(_rows)
	_rows.add_theme_constant_override(&"separation", 16)
	_detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail.custom_minimum_size.y = 105
	_detail.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var panel := _panel(8)
	_rows.add_child(panel)
	panel.add_child(_detail)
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


func _reset_grid(columns: int, heading: String) -> void:
	if _grid:
		_rows.remove_child(_grid)
		_grid.queue_free()
	_heading.text = heading
	_grid = LeanGrid.new(columns)
	_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_rows.add_child(_grid)
	_rows.move_child(_grid, 0)


func _map() -> void:
	_on_map = true
	var won := _match.progress.wins.size()
	_reset_grid(3, "Journey   ·   Team %d/%d" % [ROUTE.starters.size() + won, _match.roster.size()])
	for i in ROUTE.fights.size():
		var stop := ROUTE.fights[i]
		var tile := ChoiceTile.new(stop.stage.picture, Color.WHITE, Look.LEAN)
		tile.locked = i > won
		tile.marked = i == won
		var state := "Won" if i < won else "Next" if i == won else "Locked"
		_add(tile, "%d  %s\n%s" % [i + 1, stop.stage.display_name, state], _describe.bind(i))
		tile.pressed.connect(_select_stop.bind(i))
		if i == _stop:
			_target = tile
	_describe(_stop)
	_link()


func _describe(index: int) -> void:
	var stop := ROUTE.fights[index]
	var intro := "Fenway Bark hosts the first World Animal Fight. Travel there and bring a team!\n" if _story else ""
	_detail.text = intro + "%s   ·   Lv. %d   ·   %d stocks   ·   %d min   ·   Hazards on\n“%s”" % [
			stop.rival.menu_name(), stop.level, stop.stocks, stop.minutes, stop.line]


func _select_stop(index: int) -> void:
	if index > _match.progress.wins.size():
		_describe(index)
	else:
		show_team(index)


func show_team(index: int) -> void:
	_stop = index
	_story = false
	_animals(false)


func show_ending() -> void:
	_animals(true)


func _animals(ending: bool) -> void:
	_on_map = false
	_reset_grid(4, "World Champions" if ending else "Choose your animal")
	var stop := ROUTE.fights[_stop]
	if ending:
		_detail.text = "All 16 together at Fenway Bark!"
	else:
		_describe(_stop)
		_detail.text = stop.stage.display_name + "   ·   " + _detail.text
	for animal in _match.roster:
		if not _match.progress.is_unlocked(animal):
			continue
		var tile := ChoiceTile.new(animal.head, animal.color, Look.LEAN)
		_add(tile, animal.display_name)
		if ending:
			tile.pressed.connect(go_back)
		else:
			tile.pressed.connect(_match.start_journey.bind(stop, animal))
		if animal == _match.progress.last:
			_target = tile
	_link()


func _add(tile: ChoiceTile, caption: String, describe := Callable()) -> void:
	_grid.add_child(tile)
	tile.refresh()
	var label := Look.title(caption, 21, Look.CREAM, 6)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	tile.add_child(Look.fill(label))
	label.offset_bottom = -8
	tile.resized.connect(func() -> void:
		var width := tile.size.x - _grid.lean * tile.size.y * 1.7 - 10
		var needed := Look.FONT.get_string_size(caption.get_slice("\n", 0), HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
		label.add_theme_font_size_override(&"font_size", clampi(floori(24 * width / needed), 13, 24)))
	if describe.is_valid():
		tile.focus_entered.connect(describe)
		tile.mouse_entered.connect(describe)


func _link() -> void:
	var cols := _grid.columns
	var last := _grid.get_child_count() - 1
	for i in last + 1:
		var tile := _grid.get_child(i) as Control
		tile.focus_neighbor_left = tile.get_path_to(_grid.get_child(maxi(0, i - 1)))
		tile.focus_neighbor_right = tile.get_path_to(_grid.get_child(mini(last, i + 1)))
		tile.focus_neighbor_top = tile.get_path_to(_back if i < cols else _grid.get_child(i - cols))
		tile.focus_neighbor_bottom = tile.get_path_to(_grid.get_child(mini(last, i + cols)))
	_back.focus_neighbor_bottom = _back.get_path_to(_target)
	_fit_page()
	_grid.enter()
	_wake()


func _layout_page(portrait: bool) -> void:
	_detail.add_theme_font_size_override(&"font_size", 23 if portrait else 27)
	_grid.lean = 0.0 if portrait else Look.LEAN
	for tile: ChoiceTile in _grid.get_children():
		tile.set_lean(_grid.lean)
	_grid.size_flags_vertical = Control.SIZE_EXPAND | Control.SIZE_SHRINK_CENTER if portrait else Control.SIZE_EXPAND_FILL
	var rows := ceili(float(_grid.get_child_count()) / _grid.columns)
	var tall := minf(get_viewport().get_visible_rect().size.y - 330, rows * 220.0)
	_grid.custom_minimum_size.y = tall if portrait else 0.0
	_grid.queue_sort()
