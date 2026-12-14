extends RefCounted
## Unit test for rerouted job c57: scripts/ui/visor_hud.gd (set_style round trips, the settings file, boot, damage
## flicker and the fade while a tablet is up). Synchronous. Run by tests/duet/test_duet_units.gd on godot-duet.

const VisorHUD = preload("res://scripts/ui/visor_hud.gd")
const Fixture = preload("res://tests/settings_fixture.gd")


func _host() -> Node:
	var h := Node.new()
	h.name = "VisorHost"
	(Engine.get_main_loop() as SceneTree).root.add_child(h)
	return h


func _done(h: Node) -> void:
	h.get_parent().remove_child(h)
	h.free()


func test_set_style_round_trips() -> bool:
	var v: CanvasLayer = VisorHUD.new()
	v.call("set_style", "hud_color", "33ff66")
	v.call("set_style", "hud_accent", "#ffffff")
	v.call("set_style", "hud_opacity", 0.5)
	v.call("set_style", "helmet_frame", false)
	var ok: bool = str(v.call("get_style", "hud_color")) == "33ff66" and str(v.call("get_style", "hud_accent")) == "ffffff"
	ok = ok and is_equal_approx(float(v.call("get_style", "hud_opacity")), 0.5) and v.call("get_style", "helmet_frame") == false
	v.call("set_style", "hud_opacity", 5.0)
	v.call("set_style", "hud_color", "not a colour")
	ok = ok and is_equal_approx(float(v.call("get_style", "hud_opacity")), 1.0) and str(v.call("get_style", "hud_color")) == "33ff66"
	v.call("set_style", "hud_color", Color(1, 0, 0))
	ok = ok and str(v.call("get_style", "hud_color")) == "ff0000"
	v.free()
	return ok


func test_reads_settings_file() -> bool:
	var test_path := Fixture.create_path()
	if test_path.is_empty():
		return false
	var cf := ConfigFile.new()
	cf.set_value("tablet_settings", "hud_color", "00ff00")
	cf.set_value("tablet_settings", "hud_opacity", 0.6)
	if cf.save(test_path) != OK:
		Fixture.remove(test_path)
		return false
	var v: CanvasLayer = VisorHUD.new()
	v.call("load_settings", test_path)
	var ok: bool = str(v.call("get_style", "hud_color")) == "00ff00" and is_equal_approx(float(v.call("get_style", "hud_opacity")), 0.6)
	ok = ok and str(v.call("get_style", "hud_accent")) == "ff4033" and v.call("get_style", "helmet_frame") == true
	Fixture.remove(test_path)
	v.call("load_settings", test_path)
	ok = ok and str(v.call("get_style", "hud_color")) == "4de6ff" and is_equal_approx(float(v.call("get_style", "hud_opacity")), 0.85)
	v.free()
	return ok


func test_boot_glitch_and_tablet_fade() -> bool:
	var h := _host()
	var v: CanvasLayer = VisorHUD.new()
	h.add_child(v)
	v.call("restart_boot")
	v.call("step", 0.4)
	var ok: bool = float(v.get("boot")) > 0.4 and float(v.get("boot")) < 0.6
	v.call("step", 0.5)
	ok = ok and is_equal_approx(float(v.get("boot")), 1.0)
	v.call("hit", 1.0)
	ok = ok and float(v.get("glitch")) > 0.9
	v.call("step", 0.5)
	ok = ok and is_equal_approx(float(v.get("glitch")), 0.0)
	var marker := Node.new()
	marker.add_to_group("tablet_up")
	h.add_child(marker)
	for i in 30:
		v.call("step", 1.0 / 60.0)
	ok = ok and is_equal_approx(float(v.call("effective_opacity")), 0.85 * 0.2)
	marker.remove_from_group("tablet_up")
	for i in 30:
		v.call("step", 1.0 / 60.0)
	ok = ok and is_equal_approx(float(v.call("effective_opacity")), 0.85)
	_done(h)
	return ok
