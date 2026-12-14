extends RefCounted

const Countdown = preload("res://scripts/ui/rf_respawn_countdown.gd")

class Fixture extends Node:
	var health := 100
	var respawn_time := 4.5
	var raised := false
	var vp := SubViewport.new()
	var device := Node3D.new()

	func _toggle() -> void:
		raised = not raised


func test_wrist_countdown() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var root := tree.root
	var passed := true
	var fixture := Fixture.new()
	root.add_child(fixture)
	fixture.add_child(fixture.device)
	fixture.vp.size = Vector2i(512, 320)
	fixture.add_child(fixture.vp)
	fixture.add_to_group("player")
	fixture.add_to_group("wrist_tablet")
	var hud := Countdown.new()
	root.add_child(hud)
	hud.set_process(false)
	hud._process(0.0)
	passed = (not hud.visible) and passed
	fixture.health = 0
	hud._process(0.0)
	passed = (hud.visible and fixture.raised and hud._page.visible) and passed
	passed = (hud._page.custom_viewport == fixture.vp) and passed
	passed = (hud._label.text == "REDEPLOYING IN 3") and passed
	passed = (hud._label.size == Vector2(fixture.vp.size)) and passed
	hud._process(1.1)
	passed = (hud._label.text == "REDEPLOYING IN 2") and passed
	fixture.health = 100
	hud._process(0.0)
	passed = (not hud.visible and not fixture.raised) and passed
	fixture.raised = true
	fixture.add_to_group("match")
	fixture.set_meta("dead", true)
	hud._process(0.0)
	passed = (hud._label.text == "REDEPLOYING IN 5") and passed
	fixture.set_meta("dead", false)
	hud._process(0.0)
	passed = (fixture.raised and not hud._page.visible) and passed
	fixture.health = 0
	hud._process(0.0)
	fixture.free()
	hud._process(0.0)
	hud.free()
	return passed
