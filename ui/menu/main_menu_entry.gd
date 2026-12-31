class_name MainMenuEntry
extends RefCounted
## What one slice of the [MainMenu] shows.

## Where an animal stands: beside the middle of the slice ([member aside]), on
## [member foot], [member height] tall. In units of a screen that is 720 high.
class Place:
	var aside := 0.0
	var foot := 0.0
	var height := 0.0
	var mirrored := false

	func _init(p_aside: float, p_foot: float, p_height: float, p_mirrored: bool = false) -> void:
		aside = p_aside
		foot = p_foot
		height = p_height
		mirrored = p_mirrored

var title := ""
var color := Color.WHITE
## Name of the stage in the background, and which part of its picture (0 to 1) shows.
var stage := ""
var focus := 0.5
## Name of the animal in front, and of the one behind it (or "").
var front_fighter := ""
var front: Place
var back_fighter := ""
var back: Place
## Where the animals are, as a share of the screen's width, once the slice has taken
## it over. Below 0 they leave.
var opened_at := 0.2
## Size of the animals in a horizontal slice, where a wide pair has only the half beside the words.
var row_scale := 1.0


func _init(p_title: String, p_color: Color, p_stage: String, p_focus: float, p_opened_at: float) -> void:
	title = p_title
	color = p_color
	stage = p_stage
	focus = p_focus
	opened_at = p_opened_at


func with_front(fighter: String, place: Place) -> MainMenuEntry:
	front_fighter = fighter
	front = place
	return self


func with_row_scale(value: float) -> MainMenuEntry:
	row_scale = value
	return self


func with_back(fighter: String, place: Place) -> MainMenuEntry:
	back_fighter = fighter
	back = place
	return self
