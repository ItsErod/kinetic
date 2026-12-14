extends Node3D
## i08e and i08f (hub demo rooms delta): dresses the four API rooms (room_range, room_armory, room_team_locker,
## room_briefing) with what docs/kb/reviews/rooms-delta-dec14.md lists as missing, without touching their nodes.
## Each room gets an anchor that copies the room node's transform (found under the "hub_rooms" group), so room local
## coordinates line up with the merged files (the armory keeps its i06 local frame and hub_rooms' ARMORY_TRANSFORM).
## Every prop comes from an i03 prop id: res://scripts/world/prop_kit.gd (build_prop(id) or build(id)) first, then the
## local GLB res://assets/local/models/props/<id>/<id>.glb, then the beveled code fallback below (MeshKit rounded
## boxes, at least 3 parts each). Weapons come from game/weapon_models.gd when it exists.
## Team: the local team tints the locker (set_team), the briefing stripe (set_team), the locker wash strip and the
## mannequin; it is read again every second so a late team assignment still lands.
## Prints ROOM_DRESSING room=<id> added=N in_view=N hero=1 per room and ROOM_DRESSING_TOTAL rooms_below_min=N.

const MeshKit = preload("res://scripts/game/mesh_kit.gd")

const PROP_KIT := "res://scripts/world/prop_kit.gd"
const WEAPON_MODELS := "res://scripts/game/weapon_models.gd"
const LOCAL_GLB := "res://assets/local/models/props/%s/%s.glb"
const ROOMS := ["range", "armory", "locker", "briefing"]
const ROOM_NODES := {
	"range": "RoomRange", "armory": "RoomArmory", "locker": "RoomTeamLocker", "briefing": "RoomBriefing",
}
## Mirror of hub_rooms.gd ARMORY_TRANSFORM, used only when the armory node is not found (standalone self test).
const ARMORY_FALLBACK := Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(20, 0, 9))
## Doorways in room local space: position and the inward direction (gate 1.1 item 2 counts from here).
const DOORS := {
	"range": [Vector3(0, 0, 28), Vector3(0, 0, 1)],
	"armory": [Vector3(40.15, 0, 13.5), Vector3(1, 0, 0)],
	"locker": [Vector3(-40.1, 0, -40.5), Vector3(-1, 0, 0)],
	"briefing": [Vector3(-40.1, 0, -16.5), Vector3(-1, 0, 0)],
}
## Walk clearances in room local space that no collider of this file may touch (doorways, firing strip, armory aisle).
const CLEAR := [
	AABB(Vector3(-14, 0, 26), Vector3(28, 3, 3)),
	AABB(Vector3(38.8, 0, 12), Vector3(10.4, 3.1, 3)),
	AABB(Vector3(-42.5, 0, -42.2), Vector3(3, 3, 3.4)),
	AABB(Vector3(-42.5, 0, -18.2), Vector3(3, 3, 3.4)),
]
const MIN_IN_VIEW := 12
const VIEW_RANGE := 20.0
const VIEW_COS := 0.55
const LANES := [-8.0, -4.0, 0.0, 4.0, 8.0]
const PAPER_OFFSET := 1.3
const TURN_DEG := 6.0
const TURN_RADIUS := 4.0
const TEAM_POLL := 1.0
const RED := Color(0.69, 0.16, 0.16)
const BLUE := Color(0.18, 0.44, 0.82)
const INK := Color(0.68, 0.67, 0.61)
const DARK_INK := Color(0.16, 0.16, 0.17)
const NEUTRAL_LAMP := Color(1.0, 0.91, 0.8)
const PRACTICAL := Color(0.95, 0.94, 0.9)
const SKINS := {"BLACK": Color(0.1, 0.1, 0.105), "OLIVE": Color(0.3, 0.31, 0.24), "SAND": Color(0.55, 0.49, 0.37)}

var _mats: Dictionary = {}
var _box_cache: Dictionary = {}
var _cyl_cache: Dictionary = {}
var _anchors: Dictionary = {}
var _room_nodes: Dictionary = {}
var _added: Dictionary = {}
var _hero: Dictionary = {}
var _colliders: Array[AABB] = []
var _kit: Object = null
var _kit_checked := false
var _wm: Object = null
var _wm_checked := false
var _team := ""
var _team_lights: Array[Light3D] = []
var _turn: Node3D = null
var _mannequin: Node3D = null
var _poll := 0.0
var _player: Node3D = null


func _ready() -> void:
	add_to_group("room_dressing")
	_palette()
	_team = _local_team()
	_set_team_material(_team)
	for room: String in ROOMS:
		_anchors[room] = _make_anchor(room)
		_added[room] = []
		_hero[room] = false
	_dress_range()
	_dress_armory()
	_dress_locker()
	_dress_briefing()
	_apply_team(_team, true)
	var below := 0
	for room: String in ROOMS:
		var seen := in_view(room)
		if seen < MIN_IN_VIEW or not _hero[room]:
			below += 1
		print("ROOM_DRESSING room=%s added=%d in_view=%d hero=%d" % [room, _added[room].size(), seen, int(_hero[room])])
	print("ROOM_DRESSING_TOTAL rooms_below_min=%d" % below)


func _process(delta: float) -> void:
	_poll += delta
	if _poll >= TEAM_POLL:
		_poll = 0.0
		var team := _local_team()
		if team != _team:
			_apply_team(team, false)
	if not is_instance_valid(_turn):
		return
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Node3D if is_inside_tree() else null
	if _player != null and _player.is_inside_tree() and _turn.is_inside_tree():
		var d := _player.global_position - _turn.global_position
		d.y = 0.0
		if d.length() <= TURN_RADIUS:
			_turn.rotate_y(deg_to_rad(TURN_DEG) * delta)


## Number of this file's props in a room that sit within VIEW_RANGE of its doorway and inside the view cone.
func in_view(room: String) -> int:
	var door: Vector3 = DOORS[room][0]
	var inward: Vector3 = DOORS[room][1]
	var count := 0
	for prop: Node3D in _added[room]:
		var v: Vector3 = prop.transform.origin - door
		v.y = 0.0
		if v.length() <= VIEW_RANGE and v.length() > 0.5 and v.normalized().dot(inward) >= VIEW_COS:
			count += 1
	return count


func added(room: String) -> int:
	return _added[room].size()


# ---------------------------------------------------------------- setup

func _make_anchor(room: String) -> Node3D:
	var anchor := Node3D.new()
	anchor.name = "Dressing" + str(ROOM_NODES[room]).trim_prefix("Room")
	if room == "armory":
		anchor.transform = ARMORY_FALLBACK
	if is_inside_tree():
		var rooms := get_tree().get_first_node_in_group("hub_rooms")
		var node := rooms.get_node_or_null(str(ROOM_NODES[room])) if rooms != null else null
		if node is Node3D and (node as Node3D).is_inside_tree():
			_room_nodes[room] = node
			anchor.transform = global_transform.affine_inverse() * (node as Node3D).global_transform
	add_child(anchor)
	return anchor


func _palette() -> void:
	_finish("concrete_wall", Color(0.37, 0.37, 0.36))
	_finish("gunmetal", Color(0.16, 0.16, 0.17), 0.6)
	_finish("metal_stained", Color(0.33, 0.33, 0.32), 0.55)
	_finish("metal_painted", Color(0.30, 0.31, 0.27), 0.3)
	_finish("metal_rusty", Color(0.33, 0.25, 0.18), 0.25)
	_finish("wood_pallet", Color(0.30, 0.23, 0.16))
	_finish("cardboard", Color(0.42, 0.35, 0.25))
	_finish("rubber", Color(0.07, 0.07, 0.075))
	_finish("fabric_tech", Color(0.22, 0.22, 0.2))
	_finish("canvas", Color(0.32, 0.32, 0.27))
	_finish("plastic_dark", Color(0.12, 0.12, 0.12), 0.0, 0.55)
	_finish("aid_white", Color(0.6, 0.59, 0.55))
	_finish("paper", Color(0.8, 0.78, 0.72))
	_finish("amber_paint", Color(0.58, 0.45, 0.22))
	_finish("screen", Color(0.2, 0.21, 0.21), 0.0, 0.32, 0.45)
	_finish("bulb", PRACTICAL, 0.0, 0.5, 2.2)
	_finish("work_bulb", NEUTRAL_LAMP, 0.0, 0.5, 2.0)
	_finish("glass_dirty", Color(0.5, 0.5, 0.48, 0.22), 0.0, 0.18)
	_finish("scorch", Color(0.045, 0.04, 0.035, 0.75))
	_finish("stain", Color(0.2, 0.18, 0.14, 0.32))
	_finish("token_red", RED)
	_finish("token_blue", BLUE)
	_finish("team", RED, 0.0, 0.5, 2.4)
	for skin: String in SKINS:
		_finish("skin_" + skin.to_lower(), SKINS[skin], 0.3, 0.5)
	for key: String in ["glass_dirty", "scorch", "stain"]:
		_mats[key].transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_finish("paper_target", Color.WHITE)
	_mats["paper_target"].uv1_triplanar = false
	_mats["paper_target"].albedo_texture = _target_print()
	_finish("terrain_map", Color.WHITE)
	_mats["terrain_map"].uv1_triplanar = false
	_mats["terrain_map"].albedo_texture = _terrain_print()


func _finish(key: String, tint: Color, metal: float = 0.0, rough: float = -1.0, glow: float = 0.0) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.uv1_triplanar = true
	mat.metallic = metal
	mat.roughness = rough if rough >= 0.0 else 0.86 - metal * 0.5
	if glow > 0.0:
		mat.emission_enabled = true
		mat.emission = Color(tint.r, tint.g, tint.b)
		mat.emission_energy_multiplier = glow
	_mats[key] = mat


func _set_team_material(team: String) -> void:
	var tint := BLUE if team == "blue" else RED
	var mat: StandardMaterial3D = _mats["team"]
	mat.albedo_color = tint
	mat.emission = tint
	for light in _team_lights:
		if is_instance_valid(light):
			light.light_color = tint


func _apply_team(team: String, first: bool) -> void:
	_team = team
	_set_team_material(team)
	for room: String in ["locker", "briefing"]:
		var node: Node = _room_nodes.get(room)
		if node != null and is_instance_valid(node) and node.has_method("set_team"):
			node.call("set_team", team)
	if not first and is_instance_valid(_turn):
		_place_mannequin()


func _local_team() -> String:
	if not is_inside_tree():
		return "red"
	var p := get_tree().get_first_node_in_group("player")
	var team := ""
	if p != null:
		if p.has_meta("team"):
			team = str(p.get_meta("team"))
		elif "team" in p:
			team = str(p.get("team"))
		else:
			var tm := get_tree().get_first_node_in_group("team_manager")
			if tm != null and tm.has_method("team_of"):
				team = str(tm.call("team_of", p))
	return "blue" if team.to_lower() == "blue" else "red"


# ---------------------------------------------------------------- primitives

func _part(parent: Node3D, mesh: Mesh, pos: Vector3, key: String, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.rotation_degrees = rot
	mi.material_override = _mats[key]
	mi.set_meta("surface", key)
	if key in ["glass_dirty", "scorch", "stain", "screen", "bulb", "work_bulb", "team"]:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


## Beveled box (MeshKit rounded_box), cached per size and bevel.
func _rb(parent: Node3D, pos: Vector3, size: Vector3, key: String, rot: Vector3 = Vector3.ZERO,
		bevel: float = 0.012) -> MeshInstance3D:
	var id := "%.3f_%.3f_%.3f_%.3f" % [size.x, size.y, size.z, bevel]
	if not _box_cache.has(id):
		var st := MeshKit.begin()
		MeshKit.rounded_box(st, Transform3D.IDENTITY, size, bevel, 2)
		_box_cache[id] = MeshKit.finish(st)
	return _part(parent, _box_cache[id], pos, key, rot)


func _cy(parent: Node3D, pos: Vector3, radius: float, height: float, key: String, rot: Vector3 = Vector3.ZERO,
		bottom: float = -1.0) -> MeshInstance3D:
	var low := radius if bottom < 0.0 else bottom
	var id := "%.3f_%.3f_%.3f" % [radius, height, low]
	if not _cyl_cache.has(id):
		var mesh := CylinderMesh.new()
		mesh.top_radius = radius
		mesh.bottom_radius = low
		mesh.height = height
		mesh.radial_segments = 10 if radius < 0.05 else 24
		mesh.rings = 1
		_cyl_cache[id] = mesh
	return _part(parent, _cyl_cache[id], pos, key, rot)


func _ball(parent: Node3D, pos: Vector3, radius: float, key: String, squash: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var id := "ball_%.3f" % radius
	if not _cyl_cache.has(id):
		var mesh := SphereMesh.new()
		mesh.radius = radius
		mesh.height = radius * 2.0
		mesh.radial_segments = 14
		mesh.rings = 7
		_cyl_cache[id] = mesh
	var mi := _part(parent, _cyl_cache[id], pos, key)
	mi.scale = squash
	return mi


func _decal(parent: Node3D, pos: Vector3, size: Vector2, key: String, rot: Vector3) -> MeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = size
	return _part(parent, quad, pos, key, rot)


func _text(parent: Node3D, pos: Vector3, caption: String, px: float, tint: Color = INK) -> Label3D:
	var label := Label3D.new()
	label.text = caption
	label.pixel_size = px
	label.modulate = tint
	label.outline_size = 0
	label.shaded = true
	label.position = pos
	label.set_meta("surface", "lettering")
	parent.add_child(label)
	return label


func _omni(parent: Node3D, pos: Vector3, tint: Color, energy: float, reach: float) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.position = pos
	light.light_color = tint
	light.light_energy = energy
	light.omni_range = reach
	light.shadow_enabled = false
	parent.add_child(light)
	return light


## Static box collider in room local space, recorded so the self test can check the walk clearances.
func _solid(room: String, center: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.position = center
	var shape := BoxShape3D.new()
	shape.size = size
	var col := CollisionShape3D.new()
	col.shape = shape
	body.add_child(col)
	(_anchors[room] as Node3D).add_child(body)
	_colliders.append(AABB(center - size * 0.5, size))


# ---------------------------------------------------------------- prop ids

## One dressing prop by i03 id. yaw in degrees (local +Z faces into the room for wall props). arg is a length or width.
func _prop(room: String, id: String, pos: Vector3, yaw: float = 0.0, arg: float = 0.0) -> Node3D:
	var node := Node3D.new()
	node.name = id.to_pascal_case()
	node.position = pos
	node.rotation_degrees.y = yaw
	node.set_meta("prop_id", id)
	node.add_to_group("dressing")
	(_anchors[room] as Node3D).add_child(node, true)
	var model := _from_kit(id)
	if model != null:
		node.add_child(model)
		node.set_meta("source", "kit")
	else:
		_fallback(id, node, arg)
		node.set_meta("source", "code")
	_added[room].append(node)
	return node


func _from_kit(id: String) -> Node3D:
	if not _kit_checked:
		_kit_checked = true
		if ResourceLoader.exists(PROP_KIT):
			var script := load(PROP_KIT) as GDScript
			if script != null and script.can_instantiate():
				_kit = script.new()
				if _kit is Node:
					add_child(_kit as Node)
	if _kit != null:
		for method: String in ["build_prop", "build"]:
			if _kit.has_method(method):
				var made: Variant = _kit.call(method, id)
				if made is Node3D:
					return made as Node3D
				break
	var glb := LOCAL_GLB % [id, id]
	if ResourceLoader.exists(glb):
		var scene := load(glb) as PackedScene
		if scene != null:
			var inst := scene.instantiate() as Node3D
			if inst != null:
				return inst
	return null


func _weapon(id: String) -> Node3D:
	if not _wm_checked:
		_wm_checked = true
		if ResourceLoader.exists(WEAPON_MODELS):
			var script := load(WEAPON_MODELS) as GDScript
			if script != null and script.can_instantiate():
				_wm = script.new()
	if _wm != null and _wm.has_method("build_weapon"):
		var made: Variant = _wm.call("build_weapon", id, "")
		if made is Node3D:
			return made as Node3D
	return null


func _fallback(id: String, n: Node3D, arg: float) -> void:
	match id:
		"ammo_can_a", "ammo_can_b":
			var s := 1.0 if id == "ammo_can_a" else 0.66
			_rb(n, Vector3(0, 0.145 * s, 0), Vector3(0.5, 0.29, 0.29) * s, "metal_painted")
			_rb(n, Vector3(0, 0.305 * s, 0), Vector3(0.52, 0.04, 0.31) * s, "gunmetal")
			_rb(n, Vector3(0, 0.335 * s, 0), Vector3(0.2, 0.015, 0.04) * s, "metal_stained")
			_rb(n, Vector3(-0.2 * s, 0.24 * s, 0.152 * s), Vector3(0.05, 0.12, 0.02) * s, "metal_stained")
		"crate_steel":
			_rb(n, Vector3(0, 0.35, 0), Vector3(1.0, 0.66, 0.7), "gunmetal", Vector3.ZERO, 0.03)
			_rb(n, Vector3(0, 0.69, 0), Vector3(1.03, 0.05, 0.73), "metal_stained")
			for x in [-0.33, 0.0, 0.33]:
				for z in [-0.355, 0.355]:
					_rb(n, Vector3(x, 0.35, z), Vector3(0.05, 0.6, 0.02), "metal_stained")
			for x in [-0.51, 0.51]:
				_rb(n, Vector3(x, 0.5, 0), Vector3(0.03, 0.04, 0.22), "rubber")
		"crate_wood_a":
			_rb(n, Vector3(0, 0.3, 0), Vector3(0.9, 0.58, 0.6), "wood_pallet")
			for y in [0.1, 0.3, 0.5]:
				for z in [-0.305, 0.305]:
					_rb(n, Vector3(0, y, z), Vector3(0.86, 0.12, 0.02), "wood_pallet")
			for x in [-0.44, 0.44]:
				for z in [-0.29, 0.29]:
					_rb(n, Vector3(x, 0.3, z), Vector3(0.04, 0.6, 0.04), "metal_stained")
		"crate_plastic":
			_rb(n, Vector3(0, 0.21, 0), Vector3(0.6, 0.42, 0.45), "plastic_dark", Vector3.ZERO, 0.03)
			_rb(n, Vector3(0, 0.44, 0), Vector3(0.62, 0.04, 0.47), "plastic_dark")
			for x in [-0.31, 0.31]:
				_rb(n, Vector3(x, 0.33, 0), Vector3(0.02, 0.05, 0.16), "rubber")
		"fire_extinguisher":
			_rb(n, Vector3(0, 0.95, 0.015), Vector3(0.2, 0.34, 0.03), "metal_stained")
			_cy(n, Vector3(0, 0.78, 0.12), 0.085, 0.56, "plastic_dark")
			_cy(n, Vector3(0, 0.93, 0.12), 0.087, 0.03, "amber_paint")
			_cy(n, Vector3(0, 1.1, 0.12), 0.03, 0.1, "gunmetal")
			_rb(n, Vector3(0.03, 1.16, 0.12), Vector3(0.13, 0.02, 0.03), "gunmetal", Vector3(0, 0, -12))
			_cy(n, Vector3(0.08, 0.92, 0.17), 0.012, 0.36, "rubber", Vector3(0, 0, 8))
			_rb(n, Vector3(0, 1.5, 0.01), Vector3(0.22, 0.28, 0.015), "amber_paint")
		"first_aid_box":
			_rb(n, Vector3(0, 0, 0.07), Vector3(0.42, 0.32, 0.14), "aid_white", Vector3.ZERO, 0.02)
			_rb(n, Vector3(0, 0.12, 0.145), Vector3(0.43, 0.02, 0.01), "metal_stained")
			_rb(n, Vector3(0.18, 0, 0.145), Vector3(0.03, 0.06, 0.02), "gunmetal")
			_rb(n, Vector3(0, -0.02, 0.143), Vector3(0.1, 0.03, 0.004), "gunmetal")
			_rb(n, Vector3(0, -0.02, 0.143), Vector3(0.03, 0.1, 0.004), "gunmetal")
		"junction_box":
			_rb(n, Vector3(0, 0, 0.09), Vector3(0.4, 0.5, 0.18), "metal_painted")
			_rb(n, Vector3(0, 0, 0.185), Vector3(0.37, 0.47, 0.015), "metal_stained")
			_rb(n, Vector3(0.16, 0, 0.2), Vector3(0.03, 0.08, 0.02), "gunmetal")
			_cy(n, Vector3(-0.1, 0.65, 0.09), 0.025, 0.8, "gunmetal")
			_cy(n, Vector3(0.1, 0.65, 0.09), 0.02, 0.8, "rubber")
		"vent_grille_wall":
			_rb(n, Vector3(0, 0, 0.03), Vector3(0.9, 0.6, 0.06), "gunmetal")
			_rb(n, Vector3(0, 0, 0.005), Vector3(0.8, 0.5, 0.01), "rubber")
			for i in 7:
				_rb(n, Vector3(0, -0.21 + i * 0.07, 0.05), Vector3(0.82, 0.03, 0.05), "metal_stained", Vector3(-30, 0, 0), 0.004)
		"wall_sign_panel":
			var w := maxf(arg, 0.8)
			_rb(n, Vector3(0, 0, 0.045), Vector3(w, 0.53, 0.09), "gunmetal")
			_rb(n, Vector3(0, -0.2, 0.095), Vector3(w, 0.035, 0.012), "amber_paint")
			_rb(n, Vector3(0, 0.25, 0.095), Vector3(w, 0.02, 0.012), "metal_stained")
		"radio_set":
			_rb(n, Vector3(0, 0.1, 0), Vector3(0.34, 0.2, 0.18), "metal_painted", Vector3.ZERO, 0.015)
			_rb(n, Vector3(0, 0.1, 0.092), Vector3(0.3, 0.16, 0.01), "plastic_dark")
			for x in [-0.09, 0.0]:
				_cy(n, Vector3(x, 0.12, 0.1), 0.018, 0.025, "rubber", Vector3(90, 0, 0))
			_cy(n, Vector3(0.13, 0.42, -0.05), 0.005, 0.46, "gunmetal", Vector3(0, 0, -8))
			_rb(n, Vector3(0, 0.22, 0), Vector3(0.22, 0.02, 0.03), "gunmetal")
		"score_monitor":
			_rb(n, Vector3(0, 0.16, 0), Vector3(0.42, 0.32, 0.34), "metal_painted", Vector3.ZERO, 0.02)
			_rb(n, Vector3(0, 0.17, 0.17), Vector3(0.36, 0.26, 0.03), "rubber")
			_decal(n, Vector3(0, 0.17, 0.187), Vector2(0.3, 0.21), "screen", Vector3.ZERO)
			_rb(n, Vector3(0, 0.005, 0), Vector3(0.3, 0.01, 0.26), "rubber")
		"range_paper_target":
			for x in [-0.42, 0.42]:
				_rb(n, Vector3(x, 0.03, 0), Vector3(0.12, 0.06, 0.5), "rubber")
				_rb(n, Vector3(x * 0.9, 0.76, 0), Vector3(0.045, 1.46, 0.045), "wood_pallet")
			for y in [0.52, 1.48]:
				_rb(n, Vector3(0, y, 0), Vector3(0.84, 0.05, 0.05), "wood_pallet")
			_rb(n, Vector3(0, 1.0, -0.01), Vector3(0.66, 0.9, 0.012), "cardboard")
			_decal(n, Vector3(0, 1.0, 0.002), Vector2(0.62, 0.88), "paper_target", Vector3.ZERO)
		"target_winch":
			var length := maxf(arg, 4.0)
			_rb(n, Vector3.ZERO, Vector3(0.12, 0.1, length), "gunmetal")
			_rb(n, Vector3(0, 0.1, -length * 0.5 + 0.2), Vector3(0.3, 0.26, 0.32), "metal_painted")
			_cy(n, Vector3(0.18, 0.1, -length * 0.5 + 0.2), 0.08, 0.05, "metal_stained", Vector3(0, 0, 90))
			_rb(n, Vector3(0, -0.1, length * 0.5 - 2.2), Vector3(0.2, 0.1, 0.24), "metal_stained")
			_cy(n, Vector3(0, -0.95, length * 0.5 - 2.2), 0.006, 1.6, "rubber")
			for z in range(int(-length * 0.5) + 2, int(length * 0.5), 4):
				_cy(n, Vector3(0, 0.45, z), 0.012, 0.8, "gunmetal")
		"side_deflector":
			var span := maxf(arg, 4.0)
			_rb(n, Vector3(0, 1.6, 0.35), Vector3(span, 3.0, 0.06), "metal_stained", Vector3(-14, 0, 0), 0.01)
			for x in [-span * 0.5, 0.0, span * 0.5]:
				_rb(n, Vector3(x, 1.6, 0.12), Vector3(0.1, 3.2, 0.1), "gunmetal")
			_rb(n, Vector3(0, 0.04, 0.4), Vector3(span, 0.08, 0.3), "gunmetal")
		"sandbag_wall":
			var run := maxf(arg, 1.5)
			var count := int(run / 0.62)
			for row in 3:
				for i in count - row % 2:
					var x := -run * 0.5 + 0.31 + i * 0.62 + 0.31 * (row % 2)
					_ball(n, Vector3(x, 0.11 + row * 0.19, row * -0.03), 0.3, "canvas" if (i + row) % 3 else "fabric_tech",
						Vector3(1.0, 0.33, 0.62))
		"ear_hooks":
			_rb(n, Vector3(0, 0, 0.015), Vector3(0.8, 0.35, 0.03), "wood_pallet")
			for i in 4:
				_cy(n, Vector3(-0.3 + i * 0.2, 0.05, 0.08), 0.01, 0.1, "metal_stained", Vector3(90, 0, 0))
			for x in [-0.3, 0.1]:
				_rb(n, Vector3(x, 0.05, 0.12), Vector3(0.19, 0.03, 0.05), "rubber")
				for side in [-1.0, 1.0]:
					_cy(n, Vector3(x + side * 0.1, -0.1, 0.12), 0.07, 0.06, "amber_paint", Vector3(0, 0, 90))
		"target_cart":
			_rb(n, Vector3(0, 0.22, 0), Vector3(1.2, 0.05, 0.6), "metal_painted")
			for x in [-0.52, 0.52]:
				for z in [-0.24, 0.24]:
					_cy(n, Vector3(x, 0.09, z), 0.09, 0.05, "rubber", Vector3(90, 0, 0))
			_cy(n, Vector3(-0.62, 0.6, 0), 0.02, 0.6, "gunmetal", Vector3(90, 0, 0))
			for i in 3:
				_rb(n, Vector3(-0.3 + i * 0.3, 0.75, 0), Vector3(0.05, 1.0, 0.56), "wood_pallet", Vector3(0, 0, -8 + i * 5))
				_rb(n, Vector3(-0.27 + i * 0.3, 0.8, 0), Vector3(0.006, 0.82, 0.5), "paper", Vector3(0, 0, -8 + i * 5), 0.002)
		"scorch_decal":
			var size := maxf(arg, 0.6)
			_decal(n, Vector3(0, 0.012, 0), Vector2(size, size * 0.7), "scorch", Vector3(-90, 0, 0))
			_decal(n, Vector3(0.12, 0.014, 0.08), Vector2(size * 0.5, size * 0.4), "scorch", Vector3(-90, 37, 0))
			_decal(n, Vector3(-0.2, 0.016, -0.1), Vector2(size * 0.3, size * 0.25), "stain", Vector3(-90, 71, 0))
		"stain_decal":
			var tall := maxf(arg, 1.0)
			_decal(n, Vector3(0, 0, 0.01), Vector2(0.9, tall), "stain", Vector3.ZERO)
			_decal(n, Vector3(0.15, -tall * 0.25, 0.012), Vector2(0.35, tall * 0.6), "stain", Vector3.ZERO)
			_decal(n, Vector3(-0.2, tall * 0.4, 0.014), Vector2(1.2, 0.25), "stain", Vector3.ZERO)
		"cable_tray_run":
			var tray := maxf(arg, 2.0)
			_rb(n, Vector3.ZERO, Vector3(tray, 0.02, 0.36), "metal_stained", Vector3.ZERO, 0.004)
			for z in [-0.18, 0.18]:
				_rb(n, Vector3(0, 0.04, z), Vector3(tray, 0.08, 0.015), "metal_stained", Vector3.ZERO, 0.004)
			for i in 3:
				_cy(n, Vector3(0, 0.035, -0.09 + i * 0.09), 0.025, tray, "rubber" if i != 1 else "plastic_dark", Vector3(0, 0, 90))
			for x in range(int(-tray * 0.5) + 1, int(tray * 0.5), 2):
				_cy(n, Vector3(x, 0.3, 0), 0.01, 0.6, "gunmetal")
		"conduit_run":
			var pipe := maxf(arg, 2.0)
			for z in [0.06, 0.16]:
				_cy(n, Vector3(0, 0, z), 0.03, pipe, "gunmetal", Vector3(0, 0, 90))
			for x in range(int(-pipe * 0.5) + 1, int(pipe * 0.5), 2):
				_rb(n, Vector3(x, 0, 0.1), Vector3(0.06, 0.12, 0.2), "metal_stained")
		"knife_board", "sights_board", "skins_board":
			var bw := 1.2 if id == "knife_board" else 1.6
			var bh := 0.6 if id == "knife_board" else 1.0
			_rb(n, Vector3(0, 0, 0.025), Vector3(bw, bh, 0.05), "metal_painted")
			_rb(n, Vector3(0, bh * 0.5 - 0.02, 0.055), Vector3(bw, 0.04, 0.02), "metal_stained")
			_rb(n, Vector3(0, -bh * 0.5 + 0.02, 0.055), Vector3(bw, 0.04, 0.02), "metal_stained")
		"display_table":
			_rb(n, Vector3(0, 0.88, 0), Vector3(3.0, 0.06, 1.2), "metal_stained", Vector3.ZERO, 0.01)
			for x in [-1.42, 1.42]:
				for z in [-0.54, 0.54]:
					_rb(n, Vector3(x, 0.43, z), Vector3(0.06, 0.86, 0.06), "gunmetal")
			_rb(n, Vector3(0, 0.25, 0), Vector3(2.8, 0.04, 1.05), "gunmetal")
			_rb(n, Vector3(0, 0.915, 0), Vector3(1.7, 0.008, 0.75), "rubber", Vector3.ZERO, 0.003)
		"caged_lamp":
			_rb(n, Vector3(0, 0, 0.02), Vector3(0.18, 0.18, 0.04), "gunmetal")
			_ball(n, Vector3(0, 0, 0.14), 0.06, "bulb")
			for i in 4:
				_cy(n, Vector3(0, 0, 0.07 + i * 0.05), 0.09 - i * 0.012, 0.006, "gunmetal", Vector3(90, 0, 0))
			for a in 4:
				_rb(n, Vector3(0.085 * cos(a * PI * 0.5), 0.085 * sin(a * PI * 0.5), 0.14), Vector3(0.008, 0.008, 0.18), "gunmetal")
		"gun_case":
			_rb(n, Vector3(0, 0.07, 0), Vector3(1.1, 0.13, 0.38), "plastic_dark", Vector3.ZERO, 0.03)
			for x in [-0.35, 0.35]:
				_rb(n, Vector3(x, 0.08, 0.195), Vector3(0.06, 0.05, 0.02), "gunmetal")
			_rb(n, Vector3(0, 0.08, 0.21), Vector3(0.18, 0.025, 0.03), "rubber")
			_rb(n, Vector3(0, 0.07, 0), Vector3(1.11, 0.01, 0.39), "rubber", Vector3.ZERO, 0.003)
		"plinth":
			_cy(n, Vector3(0, 0.1, 0), 0.8, 0.2, "gunmetal")
			_cy(n, Vector3(0, 0.205, 0), 0.82, 0.02, "metal_stained")
			_cy(n, Vector3(0, 0.22, 0), 0.74, 0.012, "rubber")
			_rb(n, Vector3(0, 0.1, 0.8), Vector3(0.36, 0.1, 0.02), "metal_stained")
		"gym_bag":
			_rb(n, Vector3(0, 0.15, 0), Vector3(0.62, 0.3, 0.32), "fabric_tech", Vector3.ZERO, 0.09)
			_rb(n, Vector3(0, 0.3, 0), Vector3(0.5, 0.012, 0.02), "gunmetal", Vector3.ZERO, 0.004)
			_cy(n, Vector3(0, 0.36, 0), 0.012, 0.3, "rubber", Vector3(0, 0, 90))
			for x in [-0.15, 0.15]:
				_rb(n, Vector3(x, 0.15, 0.165), Vector3(0.04, 0.28, 0.012), "rubber", Vector3.ZERO, 0.004)
		"duffel":
			_cy(n, Vector3(0, 0.18, 0), 0.18, 0.7, "canvas", Vector3(90, 0, 0))
			for z in [-0.35, 0.35]:
				_ball(n, Vector3(0, 0.18, z), 0.18, "canvas", Vector3(1, 1, 0.45))
			_rb(n, Vector3(0, 0.36, 0), Vector3(0.05, 0.01, 0.6), "rubber", Vector3.ZERO, 0.003)
		"towel":
			_rb(n, Vector3(0, 0.006, 0), Vector3(0.45, 0.012, 0.5), "aid_white", Vector3(0, 0, 0), 0.004)
			_rb(n, Vector3(0.24, -0.16, 0), Vector3(0.012, 0.34, 0.5), "aid_white", Vector3(0, 0, 6), 0.004)
			_rb(n, Vector3(0, 0.014, 0.18), Vector3(0.42, 0.006, 0.04), "fabric_tech", Vector3.ZERO, 0.002)
		"water_bottles":
			for i in 3:
				var p := Vector3(-0.09 + i * 0.09, 0, 0.03 * sin(i * 2.0))
				_cy(n, p + Vector3(0, 0.11, 0), 0.035, 0.22, "glass_dirty")
				_cy(n, p + Vector3(0, 0.235, 0), 0.02, 0.03, "plastic_dark")
		"trash_can":
			_cy(n, Vector3(0, 0.35, 0), 0.26, 0.7, "metal_painted", Vector3.ZERO, 0.23)
			_cy(n, Vector3(0, 0.7, 0), 0.275, 0.03, "metal_stained")
			_rb(n, Vector3(0.2, 0.36, 0.12), Vector3(0.08, 0.18, 0.1), "metal_painted", Vector3(0, -30, 12))
			_ball(n, Vector3(0.05, 0.74, -0.04), 0.07, "paper", Vector3(1, 0.8, 1))
			_ball(n, Vector3(-0.42, 0.05, 0.1), 0.05, "paper")
		"footlocker":
			_rb(n, Vector3(0, 0.21, 0), Vector3(0.9, 0.42, 0.5), "metal_painted", Vector3.ZERO, 0.02)
			_rb(n, Vector3(0, 0.435, 0), Vector3(0.92, 0.04, 0.52), "metal_painted")
			for x in [-0.44, 0.44]:
				for z in [-0.24, 0.24]:
					_rb(n, Vector3(x, 0.22, z), Vector3(0.04, 0.44, 0.04), "metal_stained")
			_rb(n, Vector3(0, 0.36, 0.255), Vector3(0.08, 0.06, 0.02), "gunmetal")
		"boots":
			for side in [-1.0, 1.0]:
				_rb(n, Vector3(side * 0.1, 0.023, 0), Vector3(0.15, 0.046, 0.33), "rubber")
				_rb(n, Vector3(side * 0.1, 0.1, 0.01), Vector3(0.14, 0.1, 0.31), "fabric_tech", Vector3.ZERO, 0.03)
				_rb(n, Vector3(side * 0.1, 0.22, -0.06), Vector3(0.14, 0.2, 0.16), "fabric_tech", Vector3.ZERO, 0.03)
		"map_table":
			_rb(n, Vector3(0, 0.86, 0), Vector3(3.0, 0.08, 1.6), "wood_pallet", Vector3.ZERO, 0.02)
			_rb(n, Vector3(0, 0.905, 0), Vector3(2.9, 0.01, 1.5), "glass_dirty", Vector3.ZERO, 0.003)
			_decal(n, Vector3(0, 0.903, 0), Vector2(2.8, 1.4), "terrain_map", Vector3(-90, 0, 0))
			for x in [-1.4, 1.4]:
				for z in [-0.7, 0.7]:
					_rb(n, Vector3(x, 0.41, z), Vector3(0.08, 0.82, 0.08), "gunmetal")
			for z in [-0.7, 0.7]:
				_rb(n, Vector3(0, 0.2, z), Vector3(2.8, 0.05, 0.05), "gunmetal")
		"hanging_lamp":
			var drop := maxf(arg, 0.5)
			_cy(n, Vector3(0, 0.08, 0), 0.08, 0.2, "gunmetal", Vector3.ZERO, 0.3)
			_cy(n, Vector3(0, -0.015, 0), 0.26, 0.012, "bulb")
			_cy(n, Vector3(0, drop * 0.5 + 0.18, 0), 0.008, drop, "rubber")
			_cy(n, Vector3(0, drop + 0.18, 0), 0.06, 0.03, "gunmetal")
		"side_screen":
			_rb(n, Vector3(0, 0, 0.04), Vector3(1.3, 0.78, 0.08), "gunmetal", Vector3.ZERO, 0.015)
			_decal(n, Vector3(0, 0, 0.082), Vector2(1.2, 0.68), "screen", Vector3.ZERO)
			_rb(n, Vector3(0, -0.42, 0.03), Vector3(0.2, 0.06, 0.06), "metal_stained")
		"map_tube_bin":
			_cy(n, Vector3(0, 0.3, 0), 0.22, 0.6, "metal_painted")
			_cy(n, Vector3(0, 0.6, 0), 0.23, 0.03, "metal_stained")
			for i in 5:
				var a := i * TAU / 5.0
				_cy(n, Vector3(0.1 * cos(a), 0.55, 0.1 * sin(a)), 0.04, 0.9, "paper", Vector3(8 * sin(a), 0, 8 * cos(a)))
		"clipboard":
			_rb(n, Vector3(0, 0.004, 0), Vector3(0.23, 0.008, 0.32), "wood_pallet", Vector3.ZERO, 0.003)
			_rb(n, Vector3(0, 0.01, 0.01), Vector3(0.21, 0.003, 0.28), "paper", Vector3.ZERO, 0.001)
			_rb(n, Vector3(0, 0.016, -0.14), Vector3(0.09, 0.012, 0.03), "metal_stained", Vector3.ZERO, 0.003)
		"folding_chair":
			_rb(n, Vector3(0, 0.45, 0), Vector3(0.44, 0.04, 0.42), "metal_painted")
			_rb(n, Vector3(0, 0.78, -0.21), Vector3(0.42, 0.28, 0.03), "metal_painted", Vector3(-8, 0, 0))
			for side in [-1.0, 1.0]:
				_rb(n, Vector3(side * 0.2, 0.45, 0), Vector3(0.025, 0.9, 0.025), "gunmetal", Vector3(18, 0, 0))
				_rb(n, Vector3(side * 0.2, 0.32, 0), Vector3(0.025, 0.64, 0.025), "gunmetal", Vector3(-22, 0, 0))
		"team_strip":
			var strip := maxf(arg, 2.0)
			_rb(n, Vector3.ZERO, Vector3(strip, 0.08, 0.16), "gunmetal")
			_rb(n, Vector3(0, -0.045, 0), Vector3(strip - 0.1, 0.02, 0.08), "team", Vector3.ZERO, 0.004)
			for x in [-strip * 0.5 + 0.1, strip * 0.5 - 0.1]:
				_cy(n, Vector3(x, 0.1, 0), 0.008, 0.2, "gunmetal")
		_:
			_rb(n, Vector3(0, 0.2, 0), Vector3(0.4, 0.4, 0.4), "metal_painted")
			_rb(n, Vector3(0, 0.42, 0), Vector3(0.42, 0.04, 0.42), "gunmetal")
			_rb(n, Vector3(0, 0.1, 0.21), Vector3(0.2, 0.06, 0.02), "metal_stained")


# ---------------------------------------------------------------- rooms

func _dress_range() -> void:
	var r := "range"
	for i in LANES.size():
		var lane: float = LANES[i]
		_prop(r, "range_paper_target", Vector3(lane + PAPER_OFFSET, 0, 50), 180)
		_prop(r, "target_winch", Vector3(lane + PAPER_OFFSET, 5.68, 41), 0, 20)
		var monitor := _prop(r, "score_monitor", Vector3(lane - 0.25, 0.975, 29.38), 180)
		_text(monitor, Vector3(0, 0.2, 0.19), "LANE %d\nSCORE --" % (i + 1), 0.0016, DARK_INK)
	_hero[r] = true
	for side in [-1.0, 1.0]:
		_prop(r, "side_deflector", Vector3(side * 13.25, 0, 45), -90.0 * side, 8)
		_prop(r, "sandbag_wall", Vector3(side * 12.9, 0, 55.4), -90.0 * side, 3)
		_prop(r, "vent_grille_wall", Vector3(side * 13.79, 4.9, 47), -90.0 * side)
		_prop(r, "stain_decal", Vector3(side * 13.79, 3.9, 53), -90.0 * side, 2.2)
	var live := _prop(r, "wall_sign_panel", Vector3(0, 5.45, 59.75), 180, 3.4)
	_text(live, Vector3(0, 0.035, 0.1), "LIVE FIRE", 0.012)
	var rules := _prop(r, "wall_sign_panel", Vector3(-13.78, 2.1, 38), 90, 1.4)
	rules.scale = Vector3(1, 2.4, 1)
	_text(rules, Vector3(0, 0.05, 0.1), "RANGE RULES\n1 EYES AND EARS\n2 MUZZLE DOWNRANGE\n3 CEASE FIRE ON CALL", 0.0034).scale = Vector3(1, 1.0 / 2.4, 1)
	_prop(r, "ear_hooks", Vector3(13.78, 1.6, 38), -90)
	_prop(r, "target_cart", Vector3(-11.6, 0, 45.5), 90)
	_prop(r, "cable_tray_run", Vector3(13.2, 5.5, 44), 90, 30)
	_prop(r, "conduit_run", Vector3(-13.78, 5.3, 44), 90, 30)
	for x in LANES:
		_prop(r, "scorch_decal", Vector3(x + _wobble(x) * 0.6, 0, 57.6), _wobble(x) * 40.0, 0.9)
	for i in 3:
		_prop(r, "ammo_can_a", Vector3(-11.9, 0.33 * i, 36.2), 6.0 * i)
	for i in 2:
		_prop(r, "crate_steel", Vector3(11.9, 0.71 * i, 36.4), 90 + 4.0 * i)
	_prop(r, "fire_extinguisher", Vector3(-13.78, 0, 32.5), 90)
	_prop(r, "first_aid_box", Vector3(13.78, 1.5, 33.5), -90)
	_prop(r, "junction_box", Vector3(13.78, 1.7, 31), -90)


func _dress_armory() -> void:
	var a := "armory"
	var knives := _prop(a, "knife_board", Vector3(56.8, 1.15, 9.4), -90)
	for i in 3:
		var knife := _weapon("knife")
		if knife == null:
			knife = _code_knife(i)
		# Blade (-Z) flat on the board, then turned to hang point down.
		knife.transform = Transform3D(Basis(Vector3.BACK, PI * 0.5) * Basis(Vector3.UP, PI * 0.5),
			Vector3(-0.38 + i * 0.38, 0.12, 0.08))
		for part in knife.find_children("*", "GeometryInstance3D", true, false):
			if not part.has_meta("surface"):
				part.set_meta("surface", "weapon")
		knives.add_child(knife, true)
		_text(knives, Vector3(-0.38 + i * 0.38, -0.24, 0.056), SKINS.keys()[i], 0.0022)
	var sights := _prop(a, "sights_board", Vector3(56.8, 2.15, 9.4), -90)
	_rb(sights, Vector3(0, 0.05, 0.07), Vector3(1.4, 0.03, 0.04), "gunmetal")
	var names := ["IRON", "HOLO", "REFLEX"]
	for i in 3:
		var x := -0.5 + i * 0.5
		_optic(sights, Vector3(x, 0.07, 0.07), i)
		_text(sights, Vector3(x, -0.25, 0.056), names[i], 0.0028)
	_text(sights, Vector3(0, 0.4, 0.056), "SIGHTS", 0.0045)
	var skins := _prop(a, "skins_board", Vector3(56.8, 2.15, 17.6), -90)
	for i in 3:
		var skin: String = SKINS.keys()[i]
		var x := -0.5 + i * 0.5
		_rb(skins, Vector3(x, 0.02, 0.065), Vector3(0.42, 0.5, 0.02), "skin_" + skin.to_lower())
		_text(skins, Vector3(x, -0.33, 0.056), skin, 0.0028)
	_text(skins, Vector3(0, 0.4, 0.056), "SKINS", 0.0045)
	var table := _prop(a, "display_table", Vector3(44.3, 0, 9.0))
	_stripped_carbine(table, Vector3(0, 0.93, 0))
	var lamp := _prop(a, "hanging_lamp", Vector3(44.3, 2.6, 9.0), 0, 2.0)
	_omni(lamp, Vector3(0, -0.2, 0), NEUTRAL_LAMP, 1.4, 5.0)
	_solid(a, Vector3(44.3, 0.46, 9.0), Vector3(3.0, 0.92, 1.2))
	_hero[a] = true
	for i in 3:
		_prop(a, "ammo_can_a" if i < 2 else "ammo_can_b", Vector3(56.35, 0.33 * i, 16.1), 90 + 5.0 * i)
	var check := _prop(a, "wall_sign_panel", Vector3(47.8, 3.95, 13.5), -90, 2.4)
	_text(check, Vector3(0, 0.035, 0.1), "WEAPON CHECK IN", 0.007)
	_prop(a, "conduit_run", Vector3(49, 4.2, 21.68), 180, 17)
	_prop(a, "vent_grille_wall", Vector3(50.5, 3.6, 21.68), 180)
	_prop(a, "junction_box", Vector3(57.68, 1.5, 19.6), -90)
	_prop(a, "crate_steel", Vector3(45.2, 0, 16.7), 2)
	_prop(a, "crate_steel", Vector3(45.25, 0.71, 16.72), -3)
	_solid(a, Vector3(45.2, 0.71, 16.7), Vector3(1.0, 1.42, 0.7))
	for i in 3:
		_prop(a, "ammo_can_b", Vector3(43.0 + 0.36 * i, 0, 16.5), 90 + 7.0 * i)
	_prop(a, "gun_case", Vector3(46.6, 0, 15.75), 0)
	_prop(a, "scorch_decal", Vector3(45.8, 0, 10.9), 25, 0.7)
	var cage_lamp := _prop(a, "caged_lamp", Vector3(40.32, 3.5, 10.9), 90)
	_omni(cage_lamp, Vector3(0, 0, 0.3), PRACTICAL, 0.7, 5.0)
	_prop(a, "fire_extinguisher", Vector3(40.32, 0, 10.0), 90)
	_prop(a, "first_aid_box", Vector3(40.32, 1.5, 17.0), 90)


func _dress_locker() -> void:
	var l := "locker"
	var plinth := _prop(l, "plinth", Vector3(-46.2, 0, -35.6), 125)
	_text(plinth, Vector3(0, 0.1, 0.815), "LOADOUT 01", 0.0026)
	_turn = Node3D.new()
	_turn.name = "Turn"
	_turn.position = Vector3(0, 0.23, 0)
	plinth.add_child(_turn)
	_place_mannequin()
	var spot := SpotLight3D.new()
	spot.position = Vector3(0, 4.4, 0)
	spot.rotation_degrees.x = -90
	spot.light_color = PRACTICAL
	spot.light_energy = 2.6
	spot.spot_range = 6.0
	spot.spot_angle = 22.0
	spot.shadow_enabled = true
	plinth.add_child(spot)
	_cy(plinth, Vector3(0, 4.6, 0), 0.2, 0.2, "gunmetal")
	_cy(plinth, Vector3(0, 4.49, 0), 0.16, 0.02, "bulb")
	_hero[l] = true
	var strip := _prop(l, "team_strip", Vector3(-48.5, 4.88, -32.45), 0, 9)
	_team_lights.append(_omni(strip, Vector3(0, -0.6, -0.6), RED, 1.3, 8.0))
	_set_team_material(_team)
	var sign := _prop(l, "wall_sign_panel", Vector3(-57.78, 3.4, -40.5), 90, 3.0)
	_text(sign, Vector3(0, 0.035, 0.1), "TEAM LOCKER", 0.009)
	_prop(l, "gym_bag", Vector3(-50.5, 0.5, -43.3), 84)
	_prop(l, "gym_bag", Vector3(-56.5, 0, -45.3), 12)
	_prop(l, "duffel", Vector3(-51.6, 0, -37.4), 4)
	_prop(l, "towel", Vector3(-50.5, 0.5, -38.3), 90)
	_prop(l, "water_bottles", Vector3(-50.45, 0.5, -40.3), 80)
	_prop(l, "boots", Vector3(-49.85, 0, -42.5), 100)
	_prop(l, "trash_can", Vector3(-52.2, 0, -33.15), 0)
	_prop(l, "footlocker", Vector3(-47.8, 0, -46.5), 8)
	_prop(l, "radio_set", Vector3(-47.85, 0.455, -46.5), 20)
	_prop(l, "cable_tray_run", Vector3(-42.2, 4.6, -41), 90, 16)
	_prop(l, "vent_grille_wall", Vector3(-52.0, 4.1, -49.78), 0)
	_prop(l, "first_aid_box", Vector3(-45.2, 1.5, -32.2), 180)
	var sheet := _prop(l, "clipboard", Vector3(-43.6, 1.55, -32.22), 180)
	sheet.rotation_degrees.x = 90
	_text(sheet, Vector3(0, 0.02, 0.02), "ROSTER", 0.0018, DARK_INK).rotation_degrees.x = -90
	_prop(l, "fire_extinguisher", Vector3(-40.25, 0, -37.6), -90)


func _place_mannequin() -> void:
	if is_instance_valid(_mannequin):
		_mannequin.queue_free()
	_mannequin = null
	var factory: Node = get_tree().get_first_node_in_group("soldier_factory") if is_inside_tree() else null
	if factory != null and factory.has_method("build_soldier"):
		var made: Variant = factory.call("build_soldier", _team)
		if made is Node3D:
			_mannequin = made as Node3D
			_mannequin.name = "Mannequin"
			for w in _mannequin.find_children("Weapon_*", "", true, false):
				w.queue_free()
			_turn.add_child(_mannequin)
			for c in _mannequin.get_children():
				if c is AnimationTree and c.has_method("force_state"):
					c.call("force_state", "idle")
			return
	_mannequin = _code_mannequin()
	_turn.add_child(_mannequin)


## Plain grey runner figure when the soldier factory is absent; a thin team band on the arm and helmet.
func _code_mannequin() -> Node3D:
	var m := Node3D.new()
	m.name = "Mannequin"
	for side in [-1.0, 1.0]:
		_rb(m, Vector3(side * 0.1, 0.45, 0.04), Vector3(0.13, 0.86, 0.15), "fabric_tech", Vector3(side * 4 - 4, 0, 0), 0.05)
		_rb(m, Vector3(side * 0.1, 0.04, 0.08), Vector3(0.12, 0.08, 0.28), "rubber", Vector3.ZERO, 0.03)
		_rb(m, Vector3(side * 0.25, 1.15, 0.03), Vector3(0.09, 0.6, 0.1), "fabric_tech", Vector3(6, 0, side * 6), 0.04)
		_rb(m, Vector3(side * 0.25, 1.36, 0.03), Vector3(0.095, 0.03, 0.105), "team", Vector3(6, 0, side * 6), 0.006)
	_rb(m, Vector3(0, 1.18, 0.04), Vector3(0.38, 0.56, 0.22), "canvas", Vector3(8, 0, 0), 0.06)
	_rb(m, Vector3(0, 1.2, 0.15), Vector3(0.34, 0.36, 0.05), "metal_painted", Vector3(8, 0, 0), 0.02)
	_ball(m, Vector3(0, 1.62, 0.09), 0.11, "fabric_tech", Vector3(0.9, 1.1, 1.0))
	_ball(m, Vector3(0, 1.68, 0.09), 0.125, "metal_painted", Vector3(1, 0.7, 1.05))
	_rb(m, Vector3(0, 1.7, 0.2), Vector3(0.05, 0.03, 0.02), "team", Vector3.ZERO, 0.006)
	return m


func _dress_briefing() -> void:
	var b := "briefing"
	var table := _prop(b, "map_table", Vector3(-48, 0, -22.4))
	var tokens := [Vector3(-0.9, 0, -0.3), Vector3(-0.7, 0, 0.2), Vector3(-1.05, 0, 0.35),
		Vector3(0.8, 0, -0.4), Vector3(1.0, 0, 0.1), Vector3(0.6, 0, 0.45)]
	for i in tokens.size():
		_cy(table, tokens[i] + Vector3(0, 0.925, 0), 0.03, 0.03, "token_red" if i < 3 else "token_blue")
	_solid(b, Vector3(-48, 0.45, -22.4), Vector3(3.0, 0.9, 1.6))
	var lamp := _prop(b, "hanging_lamp", Vector3(-48, 2.9, -22.4), 0, 1.9)
	_omni(lamp, Vector3(0, -0.25, 0), PRACTICAL, 1.5, 5.5)
	_hero[b] = true
	_prop(b, "clipboard", Vector3(-47.1, 0.91, -22.1), 14)
	_prop(b, "clipboard", Vector3(-49.2, 0.91, -22.75), -22)
	for z in [-11.8, -21.2]:
		var screen := _prop(b, "side_screen", Vector3(-57.75, 2.2 if z > -16.0 else 3.9, z), 90)
		_text(screen, Vector3(0, 0.22, 0.09), "ARGUS STATUS", 0.0032)
		_text(screen, Vector3(0, -0.05, 0.09), "LINK  OK\nGRID  02\nUNITS 12", 0.0024)
	var sign := _prop(b, "wall_sign_panel", Vector3(-57.78, 4.68, -16), 90, 2.6)
	_text(sign, Vector3(0, 0.035, 0.1), "BRIEFING", 0.009)
	_prop(b, "map_tube_bin", Vector3(-52.5, 0, -24.6))
	_prop(b, "cable_tray_run", Vector3(-49, 4.75, -20.0), 0, 16)
	_prop(b, "vent_grille_wall", Vector3(-52.5, 3.5, -6.32), 180)
	_prop(b, "junction_box", Vector3(-56.2, 1.6, -6.32), 180)
	_prop(b, "crate_plastic", Vector3(-56.2, 0, -14.2), 90)
	_prop(b, "folding_chair", Vector3(-45.6, 0, -22.6), -100)
	_prop(b, "scorch_decal", Vector3(-56.0, 0, -16.2), 70, 0.8)
	_prop(b, "radio_set", Vector3(-41.05, 0.88, -8.95), 90)
	_prop(b, "fire_extinguisher", Vector3(-40.25, 0, -20.2), -90)
	_prop(b, "first_aid_box", Vector3(-40.25, 1.5, -12.6), -90)


# ---------------------------------------------------------------- hero details

func _optic(parent: Node3D, pos: Vector3, kind: int) -> void:
	_rb(parent, pos + Vector3(0, 0.02, 0), Vector3(0.12, 0.03, 0.05), "gunmetal")
	match kind:
		0:
			for x in [-0.04, 0.04]:
				_rb(parent, pos + Vector3(x, 0.06, 0), Vector3(0.015, 0.05, 0.03), "gunmetal")
		1:
			_rb(parent, pos + Vector3(0, 0.08, 0), Vector3(0.1, 0.08, 0.06), "plastic_dark", Vector3.ZERO, 0.01)
			_rb(parent, pos + Vector3(0.0, 0.085, 0.031), Vector3(0.07, 0.05, 0.004), "glass_dirty", Vector3.ZERO, 0.001)
		_:
			_rb(parent, pos + Vector3(0, 0.06, 0), Vector3(0.06, 0.04, 0.05), "plastic_dark", Vector3.ZERO, 0.008)
			_rb(parent, pos + Vector3(0, 0.09, 0.02), Vector3(0.05, 0.035, 0.004), "glass_dirty", Vector3(-20, 0, 0), 0.001)


func _code_knife(i: int) -> Node3D:
	var k := Node3D.new()
	var grip: String = "skin_" + str(SKINS.keys()[i]).to_lower()
	_rb(k, Vector3(0, 0, 0.08), Vector3(0.028, 0.03, 0.12), grip, Vector3.ZERO, 0.008)
	_rb(k, Vector3(0, 0, 0.015), Vector3(0.06, 0.012, 0.012), "gunmetal")
	_rb(k, Vector3(0, 0.004, -0.08), Vector3(0.004, 0.035, 0.17), "metal_stained", Vector3.ZERO, 0.001)
	return k


## Field stripped carbine on the cleaning mat: receiver, barrel and handguard, curved magazine, bolt, optic, pins.
func _stripped_carbine(parent: Node3D, top: Vector3) -> void:
	_rb(parent, top + Vector3(-0.5, 0.04, 0), Vector3(0.34, 0.08, 0.07), "gunmetal")
	_rb(parent, top + Vector3(-0.76, 0.04, 0), Vector3(0.2, 0.1, 0.06), "gunmetal", Vector3(0, 0, 6))
	_cy(parent, top + Vector3(0.05, 0.03, -0.12), 0.014, 0.5, "gunmetal", Vector3(0, 0, 90))
	_rb(parent, top + Vector3(0.05, 0.035, 0.05), Vector3(0.3, 0.07, 0.07), "rubber")
	for i in 4:
		_rb(parent, top + Vector3(0.45 + i * 0.022, 0.015, 0.15 - i * 0.01), Vector3(0.025, 0.03, 0.12), "metal_stained",
			Vector3(0, 0, 0), 0.004)
	for i in 5:
		_rb(parent, top + Vector3(0.62, 0.012, 0.0 + i * 0.03), Vector3(0.06, 0.024, 0.032), "gunmetal", Vector3(0, -6.0 * i, 0), 0.004)
	_cy(parent, top + Vector3(-0.2, 0.015, 0.22), 0.012, 0.14, "metal_stained", Vector3(0, 0, 90))
	_cy(parent, top + Vector3(-0.2, 0.03, -0.2), 0.03, 0.12, "plastic_dark", Vector3(0, 0, 90))
	for i in 3:
		_cy(parent, top + Vector3(0.25 + i * 0.05, 0.004, -0.25), 0.004, 0.03, "metal_stained", Vector3(0, 0, 90))
	_rb(parent, top + Vector3(-0.1, 0.005, 0.25), Vector3(0.25, 0.01, 0.12), "canvas", Vector3(0, 12, 0), 0.003)


func _target_print() -> ImageTexture:
	var img := Image.create(128, 192, false, Image.FORMAT_RGB8)
	var white := Color(0.79, 0.78, 0.73)
	var ink := Color(0.1, 0.1, 0.1)
	img.fill(white)
	for y in range(9, 182):
		for x in range(12, 116):
			var dx := absf(x - 63.5)
			var head := Vector2(dx, (y - 37) * 0.79).length() < 20.0
			var torso := y >= 65 and dx <= minf(46.0, 19.0 + (y - 65) * 1.4)
			if head or torso or (dx < 13 and y >= 45):
				var radius := Vector2(dx, y - 116).length()
				img.set_pixel(x, y, white if radius < 44 and fmod(radius, 10.0) < 1.6 else ink)
	var rng := RandomNumberGenerator.new()
	rng.seed = 8814
	for i in 26:
		var c := Vector2i(int(64 + rng.randfn(0, 16)), int(110 + rng.randfn(0, 26)))
		img.fill_rect(Rect2i(c, Vector2i(3, 3)), Color(0.35, 0.3, 0.24))
		img.set_pixel(clampi(c.x + 1, 0, 127), clampi(c.y + 1, 0, 191), white)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func _terrain_print() -> ImageTexture:
	var img := Image.create(256, 128, false, Image.FORMAT_RGB8)
	var noise := FastNoiseLite.new()
	noise.seed = 1214
	noise.frequency = 0.018
	for y in 128:
		for x in 256:
			var h := noise.get_noise_2d(x, y) * 0.5 + 0.5
			var g := 0.45 + h * 0.35
			if fmod(h * 12.0, 1.0) < 0.08:
				g -= 0.18
			if x % 32 == 0 or y % 32 == 0:
				g -= 0.08
			img.set_pixel(x, y, Color(g, g, g * 0.97))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


static func _wobble(x: float) -> float:
	return sin(x * 1.7 + 0.4)


static func self_test() -> bool:
	var root := Node3D.new()
	var dressing = new()
	root.add_child(dressing)
	dressing._ready()
	var ok := true
	for room: String in ROOMS:
		ok = ok and dressing.in_view(room) >= MIN_IN_VIEW and dressing._hero[room]
	for box: AABB in dressing._colliders:
		for clear: AABB in CLEAR:
			ok = ok and not box.intersects(clear)
	for node in dressing.find_children("*", "GeometryInstance3D", true, false):
		ok = ok and node.has_meta("surface")
	ok = ok and dressing._turn != null and dressing._mannequin != null
	root.free()
	return ok
