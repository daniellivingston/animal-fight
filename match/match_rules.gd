class_name MatchRules
extends RefCounted
## How a fight ends: after a number of falls, after some minutes, or never
## (training). [FightSimulation] applies them.

const MAX_STOCKS := 9
const MAX_MINUTES := 9
## Tournament rules in Ultimate: three stocks, seven minutes.
const DEFAULT_STOCKS := 3
const DEFAULT_MINUTES := 7

## Lives per fighter, or 0 for as many as it takes.
var stocks := DEFAULT_STOCKS
## Length of the fight, or 0 for no clock.
var minutes := DEFAULT_MINUTES


func _init(p_stocks: int = DEFAULT_STOCKS, p_minutes: int = DEFAULT_MINUTES) -> void:
	stocks = clampi(p_stocks, 0, MAX_STOCKS)
	minutes = clampi(p_minutes, 0, MAX_MINUTES)


## Training: no stocks, no clock, no end.
static func endless() -> MatchRules:
	return MatchRules.new(0, 0)


func is_endless() -> bool:
	return stocks == 0 and minutes == 0


## Length of the fight in frames, 0 without a clock.
func frames() -> int:
	return minutes * 60 * Units.FRAMES_PER_SECOND


## "3 stocks · 7 minutes", for menus.
func summary() -> String:
	if is_endless():
		return "Training"
	var parts: PackedStringArray = []
	parts.append("%d stock%s" % [stocks, "" if stocks == 1 else "s"] if stocks > 0 else "Fewest falls")
	parts.append("%d minute%s" % [minutes, "" if minutes == 1 else "s"] if minutes > 0 else "no clock")
	return " · ".join(parts)


## Both numbers in one byte, for the network.
func to_byte() -> int:
	return stocks | minutes << 4


static func from_byte(value: int) -> MatchRules:
	return MatchRules.new(value & 0xf, value >> 4 & 0xf)
