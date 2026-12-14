extends Node
## KINETIC player profile: name, team preference, loadout ids and a settings snapshot, saved as JSON with a
## schema version. Older files are migrated forward on load; unreadable files are kept as <path>.bad.
## Wiring: autoload named ProfileStore (or a child of main). It joins group "profile_store".
## Other scripts find it with get_tree().get_first_node_in_group("profile_store").
## Extra sections (for example "stats" from stats_tracker.gd) go through get_section() and set_section().

signal profile_loaded(profile: Dictionary)
signal profile_saved(path: String)
signal profile_changed(key: String)

## Version 1: {version, name, team, loadout (single id), settings}.
## Version 2: {schema_version, name, team_preference, loadout_ids, settings, sections}.
const SCHEMA_VERSION := 2
const DEFAULT_PATH := "user://profile.json"
const MAX_NAME_LENGTH := 24
const DEFAULT_NAME := "Runner"
const DEFAULT_LOADOUT: Array[String] = ["carbine"]
const VALID_TEAM_PREFS: Array[String] = ["", "red", "blue"]

@export var path := DEFAULT_PATH
## Load the file when the node enters the tree.
@export var load_on_ready := true
## Save after every change made through the setters.
@export var autosave := false

var profile: Dictionary = {}
## Version found in the file at the last load (0 when there was no file).
var loaded_version := 0


func _init() -> void:
	add_to_group("profile_store")
	profile = defaults()


func _ready() -> void:
	if load_on_ready:
		load_profile()


static func defaults() -> Dictionary:
	return {
		"schema_version": SCHEMA_VERSION,
		"name": DEFAULT_NAME,
		"team_preference": "",
		"loadout_ids": DEFAULT_LOADOUT.duplicate(),
		"settings": {},
		"sections": {},
	}


## Reads the profile file. A missing file gives defaults and returns true; a broken file is renamed to
## <path>.bad, defaults are used and it returns false.
func load_profile() -> bool:
	loaded_version = 0
	if not FileAccess.file_exists(path):
		profile = defaults()
		profile_loaded.emit(profile)
		return true
	var text := FileAccess.get_file_as_string(path)
	var json := JSON.new()
	var parsed: Variant = json.data if json.parse(text) == OK else null
	if not (parsed is Dictionary):
		push_warning("ProfileStore: unreadable profile at %s, keeping a copy as .bad and using defaults" % path)
		_quarantine()
		profile = defaults()
		profile_loaded.emit(profile)
		return false
	var data: Dictionary = parsed
	loaded_version = _version_of(data)
	if loaded_version > SCHEMA_VERSION:
		push_warning("ProfileStore: profile schema %d is newer than %d, loading known fields only" % [loaded_version, SCHEMA_VERSION])
	profile = sanitize(migrate(data))
	profile_loaded.emit(profile)
	return true


## Writes the profile as JSON through a temp file, then swaps it in.
func save_profile() -> bool:
	profile["schema_version"] = SCHEMA_VERSION
	var dir := ProjectSettings.globalize_path(path.get_base_dir())
	if not DirAccess.dir_exists_absolute(dir):
		DirAccess.make_dir_recursive_absolute(dir)
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_warning("ProfileStore: cannot write %s (%s)" % [tmp, error_string(FileAccess.get_open_error())])
		return false
	f.store_string(JSON.stringify(profile, "\t"))
	f.close()
	var abs_tmp := ProjectSettings.globalize_path(tmp)
	var abs_path := ProjectSettings.globalize_path(path)
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(abs_path)
	var err := DirAccess.rename_absolute(abs_tmp, abs_path)
	if err != OK:
		push_warning("ProfileStore: cannot move %s into place (%s)" % [tmp, error_string(err)])
		return false
	profile_saved.emit(path)
	return true


## Brings any older profile dictionary up to SCHEMA_VERSION, one version at a time.
static func migrate(data: Dictionary) -> Dictionary:
	var out := data.duplicate(true)
	var v := _version_of(out)
	if v < 1:
		v = 1
	while v < SCHEMA_VERSION:
		match v:
			1:
				out = _migrate_1_to_2(out)
		v += 1
	out["schema_version"] = maxi(v, SCHEMA_VERSION)
	out.erase("version")
	return out


## Fixes types and bad values so the rest of the game can trust the profile.
static func sanitize(data: Dictionary) -> Dictionary:
	var out := defaults()
	out["name"] = clean_name(_to_text(data.get("name", DEFAULT_NAME)))
	var team := str(data.get("team_preference", ""))
	out["team_preference"] = team if team in VALID_TEAM_PREFS else ""
	var ids: Array[String] = []
	var raw_ids: Variant = data.get("loadout_ids", [])
	if raw_ids is Array:
		for id in raw_ids:
			var s := _to_text(id).strip_edges()
			if s != "" and not ids.has(s):
				ids.append(s)
	out["loadout_ids"] = ids if not ids.is_empty() else DEFAULT_LOADOUT.duplicate()
	var settings: Variant = data.get("settings", {})
	out["settings"] = (settings as Dictionary).duplicate(true) if settings is Dictionary else {}
	var sections: Variant = data.get("sections", {})
	out["sections"] = (sections as Dictionary).duplicate(true) if sections is Dictionary else {}
	return out


## JSON turns every number into a float, so whole numbers are written back without ".0".
static func _to_text(v: Variant) -> String:
	if v is float and is_equal_approx(v, roundf(v)) and absf(v) < 1e15:
		return str(int(v))
	return str(v)


static func clean_name(raw: String) -> String:
	var s := raw.strip_edges().replace("\n", " ").replace("\t", " ")
	if s.length() > MAX_NAME_LENGTH:
		s = s.substr(0, MAX_NAME_LENGTH).strip_edges()
	return s if s != "" else DEFAULT_NAME


func get_player_name() -> String:
	return profile.get("name", DEFAULT_NAME)


func set_player_name(value: String) -> void:
	_set_field("name", clean_name(value))


func get_team_preference() -> String:
	return profile.get("team_preference", "")


## "" means no preference (auto-balance picks), otherwise "red" or "blue". Invalid values are ignored.
func set_team_preference(team: String) -> void:
	if team in VALID_TEAM_PREFS:
		_set_field("team_preference", team)


func get_loadout_ids() -> Array[String]:
	var out: Array[String] = []
	for id in profile.get("loadout_ids", []):
		out.append(str(id))
	return out


func set_loadout_ids(ids: Array) -> void:
	var tmp := sanitize({"loadout_ids": ids})
	_set_field("loadout_ids", tmp["loadout_ids"])


func get_settings_snapshot() -> Dictionary:
	return (profile.get("settings", {}) as Dictionary).duplicate(true)


## Stores a copy of the current settings. Values must be JSON friendly (numbers, strings, bools, arrays, dicts).
func snapshot_settings(settings: Dictionary) -> void:
	_set_field("settings", settings.duplicate(true))


func get_section(key: String) -> Dictionary:
	var sections: Dictionary = profile.get("sections", {})
	var s: Variant = sections.get(key, {})
	return (s as Dictionary).duplicate(true) if s is Dictionary else {}


func set_section(key: String, value: Dictionary) -> void:
	var sections: Dictionary = profile.get("sections", {})
	sections[key] = value.duplicate(true)
	profile["sections"] = sections
	profile_changed.emit("sections/" + key)
	if autosave:
		save_profile()


func reset_to_defaults() -> void:
	profile = defaults()
	profile_changed.emit("")
	if autosave:
		save_profile()


func _set_field(key: String, value: Variant) -> bool:
	if not profile.has(key):
		return false
	if profile[key] == value:
		return true
	profile[key] = value
	profile_changed.emit(key)
	if autosave:
		save_profile()
	return true


func _quarantine() -> void:
	var abs_path := ProjectSettings.globalize_path(path)
	var bad := abs_path + ".bad"
	if FileAccess.file_exists(path + ".bad"):
		DirAccess.remove_absolute(bad)
	DirAccess.rename_absolute(abs_path, bad)


static func _version_of(data: Dictionary) -> int:
	var v: Variant = data.get("schema_version", data.get("version", 0))
	if v is float or v is int:
		return int(v)
	if v is String and (v as String).is_valid_int():
		return (v as String).to_int()
	return 0


static func _migrate_1_to_2(d: Dictionary) -> Dictionary:
	var out := d.duplicate(true)
	if out.has("team") and not out.has("team_preference"):
		out["team_preference"] = out["team"]
	out.erase("team")
	if out.has("loadout") and not out.has("loadout_ids"):
		var l: Variant = out["loadout"]
		out["loadout_ids"] = l if l is Array else [l]
	out.erase("loadout")
	if not out.has("sections"):
		out["sections"] = {}
	return out
