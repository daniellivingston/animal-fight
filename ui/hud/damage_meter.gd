class_name DamageMeter
extends HBoxContainer
## A fighter's damage percent, Smash style: the number reddens as it climbs and
## shakes when hit. Poison turns it green. With it, the fighter's head and name, the
## lives it has left (or how often it fell), and what's left of a limited supply (coffee).

## Percent at which the number is fully red.
const RED_PERCENT := 150.0
const SHAKE_FRAMES := 12
const POISONED := Color(0.62, 0.95, 0.25)
const _HEAD := 84.0

var fighter: Fighter

var _simulation: FightSimulation
var _index := 0
var _tag := ""
var _head: TilePicture
var _name_label: Label
var _tag_label: Label
var _percent_label: Label
var _score_label: Label
var _stocks := StockRow.new()
var _supply := SupplyPips.new()
var _shake := 0


func setup(simulation: FightSimulation, index: int) -> void:
	_simulation = simulation
	_index = index
	fighter = simulation.fighters[index]
	fighter.hit_taken.connect(_on_hit_taken)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override(&"separation", 8)

	_head = TilePicture.new(fighter.data.head, fighter.data.color, _HEAD * 0.5)
	_head.custom_minimum_size = Vector2(_HEAD, _HEAD)
	_head.size_flags_vertical = Control.SIZE_SHRINK_END
	add_child(_head)
	var ring := Control.new()
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring.draw.connect(func() -> void:
		ring.draw_arc(ring.size * 0.5, _HEAD * 0.5, 0.0, TAU, 48, Look.INK, 9.0, true)
		ring.draw_arc(ring.size * 0.5, _HEAD * 0.5, 0.0, TAU, 48, Look.PLAYERS[_index % 2], 5.0, true))
	_head.add_child(Look.fill(ring))
	# The ring has its own look, not the picture's round corners.
	ring.use_parent_material = false

	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", -6)
	column.alignment = BoxContainer.ALIGNMENT_END
	column.custom_minimum_size.x = 142.0
	add_child(column)
	_percent_label = Look.title("0%", 60, Look.CREAM, 16)
	_name_label = Look.title(fighter.data.display_name, 21, Look.CREAM, 9)
	_tag_label = Look.title("", 18, Look.CREAM, 8)
	_score_label = Look.title("", 18, Look.CREAM, 8)
	_stocks.head = fighter.data.head
	_stocks.ground = fighter.data.color.lightened(0.25)
	_supply.visible = MoveBook.of(fighter.moveset).supplied != null
	# Who plays it stands beside the lives, or beside the score in training.
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 8)
	for control: Control in [_tag_label, _stocks, _score_label]:
		row.add_child(control)
	for control: Control in [_percent_label, _supply, _name_label, row]:
		column.add_child(control)
	_stocks.visible = false


## What the player is called: "P1", "CPU 3".
func tag() -> String:
	return _tag if not _tag.is_empty() else "P%d" % (_index + 1)


## Shows [param text] (e.g. "CPU 3") under the name, or the player's number when it's empty.
func set_tag(text: String, color: Color) -> void:
	_tag = text
	_tag_label.text = tag()
	_tag_label.add_theme_color_override(&"font_color", color)


func _process(_delta: float) -> void:
	if not is_instance_valid(fighter):
		return
	var knocked_out := fighter.state is KOState
	_percent_label.text = "Out" if fighter.out and knocked_out else "—" if knocked_out else "%d%%" % floori(fighter.percent)
	var t := clampf(fighter.percent / RED_PERCENT, 0.0, 1.0)
	var color := Look.CREAM.lerp(Color(1.0, 0.75, 0.2), minf(t * 2.0, 1.0)).lerp(Color(0.95, 0.14, 0.08), maxf(t * 2.0 - 1.0, 0.0))
	_percent_label.add_theme_color_override(&"font_color", POISONED if fighter.poison > 0 else color)
	if _supply.visible:
		var supply := MoveBook.of(fighter.moveset).supplied.move.supply
		var left := clampi(supply - fighter.supply_used, 0, supply)
		_supply.show_supply(left, supply)
	_stocks.show_stocks(_simulation.stocks_left(_index))
	_score_label.visible = not _stocks.visible
	if _score_label.visible:
		_score_label.text = "KOs %d · Falls %d" % [fighter.kos, fighter.falls]
	_head.lit = not knocked_out
	if _shake > 0:
		_shake -= 1
		_percent_label.position.x = randf_range(-5.0, 5.0) * _shake / SHAKE_FRAMES
	else:
		_percent_label.position.x = 0.0


func _on_hit_taken(info: HitInfo) -> void:
	if not info.shielded:
		_shake = SHAKE_FRAMES
