extends RefCounted
## Route coordinates are relative to the live course, not its fallback placement.
## Each fixture records its placement. Movement between start and goal uses real input.

static func build(tree: SceneTree) -> Array:
	var routes: Array = []
	var course := tree.get_first_node_in_group("parkour_course") as Node3D
	var constants: Dictionary = load("res://scripts/tuning.gd").get_script_constant_map()
	if course != null:
		var wall_z: float = constants.get("COURSE_WALLRUN_Z", 9.0)
		var vault_z: float = constants.get("COURSE_VAULT_Z", 21.0)
		var mantle_z: float = constants.get("COURSE_MANTLE_Z", 35.0)
		var tunnel_z: float = mantle_z + float(constants.get("COURSE_MANTLE_DEPTH", 2.0)) + float(constants.get("COURSE_MANTLE_HIGH_DEPTH", 2.5)) + float(constants.get("COURSE_SLOPE_LEN", 5.0))
		var deck_z: float = tunnel_z + float(constants.get("COURSE_TUNNEL_LEN", 7.0)) + float(constants.get("COURSE_TAKEOFF_RAMP", 4.0))
		var specs := [
			["sprint", Vector3(2.5, 0.2, 1), Vector3(2.5, 0.2, 8), "sprinting", "run"],
			["walk", Vector3(2.5, 0.2, 1), Vector3(2.5, 0.2, 7), "walking", "walk"],
			["crouch", Vector3(2.5, 0.2, 1), Vector3(2.5, 0.2, 7), "crouched", "crouch"],
			["jump", Vector3(2.5, 0.2, 1), Vector3(2.5, 0.2, 8), "jumped", "jump"],
			["wallrun_left", Vector3(0.85, 0.1, wall_z - 3), Vector3(0.85, 0.1, wall_z + 7), "wallrun", "wallrun"],
			["wallrun_right", Vector3(-0.85, 0.1, wall_z - 3), Vector3(-0.85, 0.1, wall_z + 7), "wallrun", "wallrun"],
			["wall_kick", Vector3(0.85, 0.1, wall_z - 3), Vector3(0.85, 0.1, wall_z + 7), "wall_kick", "wall_kick"],
			["vault", Vector3(0, 0.1, vault_z - 4), Vector3(0, 0.1, vault_z + 2), "vaulting", "vault"],
			["climb_low", Vector3(0, 0.1, mantle_z - 3), Vector3(0, 1.85, mantle_z + 1), "mantling", "mantle"],
			["mantle_high", Vector3(0, 1.85, mantle_z + 0.5), Vector3(0, 2.65, mantle_z + 3), "mantling", "mantle"],
			["slide_tunnel", Vector3(0, 2.25, tunnel_z - 4), Vector3(0, 0.1, tunnel_z + 6), "sliding", "slide"],
			["slide_hop", Vector3(2.5, 0.2, 1), Vector3(2.5, 0.2, 8), "slide_hop", "slide_hop"],
			["gap_jump", Vector3(0, 1.1, deck_z), Vector3(0, 1.1, deck_z + 8), "jumped", "gap"],
		]
		for spec in specs:
			routes.append({"name": spec[0], "start": course.to_global(spec[1]), "goal": course.to_global(spec[2]), "expect": spec[3], "input": spec[4]})
	for line in tree.get_nodes_in_group("ziplines"):
		if line.has_method("point_at"):
			for action in ["zipline", "zip_jump", "zip_drop"]:
				routes.append({"name": action + "_" + str(line.get_index()), "start": line.point_at(0.12) - Vector3.UP * float(constants.get("ZIP_HANG_OFFSET", 1.65)), "goal": line.point_at(0.85), "expect": action, "input": action})
	return routes
