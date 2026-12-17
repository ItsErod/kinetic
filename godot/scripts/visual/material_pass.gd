extends Node

const LIB_PATH := "res://scripts/visual/material_lib.gd"
const SKIP_LAYERS := (1 << 17) | (1 << 19)
const SKIP_GROUPS := [&"no_material_pass", &"viewmodel", &"soldier", &"tablet", &"weapon", &"neon", &"glass", &"sky"]
const METAL_NAMES := ["rail", "beam", "girder", "pipe", "duct", "catwalk", "strut"]
const METALS := ["metal_painted", "metal_stained", "metal_rusty"]
const CRATES := ["plastic_dark", "wood_pallet"]
const FLOOR_WIDTH := 2.0
const FLOOR_FLATNESS := 0.25
const FLOOR_TOLERANCE := 0.25
const WALL_HEIGHT := 3.0
const DARK_LUMA := 0.25
const OLD_WEIGHT := 0.35
## i01i hero upgrade: meshes in these groups (or under them) are wall run surfaces and get 1024 px per m sets.
const WALLRUN_GROUPS := [&"wallrun", &"wallrun_strip_marker"]
## Player path anchors: points or bodies the player moves along. Meshes within HERO_RADIUS of one go hero.
const PATH_GROUPS := [&"wallrun_strip_marker", &"wallrun", &"player_path", &"player_spawn", &"course_start", &"vault", &"mantle", &"slide", &"ramp", &"rail", &"block"]
const HERO_RADIUS := 2.0
const ORIGINAL_COLOR := &"_material_pass_original_color"
const TEST_FLOOR := Vector3(6, 0.2, 6)
const TEST_WALL := Vector3(1, 4, 1)

var _lib: Resource


func _ready() -> void:
	add_to_group("material_pass")
	await get_tree().process_frame
	await get_tree().process_frame
	if not _load_library():
		print("MATERIAL_PASS skipped: no material_lib")
		return
	get_tree().node_added.connect(_watch_builder)
	_apply_world()


func _load_library() -> bool:
	if _lib == null and ResourceLoader.exists(LIB_PATH):
		_lib = load(LIB_PATH)
	return _lib != null and _lib.has_method("get_material")


func _watch_builder(node: Node) -> void:
	if not node.has_signal(&"level_built"):
		return
	for info in node.get_signal_list():
		if info.name == &"level_built":
			var callback := _apply_world
			if not info.args.is_empty():
				callback = callback.unbind(info.args.size())
			if not node.is_connected(&"level_built", callback):
				node.connect(&"level_built", callback, CONNECT_DEFERRED)
			return


func _apply_world() -> void:
	if not is_inside_tree():
		return
	var counts := run_on(get_tree().root)
	print("MATERIAL_PASS meshes={meshes} tagged={tagged} heuristic={heuristic} skipped={skipped} textured_sets={textured_sets} fallback_sets={fallback_sets} hero={hero} hero_sets={hero_sets}".format(counts))


func run_on(root: Node) -> Dictionary:
	var counts := {"meshes": 0, "tagged": 0, "heuristic": 0, "skipped": 0, "textured_sets": 0, "fallback_sets": 0, "hero": 0, "hero_sets": 0}
	if root == null or not _load_library():
		return counts
	var used := {}
	var heroes := {}
	var anchors := _path_anchors(root)
	var pending: Array[Node] = [root]
	while not pending.is_empty():
		var node: Node = pending.pop_back()
		pending.append_array(node.get_children(true))
		if is_inside_tree():
			_watch_builder(node)
		if node is MeshInstance3D:
			counts.meshes += 1
			if not _paint(node, counts, used, anchors, heroes):
				counts.skipped += 1
	for surface in used:
		if _lib.has_method("has_set") and _lib.has_set(surface):
			counts.textured_sets += 1
		else:
			counts.fallback_sets += 1
	for surface in heroes:
		if _lib.has_method("has_hero_set") and _lib.has_hero_set(surface):
			counts.hero_sets += 1
	return counts


## World boxes of the player path, grown by HERO_RADIUS: path marker points and parkour piece bodies.
func _path_anchors(root: Node) -> Array[AABB]:
	var boxes: Array[AABB] = []
	if not root.is_inside_tree():
		return boxes
	var seen := {}
	for group in PATH_GROUPS:
		for node in root.get_tree().get_nodes_in_group(group):
			if seen.has(node) or not node is Node3D or not (node == root or root.is_ancestor_of(node)):
				continue
			seen[node] = true
			var box := _world_box(node)
			boxes.append(box.grow(HERO_RADIUS))
	return boxes


## World AABB of a node and its MeshInstance3D children; a bare point for markers.
static func _world_box(node: Node3D) -> AABB:
	var box := AABB(node.global_position, Vector3.ZERO)
	var pending: Array[Node] = [node]
	while not pending.is_empty():
		var item: Node = pending.pop_back()
		pending.append_array(item.get_children())
		if item is MeshInstance3D and item.mesh != null:
			box = box.merge(item.global_transform * item.mesh.get_aabb())
	return box


static func _in_groups(item: Node, groups: Array) -> bool:
	var ancestor: Node = item
	while ancestor != null:
		for group in groups:
			if ancestor.is_in_group(group):
				return true
		ancestor = ancestor.get_parent()
	return false


func _is_hero(item: MeshInstance3D, anchors: Array[AABB]) -> bool:
	if _in_groups(item, WALLRUN_GROUPS):
		return true
	if anchors.is_empty() or not item.is_inside_tree():
		return false
	var box := item.global_transform * item.mesh.get_aabb()
	for anchor in anchors:
		if anchor.intersects(box):
			return true
	return false


func _paint(item: MeshInstance3D, counts: Dictionary, used: Dictionary, anchors: Array[AABB] = [], heroes: Dictionary = {}) -> bool:
	if item.mesh == null or item.layers & SKIP_LAYERS or item.material_override is ShaderMaterial:
		return false
	var ancestor: Node = item
	while ancestor != null:
		for group in ancestor.get_groups():
			if group in SKIP_GROUPS:
				return false
		ancestor = ancestor.get_parent()
	var label := String(item.name).to_lower()
	if label == "sky" or label.begins_with("sky_") or label.begins_with("skydome") or label.begins_with("skybox") or label.begins_with("skysphere"):
		return false

	var old := item.material_override as BaseMaterial3D
	if old == null:
		for index in item.mesh.get_surface_count():
			var active := item.get_active_material(index) as BaseMaterial3D
			if active != null and active.emission_enabled:
				return false
			if old == null:
				old = active
	if old != null and old.emission_enabled:
		return false
	var color := Color.WHITE
	if old != null:
		color = old.get_meta(ORIGINAL_COLOR, old.albedo_color)
	var surface := _tag(item)
	var tagged := not surface.is_empty()
	if not tagged:
		surface = _guess(item, label, color)
	var base: BaseMaterial3D = null
	if _lib.has_method("get_hero_material") and _lib.has_hero(surface) and _is_hero(item, anchors):
		base = _lib.get_hero_material(surface) as BaseMaterial3D
		if base != null:
			heroes[surface] = true
			counts.hero += 1
	if base == null:
		base = _lib.get_material(surface) as BaseMaterial3D
	if base == null:
		return false
	var material := base.duplicate() as BaseMaterial3D
	material.set_meta(ORIGINAL_COLOR, color)
	material.albedo_color = base.albedo_color.lerp(color, OLD_WEIGHT)
	item.material_override = material
	used[surface] = true
	counts["tagged" if tagged else "heuristic"] += 1
	return true


static func _tag(item: MeshInstance3D) -> String:
	var sources := [item, item.get_parent()]
	for source in sources:
		if source != null and source.has_meta(&"surface"):
			var surface := str(source.get_meta(&"surface")).strip_edges()
			if not surface.is_empty():
				return surface
	for source in sources:
		if source != null:
			for group in source.get_groups():
				var tag := String(group)
				if tag.begins_with("surf_") and tag != "surf_":
					return tag.trim_prefix("surf_")
	return ""


static func _guess(item: MeshInstance3D, label: String, color: Color) -> String:
	var world := item.global_transform if item.is_inside_tree() else item.transform
	if item.mesh is BoxMesh:
		var bounds := world * item.mesh.get_aabb()
		var width := minf(bounds.size.x, bounds.size.z)
		if width >= FLOOR_WIDTH and bounds.size.y <= width * FLOOR_FLATNESS and absf(bounds.end.y) <= FLOOR_TOLERANCE:
			return "concrete_floor"
		if bounds.size.y > WALL_HEIGHT:
			return "concrete_wall"
	var seed_value := hash(world.origin.round())
	for keyword in METAL_NAMES:
		if keyword in label:
			return METALS[posmod(seed_value, METALS.size())]
	if "crate" in label or "box" in label:
		return CRATES[posmod(seed_value, CRATES.size())]
	return "gunmetal" if color.get_luminance() < DARK_LUMA else "concrete_wall"


static func _test_box(root: Node, size: Vector3) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	item.mesh = box
	root.add_child(item)
	return item


static func self_test() -> bool:
	var root := Node3D.new()
	var slab := _test_box(root, TEST_FLOOR)
	slab.set_meta(&"surface", "concrete_floor")
	var wall := _test_box(root, TEST_WALL)
	var runner := _test_box(root, TEST_WALL)
	runner.add_to_group(&"wallrun")
	var light := _test_box(root, Vector3.ONE)
	var glow := StandardMaterial3D.new()
	glow.emission_enabled = true
	light.mesh.surface_set_material(0, glow)
	var painter := new()
	var counts: Dictionary = painter.run_on(root)
	var ok := slab.material_override != null and wall.material_override != null and light.material_override == null
	ok = ok and runner.material_override != null and (runner.material_override as BaseMaterial3D).detail_enabled
	ok = ok and not (wall.material_override as BaseMaterial3D).detail_enabled
	ok = ok and counts.tagged == 1 and counts.heuristic == 2 and counts.skipped == 1 and counts.hero == 1
	root.free()
	painter.free()
	return ok
