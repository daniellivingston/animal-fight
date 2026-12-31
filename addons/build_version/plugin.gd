@tool
extends EditorPlugin

var _exporter := VersionExporter.new()


func _enter_tree() -> void:
	add_export_plugin(_exporter)


func _exit_tree() -> void:
	remove_export_plugin(_exporter)


class VersionExporter extends EditorExportPlugin:
	func _get_name() -> String:
		return "BuildVersion"


	func _export_begin(_features: PackedStringArray, _is_debug: bool, _path: String, _flags: int) -> void:
		var version := BuildVersion.from_git()
		if version.is_empty():
			push_warning("Could not read the Git revision for this export.")
			return
		add_file(BuildVersion.PACKED_PATH, version.to_utf8_buffer(), false)
