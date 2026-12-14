extends Node3D
## Interior LED channels, skirting and entrance trim.

const HubRooms = preload("res://scripts/hub/hub_rooms.gd")
const Fixtures = preload("res://scripts/visual/practical_fixtures.gd")
const RED := Color(1.0, 0.12, 0.08)
const BLUE := Color(0.10, 0.32, 1.0)
const GUNMETAL := Color(0.16, 0.16, 0.17)
const METALLIC := 0.85
const ROUGHNESS := 0.35
const READY_TIMEOUT := 10.0
const FALLBACK_HEIGHT := 4.5
const RAY_START := 2.8
const EDGE := 0.03
const CHANNEL := 0.06
const DROP := 0.02
const BASE_HEIGHT := 0.15
const BASE_DEPTH := 0.02
const FRAME_WIDTH := 0.04
const FRAME_HEIGHT := 2.8
const EDGE_ENERGY := 8.0
const BASE_ENERGY := 6.0
const LIGHT_STEP := 4.0
const SPARSE_STEP := 6.0
const LIGHT_ENERGY := 0.8
const LIGHT_RADIUS := 5.0
const LIGHT_INSET := 0.15

# Door wall, opening along that wall, shell thickness and inside face of jamb.
# The armory's local z = 12..15 becomes x = 32..35 after ARMORY_TRANSFORM.
const ROOMS := {
	"Armory": {"wall": SIDE_BOTTOM, "gap": Vector2(32, 35), "shell": 0.3, "jamb": 0.39},
	"Briefing": {"wall": SIDE_RIGHT, "gap": Vector2(-18, -15), "shell": 0.2, "jamb": 0.32},
	"TeamLocker": {"wall": SIDE_RIGHT, "gap": Vector2(-42, -39), "shell": 0.2, "jamb": 0.26},
}

var _color := RED
var _bright := StandardMaterial3D.new()
var _base := StandardMaterial3D.new()
var _metal := StandardMaterial3D.new()
var _lights: Array[OmniLight3D] = []
var _runs: Array[Vector3] = []
var _length := 0.0
var _strips := 0
var _rooms_ready := false


func _init() -> void:
	_metal.albedo_color = GUNMETAL
	_metal.metallic = METALLIC
	_metal.roughness = ROUGHNESS
	_bright.emission_enabled = true
	_bright.emission_energy_multiplier = EDGE_ENERGY
	_base.emission_enabled = true
	_base.emission_energy_multiplier = BASE_ENERGY
	set_team("red")


func set_team(team: String) -> void:
	_color = BLUE if team.to_lower() == "blue" else RED
	for material in [_bright, _base]:
		material.albedo_color = _color
		material.emission = _color
	for light in _lights:
		if is_instance_valid(light):
			light.light_color = _color


func _ready() -> void:
	add_to_group("hub_team_emissives")
	var tree := get_tree()
	var rooms := tree.get_first_node_in_group("hub_rooms")
	if rooms != null and rooms.has_signal("rooms_ready"):
		rooms.connect("rooms_ready", _on_rooms_ready, CONNECT_ONE_SHOT)
		var timeout := tree.create_timer(READY_TIMEOUT)
		while not _rooms_ready and timeout.time_left > 0.0:
			await tree.process_frame
			if not is_inside_tree():
				return
	else:
		await tree.process_frame
		await tree.process_frame
	await tree.physics_frame
	if not is_inside_tree() or is_queued_for_deletion():
		return
	for room: String in ROOMS:
		var area: Rect2 = HubRooms.KEEP_CLEAR[room]
		_build_room(room, area, _ceiling(area.get_center()))
	var existing := tree.root.find_children("*", "Light3D", true, false).size()
	_place_lights(Fixtures.LIGHT_LIMIT - existing)
	print("HUB_TEAM_EMISSIVES rooms=%d strips=%d lights=%d" % [ROOMS.size(), _strips, _lights.size()])


func _on_rooms_ready(_count: int) -> void:
	_rooms_ready = true


func _ceiling(center: Vector2) -> float:
	var world := get_world_3d()
	if world != null:
		var start := to_global(Vector3(center.x, RAY_START, center.y))
		var end := to_global(Vector3(center.x, HubRooms.WALL_HEIGHT, center.y))
		var query := PhysicsRayQueryParameters3D.create(start, end)
		var hit := world.direct_space_state.intersect_ray(query)
		if not hit.is_empty():
			return to_local(hit.position).y
	return FALLBACK_HEIGHT


func _build_room(room: String, area: Rect2, height: float) -> void:
	var layout: Dictionary = ROOMS[room]
	var inside := area.grow(-layout.shell)
	var gap: Vector2 = layout.gap
	for side in [SIDE_TOP, SIDE_BOTTOM, SIDE_LEFT, SIDE_RIGHT]:
		var along_x: bool = side == SIDE_TOP or side == SIDE_BOTTOM
		var axis := Vector3.RIGHT if along_x else Vector3.BACK
		var normal := Vector3.BACK if along_x else Vector3.RIGHT
		var low: bool = side == SIDE_TOP or side == SIDE_LEFT
		var inward := normal if low else -normal
		var corner := inside.position if low else inside.end
		var wall := normal * (corner.y if along_x else corner.x)
		var first := inside.position.x if along_x else inside.position.y
		var last := inside.end.x if along_x else inside.end.y
		var baseboard := along_x == (inside.size.x >= inside.size.y)
		if side == layout.wall:
			var frame: Vector3 = wall + inward * (layout.jamb - layout.shell + BASE_DEPTH * 0.5)
			var size := axis * FRAME_WIDTH + Vector3.UP * FRAME_HEIGHT + normal * BASE_DEPTH
			for edge in [gap.x - FRAME_WIDTH * 0.5, gap.y + FRAME_WIDTH * 0.5]:
				_box(frame + axis * edge + Vector3.UP * FRAME_HEIGHT * 0.5, size, _bright)
			_run(wall + axis * first, axis, inward, gap.x - first, height, baseboard)
			_run(wall + axis * gap.y, axis, inward, last - gap.y, height, baseboard)
		else:
			_run(wall + axis * first, axis, inward, last - first, height, baseboard)


func _run(start: Vector3, axis: Vector3, inward: Vector3, span: float, height: float, baseboard: bool) -> void:
	var mid := start + axis * (span * 0.5)
	var depth := inward.abs()
	var top := mid + Vector3.UP * height
	_box(top + inward * CHANNEL * 0.5 - Vector3.UP * DROP * 0.5,
		axis * span + depth * CHANNEL + Vector3.UP * DROP, _metal)
	_box(top + inward * CHANNEL * 0.5 - Vector3.UP * (DROP + EDGE * 0.5),
		axis * span + (depth + Vector3.UP) * EDGE, _bright)
	if baseboard:
		_box(mid + inward * BASE_DEPTH * 0.5 + Vector3.UP * BASE_HEIGHT,
			axis * span + depth * BASE_DEPTH + Vector3.UP * EDGE, _base)
	var origin := start + inward * LIGHT_INSET + Vector3.UP * (height - LIGHT_INSET)
	_runs.append(origin)
	_runs.append(origin + axis * span)
	_length += span


func _box(at: Vector3, size: Vector3, material: StandardMaterial3D) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var item := MeshInstance3D.new()
	item.mesh = mesh
	item.material_override = material
	item.position = at
	item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if material == _metal:
		item.set_meta("surface", "gunmetal")
	else:
		_strips += 1
	item.add_to_group("team_emissive")
	add_child(item)


func _place_lights(budget: int) -> void:
	if budget <= 0:
		return
	# Share a limited budget across the entire run so the last room still gets light.
	var count := roundi(_length / LIGHT_STEP)
	if count > budget:
		count = mini(budget, roundi(_length / SPARSE_STEP))
	if count == 0:
		return
	var step := _length / count
	var offset := step * 0.5
	for i in range(0, _runs.size(), 2):
		var start := _runs[i]
		var end := _runs[i + 1]
		var span := start.distance_to(end)
		while offset < span:
			var light := OmniLight3D.new()
			light.position = start.lerp(end, offset / span)
			light.light_color = _color
			light.light_energy = LIGHT_ENERGY
			light.omni_range = LIGHT_RADIUS
			light.shadow_enabled = false
			add_child(light)
			_lights.append(light)
			offset += step
		offset -= span


static func self_test() -> bool:
	var root := Node3D.new()
	var trim = new()
	root.add_child(trim)
	trim._build_room("Briefing", HubRooms.KEEP_CLEAR["Briefing"], FALLBACK_HEIGHT)
	trim._place_lights(Fixtures.LIGHT_LIMIT)
	var ok: bool = trim._strips == 10 and not trim._lights.is_empty()
	ok = ok and trim._bright.albedo_color == RED
	trim.set_team("blue")
	for child in trim.get_children():
		if child is MeshInstance3D:
			var material := child.material_override as StandardMaterial3D
			if material != trim._metal:
				ok = ok and material.emission_enabled and material.emission == BLUE and material.albedo_color == BLUE
		elif child is OmniLight3D:
			ok = ok and child.light_color == BLUE and not child.shadow_enabled
	root.free()
	return ok
