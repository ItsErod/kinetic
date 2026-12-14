extends RefCounted
## Unit test for rerouted job s00_M5103: scripts/tablet/slot_card.gd. Synchronous.

const SlotCard = preload("res://scripts/tablet/slot_card.gd")


func test_self_test() -> bool:
	return SlotCard.self_test()


func test_click_and_preview_in_tree() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var holder := Control.new()
	holder.size = Vector2(400, 300)
	tree.root.add_child(holder)
	var c: PanelContainer = SlotCard.new()
	c.call("setup", "BLADE", "Knife", "Melee", Color(1.0, 0.25, 0.2))
	holder.add_child(c)
	c.size = Vector2(300, 220)
	var got: Array[String] = []
	c.connect("activated", func(s: String) -> void: got.append(s))
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	c.call("_gui_input", click)
	var r: Rect2 = c.call("get_preview_rect")
	var ok: bool = got == ["BLADE"] and r.size.x >= 0.0
	tree.root.remove_child(holder)
	holder.free()
	return ok
