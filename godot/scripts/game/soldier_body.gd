extends Node3D
## KINETIC soldier body: a low-poly near-future soldier (about 400 triangles) built in code on a Skeleton3D with the
## standard humanoid bone set, a helmet with a visor and emissive team strips (red #ff2a3a, blue #2a7bff).
## Used for range bots, remote players and the local first-person body.
## Wiring: preload helper, not a PARTS entry:
##   const SoldierBody = preload("res://scripts/game/soldier_body.gd")
##   var body = SoldierBody.new(); body.team = "red"; some_character.add_child(body)
## It joins group "soldier_bodies". Origin is at the feet, facing -Z like every Godot character.
## The skeleton is the child named "Skeleton3D"; bone names follow Godot's SkeletonProfileHumanoid so retargeted
## clips (anim_controller.gd's optional glb loader) line up. Each bone carries one MeshInstance3D through a
## BoneAttachment3D named "<Bone>Part", so parts can be hidden one by one (first person hides the head).

signal team_changed(team: String)

const TeamManager = preload("res://scripts/game/team_manager.gd")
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
## Bones hidden for the local first-person view (camera sits inside the head).
const HEAD_BONES: Array[String] = ["Head", "Neck"]

@export var team := "":
	set(value):
		team = value if value in ["red", "blue"] else ""
		_apply_team()
		team_changed.emit(team)
## Shadow casting for every part.
@export var cast_shadows := true

var skeleton: Skeleton3D
var parts: Dictionary = {}          # bone name -> MeshInstance3D

var _mat: Dictionary = {}           # "fabric", "armor", "dark", "visor", "strip" -> StandardMaterial3D


func _init() -> void:
	add_to_group("soldier_bodies")
	_build_materials()
	_build_skeleton()
	_build_parts()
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


## Shows or hides the mesh carried by one bone.
func set_part_visible(bone: String, on: bool) -> void:
	var mi: MeshInstance3D = parts.get(bone)
	if mi != null:
		mi.visible = on


## First person: hides the head and neck (the camera sits there) but keeps their shadow.
func set_first_person(on: bool) -> void:
	for b in HEAD_BONES:
		var mi: MeshInstance3D = parts.get(b)
		if mi == null:
			continue
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if on else _shadow_mode()
		mi.visible = true


## Total triangles over every part.
func tri_count() -> int:
	var total := 0
	for mi in parts.values():
		var m: Mesh = (mi as MeshInstance3D).mesh
		for s in m.get_surface_count():
			var arr := m.surface_get_arrays(s)
			var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
			if idx.size() > 0:
				total += idx.size() / 3
			else:
				total += (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
	return total


## Puts every part on one visual layer (1 based, as in the editor): AnimTuning.BODY_LAYER_FIRST_PERSON (19) for
## the local first-person body, BODY_LAYER_THIRD_PERSON (20) for everyone else's.
func set_visual_layer(layer: int) -> void:
	for mi in parts.values():
		(mi as MeshInstance3D).layers = 1 << (layer - 1)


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


func _build_materials() -> void:
	var fabric := StandardMaterial3D.new()
	fabric.albedo_color = Color(0.16, 0.17, 0.15)
	fabric.roughness = 0.92
	var armor := StandardMaterial3D.new()
	armor.albedo_color = Color(0.24, 0.25, 0.26)
	armor.metallic = 0.35
	armor.roughness = 0.5
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.07, 0.07, 0.08)
	dark.roughness = 0.75
	var visor := StandardMaterial3D.new()
	visor.metallic = 0.85
	visor.roughness = 0.08
	visor.emission_enabled = true
	visor.emission_energy_multiplier = 1.4
	var strip := StandardMaterial3D.new()
	strip.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	strip.emission_enabled = true
	strip.emission_energy_multiplier = 3.0
	for m in [fabric, armor, dark, visor, strip]:
		(m as StandardMaterial3D).texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_mat = {"fabric": fabric, "armor": armor, "dark": dark, "visor": visor, "strip": strip}


func _apply_team() -> void:
	if _mat.is_empty():
		return
	var c := team_color()
	var visor: StandardMaterial3D = _mat["visor"]
	visor.albedo_color = Color(c.r * 0.25, c.g * 0.25, c.b * 0.25)
	visor.emission = c * 0.6
	var strip: StandardMaterial3D = _mat["strip"]
	strip.albedo_color = c
	strip.emission = c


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


## Part list per bone: [material, center, bottom size (x, z), top size (x, z), height].
func _part_specs() -> Dictionary:
	var s := {
		"Hips": [
			["fabric", Vector3(0, -0.02, 0), Vector2(0.30, 0.18), Vector2(0.34, 0.2), 0.18],
			["dark", Vector3(0, 0.06, 0), Vector2(0.36, 0.22), Vector2(0.36, 0.22), 0.05],
			["dark", Vector3(-0.16, 0.0, -0.06), Vector2(0.06, 0.08), Vector2(0.06, 0.08), 0.1],
			["dark", Vector3(0.16, 0.0, -0.06), Vector2(0.06, 0.08), Vector2(0.06, 0.08), 0.1],
		],
		"Spine": [["fabric", Vector3(0, 0.1, 0), Vector2(0.30, 0.18), Vector2(0.33, 0.2), 0.2]],
		"Chest": [
			["fabric", Vector3(0, 0.12, 0), Vector2(0.34, 0.22), Vector2(0.42, 0.24), 0.28],
			["armor", Vector3(0, 0.13, -0.12), Vector2(0.32, 0.04), Vector2(0.36, 0.04), 0.24],
			["armor", Vector3(0, 0.1, 0.15), Vector2(0.26, 0.1), Vector2(0.28, 0.11), 0.28],
			["strip", Vector3(0, 0.2, -0.145), Vector2(0.26, 0.012), Vector2(0.26, 0.012), 0.022],
			["strip", Vector3(0, 0.1, 0.207), Vector2(0.02, 0.012), Vector2(0.02, 0.012), 0.2],
		],
		"Neck": [["dark", Vector3(0, 0.05, 0), Vector2(0.11, 0.11), Vector2(0.1, 0.1), 0.1]],
		"Head": [
			["dark", Vector3(0, 0.11, 0), Vector2(0.18, 0.2), Vector2(0.18, 0.2), 0.22],
			["armor", Vector3(0, 0.17, 0.01), Vector2(0.26, 0.28), Vector2(0.2, 0.22), 0.18],
			["visor", Vector3(0, 0.12, -0.11), Vector2(0.21, 0.04), Vector2(0.22, 0.04), 0.08],
			["strip", Vector3(0, 0.265, 0.0), Vector2(0.03, 0.2), Vector2(0.03, 0.2), 0.012],
		],
	}
	for side in ["Left", "Right"]:
		var sx := -1.0 if side == "Left" else 1.0
		s[side + "Shoulder"] = [
			["armor", Vector3(0.12 * sx, 0.02, 0), Vector2(0.15, 0.17), Vector2(0.12, 0.14), 0.1],
			["strip", Vector3(0.196 * sx, 0.0, 0), Vector2(0.012, 0.12), Vector2(0.012, 0.12), 0.05],
		]
		s[side + "UpperArm"] = [["fabric", Vector3(0, -0.14, 0), Vector2(0.08, 0.08), Vector2(0.1, 0.1), 0.28]]
		s[side + "LowerArm"] = [
			["fabric", Vector3(0, -0.13, 0), Vector2(0.07, 0.07), Vector2(0.085, 0.085), 0.26],
			["armor", Vector3(0, -0.1, -0.03), Vector2(0.075, 0.03), Vector2(0.08, 0.03), 0.14],
		]
		s[side + "Hand"] = [["dark", Vector3(0, -0.06, -0.01), Vector2(0.06, 0.09), Vector2(0.075, 0.08), 0.12]]
		s[side + "UpperLeg"] = [["fabric", Vector3(0, -0.2, 0), Vector2(0.12, 0.13), Vector2(0.15, 0.16), 0.4]]
		s[side + "LowerLeg"] = [
			["fabric", Vector3(0, -0.2, 0), Vector2(0.09, 0.1), Vector2(0.12, 0.12), 0.4],
			["armor", Vector3(0, -0.03, -0.07), Vector2(0.1, 0.03), Vector2(0.11, 0.035), 0.12],
		]
		s[side + "Foot"] = [["dark", Vector3(0, -0.015, -0.05), Vector2(0.11, 0.27), Vector2(0.1, 0.2), 0.09]]
	return s


func _build_parts() -> void:
	var specs := _part_specs()
	for b in BONES:
		var bone := str(b[0])
		var list: Array = specs.get(bone, [])
		if list.is_empty():
			continue
		var by_mat: Dictionary = {}
		for p in list:
			if not by_mat.has(p[0]):
				by_mat[p[0]] = []
			(by_mat[p[0]] as Array).append(p)
		var mesh := ArrayMesh.new()
		for kind in by_mat:
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			for p in by_mat[kind]:
				_add_tapered_box(st, p[1], p[2], p[3], p[4])
			st.index()
			st.commit(mesh)
			mesh.surface_set_material(mesh.get_surface_count() - 1, _mat[kind])
		var att := BoneAttachment3D.new()
		att.name = bone + "Part"
		att.bone_name = bone
		skeleton.add_child(att)
		var mi := MeshInstance3D.new()
		mi.name = "Mesh"
		mi.mesh = mesh
		mi.cast_shadow = _shadow_mode()
		att.add_child(mi)
		parts[bone] = mi


## A box whose bottom face is bottom (x, z) and top face top (x, z), height h, centered on c. 12 triangles,
## flat normals (the PSX look wants hard edges).
static func _add_tapered_box(st: SurfaceTool, c: Vector3, bottom: Vector2, top: Vector2, h: float) -> void:
	var y0 := c.y - h * 0.5
	var y1 := c.y + h * 0.5
	var b := [Vector3(c.x - bottom.x * 0.5, y0, c.z - bottom.y * 0.5), Vector3(c.x + bottom.x * 0.5, y0, c.z - bottom.y * 0.5),
		Vector3(c.x + bottom.x * 0.5, y0, c.z + bottom.y * 0.5), Vector3(c.x - bottom.x * 0.5, y0, c.z + bottom.y * 0.5)]
	var t := [Vector3(c.x - top.x * 0.5, y1, c.z - top.y * 0.5), Vector3(c.x + top.x * 0.5, y1, c.z - top.y * 0.5),
		Vector3(c.x + top.x * 0.5, y1, c.z + top.y * 0.5), Vector3(c.x - top.x * 0.5, y1, c.z + top.y * 0.5)]
	var faces := [
		[b[0], b[1], b[2], b[3]],          # bottom
		[t[3], t[2], t[1], t[0]],          # top
		[b[1], b[0], t[0], t[1]],          # front (-Z)
		[b[3], b[2], t[2], t[3]],          # back (+Z)
		[b[0], b[3], t[3], t[0]],          # left (-X)
		[b[2], b[1], t[1], t[2]],          # right (+X)
	]
	for f in faces:
		# Corners run counter-clockwise seen from outside, so this cross product points outward.
		var n: Vector3 = ((f[1] - f[0]) as Vector3).cross(f[2] - f[0]).normalized()
		# Godot front faces wind clockwise seen from outside, so each triangle takes the corners in reverse.
		for tri in [[0, 2, 1], [0, 3, 2]]:
			for k in tri:
				st.set_normal(n)
				st.add_vertex(f[k])
