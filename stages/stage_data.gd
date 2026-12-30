class_name StageData
extends Resource
## A stage in the stage list: its name and scene. The scene is loaded only when
## the stage is played.

@export var display_name := ""
@export_file("*.tscn") var scene_path := ""
## What the hazard is, for the menu ("" for stages without one).
@export var hazard_name := ""
## What it looks like, for menus: 1280 x 720.
@export var picture: Texture2D


func load_scene() -> PackedScene:
	return load(scene_path) as PackedScene
