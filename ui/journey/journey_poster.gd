class_name JourneyPoster
extends Control
## Fight bill above the route. The same stage stays in view as the team steps in.

var _rival := LivingAnimal.new()
var _player := LivingAnimal.new()
var _stop: JourneyFight
var _animal: FighterData
var _number := 0
var _ending := false
var _story := false


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	_rival.to_left = true
	# A flourish can reach into the lettering.
	_rival.show_behind_parent = true
	_player.show_behind_parent = true
	add_child(_rival)
	add_child(_player)
	resized.connect(_place)


## Preview a rival, or a matchup once the player is picking their animal.
func preview(index: int, animal: FighterData, ending: bool, story: bool) -> void:
	_number = index + 1
	_stop = JourneyProgress.DATA.fights[index]
	_animal = animal
	_ending = ending
	_story = story
	_rival.show_animal(_stop.rival)
	_player.visible = animal != null
	if animal:
		_player.show_animal(animal)
	if ending:
		_player.cheer()
		_rival.cheer()
	_place()
	queue_redraw()


func _place() -> void:
	var w := size.x
	var h := size.y
	if _ending:
		_player.stand_in(Rect2(w * 0.035, h * 0.35, w * 0.36, h * 0.55))
		_rival.stand_in(Rect2(w * 0.605, h * 0.35, w * 0.36, h * 0.55))
	elif _animal and h > w:
		_player.stand_in(Rect2(w * 0.02, h * 0.165, w * 0.5, h * 0.29))
		_rival.stand_in(Rect2(w * 0.52, h * 0.60, w * 0.5, h * 0.29))
	elif _animal:
		_player.stand_in(Rect2(w * 0.025, h * 0.12, w * 0.41, h * 0.67))
		_rival.stand_in(Rect2(w * 0.565, h * 0.12, w * 0.41, h * 0.67))
	elif h > w:
		_rival.stand_in(Rect2(w * 0.235, h * 0.20, w * 0.66, h * 0.46))
	else:
		_rival.stand_in(Rect2(w * 0.56, h * 0.16, w * 0.43, h * 0.84))


func _draw() -> void:
	if not _stop or size.x < 1.0 or size.y < 1.0:
		return
	var stage := "%02d   /   %s" % [_number, _stop.stage.display_name.to_upper()]
	var tall := size.y > size.x
	if _ending:
		_word("FENWAY BARK", 0.5, 0.13, 0.9, 43, Look.AMBER)
		_trophy()
		_word("All 16 together!", 0.5, 0.89, 0.5, 34)
		return
	if _animal:
		_word(stage, 0.5, 0.075 if tall else 0.1, 0.9, 38, Look.AMBER)
		_word("VS", 0.5, 0.52 if tall else 0.57, 0.16, 74, Look.AMBER)
		_word(_animal.display_name, 0.78 if tall else 0.24, 0.225 if tall else 0.9, 0.39, 46)
		_word(_stop.rival.display_name, 0.22 if tall else 0.76, 0.665 if tall else 0.9, 0.39, 46)
		return
	var center := 0.5 if tall else 0.26
	var width := 0.9 if tall else 0.49
	_word(stage, center, 0.055 if tall else 0.15, width, 31, Look.AMBER)
	_word(_stop.rival.display_name, center, 0.157 if tall else 0.33, width, 84)
	_word("“%s”" % _stop.line, center, 0.715 if tall else 0.51, width, 31)
	var rules := "Lv. %d    •    %d stocks    •    %d min    •    Hazards on" % [
			_stop.level, _stop.stocks, _stop.minutes]
	_word(rules, center, 0.805 if tall else 0.68, width, 25, Look.AMBER, true)
	if _story:
		_word("Fenway Bark hosts the first World Animal Fight.", center, 0.9 if tall else 0.85, width, 22)
		_word("Beat rivals to bring them along!", center, 0.95 if tall else 0.93, width, 22)


## Centre a line on the poster, shrinking long names to fit the allotted width.
func _word(words: String, x: float, y: float, width: float, points: int, color := Look.CREAM, ribbon := false) -> void:
	var font := Look.FONT
	var base := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x
	var scale_by := minf(size.x * width / base, size.y / (770.0 if size.y > size.x else 410.0))
	var pixels := maxi(1, floori(points * scale_by))
	var span := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels).x
	var origin := size * Vector2(x, y)
	var pos := Vector2(-span * 0.5, (font.get_ascent(pixels) - font.get_descent(pixels)) * 0.5)
	var lean := Look.LEAN if points >= 38 else 0.0
	draw_set_transform_matrix(Transform2D(Vector2.RIGHT, Vector2(-lean, 1), origin))
	if ribbon:
		var rect := Rect2(-span * 0.5 - pixels, -pixels * 0.85, span + pixels * 2, pixels * 1.7)
		draw_style_box(Look.slanted(Color(Look.INK, 0.85), 6), rect)
	draw_string_outline(font, pos, words, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels, maxi(5, pixels / 6), Look.INK)
	draw_string(font, pos, words, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels, color)
	draw_set_transform_matrix(Transform2D.IDENTITY)


## A gold cup with a paw print, drawn in a local 120-unit square.
func _trophy() -> void:
	var unit := minf(size.y * 0.004, size.x * 0.002)
	draw_set_transform(size * Vector2(0.5, 0.5), 0, Vector2.ONE * unit)
	var gold := Look.AMBER
	var shadow := Color("bd5b15")
	for side in [-1, 1]:
		var ear := Vector2(35 * side, -17)
		draw_arc(ear, 22, 0, TAU, 40, Look.INK, 14, true)
		draw_arc(ear, 22, 0, TAU, 40, gold, 7, true)
	draw_style_box(Look.box(Look.INK, 5), Rect2(-12, 5, 24, 46))
	draw_rect(Rect2(-7, 8, 14, 39), shadow)
	for i in 2:
		var inset := i * 5
		var bowl := Look.box(Look.INK if i == 0 else gold, 36 - inset)
		bowl.corner_radius_top_left = 4
		bowl.corner_radius_top_right = 4
		draw_style_box(bowl, Rect2(-40, -49, 80, 76).grow(-inset))
		draw_style_box(Look.box(Look.INK if i == 0 else gold, 5), Rect2(-32, 39, 64, 21).grow(-inset))
	draw_line(Vector2(-31, -38), Vector2(31, -38), Look.CREAM, 4, true)
	draw_circle(Vector2(0, -4), 10, Look.INK, true, -1, true)
	for x in [-16, -6, 6, 16]:
		draw_circle(Vector2(x, -25 + absf(x) * 0.6), 4.7, Look.INK, true, -1, true)
	draw_set_transform(Vector2.ZERO)
