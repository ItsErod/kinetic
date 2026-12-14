extends Node3D
## i08n (hub demo, armory section 2.2): the weapon display. North wall bays (three carbines, three SMGs, four
## pistols and three knives in black, olive, sand and one worn grey pistol), a sights board (iron, holo, reflex)
## and a skins board (three swatch plates). Few options by design (Ethan): 3 sights and 3 skins.
## Every weapon comes from game/weapon_models.gd build_weapon(id), so the GLB hook there swaps in the assembled
## models (i04) when they exist; dress() then only tints the GLB. The layout lives in data/weapon_variants.gd.
## room_armory.gd adds this node as a child, so positions are in the armory's own (i06) frame: local +x is the
## north wall (world -z after hub_rooms.gd ARMORY_TRANSFORM) and local +z is the east wall (world +x).
## Static scenery, no _process. dress() is reusable (the tablet gunsmith can call it later).

const WeaponModels = preload("res://scripts/game/weapon_models.gd")
const Variants = preload("res://scripts/data/weapon_variants.gd")

## North wall bay line (board centre, a little inside the cage panel at x 57) and the east boards on the inner face
## of the cage's east panel (z 20; the real east wall at z 21.85 sits behind the cage bars).
const BAY_X := 56.86
const BAY_WIDTH := 3.7
const BAY_HEIGHT := 2.3
const BAY_MID := 1.45
const EAST_Z := 19.9
const SIGHTS_X := 52.4
const SKINS_X := 50.0
const BOARD_Y := 1.6
const LAMP := Color(0.95, 0.94, 0.9)
const INK := Color(0.68, 0.67, 0.61)
const OPTIC_KINDS: Array[String] = ["cerakote", "weapon_polymer", "grip", "aluminum", "blade", "glass", "sight_dot",
	"trim"]
## Weapon space is barrel -Z, top +Y. On a board (+x along the wall, +z out of the wall):
## SIDE lays a gun flat with its right side out and the muzzle to +x; UPRIGHT stands it muzzle up;
## POINT_DOWN hangs a knife by the pommel with the blade down.
const SIDE := Basis(Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(-1, 0, 0))
const UPRIGHT := Basis(Vector3(0, 0, 1), Vector3(-1, 0, 0), Vector3(0, -1, 0))
const POINT_DOWN := Basis(Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0))

static var _skin_mats: Dictionary = {}

var _wm: WeaponModels
var _mats: Dictionary = {}
var _boxes: Dictionary = {}
var _drums: Dictionary = {}
var _pieces: Array[Node3D] = []
var _boards := 0
var _lights := 0


func _ready() -> void:
	add_to_group("weapon_display")
	_wm = WeaponModels.new()
	_palette()
	for bay: Dictionary in Variants.BAYS:
		_bay(bay)
	_sights_board()
	_skins_board()
	_tag(self, "display_board")
	print("WEAPON_DISPLAY pieces=%d boards=%d lights=%d" % [_pieces.size(), _boards, _lights])


func pieces() -> Array[Node3D]:
	return _pieces.duplicate()


# --- Variants ----------------------------------------------------------------------------------------------------

## Builds a dressed weapon: build_weapon(id), then the sight and the skin. sight "" keeps the stock sight.
func make_piece(id: String, sight: String, skin: String) -> Node3D:
	if _wm == null:
		_wm = WeaponModels.new()
	var w := _wm.build_weapon(id, "")
	if w == null:
		return null
	return dress(w, id, sight, skin)


## Applies a sight and a skin to a weapon from build_weapon. Code meshes get the stock holo cut out and the chosen
## optic added on the rail; GLB models keep their own optic and only take the skin tint.
static func dress(w: Node3D, id: String, sight: String, skin: String) -> Node3D:
	var team := str(w.get_meta("team", ""))
	var model := w.get_node_or_null("Model")
	var code := model is MeshInstance3D and _is_code_mesh((model as MeshInstance3D).mesh, team)
	if code:
		var mi := model as MeshInstance3D
		if sight != "" and sight != Variants.STOCK_SIGHT and Variants.has_optic_mount(id):
			var mount: Dictionary = Variants.OPTIC_MOUNTS[id]
			var at: Vector3 = mount["at"]
			_strip(mi, AABB(Vector3(-0.026, at.y - 0.0035, at.z - 0.045), Vector3(0.052, 0.07, 0.09)))
			var optic := build_optic(sight, mount)
			optic.name = "Sight"
			w.add_child(optic)
		_skin_code(mi, id, skin, team)
	elif model != null:
		_skin_glb(model, skin)
	w.set_meta("sight", sight if sight != "" else "stock")
	w.set_meta("skin", skin)
	return w


## A rail optic as its own mesh, in weapon space. mount carries "at", "rail_y", "rear" and "front"
## (data/weapon_variants.gd OPTIC_MOUNTS).
static func build_optic(sight: String, mount: Dictionary) -> MeshInstance3D:
	var k := WeaponModels.Kit.new("")
	var y0: float = mount.get("rail_y", 0.0)
	var at: Vector3 = mount.get("at", Vector3.ZERO)
	match sight:
		"iron":
			_iron(k, y0, mount.get("rear", 0.1), mount.get("front", -0.1))
		"holo":
			_holo(k, Vector3(0, y0 + 0.008, at.z))
		_:
			_reflex(k, y0, at.z)
	var mi := MeshInstance3D.new()
	mi.mesh = k.commit()
	return mi


## Folding iron sights: a rear aperture (two ears and a notched plate) and a front post with wings.
static func _iron(k: WeaponModels.Kit, y0: float, rear: float, front: float) -> void:
	k.box("aluminum", Vector3(0.022, 0.01, 0.03), Vector3(0, y0 + 0.005, rear), Vector3.ZERO, 0.002)
	for x in [-0.0095, 0.0095]:
		k.box("cerakote", Vector3(0.004, 0.03, 0.016), Vector3(x, y0 + 0.022, rear), Vector3.ZERO, 0.0012)
	for x in [-0.0045, 0.0045]:
		k.box("cerakote", Vector3(0.005, 0.022, 0.004), Vector3(x, y0 + 0.02, rear + 0.004), Vector3.ZERO, 0.0)
	k.box("cerakote", Vector3(0.014, 0.004, 0.004), Vector3(0, y0 + 0.033, rear + 0.004), Vector3.ZERO, 0.0)
	k.box("aluminum", Vector3(0.022, 0.01, 0.024), Vector3(0, y0 + 0.005, front), Vector3.ZERO, 0.002)
	for x in [-0.0095, 0.0095]:
		k.box("cerakote", Vector3(0.004, 0.034, 0.014), Vector3(x, y0 + 0.026, front), Vector3.ZERO, 0.0012)
	k.box("cerakote", Vector3(0.003, 0.028, 0.003), Vector3(0, y0 + 0.023, front), Vector3.ZERO, 0.0)


## Holographic sight: base, hood, a dark window, a battery cap (no glow: one accent per weapon).
static func _holo(k: WeaponModels.Kit, at: Vector3) -> void:
	k.box("aluminum", Vector3(0.03, 0.014, 0.07), at, Vector3.ZERO, 0.003)
	for x in [-0.016, 0.016]:
		k.box("aluminum", Vector3(0.004, 0.04, 0.055), at + Vector3(x, 0.026, -0.004), Vector3.ZERO, 0.0015)
	k.box("aluminum", Vector3(0.036, 0.005, 0.055), at + Vector3(0, 0.048, -0.004), Vector3.ZERO, 0.0015)
	k.box("glass", Vector3(0.028, 0.034, 0.003), at + Vector3(0, 0.028, -0.025), Vector3.ZERO, 0.0)
	k.box("cerakote", Vector3(0.012, 0.01, 0.02), at + Vector3(0.021, 0.012, 0.02), Vector3.ZERO, 0.002)


## Open reflex red dot: base plate, a thin frame round a tilted window, the emitter and its dot at the rear.
static func _reflex(k: WeaponModels.Kit, y0: float, z: float) -> void:
	k.box("aluminum", Vector3(0.026, 0.01, 0.05), Vector3(0, y0 + 0.005, z), Vector3.ZERO, 0.002)
	k.box("cerakote", Vector3(0.028, 0.008, 0.034), Vector3(0, y0 + 0.014, z + 0.004), Vector3.ZERO, 0.002)
	for x in [-0.013, 0.013]:
		k.box("cerakote", Vector3(0.004, 0.03, 0.012), Vector3(x, y0 + 0.032, z - 0.012), Vector3.ZERO, 0.0012)
	k.box("cerakote", Vector3(0.03, 0.004, 0.012), Vector3(0, y0 + 0.048, z - 0.012), Vector3.ZERO, 0.0012)
	k.box("glass", Vector3(0.022, 0.028, 0.002), Vector3(0, y0 + 0.032, z - 0.012), Vector3(-10, 0, 0), 0.0)
	k.box("cerakote", Vector3(0.012, 0.009, 0.01), Vector3(0, y0 + 0.022, z + 0.016), Vector3.ZERO, 0.002)
	k.box("sight_dot", Vector3(0.002, 0.002, 0.002), Vector3(0, y0 + 0.027, z + 0.0105), Vector3.ZERO, 0.0)
	k.box("aluminum", Vector3(0.005, 0.01, 0.01), Vector3(0.016, y0 + 0.016, z + 0.004), Vector3.ZERO, 0.001)


## True when every surface of the mesh uses a shared weapon_models material (the code shape, not a GLB).
static func _is_code_mesh(mesh: Mesh, team: String) -> bool:
	if not (mesh is ArrayMesh) or mesh.get_surface_count() == 0:
		return false
	var known: Array = []
	for kind in OPTIC_KINDS:
		known.append(WeaponModels.material(kind, team))
	for s in mesh.get_surface_count():
		if not known.has(mesh.surface_get_material(s)):
			return false
	return true


## Drops every triangle whose centre lies inside box (used to cut the stock holo out of the merged code mesh).
static func _strip(mi: MeshInstance3D, box: AABB) -> void:
	var src := mi.mesh as ArrayMesh
	var out := ArrayMesh.new()
	for s in src.get_surface_count():
		var arrays := src.surface_get_arrays(s)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var raw: Variant = arrays[Mesh.ARRAY_INDEX]
		var idx := PackedInt32Array()
		if raw is PackedInt32Array and not (raw as PackedInt32Array).is_empty():
			idx = raw
		else:
			for i in verts.size():
				idx.append(i)
		var keep := PackedInt32Array()
		if src.surface_get_primitive_type(s) == Mesh.PRIMITIVE_TRIANGLES:
			for t in range(0, idx.size() - 2, 3):
				var c := (verts[idx[t]] + verts[idx[t + 1]] + verts[idx[t + 2]]) / 3.0
				if not box.has_point(c):
					keep.append_array([idx[t], idx[t + 1], idx[t + 2]])
		else:
			keep = idx
		if keep.is_empty():
			continue
		arrays[Mesh.ARRAY_INDEX] = keep
		out.add_surface_from_arrays(src.surface_get_primitive_type(s), arrays)
		out.surface_set_material(out.get_surface_count() - 1, src.surface_get_material(s))
	mi.mesh = out


static func skin_material(kind: String, skin: String, team: String = "") -> StandardMaterial3D:
	var base := WeaponModels.material(kind, team)
	if skin == "black" or skin == "" or not Variants.SKIN_TINTS.has(skin):
		return base
	var key := kind + ":" + skin
	if not _skin_mats.has(key):
		var m := base.duplicate() as StandardMaterial3D
		m.albedo_color = Variants.skin_tint(skin)
		var rough: float = Variants.SKIN_ROUGH.get(skin, -1.0)
		if rough >= 0.0:
			m.roughness = rough
		_skin_mats[key] = m
	return _skin_mats[key]


static func _skin_code(mi: MeshInstance3D, id: String, skin: String, team: String) -> void:
	if skin == "black" or skin == "":
		return
	var kinds: Array = Variants.SKIN_KINDS.get(id, ["cerakote", "weapon_polymer"])
	for s in mi.mesh.get_surface_count():
		var mat := mi.mesh.surface_get_material(s)
		for kind: String in kinds:
			if mat == WeaponModels.material(kind, team):
				mi.set_surface_override_material(s, skin_material(kind, skin, team))


## GLB models: dark painted surfaces (receiver, furniture) take the skin tint; metal and glass stay as they are.
static func _skin_glb(model: Node, skin: String) -> void:
	if skin == "black" or skin == "":
		return
	var parts: Array = model.find_children("*", "MeshInstance3D", true, false)
	if model is MeshInstance3D:
		parts.append(model)
	for part: MeshInstance3D in parts:
		if part.mesh == null:
			continue
		for s in part.mesh.get_surface_count():
			var mat := part.get_active_material(s) as StandardMaterial3D
			if mat == null or mat.metallic > 0.6 or mat.albedo_color.a < 0.9 or mat.albedo_color.get_luminance() > 0.3:
				continue
			var tinted := mat.duplicate() as StandardMaterial3D
			tinted.albedo_color = Variants.skin_tint(skin)
			part.set_surface_override_material(s, tinted)


# --- Boards ------------------------------------------------------------------------------------------------------

func _paint(key: String, tint: Color, metal: float = 0.0, rough: float = 0.8, glow: float = 0.0) -> void:
	var m := StandardMaterial3D.new()
	m.albedo_color = tint
	m.uv1_triplanar = true
	m.metallic = metal
	m.roughness = rough
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = tint
		m.emission_energy_multiplier = glow
	_mats[key] = m


func _palette() -> void:
	_paint("board", Color(0.22, 0.22, 0.21), 0.2, 0.74)
	_paint("slat", Color(0.17, 0.17, 0.165), 0.3, 0.6)
	_paint("steel", Color(0.14, 0.14, 0.15), 0.6, 0.42)
	_paint("peg", Color(0.42, 0.42, 0.41), 0.75, 0.32)
	_paint("hole", Color(0.035, 0.035, 0.04), 0.0, 0.95)
	_paint("rubber", Color(0.06, 0.06, 0.065), 0.0, 0.92)
	_paint("plate", Color(0.3, 0.3, 0.28), 0.25, 0.7)
	_paint("lamp", LAMP, 0.0, 0.5, 1.6)


func _group(parent: Node3D, title: String, pos: Vector3, yaw: float = 0.0) -> Node3D:
	var node := Node3D.new()
	node.name = title
	node.position = pos
	node.rotation_degrees.y = yaw
	parent.add_child(node, true)
	return node


func _box(parent: Node3D, pos: Vector3, size: Vector3, key: String) -> MeshInstance3D:
	if not _boxes.has(size):
		var mesh := BoxMesh.new()
		mesh.size = size
		_boxes[size] = mesh
	return _part(parent, _boxes[size], pos, key, Vector3.ZERO)


## A peg sticking out of the board (+z).
func _peg(parent: Node3D, pos: Vector3, reach: float = 0.12, radius: float = 0.008) -> void:
	var key := Vector2(radius, reach)
	if not _drums.has(key):
		var mesh := CylinderMesh.new()
		mesh.top_radius = radius
		mesh.bottom_radius = radius
		mesh.height = reach
		mesh.radial_segments = 10
		mesh.rings = 0
		_drums[key] = mesh
	_part(parent, _drums[key], pos + Vector3(0, 0, reach * 0.5), "peg", Vector3(90, 0, 0))


func _part(parent: Node3D, mesh: Mesh, pos: Vector3, key: String, rot: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.rotation_degrees = rot
	mi.material_override = _mats[key]
	mi.set_meta("surface", key)
	parent.add_child(mi)
	return mi


func _text(parent: Node3D, pos: Vector3, caption: String, px: float) -> void:
	var label := Label3D.new()
	label.text = caption
	label.pixel_size = px
	label.modulate = INK
	label.outline_size = 0
	label.shaded = true
	label.position = pos
	label.set_meta("surface", "lettering")
	parent.add_child(label)


## Static collider in the armory frame (this node sits at the armory origin).
func _solid(pos: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.position = pos
	body.add_child(col)
	add_child(body)


func _light(pos: Vector3, energy: float, reach: float) -> void:
	var light := OmniLight3D.new()
	light.position = pos
	light.light_color = LAMP
	light.light_energy = energy
	light.omni_range = reach
	light.shadow_enabled = false
	add_child(light)
	_lights += 1


func _mount(parent: Node3D, piece: Node3D, basis: Basis, pos: Vector3) -> void:
	if piece == null:
		return
	piece.transform = Transform3D(basis, pos)
	parent.add_child(piece, true)
	_pieces.append(piece)


## A board with a steel frame and a title plate. Faces +z of the returned node.
func _backboard(node: Node3D, width: float, height: float, mid: float, title: String) -> void:
	_boards += 1
	_box(node, Vector3(0, mid, 0), Vector3(width, height, 0.06), "board")
	for y in [mid - height * 0.5, mid + height * 0.5]:
		_box(node, Vector3(0, y, 0.01), Vector3(width + 0.06, 0.05, 0.08), "steel")
	for x in [-width * 0.5, width * 0.5]:
		_box(node, Vector3(x, mid, 0.01), Vector3(0.05, height + 0.06, 0.08), "steel")
	var plate_y := mid + height * 0.5 - 0.13
	_box(node, Vector3(0, plate_y, 0.035), Vector3(minf(width - 0.3, 1.5), 0.13, 0.012), "plate")
	_text(node, Vector3(0, plate_y, 0.043), title, 0.0042)


func _bay(bay: Dictionary) -> void:
	var z: float = bay["z"]
	var node := _group(self, "Bay" + str(_boards + 1), Vector3(BAY_X, 0, z), -90)
	_backboard(node, BAY_WIDTH, BAY_HEIGHT, BAY_MID, bay["title"])
	_solid(Vector3(BAY_X, BAY_MID, z), Vector3(0.12, BAY_HEIGHT, BAY_WIDTH))
	# Cold strip over the bay (a dim neutral practical: team emissives are the main light in look v2).
	_box(node, Vector3(0, BAY_MID + BAY_HEIGHT * 0.5 + 0.08, 0.1), Vector3(BAY_WIDTH - 0.4, 0.03, 0.05), "lamp")
	_light(node.position + Vector3(-0.5, BAY_MID + BAY_HEIGHT * 0.5, 0), 0.55, 3.6)
	match str(bay["style"]):
		"upright":
			_upright(node, bay["items"])
		"rows":
			_rows(node, bay["items"])
		_:
			_sidearm(node, bay["items"])


func _caption(item: Array) -> String:
	var skin := str(Variants.SKIN_NAMES.get(item[2], str(item[2]).to_upper()))
	if str(item[1]) == "":
		return skin
	return skin + "  /  " + str(Variants.SIGHT_NAMES.get(item[1], str(item[1]).to_upper()))


## Carbines stand muzzle up on a rubber butt shelf, held at the handguard by two pegs each.
func _upright(node: Node3D, items: Array) -> void:
	var origin_y := 1.12
	_box(node, Vector3(0, origin_y - 0.31, 0.08), Vector3(BAY_WIDTH - 0.3, 0.035, 0.16), "steel")
	_box(node, Vector3(0, origin_y - 0.288, 0.09), Vector3(BAY_WIDTH - 0.4, 0.01, 0.12), "rubber")
	for i in items.size():
		var item: Array = items[i]
		var x := (i - (items.size() - 1) * 0.5) * 1.15
		_mount(node, make_piece(item[0], item[1], item[2]), UPRIGHT, Vector3(x, origin_y, 0.08))
		# Weapon top faces -x on the board: the handguard spans x - 0.08 .. x - 0.03 at the GripLeft height.
		for dx in [-0.1, -0.005]:
			_peg(node, Vector3(x + dx, origin_y + 0.33, 0.03))
		_box(node, Vector3(x - 0.03, origin_y - 0.47, 0.035), Vector3(0.5, 0.08, 0.012), "plate")
		_text(node, Vector3(x - 0.03, origin_y - 0.47, 0.043), _caption(item), 0.0026)


## SMGs lie flat in three rows, muzzle to the right, on two pegs each, with a caption to their right.
func _rows(node: Node3D, items: Array) -> void:
	for i in items.size():
		var item: Array = items[i]
		var y := BAY_MID + 0.62 - i * 0.62
		var x := -0.45
		_mount(node, make_piece(item[0], item[1], item[2]), SIDE, Vector3(x, y, 0.08))
		for dx in [-0.2, 0.2]:
			_peg(node, Vector3(x + dx, y - 0.022, 0.03))
		_box(node, Vector3(0.85, y, 0.035), Vector3(0.6, 0.08, 0.012), "plate")
		_text(node, Vector3(0.85, y, 0.043), _caption(item), 0.0026)
	# Spare magazines on a ledge under the rows.
	_box(node, Vector3(0, BAY_MID - 0.98, 0.08), Vector3(BAY_WIDTH - 0.6, 0.03, 0.16), "steel")
	for i in 9:
		_box(node, Vector3(-1.2 + i * 0.3, BAY_MID - 0.88, 0.09), Vector3(0.03, 0.17, 0.06), "slat")


## Pistols on a pegboard (2 x 2) on the left half, knives hanging point down on the right half.
func _sidearm(node: Node3D, items: Array) -> void:
	_pegboard(node, Vector3(-0.92, BAY_MID, 0.031), Vector2(1.7, 1.9))
	_box(node, Vector3(0.12, BAY_MID, 0.02), Vector3(0.04, BAY_HEIGHT - 0.1, 0.06), "steel")
	var pistols := 0
	var knives := 0
	for item: Array in items:
		if str(item[0]) == "knife":
			var x := 0.6 + knives * 0.48
			var y := BAY_MID + 0.25
			_mount(node, make_piece(item[0], item[1], item[2]), POINT_DOWN, Vector3(x, y, 0.06))
			_peg(node, Vector3(x, y + 0.095, 0.03), 0.05, 0.006)
			_box(node, Vector3(x, y - 0.38, 0.035), Vector3(0.34, 0.07, 0.012), "plate")
			_text(node, Vector3(x, y - 0.38, 0.043), _caption(item), 0.0024)
			knives += 1
		else:
			var x := -1.35 + (pistols % 2) * 0.86
			var y := BAY_MID + 0.42 - floorf(pistols / 2.0) * 0.82
			_mount(node, make_piece(item[0], item[1], item[2]), SIDE, Vector3(x, y, 0.07))
			for dx in [-0.05, 0.1]:
				_peg(node, Vector3(x + dx, y - 0.004, 0.035), 0.06, 0.006)
			_box(node, Vector3(x, y - 0.27, 0.035), Vector3(0.42, 0.07, 0.012), "plate")
			_text(node, Vector3(x, y - 0.27, 0.043), _caption(item), 0.0024)
			pistols += 1
	_text(node, Vector3(0.96, BAY_MID - 0.42, 0.04), "KNIVES", 0.0034)


func _pegboard(node: Node3D, centre: Vector3, size: Vector2) -> void:
	_box(node, centre, Vector3(size.x, size.y, 0.008), "slat")
	var holes := MultiMesh.new()
	holes.transform_format = MultiMesh.TRANSFORM_3D
	var dot := BoxMesh.new()
	dot.size = Vector3(0.012, 0.012, 0.002)
	holes.mesh = dot
	var cols := int(size.x / 0.075)
	var rows := int(size.y / 0.075)
	holes.instance_count = cols * rows
	for r in rows:
		for c in cols:
			var p := centre + Vector3(-size.x * 0.5 + (c + 0.5) * size.x / cols, -size.y * 0.5 + (r + 0.5) * size.y / rows,
				0.005)
			holes.set_instance_transform(r * cols + c, Transform3D(Basis.IDENTITY, p))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = holes
	mmi.material_override = _mats["hole"]
	mmi.set_meta("surface", "hole")
	node.add_child(mmi)


## East side: three optics, each on a short upper and rail section, labelled. Real scale.
func _sights_board() -> void:
	var node := _group(self, "SightsBoard", Vector3(SIGHTS_X, 0, EAST_Z), 180)
	_backboard(node, 1.3, 0.9, BOARD_Y, "SIGHTS")
	_solid(Vector3(SIGHTS_X, BOARD_Y, EAST_Z), Vector3(1.3, 0.9, 0.08))
	var rail := WeaponModels.Kit.new("")
	rail.rail(Vector3(0, 0, 0), 1.1)
	_mount_static(node, rail.commit(), SIDE, Vector3(0, BOARD_Y - 0.12, 0.06))
	var mount := {"at": Vector3(0, 0, 0), "rail_y": 0.005, "rear": 0.06, "front": -0.06}
	for i in Variants.SIGHTS.size():
		var sight: String = Variants.SIGHTS[i]
		var x := (i - 1) * 0.4
		var holder := Node3D.new()
		holder.name = "Sight_" + sight
		holder.transform = Transform3D(SIDE, Vector3(x, BOARD_Y - 0.12, 0.06))
		var upper := WeaponModels.Kit.new("")
		upper.box("cerakote", Vector3(0.032, 0.05, 0.2), Vector3(0, -0.03, 0), Vector3.ZERO, 0.004)
		var upper_mi := MeshInstance3D.new()
		upper_mi.mesh = upper.commit()
		holder.add_child(upper_mi)
		holder.add_child(build_optic(sight, mount))
		node.add_child(holder)
		_pieces.append(holder)
		_box(node, Vector3(x, BOARD_Y - 0.3, 0.035), Vector3(0.3, 0.07, 0.012), "plate")
		_text(node, Vector3(x, BOARD_Y - 0.3, 0.043), str(Variants.SIGHT_NAMES[sight]), 0.0028)
	_caged_lamp(node, Vector3(0, BOARD_Y + 0.62, 0.12))


## East side: three painted swatch plates in the weapon skin materials, labelled.
func _skins_board() -> void:
	var node := _group(self, "SkinsBoard", Vector3(SKINS_X, 0, EAST_Z), 180)
	_backboard(node, 1.3, 0.9, BOARD_Y, "SKINS")
	_solid(Vector3(SKINS_X, BOARD_Y, EAST_Z), Vector3(1.3, 0.9, 0.08))
	var plate := BoxMesh.new()
	plate.size = Vector3(0.3, 0.4, 0.014)
	for i in Variants.SKINS.size():
		var skin: String = Variants.SKINS[i]
		var x := (i - 1) * 0.4
		var swatch := MeshInstance3D.new()
		swatch.name = "Swatch_" + skin
		swatch.mesh = plate
		swatch.position = Vector3(x, BOARD_Y - 0.02, 0.045)
		swatch.material_override = skin_material("cerakote", skin)
		swatch.set_meta("surface", "weapon")
		swatch.set_meta("skin", skin)
		node.add_child(swatch)
		_peg(node, Vector3(x, BOARD_Y + 0.2, 0.03), 0.03, 0.006)
		_box(node, Vector3(x, BOARD_Y - 0.3, 0.035), Vector3(0.3, 0.07, 0.012), "plate")
		_text(node, Vector3(x, BOARD_Y - 0.3, 0.043), str(Variants.SKIN_NAMES[skin]), 0.0028)
	_caged_lamp(node, Vector3(0, BOARD_Y + 0.62, 0.12))


func _mount_static(parent: Node3D, mesh: Mesh, basis: Basis, pos: Vector3) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.transform = Transform3D(basis, pos)
	mi.set_meta("surface", "weapon")
	parent.add_child(mi)


## Small white caged lamp over an east board (dimmed: look v2 keeps white fixtures at about a third).
func _caged_lamp(node: Node3D, pos: Vector3) -> void:
	_box(node, pos, Vector3(0.22, 0.05, 0.1), "steel")
	_box(node, pos + Vector3(0, -0.04, 0.0), Vector3(0.16, 0.025, 0.06), "lamp")
	for x in [-0.09, 0.0, 0.09]:
		_box(node, pos + Vector3(x, -0.05, 0.0), Vector3(0.008, 0.04, 0.09), "steel")
	var light := OmniLight3D.new()
	light.position = pos + Vector3(0, -0.12, 0.15)
	light.light_color = LAMP
	light.light_energy = 0.5
	light.omni_range = 2.6
	light.shadow_enabled = false
	node.add_child(light)
	_lights += 1


## Every geometry node gets a surface tag (material_pass and the room self tests read it).
func _tag(root: Node, fallback: String) -> void:
	for node in root.find_children("*", "GeometryInstance3D", true, false):
		if not node.has_meta("surface"):
			node.set_meta("surface", "weapon" if _under_piece(node) else fallback)


func _under_piece(node: Node) -> bool:
	for piece in _pieces:
		if piece.is_ancestor_of(node):
			return true
	return false


static func self_test() -> bool:
	var root := Node3D.new()
	var display = new()
	root.add_child(display)
	display._ready()
	var ok: bool = display._pieces.size() == Variants.piece_count() + Variants.SIGHTS.size()
	ok = ok and display._boards == Variants.BAYS.size() + 2
	var sighted := 0
	var skinned := 0
	for piece: Node3D in display._pieces:
		if piece.get_node_or_null("Sight") != null:
			sighted += 1
		var model := piece.get_node_or_null("Model") as MeshInstance3D
		if model != null:
			for s in model.mesh.get_surface_count():
				if model.get_surface_override_material(s) != null:
					skinned += 1
					break
	# Code models: carbine and SMG iron and reflex add a Sight (4); every non-black piece is tinted (8).
	ok = ok and sighted >= 4 and skinned >= 8
	for node in display.find_children("*", "GeometryInstance3D", true, false):
		ok = ok and node.has_meta("surface")
	root.free()
	return ok
