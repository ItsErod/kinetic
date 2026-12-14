extends RefCounted
## KINETIC player model loader (pm06, Godot side). Static helpers that swap the code-built soldier and first person
## arms for the generated GLBs when they exist, and do nothing when they do not, so a fresh clone runs on the code
## meshes. Paths (git-ignored junction godot/assets/local/models, see docs/kb/briefs/player-model.md):
##   res://assets/local/models/player/soldier.glb   full soldier (third person bodies and the first person body)
##   res://assets/local/models/player/fp_arms.glb   first person arms with the left wrist tablet
## Conventions from the brief: humanoid bone names (Godot SkeletonProfileHumanoid), sockets camera_socket, weapon_r,
## weapon_l and tablet_mount (bones or nodes), team mask in vertex colour COLOR_0 red (1 = team tinted), a material
## named team_emissive for the thin team accent, tablet screen slot tablet_screen, LOD meshes named *_LOD1 / *_LOD2.
## Used by game/skeleton_mirror.gd (body) and game/fp_arms_model.gd (arms). Owner: Claude Duet.

const SOLDIER_PATH := "res://assets/local/models/player/soldier.glb"
const FP_ARMS_PATH := "res://assets/local/models/player/fp_arms.glb"
const SOCKETS: Array[String] = ["camera_socket", "weapon_r", "weapon_l", "tablet_mount"]
## Visibility range ends (metres) for LOD0 and LOD1; LOD2 draws from the last one out. Body models only.
const LOD_RANGES: Array[float] = [12.0, 30.0]
## Team accent: emission energy of team_emissive and how strongly the COLOR_0 mask tints the albedo.
const TEAM_EMISSION := 2.2
const TEAM_MASK_TINT := 0.85
const MASK_SHADER := "shader_type spatial;\nrender_mode blend_mix, depth_draw_never, cull_back;\n" \
	+ "uniform vec4 team_color : source_color = vec4(1.0);\nuniform float strength = 0.85;\n" \
	+ "void fragment() {\n\tALBEDO = team_color.rgb;\n\tALPHA = clamp(COLOR.r, 0.0, 1.0) * strength;\n\tROUGHNESS = 0.7;\n}\n"

static var _mask_shader: Shader = null


## Instances the GLB at path, or returns null when it is missing or not a scene.
static func instance_model(path: String) -> Node3D:
	if path == "" or not ResourceLoader.exists(path):
		return null
	var res = load(path)
	if not (res is PackedScene):
		return null
	var inst := (res as PackedScene).instantiate()
	if inst is Node3D:
		return inst as Node3D
	inst.free()
	return null


static func find_skeleton(root: Node) -> Skeleton3D:
	if root is Skeleton3D:
		return root as Skeleton3D
	var found := root.find_children("*", "Skeleton3D", true, false)
	return found[0] as Skeleton3D if not found.is_empty() else null


static func meshes_of(root: Node) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for n in root.find_children("*", "MeshInstance3D", true, false):
		out.append(n as MeshInstance3D)
	return out


## Finds a socket by name: a bone (returns a BoneAttachment3D made on demand) or a node of that name.
static func socket(root: Node, socket_name: String) -> Node3D:
	var skel := find_skeleton(root)
	if skel != null:
		var existing := skel.get_node_or_null("Socket_" + socket_name) as Node3D
		if existing != null:
			return existing
		var idx := skel.find_bone(socket_name)
		if idx >= 0:
			var ba := BoneAttachment3D.new()
			ba.name = "Socket_" + socket_name
			skel.add_child(ba)
			ba.bone_name = socket_name
			return ba
	return root.find_child(socket_name, true, false) as Node3D


## Tints every team part of the model: team_emissive materials glow in the team colour and surfaces with a vertex
## colour mask get a next pass that paints the masked area. Safe to call again when the team changes.
static func apply_team(root: Node, color: Color) -> int:
	var n := 0
	for mi in meshes_of(root):
		if mi.mesh == null:
			continue
		for s in mi.mesh.get_surface_count():
			var mat := mi.get_surface_override_material(s)
			if mat == null:
				mat = mi.mesh.surface_get_material(s)
			var mname := ""
			if mat != null:
				mname = mat.resource_name
			if mname.to_lower().begins_with("team_emissive"):
				var em := StandardMaterial3D.new()
				em.resource_name = "team_emissive"
				em.albedo_color = color.darkened(0.3)
				em.emission_enabled = true
				em.emission = color
				em.emission_energy_multiplier = TEAM_EMISSION
				em.roughness = 0.6
				mi.set_surface_override_material(s, em)
				n += 1
			elif _has_mask(mi.mesh, s) and mat is BaseMaterial3D:
				var own: BaseMaterial3D
				if mi.get_surface_override_material(s) == mat and mat.has_meta("kinetic_team_mask"):
					own = mat as BaseMaterial3D
				else:
					own = (mat as BaseMaterial3D).duplicate() as BaseMaterial3D
					own.set_meta("kinetic_team_mask", true)
					own.next_pass = _mask_material()
					mi.set_surface_override_material(s, own)
				(own.next_pass as ShaderMaterial).set_shader_parameter("team_color", color)
				n += 1
	return n


static func _has_mask(mesh: Mesh, surface: int) -> bool:
	if not (mesh is ArrayMesh):
		return false
	return ((mesh as ArrayMesh).surface_get_format(surface) & Mesh.ARRAY_FORMAT_COLOR) != 0


static func _mask_material() -> ShaderMaterial:
	if _mask_shader == null:
		_mask_shader = Shader.new()
		_mask_shader.code = MASK_SHADER
	var m := ShaderMaterial.new()
	m.shader = _mask_shader
	m.set_shader_parameter("strength", TEAM_MASK_TINT)
	return m


## Sets visibility ranges on meshes named *_LOD1 and *_LOD2 (and the matching base mesh). Returns a log line.
static func setup_lods(root: Node) -> String:
	var counts := [0, 0, 0]
	for mi in meshes_of(root):
		var lod := lod_of(str(mi.name))
		counts[lod] += 1
		var begin := 0.0 if lod == 0 else LOD_RANGES[lod - 1]
		var end := LOD_RANGES[lod] if lod < LOD_RANGES.size() else 0.0
		mi.visibility_range_begin = begin
		mi.visibility_range_end = end
	if counts[1] == 0 and counts[2] == 0:
		for mi in meshes_of(root):
			mi.visibility_range_begin = 0.0
			mi.visibility_range_end = 0.0
		return "player model LOD: none in file, using import LOD (%d meshes)" % counts[0]
	return "player model LOD: LOD0 %d, LOD1 %d, LOD2 %d meshes" % counts


static func lod_of(mesh_name: String) -> int:
	var low := mesh_name.to_lower()
	if low.contains("_lod2"):
		return 2
	if low.contains("_lod1"):
		return 1
	return 0


## Puts every mesh of the model on one render layer (1..20), or leaves layers alone for 0.
static func set_layer(root: Node, layer: int) -> void:
	if layer <= 0:
		return
	for mi in meshes_of(root):
		mi.layers = 1 << (layer - 1)
