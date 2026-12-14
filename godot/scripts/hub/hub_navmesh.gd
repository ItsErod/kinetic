extends Node3D
## Builds the shared walking surface after the hub has placed its colliders.

signal nav_ready(ok: bool)

@export var auto_bake := true

# Outside and inside are three metres from each threshold, in world space.
# The open range front and planned west armory gap use the i08 floor plan.
# Armory local (40, 13.5) and (49, 4) become (33.5, -31) and (24, -40).
const DOORS := [
	{"name": "RangeWest", "outside": Vector3(-9, 0, 23), "inside": Vector3(-9, 0, 29)},
	{"name": "RangeCenter", "outside": Vector3(0, 0, 23), "inside": Vector3(0, 0, 29)},
	{"name": "RangeEast", "outside": Vector3(9, 0, 23), "inside": Vector3(9, 0, 29)},
	{"name": "Armory", "outside": Vector3(33.5, 0, -28), "inside": Vector3(33.5, 0, -34)},
	{"name": "ArmorySide", "outside": Vector3(21, 0, -40), "inside": Vector3(27, 0, -40)},
	{"name": "TeamLocker", "outside": Vector3(-37, 0, -40.5), "inside": Vector3(-43, 0, -40.5)},
	{"name": "Briefing", "outside": Vector3(-37, 0, -16.5), "inside": Vector3(-43, 0, -16.5)},
]
const LANES := [Rect2(-8, -55, 16, 50), Rect2(44, -15, 16, 69.5)]
const BOUNDS := AABB(Vector3(-59.5, -0.5, -59.5), Vector3(119, 3.5, 119))
const CARVE_HEIGHT := 4.0
const WORLD_LAYER := 1
const CELL_SIZE := 0.2
const CELL_HEIGHT := 0.1
const AGENT_RADIUS := 0.4
const AGENT_HEIGHT := 1.8
const MAX_CLIMB := 0.25
const MAX_SLOPE := 35.0
const GOAL_TOLERANCE := 0.3
const READY_TIMEOUT_MS := 10000
const SETTLE_FRAMES := 2
const MIN_PROGRESS := 0.15
const STUCK_SECONDS := 2.0
const SUMMARY_SECONDS := 30.0
const TEST_FLOOR := Vector3(40, 1, 40)
const TEST_WALL := Vector3(10, 5, 10)
const TEST_LANE := Rect2(-8, -16, 16, 5)
const TEST_START := Vector3(-14, 0, 0)
const TEST_GOAL := Vector3(14, 0, 0)


class Watch:
	var agent: NavigationAgent3D
	var anchor: Vector3
	var seconds := 0.0
	var reported := false
	var frame := 0

	func reset(pos: Vector3) -> void:
		anchor = pos
		seconds = 0.0
		reported = false


var _region: NavigationRegion3D
var _busy := false
var _rooms_ready := false
var _started_ms := 0
var _watches: Dictionary[int, Watch] = {}
var _stuck := 0
var _max_s := 0.0
var _summary_elapsed := 0.0


func _ready() -> void:
	add_to_group("hub_nav")
	_region = NavigationRegion3D.new()
	_region.name = "HubRegion"
	add_child(_region)
	if auto_bake:
		bake.call_deferred()


func get_region() -> NavigationRegion3D:
	return _region


func _on_rooms_ready(_count: int) -> void:
	_rooms_ready = true


func bake() -> void:
	if _busy or not is_inside_tree():
		return
	_busy = true
	set_meta("level_ready", false)
	var tree := get_tree()
	var deadline := Time.get_ticks_msec() + READY_TIMEOUT_MS
	var rooms: Node
	while not _rooms_ready and Time.get_ticks_msec() < deadline:
		if not is_instance_valid(rooms):
			rooms = tree.get_first_node_in_group("hub_rooms")
			if rooms != null:
				if rooms.has_signal("rooms_ready") and not rooms.is_connected("rooms_ready", _on_rooms_ready):
					rooms.connect("rooms_ready", _on_rooms_ready, CONNECT_ONE_SHOT)
				if rooms.has_method("loaded") and not rooms.call("loaded").is_empty():
					_rooms_ready = true
					break
		await tree.process_frame
		if not is_inside_tree():
			return
	for i in SETTLE_FRAMES:
		await tree.process_frame
		if not is_inside_tree():
			return

	_started_ms = Time.get_ticks_msec()
	var scene := tree.current_scene
	if scene == null:
		scene = get_parent()
	var nav_map := get_world_3d().navigation_map
	_configure_map(nav_map)
	var mesh := _new_mesh()
	var source := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(mesh, source, scene)
	for lane: Rect2 in LANES:
		_carve(source, lane)
	NavigationServer3D.bake_from_source_geometry_data_async(mesh, source, _on_baked.bind(mesh, nav_map))


static func _configure_map(nav_map: RID) -> void:
	NavigationServer3D.map_set_cell_size(nav_map, CELL_SIZE)
	NavigationServer3D.map_set_cell_height(nav_map, CELL_HEIGHT)


static func _new_mesh() -> NavigationMesh:
	var mesh := NavigationMesh.new()
	mesh.cell_size = CELL_SIZE
	mesh.cell_height = CELL_HEIGHT
	mesh.agent_radius = AGENT_RADIUS
	mesh.agent_height = AGENT_HEIGHT
	mesh.agent_max_climb = MAX_CLIMB
	mesh.agent_max_slope = MAX_SLOPE
	mesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	mesh.geometry_source_geometry_mode = NavigationMesh.SOURCE_GEOMETRY_ROOT_NODE_CHILDREN
	# Only permanent world colliders. Moving door leaves use their own layer.
	mesh.geometry_collision_mask = WORLD_LAYER
	mesh.filter_baking_aabb = BOUNDS
	return mesh


static func _carve(source: NavigationMeshSourceGeometryData3D, lane: Rect2) -> void:
	# Round outward so rasterization cannot leave a strip inside the lane.
	var bounds := lane.grow(CELL_SIZE)
	var low := bounds.position
	var high := bounds.end
	var vertices := PackedVector3Array([
		Vector3(low.x, 0, low.y), Vector3(high.x, 0, low.y),
		Vector3(high.x, 0, high.y), Vector3(low.x, 0, high.y),
	])
	source.add_projected_obstruction(vertices, BOUNDS.position.y, CARVE_HEIGHT, true)


static func _lanes_clear(mesh: NavigationMesh, lanes: Array) -> bool:
	for vertex in mesh.vertices:
		for lane: Rect2 in lanes:
			if lane.has_point(Vector2(vertex.x, vertex.z)):
				return false
	return true


static func _path(nav_map: RID, start: Vector3, goal: Vector3) -> PackedVector3Array:
	var outside := NavigationServer3D.map_get_closest_point(nav_map, start)
	var inside := NavigationServer3D.map_get_closest_point(nav_map, goal)
	var path := NavigationServer3D.map_get_path(nav_map, outside, inside, true)
	if path.is_empty() or path[-1].distance_to(inside) > GOAL_TOLERANCE:
		return PackedVector3Array()
	return path


func _on_baked(mesh: NavigationMesh, nav_map: RID) -> void:
	if not is_inside_tree():
		return
	var elapsed := Time.get_ticks_msec() - _started_ms
	var polys := mesh.get_polygon_count()
	var clear := _lanes_clear(mesh, LANES)
	_region.navigation_mesh = mesh
	var passed := 0
	if polys > 0:
		# A completed bake may precede publication of the new map iteration.
		var deadline := Time.get_ticks_msec() + READY_TIMEOUT_MS
		var sample := mesh.vertices[mesh.get_polygon(0)[0]]
		while Time.get_ticks_msec() < deadline:
			await get_tree().physics_frame
			if not is_inside_tree():
				return
			if NavigationServer3D.map_get_iteration_id(nav_map) == 0:
				continue
			if NavigationServer3D.map_get_closest_point_owner(nav_map, sample) == _region.get_rid():
				for door: Dictionary in DOORS:
					if not _path(nav_map, door.outside, door.inside).is_empty():
						passed += 1
				break
	var doors_ok := passed == DOORS.size()
	print("HUB_NAV polys=%d bake_ms=%d doors_ok=%s (%d/%d) lanes_clear=%s" % [
		polys, elapsed, doors_ok, passed, DOORS.size(), clear])
	_busy = false
	set_meta("level_ready", true)
	nav_ready.emit(polys > 0 and doors_ok and clear)


func _physics_process(delta: float) -> void:
	var frame := Engine.get_physics_frames()
	for node in get_tree().get_nodes_in_group("nav_actor"):
		if node is Node3D:
			_track(node, frame, delta)
	for id in _watches.keys():
		if _watches[id].frame != frame:
			_watches.erase(id)
	_summary_elapsed += delta
	if _summary_elapsed >= SUMMARY_SECONDS:
		_summary_elapsed -= SUMMARY_SECONDS
		print_summary()


func _track(actor: Node3D, frame: int, delta: float) -> void:
	var id := actor.get_instance_id()
	var watch: Watch = _watches.get(id)
	var pos := actor.global_position
	if watch == null or not is_instance_valid(watch.agent) or watch.agent.get_parent() != actor:
		var agents := actor.find_children("*", "NavigationAgent3D", false, false)
		if agents.is_empty():
			return
		watch = Watch.new()
		watch.agent = agents[0] as NavigationAgent3D
		watch.reset(pos)
		_watches[id] = watch
	watch.frame = frame
	if actor.get_meta("nav_paused", false) or watch.agent.is_navigation_finished():
		watch.reset(pos)
		return
	if pos.distance_to(watch.anchor) >= MIN_PROGRESS:
		watch.reset(pos)
		return
	watch.seconds += delta
	if watch.seconds < STUCK_SECONDS and not is_equal_approx(watch.seconds, STUCK_SECONDS):
		return
	_max_s = maxf(_max_s, watch.seconds)
	if not watch.reported:
		watch.reported = true
		_stuck += 1
		print("NAV_STUCK name=%s at=(%.1f, %.1f, %.1f) s=%.1f" % [
			actor.name, pos.x, pos.y, pos.z, watch.seconds])


func report() -> Dictionary:
	return {"stuck": _stuck, "max_s": _max_s}


func print_summary() -> void:
	print("NAV_STUCK stuck=%d max_s=%.1f" % [_stuck, _max_s])


func _exit_tree() -> void:
	print_summary()


static func _test_box(root: Node3D, size: Vector3, center: Vector3) -> void:
	var body := StaticBody3D.new()
	body.position = center
	var shape := BoxShape3D.new()
	shape.size = size
	var collider := CollisionShape3D.new()
	collider.shape = shape
	body.add_child(collider)
	root.add_child(body)


static func self_test() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return false
	var arena := Node3D.new()
	_test_box(arena, TEST_FLOOR, Vector3.DOWN * TEST_FLOOR.y * 0.5)
	_test_box(arena, TEST_WALL, Vector3.UP * TEST_WALL.y * 0.5)
	tree.root.add_child(arena)
	var mesh := _new_mesh()
	var source := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(mesh, source, arena)
	_carve(source, TEST_LANE)
	NavigationServer3D.bake_from_source_geometry_data(mesh, source)
	arena.free()
	if mesh.get_polygon_count() == 0 or not _lanes_clear(mesh, [TEST_LANE]):
		return false

	var nav_map := NavigationServer3D.map_create()
	_configure_map(nav_map)
	NavigationServer3D.map_set_active(nav_map, true)
	NavigationServer3D.map_set_use_async_iterations(nav_map, false)
	var region := NavigationServer3D.region_create()
	NavigationServer3D.region_set_use_async_iterations(region, false)
	NavigationServer3D.region_set_navigation_mesh(region, mesh)
	NavigationServer3D.region_set_map(region, nav_map)
	NavigationServer3D.map_force_update(nav_map)
	var path := _path(nav_map, TEST_START, TEST_GOAL)
	var ok := path.size() > 2 and path[-1].distance_to(TEST_GOAL) <= GOAL_TOLERANCE
	NavigationServer3D.free_rid(region)
	NavigationServer3D.free_rid(nav_map)
	return ok
