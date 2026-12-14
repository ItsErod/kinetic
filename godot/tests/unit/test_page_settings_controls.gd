extends RefCounted
## Unit test for rerouted job s00_M5104: scripts/tablet/page_settings_controls.gd. Synchronous. Uses a test settings
## file through settings_store.path so the real settings are untouched.

const Page = preload("res://scripts/tablet/page_settings_controls.gd")
const Store = preload("res://scripts/tablet/settings_store.gd")
const Fixture = preload("res://tests/settings_fixture.gd")


func test_self_test() -> bool:
	return Page.self_test()


func test_changes_save_and_clamp() -> bool:
	var test_path := Fixture.create_path()
	if test_path.is_empty():
		return false
	var keep: String = Store.path
	Store.path = test_path
	var tree := Engine.get_main_loop() as SceneTree
	var page: Control = Page.new()
	tree.root.add_child(page)
	var seen: Array = []
	page.connect("setting_changed", func(k: String, v: Variant) -> void: seen.append([k, v]))
	var ok: bool = page.call("handle_action", "right") == true
	ok = ok and is_equal_approx(float(Store.get_value("mouse_sens_mult")), 1.05) and seen.size() == 1
	for i in 60:
		page.call("handle_action", "right")
	ok = ok and is_equal_approx(float(Store.get_value("mouse_sens_mult")), 3.0)
	page.call("handle_action", "down")
	page.call("handle_action", "accept")
	ok = ok and Store.get_value("invert_y") == true and tree.root.get_meta("invert_y", false) == true
	var bindings := 0
	for b in Page.BINDINGS:
		if InputMap.has_action(str(b[0])):
			bindings += 1
	ok = ok and (page.get("rows") as Array).size() == Page.SETTINGS.size() + bindings
	tree.root.remove_child(page)
	page.free()
	if tree.root.has_meta("invert_y"):
		tree.root.remove_meta("invert_y")
	if tree.root.has_meta("mouse_sens_mult"):
		tree.root.remove_meta("mouse_sens_mult")
	Fixture.remove(test_path)
	Store.path = keep
	return ok
