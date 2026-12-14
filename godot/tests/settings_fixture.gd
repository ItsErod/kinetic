extends RefCounted
## Writable, isolated settings files for unit tests, including sandboxed runs.


static func create_path() -> String:
	var path := "res://tests/.settings_%d_%d.cfg" % [OS.get_process_id(), Time.get_ticks_usec()]
	var err := ConfigFile.new().save(path)
	if err != OK:
		push_error("Cannot create settings fixture %s: %s" % [path, error_string(err)])
		return ""
	return path


static func remove(path: String) -> void:
	if not path.is_empty() and FileAccess.file_exists(path):
		var err := DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
		if err != OK:
			push_error("Cannot remove settings fixture %s: %s" % [path, error_string(err)])
