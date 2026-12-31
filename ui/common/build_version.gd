@tool
class_name BuildVersion
extends RefCounted
## The source revision shown in the game's menus.

const PACKED_PATH := "res://build_version.txt"

static var _current := ""


## Reads the version baked into an export, or resolves it once in a source run.
static func current() -> String:
	if _current.is_empty():
		if FileAccess.file_exists(PACKED_PATH):
			_current = FileAccess.get_file_as_string(PACKED_PATH).strip_edges()
		elif OS.has_feature("editor"):
			_current = from_git()
		if _current.is_empty():
			_current = "Version unavailable"
	return _current


## Formats the checked-out commit's date and abbreviated SHA for a reproducible version.
static func from_git() -> String:
	var root := ProjectSettings.globalize_path("res://")
	var git_path := root.path_join(".git")
	# Linked worktrees have a .git file in place of the usual directory.
	if not DirAccess.dir_exists_absolute(git_path) and not FileAccess.file_exists(git_path):
		return ""
	var output: Array = []
	var args := PackedStringArray(["-C", root, "log", "-1", "--format=%cd-%h", "--date=format:%Y.%m.%d"])
	if OS.execute("git", args, output) != 0:
		return ""
	return String(output[0]).strip_edges()
