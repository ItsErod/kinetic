extends Node3D
## KINETIC tactical ping: a ray from the camera marks a spot in the world with a team colored marker and a live
## distance readout. Pings are team-only, expire after 8 s, and each player keeps at most 3 (oldest goes first).
## Wiring: add as a child of main. It joins group "ping_system".
## The local viewer is the first node in group "player"; only pings from the viewer's team are visible.
## A node's team is its meta "team", else a "team" property, else its team_red or team_blue group.
## Input: registers a "ping" action on the middle mouse button if no "ping" action exists yet (register_input).
## Other systems call ping(owner, camera) or ping_at(owner, position) and listen to ping_added and ping_removed.

signal ping_added(marker: Node3D, owner_node: Node, team: String)
signal ping_removed(marker: Node3D, reason: String)

const COLOR_RED := Color("#ff2a3a")
const COLOR_BLUE := Color("#2a7bff")
const COLOR_NEUTRAL := Color(1.0, 0.85, 0.3)

@export var lifetime := 8.0
@export var max_per_owner := 3
@export var max_range := 300.0
## Physics layers the ping ray hits.
@export_flags_3d_physics var ray_mask := 0xFFFFFFFF
@export var register_input := true
@export var marker_size := 0.35

# Each entry: {"marker": Node3D, "owner_id": int, "team": String, "age": float}
var _pings: Array[Dictionary] = []


func _init() -> void:
	add_to_group("ping_system")


func _ready() -> void:
	if register_input and not InputMap.has_action("ping"):
		InputMap.add_action("ping")
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_MIDDLE
		InputMap.action_add_event("ping", ev)


func _process(delta: float) -> void:
	tick(delta)


func _unhandled_input(event: InputEvent) -> void:
	if InputMap.has_action("ping") and event.is_action_pressed("ping"):
		var viewer := _viewer()
		if viewer != null:
			ping(viewer)


static func team_of(node: Node) -> String:
	if node == null:
		return ""
	if node.has_meta("team"):
		return str(node.get_meta("team"))
	var t: Variant = node.get("team")
	if t is String or t is StringName:
		return str(t)
	if node.is_in_group("team_red"):
		return "red"
	if node.is_in_group("team_blue"):
		return "blue"
	return ""


static func color_for(team: String) -> Color:
	if team == "red":
		return COLOR_RED
	if team == "blue":
		return COLOR_BLUE
	return COLOR_NEUTRAL


## Casts from the camera (or the viewport's camera) along its view and pings what it hits.
## Returns the marker, or null when nothing was hit.
func ping(owner_node: Node, camera: Camera3D = null) -> Node3D:
	if camera == null and is_inside_tree():
		camera = get_viewport().get_camera_3d()
	if camera == null or not camera.is_inside_tree():
		return null
	var from := camera.global_position
	var to := from + (-camera.global_basis.z) * max_range
	var hit := raycast(from, to, owner_node)
	if hit.is_empty():
		return null
	return ping_at(owner_node, hit["position"], hit["normal"])


## Ray query helper. Returns {} or a dictionary with "position", "normal" and "collider".
func raycast(from: Vector3, to: Vector3, exclude_owner: Node = null) -> Dictionary:
	if not is_inside_tree():
		return {}
	var space := get_world_3d().direct_space_state
	if space == null:
		return {}
	var q := PhysicsRayQueryParameters3D.create(from, to, ray_mask)
	if exclude_owner is CollisionObject3D:
		q.exclude = [(exclude_owner as CollisionObject3D).get_rid()]
	return space.intersect_ray(q)


## Places a ping directly (also used for pings that arrive from the network).
func ping_at(owner_node: Node, world_pos: Vector3, normal: Vector3 = Vector3.UP) -> Node3D:
	var owner_id := owner_node.get_instance_id() if owner_node != null else 0
	var team := team_of(owner_node)
	var mine: Array[Dictionary] = []
	for p in _pings:
		if p["owner_id"] == owner_id:
			mine.append(p)
	while mine.size() >= max_per_owner and max_per_owner > 0:
		var oldest: Dictionary = mine.pop_front()
		_remove(oldest, "replaced")
	var marker := _make_marker(team)
	add_child(marker)
	marker.global_position = world_pos + normal.normalized() * 0.05 if normal != Vector3.ZERO else world_pos
	var entry := {"marker": marker, "owner_id": owner_id, "team": team, "age": 0.0}
	_pings.append(entry)
	_refresh(entry)
	ping_added.emit(marker, owner_node, team)
	return marker


## Ages pings, removes expired ones and updates visibility and distance labels.
func tick(delta: float) -> void:
	for entry in _pings.duplicate():
		if not is_instance_valid(entry["marker"]):
			_pings.erase(entry)
			continue
		entry["age"] += delta
		if entry["age"] >= lifetime:
			_remove(entry, "expired")
		else:
			_refresh(entry)


func active_pings() -> Array[Node3D]:
	var out: Array[Node3D] = []
	for p in _pings:
		out.append(p["marker"])
	return out


func pings_for_team(team: String) -> Array[Node3D]:
	var out: Array[Node3D] = []
	for p in _pings:
		if p["team"] == team:
			out.append(p["marker"])
	return out


func count_for(owner_node: Node) -> int:
	var id := owner_node.get_instance_id() if owner_node != null else 0
	var n := 0
	for p in _pings:
		if p["owner_id"] == id:
			n += 1
	return n


func clear() -> void:
	for entry in _pings.duplicate():
		_remove(entry, "cleared")


## Text shown under a marker for a distance in meters.
static func distance_text(meters: float) -> String:
	return "%d m" % roundi(meters)


func _viewer() -> Node3D:
	if not is_inside_tree():
		return null
	var p := get_tree().get_first_node_in_group("player")
	return p if p is Node3D else null


func _refresh(entry: Dictionary) -> void:
	var marker: Node3D = entry["marker"]
	var viewer := _viewer()
	var viewer_team := team_of(viewer)
	# Team-only: hide other teams' pings from the local viewer. With no team known, show everything.
	marker.visible = viewer_team == "" or entry["team"] == "" or entry["team"] == viewer_team
	var label: Label3D = marker.get_node_or_null("Distance")
	if label and viewer != null and viewer.is_inside_tree():
		label.text = distance_text(viewer.global_position.distance_to(marker.global_position))
	var fade := clampf((lifetime - entry["age"]) / 1.0, 0.0, 1.0)
	if label:
		label.modulate.a = fade


func _remove(entry: Dictionary, reason: String) -> void:
	_pings.erase(entry)
	var marker: Variant = entry["marker"]
	if is_instance_valid(marker):
		ping_removed.emit(marker, reason)
		(marker as Node).queue_free()


func _make_marker(team: String) -> Node3D:
	var color := color_for(team)
	var root_node := Node3D.new()
	root_node.name = "Ping"
	root_node.set_meta("team", team)
	var mesh := PrismMesh.new()
	mesh.size = Vector3(marker_size, marker_size, marker_size)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.no_depth_test = true
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	mesh.material = mat
	var mi := MeshInstance3D.new()
	mi.name = "Icon"
	mi.mesh = mesh
	mi.rotation_degrees.z = 180.0
	mi.position.y = 0.6
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root_node.add_child(mi)
	var label := Label3D.new()
	label.name = "Distance"
	label.text = ""
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.fixed_size = true
	label.pixel_size = 0.0015
	label.font_size = 24
	label.outline_size = 6
	label.modulate = color
	label.position.y = 1.0
	root_node.add_child(label)
	return root_node
