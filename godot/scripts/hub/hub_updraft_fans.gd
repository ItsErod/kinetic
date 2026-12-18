extends Node3D
## Four updraft fan columns in the hub (see props/updraft_fan.gd). hub_builder.gd exposes no layout
## constants for these spots, so positions are hard-coded below from its geometry: floor 120 x 120,
## parkour lane wallrun walls at x -5 (z -14), x +5 (z -30), x -5 (z -46), each 14 m long and 6 m tall;
## range firing line at z 30 between x -10 and 10. The parkour course starts at Tuning.COURSE_ORIGIN
## (52, 0, -14), where its raised sections sit at catwalk height (hub_catwalks CATWALK_Y 4.0).
## Each fan is ray-cast down onto the floor and its height is shortened to fit under any ceiling.
## Fans join group "updraft_fans" so bot planners or the minimap can find them later.

const UpdraftFanScript = preload("res://scripts/props/updraft_fan.gd")
const Tuning = preload("res://scripts/tuning.gd")

const RAY_TOP := 12.0
const RAY_DEPTH := 30.0
const CEILING_GAP := 0.6  # headroom kept under a ceiling
const MIN_HEIGHT := 3.0  # fans that would be shorter than this are skipped

# pos is world XZ (y is found by ray cast); height 0 means Tuning.UPDRAFT_DEFAULT_HEIGHT.
const FANS := [
	# Base of the tallest catwalk-height structure (parkour course start, beside its jump pad):
	# rides up past the 4 m deck without the ladder or mantle route.
	{"name": "FanCatwalk", "pos": Vector3(46.0, 0.0, -20.0), "height": 0.0},
	# Open atrium east of the range firing line: hover above the range lane for a sightline.
	{"name": "FanAtrium", "pos": Vector3(14.0, 0.0, 26.0), "height": 0.0},
	# Paired fans 10 m apart along the wallrun strip, centred between the lane walls:
	# wallrun -> fan -> wallrun chains.
	{"name": "FanWallrunA", "pos": Vector3(0.0, 0.0, -22.0), "height": 7.0},
	{"name": "FanWallrunB", "pos": Vector3(0.0, 0.0, -32.0), "height": 7.0},
]


func _ready() -> void:
	name = "HubUpdraftFans"
	if not _hub_present():
		print("[updraft_fans] no hub, skipped")
		return
	_place_all.call_deferred()


## Kept for parts that are set up by a caller; placement already runs from _ready.
func setup(_main) -> void:
	pass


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
	for entry in FANS:
		if _place(entry):
			placed += 1
	print("[updraft_fans] placed %d/%d" % [placed, FANS.size()])


func _place(entry: Dictionary) -> bool:
	var pos: Vector3 = entry["pos"]
	var space := get_world_3d().direct_space_state
	var from := Vector3(pos.x, RAY_TOP, pos.z)
	var down := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * RAY_DEPTH)
	var hit := space.intersect_ray(down)
	if hit.is_empty():
		print("[updraft_fans] %s: no floor, skipped" % entry["name"])
		return false
	var floor_pos: Vector3 = hit["position"]
	if floor_pos.y > 1.0:
		print("[updraft_fans] %s: blocked at %.1f m, skipped" % [entry["name"], floor_pos.y])
		return false
	var height := float(entry.get("height", 0.0))
	if height <= 0.0:
		height = Tuning.UPDRAFT_DEFAULT_HEIGHT
	# Ray up from just above the floor: shorten the column to fit under any ceiling.
	var up_from := floor_pos + Vector3(0.0, 0.2, 0.0)
	var up := PhysicsRayQueryParameters3D.create(up_from, up_from + Vector3.UP * height)
	if hit.has("rid"):
		up.exclude = [hit["rid"]]
	var ceil_hit := space.intersect_ray(up)
	if not ceil_hit.is_empty():
		var ceil_y: float = (ceil_hit["position"] as Vector3).y
		height = minf(height, ceil_y - floor_pos.y - CEILING_GAP)
	if height < MIN_HEIGHT:
		print("[updraft_fans] %s: ceiling too low (%.1f m), skipped" % [entry["name"], height])
		return false
	var fan: Node3D = UpdraftFanScript.create(floor_pos, height, Tuning.UPDRAFT_DEFAULT_RADIUS)
	fan.name = String(entry["name"])
	add_child(fan)
	fan.global_position = floor_pos
	if not fan.is_in_group("updraft_fans"):
		fan.add_to_group("updraft_fans")
	return true
