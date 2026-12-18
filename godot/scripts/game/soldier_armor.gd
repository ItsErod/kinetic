extends RefCounted
## KINETIC soldier armor kit: the swappable armor pieces (helmet, torso, arms, legs) that game/soldier_body.gd puts on
## the shared humanoid skeleton, built in code in the clean, realistic Mirror's Edge (2008) style from
## game/mesh_kit.gd shapes. Neutral painted plates and dark polymer, with team paint accents and emissive team strips.
## Generated models can replace any piece: soldier_body.gd loads res://assets/local/models/soldier/<slot>_<id>.glb
## first when it exists (git-ignored, see docs/kb/questions/20261213-2210-duet-realistic-models.md).
## Usage (soldier_body.gd does this): SoldierArmor.build(slot, id, add) where add.call(bone, kind) returns the
## SurfaceTool for that bone and material kind. Kinds: armor (painted plate), dark (polymer), webbing, metal, visor,
## strip (emissive team colour), accent (team paint).

const MeshKit = preload("res://scripts/game/mesh_kit.gd")

const SLOTS: Array[String] = ["helmet", "torso", "arms", "legs"]
const IDS := {
	"helmet": ["operator", "recon"],
	"torso": ["plate_carrier", "light_rig"],
	"arms": ["guards", "sleeves"],
	"legs": ["knee_guards", "thigh_plates"],
}
const DEFAULTS := {"helmet": "operator", "torso": "plate_carrier", "arms": "guards", "legs": "knee_guards"}


static func ids(slot: String) -> Array:
	return IDS.get(slot, [])


static func has_piece(slot: String, id: String) -> bool:
	return (IDS.get(slot, []) as Array).has(id)


static func _at(p: Vector3) -> Transform3D:
	return Transform3D(Basis(), p)


static func _box(add: Callable, bone: String, kind: String, c: Vector3, size: Vector3, r: float,
		rot: Vector3 = Vector3.ZERO, taper: Vector2 = Vector2.ONE) -> void:
	var st: SurfaceTool = add.call(bone, kind)
	# Small trims and strips get a single chamfer step; larger plates a smooth two step bevel.
	MeshKit.rounded_box(st, Transform3D(Basis.from_euler(rot * (PI / 180.0)), c), size, r, 1 if r <= 0.012 else 2, taper)


## Builds one piece. Returns false for an unknown slot or id.
static func build(slot: String, id: String, add: Callable) -> bool:
	if not has_piece(slot, id):
		return false
	match slot:
		"helmet":
			_helmet(id, add)
		"torso":
			_torso(id, add)
		"arms":
			for side in ["Left", "Right"]:
				_arm(id, side, -1.0 if side == "Left" else 1.0, add)
		"legs":
			for side in ["Left", "Right"]:
				_leg(id, side, -1.0 if side == "Left" else 1.0, add)
	return true


static func _helmet(id: String, add: Callable) -> void:
	var h := "Head"
	if id == "operator":
		# High cut shell, ear cups, a wraparound visor band and a jaw guard.
		MeshKit.ellipsoid(add.call(h, "armor"), _at(Vector3(0, 0.112, 0.004)), Vector3(0.104, 0.104, 0.118), 20, 8, -0.12, 1.0)
		MeshKit.ellipsoid(add.call(h, "visor"), _at(Vector3(0, 0.1, -0.004)), Vector3(0.1, 0.09, 0.113), 18, 4, -0.42, 0.18,
			2.3, -1.15)
		MeshKit.ellipsoid(add.call(h, "dark"), _at(Vector3(0, 0.035, -0.03)), Vector3(0.078, 0.06, 0.088), 16, 5, -0.9, 0.15,
			2.0, -1.0)
		for sx in [-1.0, 1.0]:
			MeshKit.cylinder(add.call(h, "dark"), MeshKit.along(Vector3(sx, 0, 0), Vector3(sx * 0.098, 0.075, 0.012)), 0.038, 0.032, 14)
			_box(add, h, "accent", Vector3(sx * 0.099, 0.15, 0.03), Vector3(0.01, 0.04, 0.07), 0.004, Vector3(0, 0, sx * 12.0))
		_box(add, h, "strip", Vector3(0, 0.214, 0.012), Vector3(0.022, 0.008, 0.15), 0.003, Vector3(-6, 0, 0))
		_box(add, h, "dark", Vector3(0, 0.175, -0.108), Vector3(0.05, 0.03, 0.018), 0.006, Vector3(20, 0, 0))
	else:
		# Closed helmet with a full face visor and twin side strips.
		MeshKit.ellipsoid(add.call(h, "armor"), _at(Vector3(0, 0.1, 0.006)), Vector3(0.112, 0.126, 0.126), 22, 10, -0.62, 1.0)
		MeshKit.ellipsoid(add.call(h, "visor"), _at(Vector3(0, 0.094, 0.002)), Vector3(0.114, 0.12, 0.128), 20, 6, -0.6, 0.3,
			2.4, -1.2)
		MeshKit.ellipsoid(add.call(h, "dark"), _at(Vector3(0, 0.0, 0.0)), Vector3(0.09, 0.05, 0.1), 16, 3, -1.0, 0.0)
		for sx in [-1.0, 1.0]:
			_box(add, h, "strip", Vector3(sx * 0.11, 0.11, 0.03), Vector3(0.008, 0.012, 0.13), 0.003, Vector3(0, 0, sx * 8.0))
			_box(add, h, "accent", Vector3(sx * 0.1, 0.18, 0.04), Vector3(0.012, 0.05, 0.09), 0.005, Vector3(0, 0, sx * 28.0))


static func _torso(id: String, add: Callable) -> void:
	# Belt on the hips for both.
	_box(add, "Hips", "webbing", Vector3(0, 0.05, 0.0), Vector3(0.35, 0.055, 0.235), 0.025)
	_box(add, "Hips", "metal", Vector3(0, 0.05, -0.12), Vector3(0.055, 0.035, 0.012), 0.004)
	_box(add, "Hips", "dark", Vector3(0.15, 0.0, 0.05), Vector3(0.05, 0.1, 0.09), 0.012)
	if id == "plate_carrier":
		_box(add, "Chest", "armor", Vector3(0, 0.12, -0.128), Vector3(0.3, 0.3, 0.045), 0.018, Vector3(-4, 0, 0))
		_box(add, "Chest", "armor", Vector3(0, 0.12, 0.122), Vector3(0.3, 0.32, 0.04), 0.018, Vector3(4, 0, 0))
		_box(add, "Spine", "webbing", Vector3(0, 0.1, 0.0), Vector3(0.34, 0.15, 0.25), 0.04)
		for x in [-0.085, 0.0, 0.085]:
			_box(add, "Spine", "dark", Vector3(x, 0.09, -0.142), Vector3(0.075, 0.11, 0.05), 0.012)
		for sx in [-1.0, 1.0]:
			_box(add, "Chest", "webbing", Vector3(sx * 0.1, 0.27, 0.0), Vector3(0.06, 0.025, 0.26), 0.01)
		_box(add, "Chest", "strip", Vector3(0, 0.25, -0.153), Vector3(0.22, 0.012, 0.008), 0.003)
		_box(add, "Chest", "strip", Vector3(0, 0.12, 0.145), Vector3(0.012, 0.22, 0.008), 0.003)
		_box(add, "Chest", "accent", Vector3(0.09, 0.17, -0.153), Vector3(0.06, 0.04, 0.006), 0.003)
	else:
		_box(add, "Chest", "dark", Vector3(0, 0.03, -0.13), Vector3(0.28, 0.15, 0.06), 0.02)
		for x in [-0.09, 0.0, 0.09]:
			_box(add, "Chest", "webbing", Vector3(x, 0.03, -0.165), Vector3(0.07, 0.1, 0.02), 0.008)
		for sx in [-1.0, 1.0]:
			_box(add, "Chest", "webbing", Vector3(sx * 0.08, 0.2, -0.01), Vector3(0.04, 0.03, 0.27), 0.01, Vector3(0, sx * 18.0, 0))
		_box(add, "Chest", "strip", Vector3(0, 0.11, -0.163), Vector3(0.18, 0.01, 0.008), 0.003)
		_box(add, "Chest", "strip", Vector3(0, 0.14, 0.13), Vector3(0.012, 0.16, 0.008), 0.003)
		_box(add, "Chest", "accent", Vector3(0, 0.2, 0.118), Vector3(0.12, 0.05, 0.008), 0.003)


static func _arm(id: String, side: String, sx: float, add: Callable) -> void:
	var up := side + "UpperArm"
	var lo := side + "LowerArm"
	if id == "guards":
		MeshKit.ellipsoid(add.call(up, "armor"), Transform3D(Basis.from_euler(Vector3(0, 0, sx * 0.25)), Vector3(sx * 0.012, -0.03, 0)),
			Vector3(0.074, 0.075, 0.074), 16, 6, -0.25, 1.0)
		_box(add, up, "accent", Vector3(sx * 0.078, -0.06, 0), Vector3(0.008, 0.05, 0.05), 0.003)
		_box(add, up, "strip", Vector3(sx * 0.072, -0.11, 0), Vector3(0.008, 0.06, 0.012), 0.003)
		_box(add, lo, "armor", Vector3(0, -0.13, -0.006), Vector3(0.086, 0.15, 0.09), 0.022, Vector3.ZERO, Vector2(0.88, 0.92))
		MeshKit.ellipsoid(add.call(lo, "dark"), _at(Vector3(0, 0.0, 0.04)), Vector3(0.045, 0.045, 0.03), 12, 5, -0.4, 1.0)
	else:
		_box(add, up, "strip", Vector3(sx * 0.052, -0.1, 0), Vector3(0.006, 0.07, 0.012), 0.002)
		MeshKit.cylinder(add.call(lo, "dark"), _at(Vector3(0, -0.23, 0)), 0.036, 0.05, 14)
		_box(add, up, "dark", Vector3(sx * 0.05, -0.05, 0), Vector3(0.012, 0.06, 0.07), 0.004)


static func _leg(id: String, side: String, sx: float, add: Callable) -> void:
	var up := side + "UpperLeg"
	var lo := side + "LowerLeg"
	MeshKit.ellipsoid(add.call(lo, "dark"), _at(Vector3(0, -0.01, -0.05)), Vector3(0.058, 0.066, 0.036), 14, 6, -0.6, 1.0, 3.6, -1.8)
	MeshKit.cylinder(add.call(lo, "webbing"), _at(Vector3(0, -0.07, 0)), 0.061, 0.022, 16)
	_box(add, up, "strip", Vector3(sx * 0.088, -0.16, 0.0), Vector3(0.008, 0.12, 0.016), 0.003)
	if id == "thigh_plates":
		_box(add, up, "armor", Vector3(0, -0.15, -0.078), Vector3(0.13, 0.2, 0.03), 0.012, Vector3(-4, 0, 0), Vector2(1.1, 1.0))
		_box(add, up, "accent", Vector3(0, -0.07, -0.094), Vector3(0.08, 0.02, 0.006), 0.003)
		_box(add, up, "dark", Vector3(sx * 0.09, -0.08, 0.02), Vector3(0.04, 0.12, 0.09), 0.012)
