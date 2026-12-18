extends Node3D
## KINETIC soldier body: a realistic near-future soldier in the clean Mirror's Edge (2008) style (docs/kb/00-vision.md),
## built in code on a Skeleton3D with the standard humanoid bone set: a base body (undersuit, gloves, boots) plus
## swappable armor pieces from game/soldier_armor.gd (helmet, torso, arms, legs) with team paint accents and emissive
## team strips (red #ff2a3a, blue #2a7bff). PBR materials (game/mesh_kit.gd). Used for bots, remote players and the
## local first-person body. Generated models win when present: res://assets/local/models/soldier/base.glb for the
## body and <slot>_<id>.glb for armor (git-ignored; see docs/kb/questions/20261213-2210-duet-realistic-models.md).
## Wiring: preload helper, not a PARTS entry:
##   const SoldierBody = preload("res://scripts/game/soldier_body.gd")
##   var body = SoldierBody.new(); body.team = "red"; some_character.add_child(body)
## It joins group "soldier_bodies". Origin is at the feet, facing -Z like every Godot character.
## The skeleton is the child named "Skeleton3D"; bone names follow Godot's SkeletonProfileHumanoid so retargeted
## clips (anim_controller.gd's optional glb loader) line up. Each bone carries its body MeshInstance3D ("Mesh") and
## any armor ("Armor_<slot>") through a BoneAttachment3D named "<Bone>Part", so parts can be hidden one by one.

signal team_changed(team: String)
signal armor_changed(slot: String, id: String)

const TeamManager = preload("res://scripts/game/team_manager.gd")
const MeshKit = preload("res://scripts/game/mesh_kit.gd")
const SoldierArmor = preload("res://scripts/game/soldier_armor.gd")
const SkeletonMirror = preload("res://scripts/game/skeleton_mirror.gd")
## Folder of optional generated models (git-ignored).
const MODEL_DIR := "res://assets/local/models/soldier/"
const ARMOR_SLOTS: Array[String] = ["helmet", "torso", "arms", "legs"]
const NEUTRAL := Color(0.75, 0.82, 0.9)

## [bone, parent, rest position relative to the parent]. Rest rotations are identity: +X rotation swings a limb
## forward, the character faces -Z, its left is -X.
const BONES := [
	["Hips", "", Vector3(0, 0.9, 0)],
	["Spine", "Hips", Vector3(0, 0.12, 0)],
	["Chest", "Spine", Vector3(0, 0.2, 0)],
	["Neck", "Chest", Vector3(0, 0.22, 0)],
	["Head", "Neck", Vector3(0, 0.1, 0)],
	["LeftShoulder", "Chest", Vector3(-0.06, 0.2, 0)],
	["LeftUpperArm", "LeftShoulder", Vector3(-0.14, 0, 0)],
	["LeftLowerArm", "LeftUpperArm", Vector3(0, -0.28, 0)],
	["LeftHand", "LeftLowerArm", Vector3(0, -0.26, 0)],
	["RightShoulder", "Chest", Vector3(0.06, 0.2, 0)],
	["RightUpperArm", "RightShoulder", Vector3(0.14, 0, 0)],
	["RightLowerArm", "RightUpperArm", Vector3(0, -0.28, 0)],
	["RightHand", "RightLowerArm", Vector3(0, -0.26, 0)],
	["LeftUpperLeg", "Hips", Vector3(-0.1, -0.05, 0)],
	["LeftLowerLeg", "LeftUpperLeg", Vector3(0, -0.4, 0)],
	["LeftFoot", "LeftLowerLeg", Vector3(0, -0.4, 0)],
	["RightUpperLeg", "Hips", Vector3(0.1, -0.05, 0)],
	["RightLowerLeg", "RightUpperLeg", Vector3(0, -0.4, 0)],
	["RightFoot", "RightLowerLeg", Vector3(0, -0.4, 0)],
]
const BONE_COUNT := 19
## Bones hidden for the local first-person view (camera sits inside the head; the helmet goes with them).
const HEAD_BONES: Array[String] = ["Head", "Neck"]

@export var team := "":
	set(value):
		team = value if value in ["red", "blue"] else ""
		_apply_team()
		team_changed.emit(team)
## Shadow casting for every part.
@export var cast_shadows := true


var skeleton: Skeleton3D
var parts: Dictionary = {}          # bone name -> body MeshInstance3D ("Mesh")
## slot -> Array of armor MeshInstance3D (one per bone the piece covers).
var armor_meshes: Dictionary = {}
## slot -> armor id currently worn.
var armor_ids: Dictionary = {}
## True when res://assets/local/models/soldier/base.glb replaced the code-built body.
var external_base := false
## The pm06 player model (game/skeleton_mirror.gd) when res://assets/local/models/player/soldier.glb exists. It carries
## the gear too, so the code-built armor hides while it is on.
var player_model: Node3D = null

var _mat: Dictionary = {}           # fabric, webbing, rubber, armor, dark, metal, visor, strip, accent
var _attach: Dictionary = {}        # bone -> BoneAttachment3D
var _layer := 0
var _shadow_only: Dictionary = {}   # bone -> true while that bone only casts shadows
var _hidden: Dictionary = {}        # bone -> true while hidden


func _init() -> void:
	add_to_group("soldier_bodies")
	_build_materials()
	_build_skeleton()
	_build_parts()
	for slot in ARMOR_SLOTS:
		set_armor(slot, str(SoldierArmor.DEFAULTS[slot]))
	_apply_team()


static func bone_names() -> Array[String]:
	var out: Array[String] = []
	for b in BONES:
		out.append(str(b[0]))
	return out


func bone_index(bone: String) -> int:
	return skeleton.find_bone(bone) if skeleton != null else -1


func get_team() -> String:
	return team


func team_color() -> Color:
	if team == "red":
		return TeamManager.COLOR_RED
	if team == "blue":
		return TeamManager.COLOR_BLUE
	return NEUTRAL


## Puts on an armor piece (ids in game/soldier_armor.gd, or "none" to take the slot off). Returns false for an
## unknown slot or id. A generated model at MODEL_DIR/<slot>_<id>.glb wins over the code-built piece.
func set_armor(slot: String, id: String) -> bool:
	if not (slot in ARMOR_SLOTS):
		return false
	if id != "none" and not SoldierArmor.has_piece(slot, id):
		return false
	for mi in armor_meshes.get(slot, []):
		if is_instance_valid(mi):
			(mi as Node).get_parent().remove_child(mi)
			(mi as Node).queue_free()
	var made: Array = []
	if id != "none":
		made = _load_external(MODEL_DIR + "%s_%s.glb" % [slot, id], "Armor_" + slot)
		if made.is_empty():
			made = _build_armor(slot, id)
	armor_meshes[slot] = made
	armor_ids[slot] = id
	_refresh_all()
	armor_changed.emit(slot, id)
	return true


func get_armor() -> Dictionary:
	return armor_ids.duplicate()


## Every MeshInstance3D on one bone (body plus armor).
func bone_meshes(bone: String) -> Array:
	var out: Array = []
	var att: Node = _attach.get(bone)
	if att == null:
		return out
	for c in att.get_children():
		if c is MeshInstance3D:
			out.append(c)
	return out


## Shows or hides everything carried by one bone.
func set_part_visible(bone: String, on: bool) -> void:
	if on:
		_hidden.erase(bone)
	else:
		_hidden[bone] = true
	_refresh_bone(bone)


## Keeps a bone's meshes (body and armor) as shadow casters only, for the local first-person body.
func set_part_shadow_only(bone: String, on: bool) -> void:
	if on:
		_shadow_only[bone] = true
	else:
		_shadow_only.erase(bone)
	_refresh_bone(bone)


## First person: hides the head, neck and helmet (the camera sits there) but keeps their shadow.
func set_first_person(on: bool) -> void:
	for b in HEAD_BONES:
		set_part_shadow_only(b, on)


## Total triangles over the body and the armor worn.
func tri_count() -> int:
	var total := 0
	for b in _attach:
		for mi in bone_meshes(str(b)):
			if (mi as MeshInstance3D).visible:
				total += MeshKit.tri_count((mi as MeshInstance3D).mesh)
	return total


## Puts every part on one visual layer (1 based, as in the editor): AnimTuning.BODY_LAYER_FIRST_PERSON (19) for
## the local first-person body, BODY_LAYER_THIRD_PERSON (20) for everyone else's.
func set_visual_layer(layer: int) -> void:
	_layer = layer
	_refresh_all()


## The soldier_factory contract: takes the player anim state Dictionary and passes it to the animation controller
## child (game/anim_controller.gd) when there is one. Returns false when there is none.
func set_anim_state(state: Dictionary) -> bool:
	for c in get_children():
		if c.has_method("set_anim_state") and c is AnimationMixer:
			c.call("set_anim_state", state)
			return true
	return false


## World position of a bone (the body must be in the tree).
func bone_global_position(bone: String) -> Vector3:
	var i := bone_index(bone)
	if i < 0:
		return global_position
	return skeleton.global_transform * skeleton.get_bone_global_pose(i).origin


func material(kind: String) -> StandardMaterial3D:
	return _mat.get(kind)


func _shadow_mode() -> GeometryInstance3D.ShadowCastingSetting:
	return GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _refresh_all() -> void:
	for b in _attach:
		_refresh_bone(str(b))


func _refresh_bone(bone: String) -> void:
	for mi in bone_meshes(bone):
		var m := mi as MeshInstance3D
		if external_base and (m.name == "Mesh" or (player_model != null and str(m.name).begins_with("Armor_"))):
			# ch02: the pm06 mirror collapses shadow only bones (first person head, arms) on the GLB, so the code
			# parts of those bones stay on as shadow casters and the body keeps a full shadow on the floor.
			var keep_shadow := player_model != null and _shadow_only.has(bone) and not _hidden.has(bone)
			m.visible = keep_shadow
			if keep_shadow:
				m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
				if _layer > 0:
					m.layers = 1 << (_layer - 1)
			continue
		m.visible = not _hidden.has(bone)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if _shadow_only.has(bone) else _shadow_mode()
		if _layer > 0:
			m.layers = 1 << (_layer - 1)


func _build_materials() -> void:
	_mat = {
		"fabric": MeshKit.pbr("fabric", Color(0.24, 0.25, 0.25)),
		"webbing": MeshKit.pbr("fabric", Color(0.15, 0.155, 0.15)),
		"rubber": MeshKit.pbr("rubber"),
		"armor": MeshKit.pbr("painted", Color(0.6, 0.61, 0.6)),
		"dark": MeshKit.pbr("polymer"),
		"metal": MeshKit.pbr("gunmetal"),
		"visor": MeshKit.pbr("visor"),
		"strip": MeshKit.pbr("emissive"),
		"accent": MeshKit.pbr("painted"),
	}
	# Open shells (helmet, pads, visor) show their inside from below.
	for k in ["armor", "dark", "visor", "accent"]:
		(_mat[k] as StandardMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
	var strip: StandardMaterial3D = _mat["strip"]
	strip.emission_energy_multiplier = 3.5


func _apply_team() -> void:
	if _mat.is_empty():
		return
	var c := team_color()
	var visor: StandardMaterial3D = _mat["visor"]
	visor.emission = c * 0.22
	var strip: StandardMaterial3D = _mat["strip"]
	strip.albedo_color = c
	strip.emission = c
	var accent: StandardMaterial3D = _mat["accent"]
	accent.albedo_color = c.darkened(0.15) if team != "" else Color(0.42, 0.44, 0.46)


func _build_skeleton() -> void:
	skeleton = Skeleton3D.new()
	skeleton.name = "Skeleton3D"
	for b in BONES:
		var i := skeleton.get_bone_count()
		skeleton.add_bone(str(b[0]))
		if str(b[1]) != "":
			skeleton.set_bone_parent(i, skeleton.find_bone(str(b[1])))
		var rest := Transform3D(Basis.IDENTITY, b[2])
		skeleton.set_bone_rest(i, rest)
		skeleton.set_bone_pose(i, rest)
	add_child(skeleton)
	for b in BONES:
		var att := BoneAttachment3D.new()
		att.name = str(b[0]) + "Part"
		att.bone_name = str(b[0])
		skeleton.add_child(att)
		_attach[str(b[0])] = att


## Commits per-material SurfaceTools into one mesh and hangs it on a bone.
func _commit(bone: String, node_name: String, sts: Dictionary) -> MeshInstance3D:
	var mesh := ArrayMesh.new()
	for kind in sts:
		MeshKit.finish(sts[kind], mesh, _mat[kind])
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = mesh
	mi.cast_shadow = _shadow_mode()
	(_attach[bone] as Node).add_child(mi)
	return mi


func _build_parts() -> void:
	var by_bone: Dictionary = {}
	var add := func(bone: String, kind: String) -> SurfaceTool:
		if not by_bone.has(bone):
			by_bone[bone] = {}
		var d: Dictionary = by_bone[bone]
		if not d.has(kind):
			d[kind] = MeshKit.begin()
		return d[kind]
	_build_base(add)
	for b in BONES:
		var bone := str(b[0])
		if by_bone.has(bone):
			parts[bone] = _commit(bone, "Mesh", by_bone[bone])
	var ext := _load_external(MODEL_DIR + "base.glb", "BaseModel")
	external_base = not ext.is_empty()
	if not external_base:
		player_model = SkeletonMirror.attach_to(self)
		external_base = player_model != null


func _build_armor(slot: String, id: String) -> Array:
	var by_bone: Dictionary = {}
	var add := func(bone: String, kind: String) -> SurfaceTool:
		if not by_bone.has(bone):
			by_bone[bone] = {}
		var d: Dictionary = by_bone[bone]
		if not d.has(kind):
			d[kind] = MeshKit.begin()
		return d[kind]
	SoldierArmor.build(slot, id, add)
	var out: Array = []
	for bone in by_bone:
		out.append(_commit(str(bone), "Armor_" + slot, by_bone[bone]))
	return out


## Loads a generated model when it exists. Skinned meshes are moved under the skeleton (bone names must match the
## humanoid profile); unskinned meshes named after a bone go on that bone. Returns the meshes added.
func _load_external(path: String, node_name: String) -> Array:
	var out: Array = []
	if not ResourceLoader.exists(path):
		return out
	var res = load(path)
	if not (res is PackedScene):
		return out
	var inst: Node = (res as PackedScene).instantiate()
	var found: Array = inst.find_children("*", "MeshInstance3D", true, false)
	for n in found:
		var mi := n as MeshInstance3D
		var bone := ""
		for b in BONES:
			if str(mi.name).begins_with(str(b[0])):
				bone = str(b[0])
		mi.get_parent().remove_child(mi)
		if mi.skin != null or bone == "":
			skeleton.add_child(mi)
			mi.skeleton = NodePath("..")
		else:
			(_attach[bone] as Node).add_child(mi)
		mi.name = node_name
		out.append(mi)
	inst.free()
	return out


static func _at(p: Vector3) -> Transform3D:
	return Transform3D(Basis(), p)


## The base body: undersuit with realistic proportions, gloves and boots. Bone local space, limbs run down -Y.
func _build_base(add: Callable) -> void:
	MeshKit.rounded_box(add.call("Hips", "fabric"), _at(Vector3(0, -0.02, 0.005)), Vector3(0.33, 0.2, 0.21), 0.07, 3,
		Vector2(0.96, 0.95))
	MeshKit.rounded_box(add.call("Spine", "fabric"), _at(Vector3(0, 0.1, 0.0)), Vector3(0.29, 0.24, 0.19), 0.075, 3,
		Vector2(1.1, 1.08))
	MeshKit.rounded_box(add.call("Chest", "fabric"), _at(Vector3(0, 0.11, 0.0)), Vector3(0.35, 0.28, 0.215), 0.085, 3,
		Vector2(1.06, 0.98))
	# Trapezius slopes from the neck to the shoulders, so the neck does not stand out of a flat box top.
	for sx in [-1.0, 1.0]:
		MeshKit.rounded_box(add.call("Chest", "fabric"), Transform3D(Basis.from_euler(Vector3(0, 0, sx * -0.38)),
			Vector3(sx * 0.085, 0.235, 0.01)), Vector3(0.17, 0.07, 0.13), 0.03, 2)
	MeshKit.lathe(add.call("Neck", "webbing"), _at(Vector3.ZERO), [Vector3(0.13, 0, 0), Vector3(0.12, 0.056, 0.06),
		Vector3(0.0, 0.062, 0.066), Vector3(-0.03, 0.08, 0.085), Vector3(-0.04, 0, 0)], 16)
	MeshKit.ellipsoid(add.call("Head", "webbing"), _at(Vector3(0, 0.088, -0.006)), Vector3(0.084, 0.114, 0.102), 18, 10)
	for side in ["Left", "Right"]:
		var sx := -1.0 if side == "Left" else 1.0
		MeshKit.ellipsoid(add.call(side + "Shoulder", "fabric"), _at(Vector3(sx * 0.1, -0.012, 0.0)),
			Vector3(0.075, 0.06, 0.07), 14, 7)
		MeshKit.lathe(add.call(side + "UpperArm", "fabric"), _at(Vector3.ZERO), [Vector3(0.035, 0, 0),
			Vector3(0.02, 0.05, 0.052), Vector3(-0.06, 0.055, 0.058), Vector3(-0.16, 0.05, 0.052),
			Vector3(-0.25, 0.043, 0.045), Vector3(-0.3, 0.04, 0.042), Vector3(-0.32, 0, 0)], 14)
		MeshKit.lathe(add.call(side + "LowerArm", "fabric"), _at(Vector3.ZERO), [Vector3(0.02, 0, 0),
			Vector3(0.0, 0.042, 0.044), Vector3(-0.06, 0.046, 0.05), Vector3(-0.18, 0.036, 0.038),
			Vector3(-0.25, 0.031, 0.033), Vector3(-0.27, 0, 0)], 14)
		# Glove: palm, fingers in a light grip curl, thumb.
		var hand: String = side + "Hand"
		MeshKit.rounded_box(add.call(hand, "rubber"), _at(Vector3(0, -0.05, -0.006)), Vector3(0.085, 0.1, 0.036), 0.016, 2)
		MeshKit.rounded_box(add.call(hand, "rubber"), Transform3D(Basis.from_euler(Vector3(0.45, 0, 0)), Vector3(0, -0.125, -0.018)),
			Vector3(0.08, 0.07, 0.03), 0.013, 2)
		MeshKit.rounded_box(add.call(hand, "rubber"), Transform3D(Basis.from_euler(Vector3(0.3, 0, sx * -0.5)), Vector3(sx * -0.045, -0.04, -0.025)),
			Vector3(0.025, 0.065, 0.025), 0.011, 2)
		MeshKit.cylinder(add.call(hand, "dark"), _at(Vector3(0, 0.005, 0)), 0.04, 0.03, 14)
		MeshKit.lathe(add.call(side + "UpperLeg", "fabric"), _at(Vector3.ZERO), [Vector3(0.06, 0, 0),
			Vector3(0.03, 0.085, 0.09), Vector3(-0.05, 0.088, 0.092), Vector3(-0.2, 0.075, 0.08),
			Vector3(-0.34, 0.058, 0.06), Vector3(-0.41, 0.052, 0.055), Vector3(-0.44, 0, 0)], 16)
		MeshKit.lathe(add.call(side + "LowerLeg", "fabric"), _at(Vector3.ZERO), [Vector3(0.02, 0, 0),
			Vector3(0.0, 0.054, 0.056), Vector3(-0.1, 0.057, 0.063), Vector3(-0.2, 0.05, 0.054), Vector3(-0.21, 0, 0)], 16)
		# Boot shaft over the lower shin, then the boot itself on the foot bone with a rubber sole.
		MeshKit.lathe(add.call(side + "LowerLeg", "dark"), _at(Vector3.ZERO), [Vector3(-0.19, 0.056, 0.06),
			Vector3(-0.3, 0.05, 0.053), Vector3(-0.4, 0.05, 0.055), Vector3(-0.42, 0, 0)], 16)
		var foot: String = side + "Foot"
		MeshKit.rounded_box(add.call(foot, "dark"), _at(Vector3(0, -0.005, -0.045)), Vector3(0.1, 0.085, 0.26), 0.035, 3,
			Vector2(0.95, 0.8))
		MeshKit.rounded_box(add.call(foot, "rubber"), _at(Vector3(0, -0.045, -0.048)), Vector3(0.106, 0.024, 0.275), 0.01, 2)
