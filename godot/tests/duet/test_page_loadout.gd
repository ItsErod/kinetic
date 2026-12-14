extends SceneTree
## Headless self test for scripts/tablet/page_loadout.gd. Uses user://duet_test_loadout.json, removed at the end.
## Run: godot --headless --path godot -s res://tests/duet/test_page_loadout.gd (exits 0 on pass).

const PageLoadout = preload("res://scripts/tablet/page_loadout.gd")
const ProfileStore = preload("res://scripts/save/profile_store.gd")
const TEST_PATH := "user://duet_test_loadout.json"

var failures := 0


func check(cond: bool, what: String) -> void:
	if not cond:
		failures += 1
		print("FAIL: " + what)


func _cleanup() -> void:
	for p in [TEST_PATH, TEST_PATH + ".bad", TEST_PATH + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	_cleanup()
	# Standalone, no profile_store anywhere.
	var lone: PageLoadout = PageLoadout.new()
	root.add_child(lone)
	check(lone.is_in_group("tablet_pages"), "joins group tablet_pages")
	check(lone.get_ids() == ["carbine", "sidearm", "combat_knife", "frag"], "defaults, got %s" % str(lone.get_ids()))
	check(not lone.save_loadout(), "save without a store reports false")
	check(lone.handle_action("right"), "right is handled")
	check(lone.get_item("primary") == "smg", "right cycles primary")
	lone.handle_action("left")
	lone.handle_action("left")
	check(lone.get_item("primary") == "shotgun", "left wraps around")
	check(not lone.handle_action("jump"), "unknown action not handled")
	check(not lone.set_item("primary", "revolver"), "wrong slot id refused")
	check(not lone.set_item("melee", "knife"), "unknown slot refused")
	lone.handle_action("up")
	check(lone.focused_slot == 3 and PageLoadout.SLOTS[3] == "tactical", "up wraps to tactical")
	lone.queue_free()

	# With a profile_store.
	var store: ProfileStore = ProfileStore.new()
	store.path = TEST_PATH
	store.load_on_ready = false
	root.add_child(store)
	store.set_loadout_ids(["smoke", "dmr", "bogus"])
	var page: PageLoadout = PageLoadout.new()
	root.add_child(page)
	check(page.get_ids() == ["dmr", "sidearm", "combat_knife", "smoke"], "ids placed by slot with fallback, got %s" % str(page.get_ids()))
	var changed: Array = []
	page.loadout_changed.connect(func(s: String, id: String) -> void: changed.append([s, id]))
	page.focus_slot(1)
	page.handle_action("right")
	check(changed == [["sidearm", "machine_pistol"]], "loadout_changed emitted, got %s" % str(changed))
	check(store.get_loadout_ids() == ["dmr", "machine_pistol", "combat_knife", "smoke"], "store updated, got %s" % str(store.get_loadout_ids()))
	check(FileAccess.file_exists(TEST_PATH), "autosave wrote the profile file")

	var reloaded: ProfileStore = ProfileStore.new()
	reloaded.path = TEST_PATH
	reloaded.load_on_ready = false
	reloaded.load_profile()
	check(reloaded.get_loadout_ids() == ["dmr", "machine_pistol", "combat_knife", "smoke"], "saved loadout reloads")
	reloaded.free()

	check(PageLoadout.slot_of("flash") == "tactical", "slot_of")
	check(PageLoadout.SLOTS == ["primary", "sidearm", "blade", "tactical"], "four slots in Ethan's order")
	var old := PageLoadout.new()
	old.apply_ids(["carbine", "sidearm", "frag"])
	check(old.get_ids() == ["carbine", "sidearm", "combat_knife", "frag"], "old three id loadout loads, got %s" % str(old.get_ids()))
	check(old.set_item("blade", "tactical_axe"), "blade slot takes blades")
	old.free()
	check(PageLoadout.display_name("dmr") == "LANCE DMR", "display_name")
	check(PageLoadout.display_name("zzz") == "ZZZ", "display_name fallback")

	page.queue_free()
	store.queue_free()
	_cleanup()
	if failures == 0:
		print("TEST OK test_page_loadout")
	quit(0 if failures == 0 else 1)
