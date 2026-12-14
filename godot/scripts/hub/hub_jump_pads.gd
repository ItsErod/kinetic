extends Node3D
## Four launch pads in the hub that chain the parkour course, ziplines and open floor into flowing routes.
## Positions come from hub_builder.gd (floor 120 x 120, HALF 60, parkour lane walls at x +-5 between
## z -7 and -53, range cover at z 42), parkour_course.gd (start marker in group "course_start",
## Tuning.COURSE_ORIGIN by default) and hub_ziplines.gd (anchor at (-20, 6.6, 0)). hub_catwalks.gd is
## not wired into PARTS yet; its deck height (CATWALK_Y 4.0) sets the course pad's target apex.
## Each pad is ray-cast down onto the floor and skipped when a cover prop or other solid sits within 2 m.

const JumpPadScript = preload("res://scripts/props/jump_pad.gd")
const Tuning = preload("res://scripts/tuning.gd")

const CLEAR_RADIUS := 2.0
const RAY_TOP := 12.0
const RAY_DEPTH := 30.0
const STRIPE_COLOR := Color(1.0, 0.8, 0.1)
const STRIPE_INNER := 1.05  # half extent of the stripe square around the 1.6 m pad
const STRIPE_W := 0.14

# pos is world XZ (y is found by ray cast), yaw_deg turns the pad (0 throws toward -Z),
# launch is local launch_velocity (-Z forward). "course" pads follow the live course start marker.
const PADS := [
	# Parkour course start: throws onto catwalk height (~4.8 m apex) and into the first wall run corridor.
	{"name": "PadCourse", "pos": Vector3(52.0, 0.0, -18.0), "yaw_deg": 180.0,
		"launch": Vector3(0.0, 17.5, -7.0), "course": true},
	# Under the (-20, 6.6, 0) zipline anchor: near-vertical, apex ~7.5 m, catch the line on the way up.
	{"name": "PadZipline", "pos": Vector3(-20.0, 0.0, 3.0), "yaw_deg": 0.0,
		"launch": Vector3(0.0, Tuning.JUMP_PAD_UP_SPEED, -1.5)},
	# Flow loop: two pads 12 m apart facing each other on open floor east of the spawn.
	{"name": "PadLoopWest", "pos": Vector3(18.0, 0.0, -2.0), "yaw_deg": -90.0,
		"launch": Vector3(0.0, 13.5, -Tuning.JUMP_PAD_FWD_SPEED)},
	{"name": "PadLoopEast", "pos": Vector3(30.0, 0.0, -2.0), "yaw_deg": 90.0,
		"launch": Vector3(0.0, 13.5, -Tuning.JUMP_PAD_FWD_SPEED)},
]


func _ready() -> void:
	name = "HubJumpPads"
	if not _hub_present():
		print("[jump_pads] no hub, skipped")
		return
	_place_all.call_deferred()


func _hub_present() -> bool:
	var p := get_parent()
	if p != null and p.get_node_or_null("HubBuilder") != null:
		return true
	return not get_tree().get_nodes_in_group("player_spawn").is_empty()


func _place_all() -> void:
	# Bodies built this frame only enter the physics space on the next physics step.
	await get_tree().physics_frame
	await get_tree().physics_frame
	if not is_inside_tree():
		return
	var placed := 0
	for entry in PADS:
		if _place(entry):
			placed += 1
	print("[jump_pads] placed %d/%d" % [placed, PADS.size()])


func _course_anchor(entry: Dictionary) -> Transform3D:
	var pos: Vector3 = entry["pos"]
	var yaw: float = deg_to_rad(float(entry["yaw_deg"]))
	if entry.get("course", false):
		var m := get_tree().get_first_node_in_group("course_start")
		if m is Node3D and (m as Node3D).is_inside_tree():
			var mt: Transform3D = (m as Node3D).global_transform
			var fwd := -mt.basis.z
			fwd.y = 0.0
			if fwd.length() > 0.01:
				fwd = fwd.normalized()
				pos = mt.origin - fwd * 6.0
				yaw = atan2(-fwd.x, -fwd.z)
	return Transform3D(Basis(Vector3.UP, yaw), Vector3(pos.x, 0.0, pos.z))


func _place(entry: Dictionary) -> bool:
	var xf := _course_anchor(entry)
	var space := get_world_3d().direct_space_state
	var from := Vector3(xf.origin.x, RAY_TOP, xf.origin.z)
	var ray := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * RAY_DEPTH)
	var hit := space.intersect_ray(ray)
	if hit.is_empty():
		print("[jump_pads] %s: no floor, skipped" % entry["name"])
		return false
	var floor_pos: Vector3 = hit["position"]
	if floor_pos.y > 1.0:
		# Ray landed on something raised (a ledge or prop), not the floor.
		print("[jump_pads] %s: blocked at %.1f m, skipped" % [entry["name"], floor_pos.y])
		return false
	xf.origin = floor_pos
	if _blocked(space, floor_pos, hit.get("rid", RID())):
		print("[jump_pads] %s: cover within %.0f m, skipped" % [entry["name"], CLEAR_RADIUS])
		return false
	var pad: Node3D = JumpPadScript.new()
	pad.name = String(entry["name"])
	pad.set("launch_velocity", entry["launch"])
	pad.set("preserve_horizontal", Tuning.JUMP_PAD_KEEP_H)
	add_child(pad)
	pad.global_transform = xf
	if not pad.is_in_group("jump_pad"):
		pad.add_to_group("jump_pad")
	_hazard_ring(pad)
	return true


func _blocked(space: PhysicsDirectSpaceState3D, at: Vector3, floor_rid: RID) -> bool:
	for n in get_tree().get_nodes_in_group("cover"):
		if n is Node3D and (n as Node3D).is_inside_tree():
			var d := (n as Node3D).global_position - at
			d.y = 0.0
			if d.length() < CLEAR_RADIUS:
				return true
	# Anything solid in a 2 m radius cylinder above the floor (the floor itself is excluded).
	var shape := CylinderShape3D.new()
	shape.radius = CLEAR_RADIUS
	shape.height = 2.0
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.transform = Transform3D(Basis.IDENTITY, at + Vector3(0.0, 1.15, 0.0))
	q.collide_with_areas = false
	if floor_rid.is_valid():
		q.exclude = [floor_rid]
	for r in space.intersect_shape(q, 8):
		var c = r.get("collider")
		if c is PhysicsBody3D and not (c is CharacterBody3D):
			return true
	return false


## hazard_stripes.gd's make_strip shader calls noise(), which Godot shaders don't have, so it fails to
## compile at runtime. Draw four thin emissive yellow strips instead.
func _hazard_ring(pad: Node3D) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = STRIPE_COLOR
	mat.emission_enabled = true
	mat.emission = STRIPE_COLOR
	mat.emission_energy_multiplier = 1.5
	var strip_len := (STRIPE_INNER + STRIPE_W) * 2.0
	for i in 4:
		var mi := MeshInstance3D.new()
		mi.name = "Hazard%d" % i
		var box := BoxMesh.new()
		box.size = Vector3(strip_len, 0.02, STRIPE_W)
		box.material = mat
		mi.mesh = box
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var a := PI * 0.5 * float(i)
		mi.rotation.y = a
		mi.position = Vector3(sin(a), 0.0, cos(a)) * (STRIPE_INNER + STRIPE_W * 0.5) + Vector3(0.0, 0.011, 0.0)
		pad.add_child(mi)
