extends RefCounted

func build(box: VBoxContainer, menu: Node) -> void:
	var psx_toggle = CheckButton.new()
	psx_toggle.text = "PSX look (F7)"
	psx_toggle.tooltip_text = "Fire the same path as F7: create InputEventAction with action \"psx_toggle\" and pressed true, Input.parse_input_event(it), then the same with pressed false. Only if InputMap.has_action(\"psx_toggle\")."
	psx_toggle.connect("toggled", func(on: bool):
		if not InputMap.has_action("psx_toggle"):
			return
		var ev := InputEventAction.new()
		ev.action = "psx_toggle"
		ev.pressed = true
		Input.parse_input_event(ev)
		ev.pressed = false
		Input.parse_input_event(ev)
	)
	box.add_child(psx_toggle)

	var noclip = CheckButton.new()
	noclip.text = "Noclip"
	noclip.tooltip_text = "If player has method set_noclip, call it. Else if player has property \"noclip\", set it. Else disable the button and add \" (n/a)\" to its text."
	noclip.connect("toggled", func(on: bool):
		var player = menu.get_tree().get_first_node_in_group("player")
		if player is Node3D and player.has_method("set_noclip"):
			player.set_noclip(on)
		elif player is Node3D and "noclip" in player:
			player.noclip = on
		else:
			noclip.text = "Noclip (n/a)"
	)
	box.add_child(noclip)

	var god_mode = CheckButton.new()
	god_mode.text = "God mode"
	god_mode.tooltip_text = "If player has method set_god_mode, call it. Else if player has property \"god_mode\", set it. Else disable the button and add \" (n/a)\" to its text."
	god_mode.connect("toggled", func(on: bool):
		var player = menu.get_tree().get_first_node_in_group("player")
		if player is Node3D and player.has_method("set_god_mode"):
			player.set_god_mode(on)
		elif player is Node3D and "god_mode" in player:
			player.god_mode = on
		else:
			god_mode.text = "God mode (n/a)"
	)
	box.add_child(god_mode)

	var infinite_ammo = CheckButton.new()
	infinite_ammo.text = "Infinite ammo"
	infinite_ammo.tooltip_text = "If gun has method set_infinite_ammo, call it. Else if gun has property \"infinite_ammo\", set it. Else disable the button and add \" (n/a)\" to its text."
	infinite_ammo.connect("toggled", func(on: bool):
		var gun = menu.get_tree().get_first_node_in_group("gun")
		if gun is CharacterBody3D and gun.has_method("set_infinite_ammo"):
			gun.set_infinite_ammo(on)
		elif gun is CharacterBody3D and "infinite_ammo" in gun:
			gun.infinite_ammo = on
		else:
			infinite_ammo.text = "Infinite ammo (n/a)"
	)
	box.add_child(infinite_ammo)

	var time_scale_box = HBoxContainer.new()
	var time_scale_label = Label.new()
	time_scale_label.text = "Time scale"
	time_scale_box.add_child(time_scale_label)

	var time_scale_opt = OptionButton.new()
	time_scale_opt.add_item("0.25x")
	time_scale_opt.add_item("0.5x")
	time_scale_opt.add_item("1x")
	time_scale_opt.selected = 2
	time_scale_opt.connect("item_selected", func(index: int):
		var scale = 1.0
		if index == 0:
			scale = 0.25
		elif index == 1:
			scale = 0.5
		Engine.time_scale = scale
	)
	time_scale_box.add_child(time_scale_opt)
	box.add_child(time_scale_box)

	var collision_shapes = CheckButton.new()
	collision_shapes.text = "Collision shapes"
	collision_shapes.tooltip_text = "Applies to nodes created after toggling, reload scene to see all."
	collision_shapes.connect("toggled", func(on: bool):
		if on:
			menu.get_tree().debug_collisions_hint = true
		else:
			menu.get_tree().debug_collisions_hint = false
	)
	box.add_child(collision_shapes)

	var wireframe = CheckButton.new()
	wireframe.text = "Wireframe"
	wireframe.tooltip_text = "Toggles wireframe rendering."
	wireframe.connect("toggled", func(on: bool):
		if on:
			RenderingServer.set_debug_generate_wireframes(true)
			menu.get_viewport().debug_draw = Viewport.DEBUG_DRAW_WIREFRAME
		else:
			RenderingServer.set_debug_generate_wireframes(false)
			menu.get_viewport().debug_draw = Viewport.DEBUG_DRAW_DISABLED
	)
	box.add_child(wireframe)
