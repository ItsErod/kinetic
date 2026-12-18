extends Node3D
## Places breakable GlassPane props around the hub. Every pane sits on an optional or alternate line,
## so a slow player can always take another way round.
## Coordinates come from hub_builder.gd (floor 120 x 120, range targets at z 55, back wall face at z 60),
## parkour_course.gd (run along local +Z; wall run lanes between walls at x 0 and +-5.5 from z 9 to 17,
## vault boxes 8 m wide at z 21, 26, 31) and hub_catwalks.gd (decks at y 4, outer rails at z +-2.5,
## posts every 2 m along x). hub_catwalks.gd and hub_doorways.gd are not wired into PARTS yet.
## anchor "course": pos is local to the parkour course node (group "parkour_course"), skipped without it.
## anchor "catwalk": only placed when a sibling HubCatwalks node exists.
## pos is the bottom center of the pane, rot_y in degrees, size is the glass size.

const GlassPaneScript = preload("res://scripts/props/glass_pane.gd")

const PANES := [
	# Course: east wall run lane entrance. Sprint through it, or take the open west lane.
	{"name": "GlassCourseLane", "anchor": "course", "pos": Vector3(2.75, 0.0, 9.6), "rot_y": 0.0,
		"size": Vector3(4.8, 2.5, 0.05)},
	# Course: east half of the gap between vault 2 and vault 3. The west half stays open.
	{"name": "GlassCourseVault", "anchor": "course", "pos": Vector3(2.0, 0.0, 28.5), "rot_y": 0.0,
		"size": Vector3(3.8, 2.2, 0.05)},
	# Catwalk railings, just outside the outer rails between two posts.
	{"name": "GlassCatwalkNorth", "anchor": "catwalk", "pos": Vector3(-25.0, 4.05, -2.62), "rot_y": 0.0,
		"size": Vector3(1.7, 1.0, 0.05)},
	{"name": "GlassCatwalkSouth", "anchor": "catwalk", "pos": Vector3(25.0, 4.05, 2.62), "rot_y": 0.0,
		"size": Vector3(1.7, 1.0, 0.05)},
	# Range: shootable windows at the back of the lane, outside the target columns (x -8 to 8).
	{"name": "GlassRangeWest", "anchor": "", "pos": Vector3(-12.0, 1.0, 59.4), "rot_y": 0.0,
		"size": Vector3(3.0, 2.2, 0.05)},
	{"name": "GlassRangeEast", "anchor": "", "pos": Vector3(12.0, 1.0, 59.4), "rot_y": 0.0,
		"size": Vector3(3.0, 2.2, 0.05)},
	# Doorways (hub_doorways.gd spots at x +-12, z 6). Free standing, so you can walk round them.
	{"name": "GlassDoorWest", "anchor": "", "pos": Vector3(-12.0, 0.0, 6.35), "rot_y": 0.0,
		"size": Vector3(2.4, 2.8, 0.05)},
	{"name": "GlassDoorEast", "anchor": "", "pos": Vector3(12.0, 0.0, 6.35), "rot_y": 0.0,
		"size": Vector3(2.4, 2.8, 0.05)},
]


func _ready() -> void:
	add_to_group("glass_panes")
	# Wait one frame so the course has placed itself.
	call_deferred("_place_all")


func _place_all() -> void:
	if not is_inside_tree():
		return
	var course := get_tree().get_first_node_in_group("parkour_course") as Node3D
	var has_catwalks := get_parent() != null and get_parent().has_node("HubCatwalks")
	for entry in PANES:
		var anchor: String = entry["anchor"]
		var xf := Transform3D(Basis(Vector3.UP, deg_to_rad(float(entry["rot_y"]))), entry["pos"])
		if anchor == "course":
			if course == null:
				continue
			xf = course.global_transform * xf
		elif anchor == "catwalk" and not has_catwalks:
			continue
		var pane: StaticBody3D = GlassPaneScript.new()
		pane.name = entry["name"]
		pane.set("size", entry["size"])
		add_child(pane)
		pane.global_transform = xf
