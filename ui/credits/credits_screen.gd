class_name CreditsScreen
extends MenuPage
## The credits: they roll by themselves until somebody takes hold of them. A second
## view has the licences of what the game is built with.

const _WIDTH := 640.0
## Units per second, and how long they wait before the first and at the end.
const _PACE := 34.0
const _START_AFTER := 1.6
## A step of the stick.
const _STEP := 90.0
const _LOGO := preload("res://ui/common/logo.webp")
## Poem, poet, year.
const _POEMS: Array[Array] = [
	["The Tyger", "William Blake", "1794"],
	["Kangaroo", "D. H. Lawrence", "1923"],
	["The Eagle", "Alfred, Lord Tennyson", "1851"],
	["Jubilate Agno", "Christopher Smart", "about 1760"],
	["Road-Song of the Bandar-Log", "Rudyard Kipling", "1894"],
	["To Flush, My Dog", "Elizabeth Barrett Browning", "1844"],
]
## By Kevin MacLeod, whose licence asks for his name, the titles and what was changed.
const _MUSIC: Array[String] = [
	"World Vice", "Movement Proposition", "Dentaneosuchus Hunt", "There It Is", "Chee Zee Jungle", "Tafi Maradi no voice",
	"River of Io", "Jalandhar", "Lord of the Rangs", "Robo-Western", "Mountain Emperor", "Cyborg Ninja",
]
const _MUSIC_LICENSE := "Kevin MacLeod (incompetech.com)\nLicensed under Creative Commons: By Attribution 4.0\nhttps://creativecommons.org/licenses/by/4.0/\nCut to loops, and brought to the same loudness."
const _FONT_LICENSE := "res://ui/theme/fonts/lilita_one_LICENSE.txt"

var _sheet := _panel(24.0)
var _roll := ScrollContainer.new()
var _licenses := ScrollContainer.new()
var _licenses_button: Button
var _wait := _START_AFTER
var _at := 0.0
var _rolling := true


func _build() -> void:
	_heading.text = "Credits"
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# The animal of the main menu keeps its place on the left.
	row.add_child(Look.gap(0.5))
	row.add_child(_sheet)
	row.add_child(Look.gap(0.12))
	_body.add_child(row)
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 14)
	_sheet.add_child(column)
	for scroll: ScrollContainer in [_roll, _licenses]:
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		column.add_child(scroll)
	_roll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_roll.add_child(_build_roll())
	_roll.gui_input.connect(_on_roll_input)
	_licenses.visible = false
	_licenses_button = Look.button("Licences", _show_licenses, false, 20)
	column.add_child(_licenses_button)


func _layout_page(portrait: bool) -> void:
	_sheet.custom_minimum_size.x = 0.0 if portrait else _WIDTH
	_sheet.size_flags_horizontal = Control.SIZE_EXPAND_FILL if portrait else Control.SIZE_FILL
	var row := _sheet.get_parent()
	for sibling in row.get_children():
		if sibling != _sheet:
			(sibling as Control).visible = not portrait
	_licenses_button.custom_minimum_size.y = 72.0 if portrait else 54.0


func go_back() -> void:
	if _licenses.visible:
		_licenses.visible = false
		_roll.visible = true
		_licenses_button.visible = true
		_heading.text = "Credits"
	else:
		leave()


func _process(delta: float) -> void:
	super(delta)
	if not _rolling or not _roll.visible:
		return
	_wait -= delta
	if _wait > 0.0:
		return
	_at += _PACE * delta
	_roll.scroll_vertical = int(_at)
	if _roll.scroll_vertical < int(_at):
		# The end.
		_rolling = false


## Up and down scroll.
func _adjust(_focused: Control, direction: Vector2i) -> bool:
	if direction.y == 0:
		return false
	_rolling = false
	var scroll := _licenses if _licenses.visible else _roll
	var goal := scroll.scroll_vertical + int(direction.y * _STEP)
	create_tween().tween_property(scroll, ^"scroll_vertical", goal, 0.12)
	return true


func _on_roll_input(event: InputEvent) -> void:
	if event is InputEventMouseButton or event is InputEventScreenDrag:
		_rolling = false


func _show_licenses() -> void:
	if _licenses.get_child_count() == 0 or not _licenses.get_child(0) is Label:
		var text := Look.body(_license_text(), 15, Look.SAND)
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_licenses.add_child(text)
		_licenses.move_child(text, 0)
	_roll.visible = false
	_licenses.visible = true
	_licenses.scroll_vertical = 0
	_licenses_button.visible = false
	_heading.text = "Licences"
	_wake()


## The engine's licence, the font's, the music's, and whose code is in the engine.
static func _license_text() -> String:
	var parts := PackedStringArray(["Godot Engine (godotengine.org)", Engine.get_license_text()])
	if FileAccess.file_exists(_FONT_LICENSE):
		parts.append("Lilita One")
		parts.append(FileAccess.get_file_as_string(_FONT_LICENSE))
	parts.append("Music")
	parts.append("\n".join(["\"%s\"" % "\", \"".join(_MUSIC), _MUSIC_LICENSE]))
	parts.append("Godot Engine contains:")
	for component in Engine.get_copyright_info():
		var lines := PackedStringArray([component.name])
		for part: Dictionary in component.parts:
			for owner: String in part.copyright:
				lines.append("© " + owner)
			lines.append("License: " + String(part.license))
		parts.append("\n".join(lines))
	# The lines are broken for a terminal: join them, except those that list something.
	var broken := RegEx.create_from_string("(?<=\\S)\\n(?=[a-z\"(])|(?<=[a-z,])\\n(?=[A-Z][a-z]+ [a-z])|(?<=[A-Z,]) ?\\n(?=[A-Z]{2})")
	return "\n\n".join(parts).replace("\r", "") if not broken else broken.sub("\n\n".join(parts).replace("\r", ""), " ", true)


#region The roll

func _build_roll() -> Control:
	var roll := VBoxContainer.new()
	roll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	roll.mouse_filter = Control.MOUSE_FILTER_PASS
	roll.add_theme_constant_override(&"separation", 4)
	var logo := TextureRect.new()
	logo.texture = _LOGO
	logo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.custom_minimum_size.y = 170.0
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	roll.add_child(logo)
	_part(roll, "Idea and direction")
	_line(roll, "Daniel Livingston")
	_part(roll, "Sculpting, painting, animation and code")
	_line(roll, "Claude")
	_part(roll, "Starring")
	var guests: Array[FighterData] = []
	for data in _match.roster:
		if data.species == data.display_name:
			guests.append(data)
		else:
			_line(roll, "%s as %s" % [_article(data.species), data.display_name], 24)
	_part(roll, "Guest stars")
	for data in guests:
		_line(roll, data.display_name, 24)
	_small(roll, "as themselves")
	_part(roll, "On location")
	for stage in _match.stages:
		_line(roll, stage.display_name, 22)
	_part(roll, "Music")
	_line(roll, "Kevin MacLeod", 30)
	for title in _MUSIC:
		_line(roll, title, 22)
	_small(roll, "incompetech.com. Creative Commons Attribution 4.0 licence.\nCut to loops for this game.")
	_part(roll, "Poems")
	for poem in _POEMS:
		_line(roll, poem[0], 24)
		_small(roll, "%s, %s" % [poem[1], poem[2]])
	_part(roll, "Made with")
	_line(roll, "Godot Engine", 24)
	_small(roll, "The Godot Engine contributors, Juan Linietsky and Ariel Manzur. MIT licence.")
	_line(roll, "Lilita One", 24)
	_small(roll, "Juan Montoreano. SIL Open Font License.")
	roll.add_child(_space(70.0))
	_line(roll, "© 2027 Daniel Livingston,\nDario Amodei & Sam Altman", 32)
	_line(roll, "All rights reserved", 32)
	_line(roll, "(by Claude)", 78, Look.AMBER)
	roll.add_child(_space(150.0))
	return roll


static func _article(species: String) -> String:
	return ("An " if species.left(1) in "AEIOU" else "A ") + species.to_lower()


static func _part(roll: Control, title: String) -> void:
	roll.add_child(_space(26.0))
	_line(roll, title, 19, Look.AMBER)


static func _line(roll: Control, text: String, size: int = 30, color: Color = Look.CREAM) -> void:
	var label := Look.title(text, size, color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	roll.add_child(label)


static func _small(roll: Control, text: String) -> void:
	var label := Look.body(text, 17, Look.SAND)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	roll.add_child(label)


static func _space(height: float) -> Control:
	var space := Control.new()
	space.custom_minimum_size.y = height
	space.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return space

#endregion
