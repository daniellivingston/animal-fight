class_name FighterData
extends Resource
## Everything that makes one character: name, look, stats and moves. Add a
## character by making a new FighterData (see fighters/roster/).

## The animal's common name in full, or the name of a guest.
@export var display_name := ""
## The animal in one word.
@export var species := ""
## One line describing how the character plays, shown in menus.
@export_multiline var description := ""
## For the field guide: its scientific name, where it lives (empty for guests),
## and something true about it.
@export var latin_name := ""
@export var home := ""
@export_multiline var wild_note := ""
@export var color := Color.WHITE
## What the results screen says when it has won.
@export var win_line := ""
## What it sees when it's dizzy, and drops when it's knocked out: a tile of [constant EffectSprites.TILES].
@export var trinket := &""
## The move it shows off with in the field guide, when it's opened and when it's
## tapped. Without one it does its flourish, and only when it's tapped.
@export var show_off_move := &""
## A close-up of the head, for lists.
@export var head: Texture2D
## The whole animal, looking right, for the select and results screens.
@export var hero: Texture2D
## Whether [member hero] may be mirrored to look left (not with numbers in it).
@export var hero_mirrors := true
## Visual scene instanced under the fighter's Model node. Its root must be a [FighterModel].
@export var model_scene: PackedScene
@export var stats: FighterStats
@export var moveset: Moveset
## Optional CPU flavour: personality and move preferences. CPUs play without one.
@export var cpu_profile: CpuProfile


## The first sentence of [member description]: which animal it is exactly.
func kind() -> String:
	return description.get_slice(". ", 0)


## How it plays: [member description] without its first sentence.
func style() -> String:
	return description.trim_prefix(kind() + ". ")


## Whether it's a guest with a name of its own, and not just called what it is.
func is_guest() -> bool:
	return display_name.to_lower() != kind().to_lower()
