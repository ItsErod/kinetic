extends RefCounted

public func build(box: VBoxContainer, menu: Node) -> void:
	var self := self
	var menu_var := menu
	
	var teleport_label := Label.new()
	teleport_label.text = "Teleport"
	teleport_label.color = Color(0.95, 0.95, 0.95)
	teleport_label.font_size = 14
	box.add_child(teleport_label)
	
	var spawn_button := Button.new()
	spawn_button.text = "Spawn"
	spawn_button.tooltip = "Teleports player to spawn point"
	spawn_button.connect("pressed", self, "_teleport_to_group", ["spawn_point"])
	box.add_child(spawn_button)
	
	var range_button := Button.new()
	range_button.text = "Range"
	range_button.tooltip = "Teleports player to debug spot range"
	range_button.connect("pressed", self, "_teleport_to_group", ["debug_spot_range"])
	box.add_child(range_button)
	
	var wallrun_button := Button.new()
	wallrun_button.text = "Wall-run panels"
	wallrun_button.tooltip = "Teleports player to wall-run panels"
	wallrun_button.connect("pressed", self, "_teleport_to_group", ["debug_spot_wallrun"])
	box.add_child(wallrun_button)
	
	var mantle_button := Button.new()
	mantle_button.text = "Mantle boxes"
	mantle_button.tooltip = "Teleports player to mantle boxes"
	mantle_button.connect("pressed", self, "_teleport_to_group", ["debug_spot_mantle"])
	box.add_child(mantle_button)
	
	var debug_spot_button := Button.new()
	debug_spot_button.text = "Debug spot"
	debug_spot_button.tooltip = "Teleports player to debug spot"
	debug_spot_button.connect("pressed", self, "_teleport_to_group", ["debug_spot"])
	box.add_child(debug_spot_button)
	
	var reset_targets_button := Button.new()
	reset_targets_button.text = "Reset range targets"
	reset_targets_button.tooltip = "Resets all range targets"
	reset_targets_button.connect("pressed", self, "_reset_range_targets")
	box.add_child(reset_targets_button)
	
	var reload_scene_button := Button.new()
	reload_scene_button.text = "Reload scene"
	reload_scene_button.tooltip = "Reloads the current scene"
	reload_scene_button.connect("pressed", self, "_reload_scene")
	box.add_child(reload_scene_button)


func _teleport_to_group(group: String) -> void:
	var player := get_tree().get_first_node_in_group("player")
	var spot := get_tree().get_first_node_in_group(group)
	if player and spot and player.is_instance_of(Node3D) and spot.is_instance_of(Node3D):
		player.global_position = spot.global_position + Vector3(0, 1.0, 0)
		if player.has_method("velocity"):
			player.velocity = Vector3.ZERO
	else:
		print("debug: no spot " + group)


func _reset_range_targets() -> void:
	var targets := get_tree().get_nodes_in_group("range_targets")
	if targets.size() > 0:
		for target in targets:
			target.call("reset")
	else:
		print("debug: no range targets found")


func _reload_scene() -> void:
	Engine.time_scale = 1.0
	menu_var.get_tree().reload_current_scene()
