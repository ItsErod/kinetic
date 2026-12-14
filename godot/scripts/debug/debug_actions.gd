extends RefCounted

var menu_var: Node = null


func build(box: VBoxContainer, menu: Node) -> void:
	menu_var = menu

	var teleport_label := Label.new()
	teleport_label.text = "Teleport"
	teleport_label.add_theme_color_override("font_color", Color(0.95, 0.95, 0.95))
	teleport_label.add_theme_font_size_override("font_size", 14)
	box.add_child(teleport_label)

	_add_button(box, "Spawn", "Teleports player to spawn point", _teleport_to_group.bind("spawn_point"))
	_add_button(box, "Range", "Teleports player to debug spot range", _teleport_to_group.bind("debug_spot_range"))
	_add_button(box, "Wall-run panels", "Teleports player to wall-run panels", _teleport_to_group.bind("debug_spot_wallrun"))
	_add_button(box, "Mantle boxes", "Teleports player to mantle boxes", _teleport_to_group.bind("debug_spot_mantle"))
	_add_button(box, "Debug spot", "Teleports player to debug spot", _teleport_to_group.bind("debug_spot"))
	_add_button(box, "Reset range targets", "Resets all range targets", _reset_range_targets)
	_add_button(box, "Reload scene", "Reloads the current scene", _reload_scene)


func _add_button(box: VBoxContainer, label: String, tip: String, cb: Callable) -> void:
	var b := Button.new()
	b.text = label
	b.tooltip_text = tip
	b.pressed.connect(cb)
	box.add_child(b)


func _get_tree() -> SceneTree:
	if menu_var == null or not is_instance_valid(menu_var) or not menu_var.is_inside_tree():
		return null
	return menu_var.get_tree()


func _teleport_to_group(group: String) -> void:
	var tree := _get_tree()
	if tree == null:
		return
	var player = tree.get_first_node_in_group("player")
	var spot = tree.get_first_node_in_group(group)
	if player is Node3D and spot is Node3D:
		player.global_position = spot.global_position + Vector3(0, 1.0, 0)
		if player is CharacterBody3D:
			player.velocity = Vector3.ZERO
	else:
		print("debug: no spot " + group)


func _reset_range_targets() -> void:
	var tree := _get_tree()
	if tree == null:
		return
	var targets := tree.get_nodes_in_group("range_targets")
	if targets.size() > 0:
		for target in targets:
			if target.has_method("reset"):
				target.call("reset")
	else:
		print("debug: no range targets found")


func _reload_scene() -> void:
	var tree := _get_tree()
	if tree == null:
		return
	Engine.time_scale = 1.0
	tree.reload_current_scene()
