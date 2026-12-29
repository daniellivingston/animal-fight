class_name StageData
extends Resource
## A stage in the stage list: its name and scene. The scene is loaded only when
## the stage is played.

@export var display_name := ""
@export_file("*.tscn") var scene_path := ""
## What the hazard is, for the menu ("" for stages without one).
@export var hazard_name := ""


func load_scene() -> PackedScene:
	return load(scene_path) as PackedScene
