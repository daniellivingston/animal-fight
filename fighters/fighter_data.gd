class_name FighterData
extends Resource
## Everything that makes one character: name, look, stats and moves. Add a
## character by making a new FighterData (see fighters/roster/).

@export var display_name := ""
## What animal it is, for menus.
@export var species := ""
## One line describing how the character plays, shown in menus.
@export_multiline var description := ""
@export var color := Color.WHITE
## Visual scene instanced under the fighter's Model node. Its root must be a [FighterModel].
@export var model_scene: PackedScene
@export var stats: FighterStats
@export var moveset: Moveset
## Optional CPU flavour: personality and move preferences. CPUs play without one.
@export var cpu_profile: CpuProfile


## How it's listed in menus: the names are puns, so the animal comes first.
func menu_name() -> String:
	return "%s · %s" % [species, display_name] if species and species != display_name else display_name
