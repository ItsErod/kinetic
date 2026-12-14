extends RefCounted
## KINETIC third person weapon models (D31), built in code until the generated models exist. Realistic proportions
## (1 unit = 1 m) and clean Mirror's Edge forms, matched to the locked concept (docs/kb/concept/, locked_weapons,
## sidearm) and the modeling reference (docs/kb/modeling-reference.md): worn black polymer and cerakote, machined
## aluminum rails, rubber grips, scratched steel, and at most one thin emissive accent per weapon (the carbine's
## status strip, the pistol's red dot). The art direction is docs/kb/00-vision.md: each weapon stays under
## AnimTuning.WEAPON_TRI_MAX.
##
## Ids: carbine, smg, pistol, shotgun, marksman (the gun ids of godot/scripts/data/weapon_profiles.gd) and knife (the
## blade loadout slot). ids() also lists the profile ids when that file exists.
## API:
##   const WeaponModels = preload("res://scripts/game/weapon_models.gd")
##   var wm := WeaponModels.new()
##   var gun := wm.build_weapon("carbine", "red")   # Node3D "Weapon_carbine", barrel along -Z, top +Y
##   wm.attach_to_hand(soldier, gun)                 # or attach_to_hand(soldier, "carbine")
## Every weapon has Marker3D children: Muzzle (the barrel end, or the knife tip), EjectPort, GripRight (where the right
## hand closes), GripLeft (the support hand). game/soldier_factory.gd calls attach_to_hand(body, id) when this file
## exists. A GLB at res://assets/models/weapons/<id>.glb, when present, is used instead of the code built shape (the
## markers are still added from the code shape when the GLB has none).

const MeshKit = preload("res://scripts/game/mesh_kit.gd")
const DuetMaterials = preload("res://scripts/game/duet_materials.gd")
const AnimTuning = preload("res://scripts/game/anim_tuning.gd")

const PROFILES_PATH := "res://scripts/data/weapon_profiles.gd"
const MODEL_DIR := "res://assets/models/weapons/"
const BUILT: Array[String] = ["carbine", "smg", "pistol", "shotgun", "marksman", "knife"]
const MARKERS: Array[String] = ["Muzzle", "EjectPort", "GripRight", "GripLeft"]

## Ids this file can build (plus any profile ids, which fall back to the nearest built shape).
func ids() -> Array[String]:
	var out: Array[String] = []
	out.append_array(BUILT)
	if ResourceLoader.exists(PROFILES_PATH):
		var s: Script = load(PROFILES_PATH)
		if s != null:
			var got: Variant = s.call("all_ids")
			if got is PackedStringArray or got is Array:
				for id in got:
					if not out.has(str(id)):
						out.append(str(id))
	return out


## Builds a weapon. Returns null for an unknown id.
func build_weapon(id: String, team: String = "") -> Node3D:
	var shape := _shape_for(id)
	if shape == "":
		push_warning("weapon_models: unknown weapon id " + id)
		return null
	var root := Node3D.new()
	root.name = "Weapon_" + id
	root.set_meta("weapon_id", id)
	root.set_meta("team", team)
	var k := Kit.new(team)
	var markers: Dictionary = call("_build_" + shape, k)
	var mi := MeshInstance3D.new()
	mi.name = "Model"
	mi.mesh = k.commit()
	root.add_child(mi)
	_swap_in_glb(root, id, mi)
	for m in MARKERS:
		var mk := Marker3D.new()
		mk.name = m
		mk.position = markers.get(m, Vector3.ZERO)
		root.add_child(mk)
	return root


## Puts a weapon in a soldier's right hand (the RightHandPart bone attachment). weapon is a Node3D from build_weapon
## or an id. The old weapon in that hand is removed. Returns the weapon (null when the soldier has no right hand).
func attach_to_hand(soldier: Node3D, weapon: Variant, team: String = "") -> Node3D:
	var sk := soldier.get_node_or_null("Skeleton3D") as Skeleton3D
	if sk == null and "skeleton" in soldier:
		sk = soldier.get("skeleton") as Skeleton3D
	var hand := sk.get_node_or_null("RightHandPart") as Node3D if sk != null else null
	if hand == null:
		return null
	var w: Node3D = null
	if weapon is Node3D:
		w = weapon
	else:
		var t := team
		if t == "" and soldier.has_method("get_team"):
			t = str(soldier.call("get_team"))
		w = build_weapon(str(weapon), t)
	if w == null:
		return null
	var old := hand.get_node_or_null("Weapon")
	if old != null and old != w:
		hand.remove_child(old)
		old.queue_free()
	if w.get_parent() != null:
		w.get_parent().remove_child(w)
	w.name = "Weapon"
	hand.add_child(w)
	w.transform = hand_transform(w)
	_copy_layers(soldier, w)
	soldier.set_meta("weapon", w)
	return w


## Where a weapon sits in the hand bone: WEAPON_HAND_BASIS, with its GripRight marker at WEAPON_HAND_GRIP.
static func hand_transform(w: Node3D) -> Transform3D:
	var grip := Vector3.ZERO
	var g := w.get_node_or_null("GripRight") as Node3D
	if g != null:
		grip = g.position
	var b := AnimTuning.WEAPON_HAND_BASIS
	return Transform3D(b, AnimTuning.WEAPON_HAND_GRIP - b * grip)


static func tri_count(w: Node) -> int:
	var n := 0
	for c in w.find_children("*", "MeshInstance3D", true, false):
		n += MeshKit.tri_count((c as MeshInstance3D).mesh)
	return n


## Length of a weapon from the back of the stock to the muzzle (metres, along -Z).
static func length_of(w: Node3D) -> float:
	var mi := w.get_node_or_null("Model") as MeshInstance3D
	if mi == null or mi.mesh == null:
		return 0.0
	return mi.mesh.get_aabb().size.z


static func material(kind: String, team: String) -> StandardMaterial3D:
	return Kit.material(kind, team)


func _shape_for(id: String) -> String:
	if BUILT.has(id):
		return id
	var lid := id.to_lower()
	for pair in [["knife", "knife"], ["blade", "knife"], ["pistol", "pistol"], ["sidearm", "pistol"],
			["smg", "smg"], ["shotgun", "shotgun"], ["marksman", "marksman"], ["sniper", "marksman"],
			["dmr", "marksman"], ["rifle", "carbine"], ["carbine", "carbine"]]:
		if lid.contains(str(pair[0])):
			return str(pair[1])
	return "carbine" if ids().has(id) else ""


func _swap_in_glb(root: Node3D, id: String, code_model: MeshInstance3D) -> void:
	var path := MODEL_DIR + id + ".glb"
	if not ResourceLoader.exists(path):
		return
	var ps := load(path) as PackedScene
	if ps == null:
		return
	var inst := ps.instantiate() as Node3D
	if inst == null:
		return
	inst.name = "Model"
	code_model.name = "CodeModel"
	code_model.visible = false
	root.add_child(inst)
	root.remove_child(code_model)
	code_model.queue_free()


static func _copy_layers(soldier: Node, w: Node3D) -> void:
	var layers := 0
	for c in soldier.find_children("*", "VisualInstance3D", true, false):
		if not w.is_ancestor_of(c) and c != w:
			layers = (c as VisualInstance3D).layers
			break
	if layers == 0:
		return
	for c in w.find_children("*", "VisualInstance3D", true, false):
		(c as VisualInstance3D).layers = layers


# --- Shapes. Weapon space: barrel along -Z, top +Y, origin near the top of the pistol grip. ---

func _build_carbine(k: Kit) -> Dictionary:
	k.box("cerakote", Vector3(0.032, 0.05, 0.24), Vector3(0, 0.055, -0.06), Vector3.ZERO, 0.004)      # upper
	k.box("cerakote", Vector3(0.03, 0.044, 0.19), Vector3(0, 0.012, -0.035), Vector3.ZERO, 0.004)     # lower
	k.box("cerakote", Vector3(0.027, 0.055, 0.075), Vector3(0, -0.028, -0.08), Vector3.ZERO, 0.003)   # magwell
	k.box("weapon_polymer", Vector3(0.024, 0.17, 0.064), Vector3(0, -0.12, -0.095), Vector3(14, 0, 0), 0.006)
	k.box("grip", Vector3(0.028, 0.11, 0.04), Vector3(0, -0.045, 0.035), Vector3(-18, 0, 0), 0.008)
	k.box("cerakote", Vector3(0.006, 0.006, 0.065), Vector3(0, -0.022, -0.005), Vector3.ZERO, 0.002)  # guard
	k.box("weapon_polymer", Vector3(0.046, 0.052, 0.3), Vector3(0, 0.052, -0.33), Vector3.ZERO, 0.009)
	k.rail(Vector3(0, 0.087, -0.2), 0.52)
	k.tube("cerakote", -0.48, -0.6, 0.0095, Vector2(0, 0.052))                                   # barrel
	k.tube("cerakote", -0.59, -0.635, 0.014, Vector2(0, 0.052), 12)                                 # muzzle device
	k.tube("aluminum", 0.07, 0.24, 0.016, Vector2(0, 0.05))                                       # buffer tube
	k.box("weapon_polymer", Vector3(0.04, 0.085, 0.15), Vector3(0, 0.035, 0.195), Vector3.ZERO, 0.01)
	k.box("grip", Vector3(0.042, 0.12, 0.02), Vector3(0, 0.02, 0.28), Vector3.ZERO, 0.006)
	k.box("cerakote", Vector3(0.04, 0.008, 0.02), Vector3(0, 0.074, 0.065), Vector3.ZERO, 0.002)   # charging
	_holo(k, Vector3(0, 0.1, -0.06))
	k.box("trim", Vector3(0.002, 0.006, 0.09), Vector3(0.0165, 0.055, -0.11), Vector3.ZERO, 0.0)     # status
	return {"Muzzle": Vector3(0, 0.052, -0.635), "EjectPort": Vector3(0.017, 0.06, -0.03),
		"GripRight": Vector3(0, -0.04, 0.03), "GripLeft": Vector3(0, 0.02, -0.33)}


func _build_smg(k: Kit) -> Dictionary:
	k.box("cerakote", Vector3(0.036, 0.062, 0.3), Vector3(0, 0.04, -0.08), Vector3.ZERO, 0.006)
	k.box("grip", Vector3(0.028, 0.1, 0.038), Vector3(0, -0.04, 0.03), Vector3(-15, 0, 0), 0.008)
	k.box("weapon_polymer", Vector3(0.022, 0.16, 0.04), Vector3(0, -0.08, -0.11), Vector3(4, 0, 0), 0.005)
	k.box("weapon_polymer", Vector3(0.046, 0.05, 0.13), Vector3(0, 0.035, -0.29), Vector3.ZERO, 0.008)
	k.box("cerakote", Vector3(0.006, 0.006, 0.05), Vector3(0, -0.015, -0.01), Vector3.ZERO, 0.002)
	k.rail(Vector3(0, 0.076, -0.12), 0.2)
	k.tube("cerakote", -0.35, -0.43, 0.008, Vector2(0, 0.04))
	k.tube("cerakote", -0.42, -0.45, 0.012, Vector2(0, 0.04), 12)
	k.tube("aluminum", 0.07, 0.3, 0.006, Vector2(0, 0.06), 8)
	k.tube("aluminum", 0.07, 0.3, 0.006, Vector2(0, 0.0), 8)
	k.box("grip", Vector3(0.04, 0.085, 0.014), Vector3(0, 0.03, 0.305), Vector3.ZERO, 0.004)
	_holo(k, Vector3(0, 0.088, -0.1))
	k.box("trim", Vector3(0.002, 0.006, 0.07), Vector3(0.0185, 0.045, -0.16), Vector3.ZERO, 0.0)
	return {"Muzzle": Vector3(0, 0.04, -0.45), "EjectPort": Vector3(0.019, 0.05, -0.04),
		"GripRight": Vector3(0, -0.04, 0.03), "GripLeft": Vector3(0, 0.0, -0.29)}


func _build_pistol(k: Kit) -> Dictionary:
	k.box("cerakote", Vector3(0.028, 0.032, 0.19), Vector3(0, 0.04, -0.06), Vector3.ZERO, 0.004)    # slide
	for i in 6:
		k.box("cerakote", Vector3(0.0295, 0.02, 0.003), Vector3(0, 0.04, 0.012 + i * 0.006), Vector3.ZERO, 0.0)
	k.box("weapon_polymer", Vector3(0.026, 0.022, 0.165), Vector3(0, 0.013, -0.05), Vector3.ZERO, 0.004)
	k.box("grip", Vector3(0.03, 0.11, 0.048), Vector3(0, -0.045, 0.012), Vector3(-16, 0, 0), 0.009)
	k.box("weapon_polymer", Vector3(0.006, 0.006, 0.05), Vector3(0, -0.012, -0.038), Vector3.ZERO, 0.002)
	k.box("weapon_polymer", Vector3(0.032, 0.012, 0.05), Vector3(0, -0.1, 0.028), Vector3(-16, 0, 0), 0.003)
	k.tube("aluminum", -0.155, -0.16, 0.0055, Vector2(0, 0.045), 10)
	k.box("aluminum", Vector3(0.024, 0.008, 0.032), Vector3(0, 0.06, -0.015), Vector3.ZERO, 0.002)
	k.box("aluminum", Vector3(0.024, 0.022, 0.004), Vector3(0, 0.075, -0.028), Vector3.ZERO, 0.002)
	k.box("glass", Vector3(0.02, 0.018, 0.002), Vector3(0, 0.075, -0.024), Vector3.ZERO, 0.0)
	k.box("sight_dot", Vector3(0.002, 0.002, 0.002), Vector3(0, 0.076, -0.02), Vector3.ZERO, 0.0)
	return {"Muzzle": Vector3(0, 0.045, -0.16), "EjectPort": Vector3(0.015, 0.05, -0.03),
		"GripRight": Vector3(0, -0.04, 0.012), "GripLeft": Vector3(0, -0.05, 0.02)}


func _build_shotgun(k: Kit) -> Dictionary:
	k.box("cerakote", Vector3(0.04, 0.07, 0.24), Vector3(0, 0.035, -0.05), Vector3.ZERO, 0.006)
	k.tube("cerakote", -0.17, -0.76, 0.011, Vector2(0, 0.06))
	k.tube("cerakote", -0.17, -0.68, 0.012, Vector2(0, 0.03))
	k.box("grip", Vector3(0.05, 0.052, 0.2), Vector3(0, 0.035, -0.38), Vector3.ZERO, 0.012)        # pump
	k.box("grip", Vector3(0.03, 0.1, 0.042), Vector3(0, -0.045, 0.04), Vector3(-20, 0, 0), 0.008)
	k.box("weapon_polymer", Vector3(0.04, 0.1, 0.3), Vector3(0, 0.0, 0.24), Vector3(8, 0, 0), 0.012)
	k.box("grip", Vector3(0.042, 0.13, 0.02), Vector3(0, -0.02, 0.39), Vector3(8, 0, 0), 0.006)
	k.box("cerakote", Vector3(0.006, 0.006, 0.06), Vector3(0, -0.012, -0.005), Vector3.ZERO, 0.002)
	k.rail(Vector3(0, 0.074, -0.06), 0.16)
	k.box("aluminum", Vector3(0.004, 0.006, 0.004), Vector3(0, 0.073, -0.75), Vector3.ZERO, 0.0)    # bead
	k.box("trim", Vector3(0.002, 0.004, 0.012), Vector3(0.0205, 0.05, -0.08), Vector3.ZERO, 0.0)     # status LED
	return {"Muzzle": Vector3(0, 0.06, -0.76), "EjectPort": Vector3(0.021, 0.045, -0.06),
		"GripRight": Vector3(0, -0.04, 0.035), "GripLeft": Vector3(0, 0.0, -0.38)}


func _build_marksman(k: Kit) -> Dictionary:
	k.box("cerakote", Vector3(0.034, 0.054, 0.27), Vector3(0, 0.055, -0.07), Vector3.ZERO, 0.004)
	k.box("cerakote", Vector3(0.032, 0.046, 0.2), Vector3(0, 0.012, -0.035), Vector3.ZERO, 0.004)
	k.box("weapon_polymer", Vector3(0.026, 0.11, 0.07), Vector3(0, -0.075, -0.09), Vector3(4, 0, 0), 0.006)
	k.box("grip", Vector3(0.028, 0.11, 0.04), Vector3(0, -0.045, 0.035), Vector3(-18, 0, 0), 0.008)
	k.box("cerakote", Vector3(0.006, 0.006, 0.065), Vector3(0, -0.022, -0.005), Vector3.ZERO, 0.002)
	k.box("weapon_polymer", Vector3(0.048, 0.054, 0.38), Vector3(0, 0.052, -0.39), Vector3.ZERO, 0.009)
	k.rail(Vector3(0, 0.09, -0.24), 0.6)
	k.tube("cerakote", -0.58, -0.86, 0.0105, Vector2(0, 0.052))
	k.tube("cerakote", -0.85, -0.9, 0.015, Vector2(0, 0.052), 12)
	k.tube("aluminum", 0.07, 0.29, 0.017, Vector2(0, 0.05))
	k.box("weapon_polymer", Vector3(0.042, 0.1, 0.2), Vector3(0, 0.03, 0.24), Vector3.ZERO, 0.012)
	k.box("grip", Vector3(0.044, 0.13, 0.02), Vector3(0, 0.02, 0.345), Vector3.ZERO, 0.006)
	# Scope: tube, objective bell, eyepiece, turret, rings, lenses.
	k.tube("aluminum", 0.0, -0.26, 0.015, Vector2(0, 0.13), 14)
	k.tube("aluminum", -0.24, -0.31, 0.022, Vector2(0, 0.13), 14)
	k.tube("aluminum", 0.0, 0.06, 0.019, Vector2(0, 0.13), 14)
	k.tube("aluminum", -0.11, -0.14, 0.008, Vector2(0, 0.15), 8)
	for z in [-0.04, -0.2]:
		k.box("aluminum", Vector3(0.038, 0.04, 0.016), Vector3(0, 0.11, z), Vector3.ZERO, 0.004)
	k.box("glass", Vector3(0.036, 0.036, 0.002), Vector3(0, 0.13, -0.311), Vector3.ZERO, 0.0)
	k.box("trim", Vector3(0.002, 0.006, 0.09), Vector3(0.0175, 0.055, -0.12), Vector3.ZERO, 0.0)
	return {"Muzzle": Vector3(0, 0.052, -0.9), "EjectPort": Vector3(0.018, 0.06, -0.035),
		"GripRight": Vector3(0, -0.04, 0.03), "GripLeft": Vector3(0, 0.02, -0.4)}


func _build_knife(k: Kit) -> Dictionary:
	# Handle along +Z from the guard, blade along -Z. Origin at the middle of the handle.
	k.box("grip", Vector3(0.024, 0.03, 0.12), Vector3(0, 0, 0), Vector3.ZERO, 0.008)
	for i in 5:
		k.box("grip", Vector3(0.026, 0.032, 0.006), Vector3(0, 0, -0.04 + i * 0.02), Vector3.ZERO, 0.002)
	k.box("cerakote", Vector3(0.026, 0.05, 0.012), Vector3(0, 0.002, -0.066), Vector3.ZERO, 0.003)   # guard
	k.box("cerakote", Vector3(0.026, 0.032, 0.014), Vector3(0, 0, 0.067), Vector3.ZERO, 0.004)       # pommel
	k.blade(Vector3(0, 0.004, -0.072), 0.17, 0.032, 0.004)
	for i in 6:
		k.box("blade", Vector3(0.0045, 0.004, 0.005), Vector3(0, 0.02, -0.09 - i * 0.008), Vector3(0, 0, 0), 0.0)
	return {"Muzzle": Vector3(0, 0.0, -0.245), "EjectPort": Vector3(0, 0.02, -0.1),
		"GripRight": Vector3(0, 0, 0.0), "GripLeft": Vector3(0, 0, 0.0)}


## Holographic sight: base, hood and a dark window (no glow: one accent per weapon).
static func _holo(k: Kit, at: Vector3) -> void:
	k.box("aluminum", Vector3(0.03, 0.014, 0.07), at, Vector3.ZERO, 0.003)
	k.box("aluminum", Vector3(0.004, 0.04, 0.055), at + Vector3(-0.016, 0.026, -0.004), Vector3.ZERO, 0.0015)
	k.box("aluminum", Vector3(0.004, 0.04, 0.055), at + Vector3(0.016, 0.026, -0.004), Vector3.ZERO, 0.0015)
	k.box("aluminum", Vector3(0.036, 0.005, 0.055), at + Vector3(0, 0.048, -0.004), Vector3.ZERO, 0.0015)
	k.box("glass", Vector3(0.028, 0.034, 0.003), at + Vector3(0, 0.028, -0.025), Vector3.ZERO, 0.0)


## Collects shapes per material kind and commits them as one mesh with a surface per material.
class Kit:
	## Materials are shared between weapons: by kind, and by team for the accents (trim, sight dot).
	static var _mats: Dictionary = {}

	var team := ""
	var tools: Dictionary = {}

	static func material(kind: String, t: String) -> StandardMaterial3D:
		var key := kind + ":" + (t if kind == "trim" or kind == "sight_dot" else "")
		if not _mats.has(key):
			_mats[key] = DuetMaterials.make(kind, t)
		return _mats[key]

	func _init(t: String) -> void:
		team = t

	func st(kind: String) -> SurfaceTool:
		if not tools.has(kind):
			tools[kind] = MeshKit.begin()
		return tools[kind]

	func box(kind: String, size: Vector3, pos: Vector3, rot_deg: Vector3 = Vector3.ZERO, radius: float = -1.0) -> void:
		var r := radius if radius >= 0.0 else minf(0.004, minf(size.x, minf(size.y, size.z)) * 0.2)
		var xf := Transform3D(Basis.from_euler(rot_deg * (PI / 180.0)), pos)
		MeshKit.rounded_box(st(kind), xf, size, r, 2 if r > 0.007 else 1)

	## A round part along -Z from z0 to z1 (z1 further forward), centred at (x, y).
	func tube(kind: String, z0: float, z1: float, r: float, xy: Vector2, sides: int = 12) -> void:
		var h := absf(z1 - z0)
		var xf := Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(xy.x, xy.y, (z0 + z1) * 0.5))
		MeshKit.cylinder(st(kind), xf, r, h, sides)

	## A top rail with cross slots, centred at c, length along Z.
	func rail(c: Vector3, length: float) -> void:
		box("aluminum", Vector3(0.021, 0.01, length), c, Vector3.ZERO, 0.0015)
		var n := int(length / 0.03)
		for i in n:
			var z := c.z - length * 0.5 + 0.015 + i * 0.03
			box("aluminum", Vector3(0.023, 0.005, 0.009), Vector3(c.x, c.y + 0.006, z), Vector3.ZERO, 0.0)

	## A knife blade from base (at the guard) forward along -Z: a flat spine and an edge tapering to a tip.
	func blade(base: Vector3, length: float, height: float, thick: float) -> void:
		var body_len := length * 0.78
		MeshKit.rounded_box(st("blade"), Transform3D(Basis(), base + Vector3(0, 0, -body_len * 0.5)),
			Vector3(thick, height, body_len), 0.0, 1, Vector2.ONE)
		# Tip: a wedge from full height to a point, edge rising to the spine.
		var tip_len := length - body_len
		var t0 := base + Vector3(0, 0, -body_len)
		var tip := t0 + Vector3(0, height * 0.35, -tip_len)
		var top := t0 + Vector3(0, height * 0.5, 0)
		var bot := t0 + Vector3(0, -height * 0.5, 0)
		var hx := Vector3(thick * 0.5, 0, 0)
		var s := st("blade")
		var n_l := Vector3.LEFT
		var n_r := Vector3.RIGHT
		MeshKit.tri(s, [top - hx, bot - hx, tip], [n_l, n_l, n_l], [Vector2(0, 0), Vector2(0, 1), Vector2(1, 0.3)],
			Transform3D())
		MeshKit.tri(s, [top + hx, tip, bot + hx], [n_r, n_r, n_r], [Vector2(0, 0), Vector2(1, 0.3), Vector2(0, 1)],
			Transform3D())
		var n_t := (tip - top).cross(Vector3.RIGHT).normalized()
		MeshKit.quad(s, [top - hx, top + hx, tip, tip], [n_t, n_t, n_t, n_t],
			[Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)], Transform3D())
		var n_b := (tip - bot).cross(Vector3.LEFT).normalized()
		MeshKit.quad(s, [bot + hx, bot - hx, tip, tip], [n_b, n_b, n_b, n_b],
			[Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)], Transform3D())

	func commit() -> ArrayMesh:
		var mesh := ArrayMesh.new()
		for kind in tools:
			MeshKit.finish(tools[kind], mesh, Kit.material(str(kind), team))
		return mesh

