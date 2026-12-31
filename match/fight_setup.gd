class_name FightSetup
extends RefCounted
## Active offline round. Training shares its slots with the pause menu.

var slots: Array[PlayerSlot]
var stage_index: int
var hazards: bool
var rules: MatchRules
var training: bool
var stop: JourneyFight


func _init(players: Array[PlayerSlot], place: int, enabled: bool, by: MatchRules, train := false) -> void:
	slots = players
	if not train:
		slots[0].kind = PlayerSlot.Kind.HUMAN
	stage_index = place
	hazards = enabled
	rules = MatchRules.endless() if train else by
	training = train
