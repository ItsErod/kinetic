extends Node3D
## Six crumbling platforms (see props/crumble_platform.gd) on two short chains in the hub.
## Positions are hard-coded from the hub geometry, like hub_updraft_fans.gd:
##  - Chain A bridges the open gap west of the parkour course's high mantle ledge
##    (course at Tuning.COURSE_ORIGIN (52, 0, -14), runs +Z; the 2.6 m mantle top sits near world z 23-25, x 49-55).
##  - Chain B steps off the north edge of the central catwalks (hub_catwalks CATWALK_Y 4.0, z -2.5..2.5) and
##    descends toward the wallrun_lane_end data-shard ledge at (-3.2, 2.6, -21.8), east of the x -5 lane wall.
## pos is the centre of the platform's top face (world space), size its full box, rot_y degrees.
## Any placement that overlaps existing level collision is skipped with push_warning.
## Platforms join group "crumble_platforms" so bot planners can avoid them.

const CrumblePlatformScript = preload("res://scripts/props/crumble_platform.gd")

const OVERLAP_SHRINK := 0.05  # touching neighbours is fine; only real overlap counts
const GROUP := "crumble_platforms"

const PLATFORMS := [
	# Chain A: mantle ledge -> three stepping stones heading west, rising slightly.
	{"pos": Vector3(46.0, 2.4, 24.2), "size": Vector3(2.0, 0.4, 2.0), "rot_y": 0.0},
	{"pos": Vector3(42.8, 2.6, 24.6), "size": Vector3(2.0, 0.4, 2.0), "rot_y": 12.0},
	{"pos": Vector3(39.6, 2.8, 24.2), "size": Vector3(2.0, 0.4, 2.0), "rot_y": -8.0},
	# Chain B: catwalk north edge -> three steps dropping toward the wallrun-lane shard ledge.
	{"pos": Vector3(-3.0, 4.0, -5.2), "size": Vector3(1.8, 0.4, 1.8), "rot_y": 0.0},
	{"pos": Vector3(-3.0, 3.6, -8.4), "size": Vector3(1.8, 0.4, 1.8), "rot_y": 10.0},
	{"pos": Vector3(-2.6, 3.2, -11.6), "size": Vector3(1.8, 0.4, 1.8), "rot_y": -6.0},
]

var platforms: Array[Node3D] = []


func _ready() -> void:
	name = "HubCrumblePlatforms"
	if not _hub_present():
		print("[crumble_platforms] no hub, skipped")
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
	# Level bodies built this frame only enter the physics space on the next physics step.
	await get_tree().physics_frame
	await get_tree().physics_frame
	if not is_inside_tree():
		return
	for i in PLATFORMS.size():
		var entry: Dictionary = PLATFORMS[i]
		if _overlaps_level(entry):
			push_warning("[crumble_platforms] platform %d at %s overlaps level collision, skipped" % [i, str(entry["pos"])])
			continue
		_spawn(entry, i)
	print("[crumble_platforms] placed %d/%d" % [platforms.size(), PLATFORMS.size()])


func _overlaps_level(entry: Dictionary) -> bool:
	var size: Vector3 = entry["size"]
	var shape := BoxShape3D.new()
	shape.size = Vector3(maxf(size.x - OVERLAP_SHRINK * 2.0, 0.01), maxf(size.y - OVERLAP_SHRINK * 2.0, 0.01),
		maxf(size.z - OVERLAP_SHRINK * 2.0, 0.01))
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.transform = _placement_xf(entry).translated_local(Vector3(0.0, -size.y * 0.5, 0.0))
	q.collide_with_bodies = true
	q.collide_with_areas = false
	var space := get_world_3d().direct_space_state
	return not space.intersect_shape(q, 1).is_empty()


func _placement_xf(entry: Dictionary) -> Transform3D:
	var b := Basis(Vector3.UP, deg_to_rad(float(entry.get("rot_y", 0.0))))
	return Transform3D(b, entry["pos"])


func _spawn(entry: Dictionary, index: int) -> void:
	var p: Node3D = CrumblePlatformScript.new()
	p.name = "CrumblePlatform%d" % index
	p.size = entry["size"]
	p.phase_seed = 7919 * (index + 1) + 101
	add_child(p)
	p.global_transform = _placement_xf(entry)
	if not p.is_in_group(GROUP):
		p.add_to_group(GROUP)
	platforms.append(p)
