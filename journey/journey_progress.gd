class_name JourneyProgress
extends RefCounted

const DATA: JourneyData = preload("res://journey/journey.tres")

var wins := PackedStringArray()
var last := DATA.starters[0]
var visited := false


## Stable roster filenames survive changes to display names.
static func _id(animal: FighterData) -> String:
	return animal.resource_path.get_file().get_basename()


func is_unlocked(animal: FighterData) -> bool:
	return animal in DATA.starters or _id(animal) in wins


## Only the next stop can add a win. Replays never pay twice.
func recruit(stop: JourneyFight) -> bool:
	if DATA.fights.find(stop) != wins.size():
		return false
	wins.append(_id(stop.rival))
	return true


func save(config: ConfigFile) -> void:
	config.set_value("journey", "wins", wins)
	config.set_value("journey", "last", _id(last))
	config.set_value("journey", "visited", visited)


func load_from(config: ConfigFile, roster: Array[FighterData]) -> void:
	wins = PackedStringArray()
	last = DATA.starters[0]
	var saved: Variant = config.get_value("journey", "wins", [])
	if saved is PackedStringArray or saved is Array:
		for stop in DATA.fights:
			if _id(stop.rival) not in saved:
				break
			recruit(stop)
	var id: Variant = config.get_value("journey", "last", "")
	for animal in roster:
		if id is String and _id(animal) == id and is_unlocked(animal):
			last = animal
	visited = is_same(config.get_value("journey", "visited", false), true)
