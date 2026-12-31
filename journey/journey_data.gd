class_name JourneyData
extends Resource

@export var starters: Array[FighterData]
@export var fights: Array[JourneyFight]


func stop_for(animal: FighterData) -> JourneyFight:
	for stop in fights:
		if stop.rival == animal:
			return stop
	return null
