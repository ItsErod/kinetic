extends SceneTree
## Headless self test for scripts/save/profile_store.gd. Uses user://duet_test_profile.json, removed at the end.
## Run: godot --headless --path godot -s res://tests/duet/test_profile_store.gd (exits 0 on pass).

const ProfileStore = preload("res://scripts/save/profile_store.gd")
const TEST_PATH := "user://duet_test_profile.json"

var failures := 0


func check(cond: bool, what: String) -> void:
	if not cond:
		failures += 1
		print("FAIL: " + what)


func _cleanup() -> void:
	for p in [TEST_PATH, TEST_PATH + ".bad", TEST_PATH + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


func _write(text: String) -> void:
	var f := FileAccess.open(TEST_PATH, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func _store() -> ProfileStore:
	var s: ProfileStore = ProfileStore.new()
	s.path = TEST_PATH
	s.load_on_ready = false
	root.add_child(s)
	return s


func _initialize() -> void:
	_cleanup()
	var s := _store()
	check(s.is_in_group("profile_store"), "joins group profile_store")
	check(s.load_profile(), "missing file loads defaults")
	check(s.get_player_name() == "Runner", "default name")
	check(s.get_loadout_ids() == ["carbine"], "default loadout")
	check(s.loaded_version == 0, "no file means version 0")

	var changed: Array = []
	s.profile_changed.connect(func(k: String) -> void: changed.append(k))
	s.set_player_name("   Neon_Ghost_With_A_Very_Long_Callsign   ")
	check(s.get_player_name().length() <= ProfileStore.MAX_NAME_LENGTH, "name clamped")
	check(not s.get_player_name().begins_with(" "), "name trimmed")
	s.set_player_name("")
	check(s.get_player_name() == "Runner", "empty name falls back to default")
	s.set_player_name("Vex")
	s.set_team_preference("blue")
	s.set_team_preference("green")
	check(s.get_team_preference() == "blue", "invalid team ignored")
	s.set_loadout_ids(["carbine", "carbine", " smg ", "", 7])
	check(s.get_loadout_ids() == ["carbine", "smg", "7"], "loadout ids cleaned, got %s" % str(s.get_loadout_ids()))
	s.snapshot_settings({"fov": 100, "sens": 0.0022, "psx": true})
	s.set_section("stats", {"kills": 3})
	check(changed.has("name") and changed.has("sections/stats"), "profile_changed emitted")
	var count_before := changed.size()
	s.set_player_name("Vex")
	check(changed.size() == count_before, "no signal when value is unchanged")

	check(s.save_profile(), "save succeeds")
	check(FileAccess.file_exists(TEST_PATH), "file written")
	check(not FileAccess.file_exists(TEST_PATH + ".tmp"), "temp file cleaned up")
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(TEST_PATH))
	check(int(raw["schema_version"]) == ProfileStore.SCHEMA_VERSION, "schema version written")

	var s2 := _store()
	check(s2.load_profile(), "reload succeeds")
	check(s2.get_player_name() == "Vex", "name round trips")
	check(s2.get_team_preference() == "blue", "team round trips")
	check(s2.get_loadout_ids() == ["carbine", "smg", "7"], "loadout round trips")
	check(s2.get_settings_snapshot().get("psx") == true, "settings round trip")
	check(int(s2.get_section("stats").get("kills", 0)) == 3, "section round trips")
	check(s2.loaded_version == ProfileStore.SCHEMA_VERSION, "loaded version recorded")

	# Version 1 file migrates forward.
	_write(JSON.stringify({"version": 1, "name": "Old", "team": "red", "loadout": "shotgun", "settings": {"fov": 90}}))
	check(s2.load_profile(), "v1 loads")
	check(s2.loaded_version == 1, "v1 detected")
	check(s2.get_player_name() == "Old" and s2.get_team_preference() == "red", "v1 name and team migrated")
	check(s2.get_loadout_ids() == ["shotgun"], "v1 single loadout becomes a list")
	check(not s2.profile.has("team") and not s2.profile.has("version"), "old keys removed")

	# Unversioned file is treated as version 1.
	_write(JSON.stringify({"name": "NoVer", "team": "blue"}))
	s2.load_profile()
	check(s2.get_team_preference() == "blue", "unversioned file migrated")

	# Bad values are sanitized.
	_write(JSON.stringify({"schema_version": 2, "name": 42, "team_preference": "purple", "loadout_ids": "nope", "settings": 5}))
	s2.load_profile()
	check(s2.get_player_name() == "42" and s2.get_team_preference() == "", "bad values sanitized")
	check(s2.get_loadout_ids() == ["carbine"] and s2.get_settings_snapshot().is_empty(), "bad types fall back")

	# Corrupt file is kept aside and defaults load.
	_write("{ this is not json")
	check(not s2.load_profile(), "corrupt file reports failure")
	check(FileAccess.file_exists(TEST_PATH + ".bad"), "corrupt file kept as .bad")
	check(s2.get_player_name() == "Runner", "defaults after corrupt file")

	# A future schema still loads known fields.
	_write(JSON.stringify({"schema_version": 99, "name": "Future"}))
	check(s2.load_profile() and s2.get_player_name() == "Future", "newer schema loads known fields")

	# Autosave writes on change.
	_cleanup()
	s2.autosave = true
	s2.set_player_name("Auto")
	check(FileAccess.file_exists(TEST_PATH), "autosave writes the file")
	s2.reset_to_defaults()
	check(s2.get_player_name() == "Runner", "reset to defaults")

	# A path in a folder that does not exist yet is created on save.
	var nested := "user://duet_test_dir/sub/profile.json"
	s2.path = nested
	check(s2.save_profile() and FileAccess.file_exists(nested), "save creates missing folders")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(nested))
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://duet_test_dir/sub"))
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://duet_test_dir"))
	s2.path = TEST_PATH

	_cleanup()
	if failures == 0:
		print("TEST OK profile_store")
		quit(0)
	else:
		print("TEST FAIL profile_store: %d" % failures)
		quit(1)
