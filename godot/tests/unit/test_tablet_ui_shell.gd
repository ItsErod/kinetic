extends RefCounted
## Unit test for rerouted job c51: scripts/tablet/tablet_ui.gd (run by tests/run_tests.gd where it exists, and by
## tests/duet/test_duet_units.gd on godot-duet). Synchronous: every test builds its own shell in the scene root.

const TabletUI = preload("res://scripts/tablet/tablet_ui.gd")


func _make(ui_mode: String = "main") -> Control:
	var tree := Engine.get_main_loop() as SceneTree
	var ui: Control = TabletUI.new()
	tree.root.add_child(ui)
	ui.set("mode", ui_mode)
	ui.call("register_page", "loadout", "res://scripts/tablet/page_loadout.gd")
	ui.call("register_page", "stats", "res://scripts/tablet/page_stats.gd")
	ui.call("register_page", "map", "res://scripts/tablet/page_map.gd")
	ui.call("register_page", "status", "res://scripts/tablet/page_status.gd")
	ui.call("register_page", "ghost", "res://scripts/tablet/page_does_not_exist.gd")
	return ui


func _done(ui: Control) -> void:
	ui.get_parent().remove_child(ui)
	ui.free()


func test_push_pop() -> bool:
	var ui := _make()
	ui.call("reset_to", "status")
	ui.call("push_page", "stats")
	var ok: bool = ui.call("stack_depth") == 2 and ui.call("current_page_id") == "stats"
	ok = ok and (ui.call("breadcrumb_text") as String) == "STATUS > STATS"
	ok = ok and ui.call("pop_page") and ui.call("current_page_id") == "status"
	ok = ok and not ui.call("pop_page") and ui.call("stack_depth") == 1
	_done(ui)
	return ok


func test_replace_and_reset() -> bool:
	var ui := _make()
	ui.call("reset_to", "status")
	ui.call("push_page", "stats")
	ui.call("replace_page", "loadout")
	var ok: bool = ui.call("stack_depth") == 2 and ui.call("current_page_id") == "loadout"
	ui.call("reset_to", "map")
	ok = ok and ui.call("stack_depth") == 1 and ui.call("current_page_id") == "map"
	var content: Control = ui.get("content")
	ok = ok and content.get_child_count() == 1
	_done(ui)
	return ok


func test_unknown_id_fallback() -> bool:
	var ui := _make()
	ui.call("register_page", "known_page", "res://tests/tablet_page_fixture.gd")
	ui.call("push_page", "ghost")
	var ok: bool = ui.call("is_placeholder", "ghost")
	ok = ok and ui.call("current_page_id") == "ghost"
	var missing: Control = ui.call("current_page")
	ok = ok and missing != null and missing.is_inside_tree()
	ok = ok and ui.call("page_for", "ghost") == missing
	ui.call("push_page", "never_registered")
	ok = ok and ui.call("is_placeholder", "never_registered")
	var p: Control = ui.call("current_page")
	ok = ok and p != null and p.is_inside_tree()
	ok = ok and ui.call("current_page_id") == "never_registered"
	ok = ok and ui.call("page_for", "never_registered") == p
	# Only the built in fallback owns this exact title format. Optional pages can
	# update their title when shown, so check their shell identity and cache above.
	if p is TabletUI.FallbackPage:
		ok = ok and str(p.get("page_title")) == "NEVER REGISTERED"
	ui.call("pop_page")
	ok = ok and ui.call("current_page") == missing and missing.is_inside_tree()
	ui.call("push_page", "never_registered")
	ok = ok and ui.call("current_page") == p and p.is_inside_tree()
	# Use a fixture so this assertion does not depend on an optional game page.
	ok = ok and not ui.call("is_placeholder", "known_page")
	var known: Control = ui.call("page_for", "known_page")
	ok = ok and known != null and known.get_script() == load("res://tests/tablet_page_fixture.gd")
	ui.call("push_page", "known_page")
	ok = ok and ui.call("current_page") == known and known.is_inside_tree()
	ok = ok and ui.call("page_for", "known_page") == known
	if not ok:
		print("test_unknown_id_fallback: missing and unknown pages must be cached placeholders; registered pages must load")
	_done(ui)
	return ok


func test_ingame_tabs() -> bool:
	var ui := _make("ingame")
	var tabs: HBoxContainer = ui.get("tab_bar")
	var ok: bool = tabs.visible
	ui.call("select_tab", 0)
	ok = ok and ui.call("current_page_id") == "map" and ui.call("current_tab") == 0
	ui.call("next_tab")
	ok = ok and ui.call("current_page_id") == "objectives"
	ui.call("push_page", "stats")
	ui.call("next_tab")
	ok = ok and ui.call("current_page_id") == "scoreboard" and ui.call("stack_depth") == 1
	ui.call("prev_tab")
	ui.call("prev_tab")
	ui.call("prev_tab")
	ok = ok and ui.call("current_page_id") == "logs"
	ui.call("open_menu")
	ok = ok and ui.call("current_page_id") == "main_menu" and ui.call("stack_depth") == 2
	_done(ui)
	return ok


func test_back_at_root() -> bool:
	var ui := _make()
	ui.call("reset_to", "status")
	var closes := [0]
	ui.connect("close_requested", func() -> void: closes[0] += 1)
	ui.call("handle", "back")
	var ok: bool = ui.call("stack_depth") == 1 and closes[0] == 0
	ui.set("mode", "ingame")
	ui.call("handle", "back")
	ok = ok and ui.call("stack_depth") == 1 and closes[0] == 1
	ui.call("push_page", "stats")
	ui.call("handle", "back")
	ok = ok and ui.call("stack_depth") == 1 and closes[0] == 1
	_done(ui)
	return ok


func test_legacy_wrapper() -> bool:
	var ui := _make()
	ui.call("register_page", "loadout", "res://tests/tablet_page_fixture.gd")
	ui.call("reset_to", "loadout")
	var page: Control = ui.call("current_page")
	var holder := page.get_parent() as Control
	var ok: bool = ui.call("is_legacy_wrapped", "loadout")
	ok = ok and holder != null and holder.get_parent() == ui.get("content")
	ok = ok and holder.scale == Vector2.ONE * TabletUI.LEGACY_SCALE
	ok = ok and page.size == TabletUI.LEGACY_SIZE
	ui.call("push_page", "status")
	ui.call("pop_page")
	ok = ok and ui.call("current_page") == page and page.get_parent() == holder
	ok = ok and holder.get_parent() == ui.get("content")
	_done(ui)
	return ok


func test_viewport_page_skips_legacy_wrapper() -> bool:
	var ui := _make()
	ui.call("register_page", "loadout", "res://tests/tablet_page_fixture.gd")
	var page: Control = ui.call("page_for", "loadout")
	page.set("fills_viewport", true)
	ui.call("reset_to", "loadout")
	var ok: bool = not ui.call("is_legacy_wrapped", "loadout")
	ok = ok and page.get_parent() == ui.get("content") and page.scale == Vector2.ONE
	_done(ui)
	return ok


func test_cached_pages_are_released_with_shell() -> bool:
	var ui := _make()
	for id in ["status", "loadout", "unshown"]:
		ui.call("register_page", id, "res://tests/tablet_page_fixture.gd")
	ui.call("reset_to", "status")
	var visible_page: Control = ui.call("current_page")
	ui.call("push_page", "loadout")
	var legacy_page: Control = ui.call("current_page")
	var holder := legacy_page.get_parent() as Control
	ui.call("pop_page")
	var unshown: Control = ui.call("page_for", "unshown")
	var ok: bool = holder.get_parent() == null and unshown.get_parent() == null
	_done(ui)
	# Both active children and detached cache roots must be freed with the shell.
	ok = ok and not is_instance_valid(visible_page)
	ok = ok and not is_instance_valid(holder) and not is_instance_valid(legacy_page)
	ok = ok and not is_instance_valid(unshown)
	return ok


func test_cached_pages_are_released_before_ready() -> bool:
	var ui: Control = TabletUI.new()
	ui.call("register_page", "unshown", "res://tests/tablet_page_fixture.gd")
	var page: Control = ui.call("page_for", "unshown")
	ui.free()
	var ok := not is_instance_valid(page)
	if is_instance_valid(page) and not page.is_queued_for_deletion():
		page.free()
	return ok


func test_action_reemit_and_inputs() -> bool:
	var ui := _make()
	var got := []
	ui.connect("action_requested", func(a: String, args: Dictionary) -> void: got.append([a, args]))
	var page: Control = ui.call("page_for", "status")
	page.add_user_signal("probe")
	ui.call("_on_page_action", "play", {"x": 1})
	var ok: bool = got.size() == 1 and got[0][0] == "play"
	ok = ok and InputMap.has_action("tablet_prev") and InputMap.has_action("tablet_next")
	var pads := 0
	for e in InputMap.action_get_events("tablet"):
		if e is InputEventJoypadButton:
			pads += 1
	ok = ok and pads >= 2
	ok = ok and (ui.call("hint_text") as String).contains("SELECT")
	_done(ui)
	return ok


func test_in_device_viewport() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var dev: Node3D = (load("res://scripts/tablet/tablet_device.gd") as Script).new()
	tree.root.add_child(dev)
	var ui: Control = TabletUI.new()
	(dev.get("ui_root") as Control).add_child(ui)
	ui.call("register_page", "main_menu", "res://scripts/tablet/page_main_menu.gd")
	ui.call("reset_to", "main_menu")
	var viewport: SubViewport = dev.get("viewport")
	var menu: Control = ui.call("current_page")
	var ok: bool = ui.call("current_page_id") == "main_menu" and ui.get_viewport() == viewport
	ok = ok and menu.is_inside_tree()
	ui.call("register_page", "loadout", "res://tests/tablet_page_fixture.gd")
	ui.call("push_page", "loadout")
	var legacy: Control = ui.call("current_page")
	var holder := legacy.get_parent() as Control
	ui.call("pop_page")
	ui.call("register_page", "unshown", "res://tests/tablet_page_fixture.gd")
	var unshown: Control = ui.call("page_for", "unshown")
	ok = ok and holder.get_parent() == null and unshown.get_parent() == null
	# Destroy the device in the tree, including its viewport and detached page cache.
	dev.free()
	ok = ok and not is_instance_valid(viewport) and not is_instance_valid(ui)
	ok = ok and not is_instance_valid(menu) and not is_instance_valid(legacy)
	ok = ok and not is_instance_valid(holder) and not is_instance_valid(unshown)
	if not ok:
		print("test_in_device_viewport: device teardown must release the viewport, shell and cached pages")
	return ok
