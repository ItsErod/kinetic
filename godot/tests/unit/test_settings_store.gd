extends RefCounted
## Unit test for rerouted job s00_M5102: scripts/tablet/settings_store.gd. Synchronous. Uses its own settings file.

const Store = preload("res://scripts/tablet/settings_store.gd")
const VisorHUD = preload("res://scripts/ui/visor_hud.gd")
const Fixture = preload("res://tests/settings_fixture.gd")


func _use_test_file(test_path: String) -> String:
	var keep: String = Store.path
	Store.path = test_path
	return keep


func _restore(keep: String) -> void:
	Fixture.remove(Store.path)
	Store.path = keep


func test_self_test() -> bool:
	var test_path := Fixture.create_path()
	if test_path.is_empty():
		return false
	var keep: String = Store.path
	var ok: bool = Store.self_test(test_path)
	ok = ok and Store.path == keep and not FileAccess.file_exists(test_path)
	Fixture.remove(test_path)
	return ok


func test_round_trip_and_defaults() -> bool:
	var test_path := Fixture.create_path()
	if test_path.is_empty():
		return false
	var keep := _use_test_file(test_path)
	var ok: bool = int(Store.get_value("fps_cap")) == 0 and is_equal_approx(float(Store.get_value("fov")), 95.0)
	Store.set_value("master_db", -12.5)
	Store.set_value("hud_color", "33ff66")
	ok = ok and is_equal_approx(float(Store.get_value("master_db")), -12.5) and str(Store.get_value("hud_color")) == "33ff66"
	ok = ok and is_equal_approx(float(Store.defaults().get("gamepad_deadzone", -1.0)), 0.15)
	_restore(keep)
	return ok


func test_apply_all_headless() -> bool:
	var test_path := Fixture.create_path()
	if test_path.is_empty():
		return false
	var keep := _use_test_file(test_path)
	var tree := Engine.get_main_loop() as SceneTree
	var h := Node.new()
	tree.root.add_child(h)
	var cam := Camera3D.new()
	cam.add_to_group("player_camera")
	h.add_child(cam)
	var visor: CanvasLayer = VisorHUD.new()
	h.add_child(visor)
	var old_fps := Engine.max_fps
	var old_msaa := tree.root.msaa_3d
	var old_scale := tree.root.scaling_3d_scale
	var old_aa := tree.root.screen_space_aa
	Store.set_value("fov", 104.0)
	Store.set_value("invert_y", true)
	Store.set_value("hud_color", "ff00ff")
	Store.set_value("quality", 0)
	Store.apply_all(tree)
	var ok: bool = is_equal_approx(cam.fov, 104.0) and tree.root.get_meta("invert_y", false) == true
	ok = ok and str(visor.call("get_style", "hud_color")) == "ff00ff"
	ok = ok and tree.root.msaa_3d == Viewport.MSAA_DISABLED and is_equal_approx(tree.root.scaling_3d_scale, 0.7)
	Store.apply_key(tree, "fov", 300.0)
	ok = ok and is_equal_approx(cam.fov, 110.0)
	Engine.max_fps = old_fps
	tree.root.msaa_3d = old_msaa
	tree.root.scaling_3d_scale = old_scale
	tree.root.screen_space_aa = old_aa
	for k in Store.META_KEYS:
		if tree.root.has_meta(k):
			tree.root.remove_meta(k)
	h.get_parent().remove_child(h)
	h.free()
	_restore(keep)
	return ok
