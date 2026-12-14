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

	# Tablet page contract: fills the 1280 x 800 viewport, back goes to the host, mouse hover and click work.
	var holder := Control.new()
	holder.size = Vector2(1280, 800)
	root.add_child(holder)
	var big := PageLoadout.new()
	holder.add_child(big)
	await process_frame
	await process_frame
	check(big.fills_viewport, "fills_viewport is true")
	check(big.size.is_equal_approx(Vector2(1280, 800)), "page fills the tablet viewport, got " + str(big.size))
	check(not big.handle_action("back"), "back is left to the host")
	var inside := true
	for r in big._rows:
		var rr: Rect2 = r.get_global_rect()
		if rr.position.x < 0 or rr.end.x > 1280 or rr.end.y > 800 or rr.size.y < 50:
			inside = false
	check(inside, "slot rows sit inside the viewport at a readable size")
	big._rows[2].mouse_entered.emit()
	check(big.focused_slot == 2, "hovering a slot row selects it")
	check(big.item_row_count() == PageLoadout.CATALOG["blade"].size(), "item list shows the blade options")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	big._item_rows[1].gui_input.emit(click)
	check(big.get_item("blade") == "katana", "clicking an item picks it, got " + big.get_item("blade"))
	var tac: Array = PageLoadout.CATALOG["tactical"]
	var before := big._index_of("tactical", big.get_item("tactical"))
	big._rows[3].gui_input.emit(click)
	check(big.focused_slot == 3 and big.get_item("tactical") == str(tac[(before + 1) % tac.size()]["id"]),
		"clicking a slot row steps to the next item")
	holder.queue_free()

	page.queue_free()
	store.queue_free()
	_cleanup()
	if failures == 0:
		print("TEST OK test_page_loadout")
	quit(0 if failures == 0 else 1)
