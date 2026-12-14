extends SceneTree
## pm06 Godot side: soldier.glb and fp_arms.glb swap points (game/skeleton_mirror.gd, game/fp_arms_model.gd,
## game/player_model_loader.gd). Builds a stand-in model in code (A pose skeleton, team mask, team_emissive, LODs),
## saves it as a scene under user:// and swaps it in. Also checks that a missing file keeps the code meshes. Headless.

const SoldierBody = preload("res://scripts/game/soldier_body.gd")
const Mirror = preload("res://scripts/game/skeleton_mirror.gd")
const Loader = preload("res://scripts/game/player_model_loader.gd")
const ViewmodelArms = preload("res://scripts/game/viewmodel_arms.gd")
const FpArms = preload("res://scripts/game/fp_arms_model.gd")
const MODEL := "user://test_player_model.tscn"

var failures := 0


func check(cond: bool, label: String) -> void:
	if not cond:
		failures += 1
		print("FAIL: " + label)


func _initialize() -> void:
	_run.call_deferred()


## [bone, parent, offset from the parent]. Arms in an A pose (45 degrees down), unlike the code skeleton.
const FAKE := [
	["Hips", "", Vector3(0, 0.95, 0)], ["Spine", "Hips", Vector3(0, 0.12, 0)], ["Chest", "Spine", Vector3(0, 0.15, 0)],
	["UpperChest", "Chest", Vector3(0, 0.1, 0)], ["Neck", "UpperChest", Vector3(0, 0.2, 0)], ["Head", "Neck", Vector3(0, 0.1, 0)],
	["LeftShoulder", "UpperChest", Vector3(-0.06, 0.15, 0)], ["LeftUpperArm", "LeftShoulder", Vector3(-0.12, 0, 0)],
	["LeftLowerArm", "LeftUpperArm", Vector3(-0.2, -0.2, 0)], ["LeftHand", "LeftLowerArm", Vector3(-0.18, -0.18, 0)],
	["RightShoulder", "UpperChest", Vector3(0.06, 0.15, 0)], ["RightUpperArm", "RightShoulder", Vector3(0.12, 0, 0)],
	["RightLowerArm", "RightUpperArm", Vector3(0.2, -0.2, 0)], ["RightHand", "RightLowerArm", Vector3(0.18, -0.18, 0)],
	["LeftUpperLeg", "Hips", Vector3(-0.1, -0.05, 0)], ["LeftLowerLeg", "LeftUpperLeg", Vector3(0, -0.42, 0)],
	["LeftFoot", "LeftLowerLeg", Vector3(0, -0.42, 0)], ["RightUpperLeg", "Hips", Vector3(0.1, -0.05, 0)],
	["RightLowerLeg", "RightUpperLeg", Vector3(0, -0.42, 0)], ["RightFoot", "RightLowerLeg", Vector3(0, -0.42, 0)],
	["camera_socket", "Head", Vector3(0, 0.05, -0.1)],
]


func _fake_model() -> void:
	var root := Node3D.new()
	root.name = "FakePlayer"
	var sk := Skeleton3D.new()
	sk.name = "Skeleton3D"
	root.add_child(sk)
	sk.owner = root
	for b in FAKE:
		var i := sk.add_bone(str(b[0]))
		if str(b[1]) != "":
			sk.set_bone_parent(i, sk.find_bone(str(b[1])))
		sk.set_bone_rest(i, Transform3D(Basis(), b[2]))
	sk.reset_bone_poses()
	for lod in ["Body", "Body_LOD1", "Body_LOD2"]:
		var mi := MeshInstance3D.new()
		mi.name = lod
		mi.mesh = _mesh()
		sk.add_child(mi)
		mi.owner = root
	var ps := PackedScene.new()
	ps.pack(root)
	ResourceSaver.save(ps, MODEL)
	root.free()


func _mesh() -> ArrayMesh:
	var am := ArrayMesh.new()
	for s in 2:
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(0, 0, 0), Vector3(0.1, 0, 0), Vector3(0, 0.1, 0)])
		arr[Mesh.ARRAY_COLOR] = PackedColorArray([Color(1, 0, 0), Color(1, 0, 0), Color(0, 0, 0)])
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		var m := StandardMaterial3D.new()
		m.resource_name = "team_emissive" if s == 1 else "fabric"
		am.surface_set_material(s, m)
	return am


func _dir(sk: Skeleton3D, a: String, b: String, pose: bool) -> Vector3:
	var ia := sk.find_bone(a)
	var ib := sk.find_bone(b)
	if pose:
		return (sk.get_bone_global_pose(ib).origin - sk.get_bone_global_pose(ia).origin).normalized()
	return (sk.get_bone_global_rest(ib).origin - sk.get_bone_global_rest(ia).origin).normalized()


func _run() -> void:
	# Missing file: nothing changes.
	var plain: Node3D = SoldierBody.new()
	root.add_child(plain)
	check(plain.get("player_model") == null and not bool(plain.get("external_base")), "no glb keeps the code body")
	check(Mirror.attach_to(plain, "res://assets/local/models/player/missing.glb") == null, "missing path gives null")
	plain.queue_free()

	_fake_model()
	var body: Node3D = SoldierBody.new()
	body.set("team", "red")
	root.add_child(body)
	var m: Node3D = Mirror.attach_to(body, MODEL)
	check(m != null, "mirror attached")
	if m == null:
		_finish()
		return
	await process_frame
	var src: Skeleton3D = body.get("skeleton")
	var dst: Skeleton3D = m.get("target")
	check(str(m.get("lod_log")).contains("LOD1 1"), "lod log: " + str(m.get("lod_log")))
	# Rest: the A pose arm is turned onto the code arm (straight down).
	m.call("sync")
	var want := _dir(src, "LeftUpperArm", "LeftLowerArm", true)
	var got := _dir(dst, "LeftUpperArm", "LeftLowerArm", true)
	check(got.dot(want) > 0.99, "rest arm follows the code arm (%.3f)" % got.dot(want))
	# Raise the code left arm 80 degrees forward (+X swings a limb forward) and bend the elbow.
	src.set_bone_pose_rotation(src.find_bone("LeftUpperArm"), Quaternion(Vector3.RIGHT, deg_to_rad(80.0)))
	src.set_bone_pose_rotation(src.find_bone("LeftLowerArm"), Quaternion(Vector3.RIGHT, deg_to_rad(40.0)))
	m.call("sync")
	want = _dir(src, "LeftUpperArm", "LeftLowerArm", true)
	got = _dir(dst, "LeftUpperArm", "LeftLowerArm", true)
	check(got.dot(want) > 0.99, "raised upper arm follows (%.3f)" % got.dot(want))
	want = _dir(src, "LeftLowerArm", "LeftHand", true)
	got = _dir(dst, "LeftLowerArm", "LeftHand", true)
	check(got.dot(want) > 0.99, "bent forearm follows (%.3f)" % got.dot(want))
	# Hips translation is copied, scaled by the hip heights.
	var hip := src.find_bone("Hips")
	src.set_bone_pose_position(hip, src.get_bone_rest(hip).origin + Vector3(0, -0.3, 0))
	m.call("sync")
	var dh := dst.get_bone_pose_position(dst.find_bone("Hips")).y - dst.get_bone_rest(dst.find_bone("Hips")).origin.y
	check(dh < -0.25 and dh > -0.4, "hips drop copied (%.3f)" % dh)
	# Code meshes and armor hide, team colours reach the model.
	var shown := 0
	for mi in src.find_children("*", "MeshInstance3D", true, false):
		if (mi as MeshInstance3D).visible:
			shown += 1
	check(shown == 0, "code meshes and armor hidden (%d shown)" % shown)
	var mesh_node := (m.get("model") as Node).find_child("Body", true, false) as MeshInstance3D
	var em := mesh_node.get_surface_override_material(1) as StandardMaterial3D
	check(em != null and em.emission == body.call("team_color"), "team_emissive glows in the team colour")
	var fab := mesh_node.get_surface_override_material(0) as BaseMaterial3D
	check(fab != null and fab.next_pass is ShaderMaterial, "team mask pass on the masked surface")
	body.set("team", "blue")
	m.call("sync")
	em = mesh_node.get_surface_override_material(1) as StandardMaterial3D
	check(em.emission == body.call("team_color"), "team change reaches the model")
	# First person: the head collapses on the model.
	body.call("set_part_visible", "Head", false)
	m.call("sync")
	check(dst.get_bone_pose_scale(dst.find_bone("Head")).x < 0.01, "hidden head collapses")
	check(Loader.socket(m.get("model"), "camera_socket") is BoneAttachment3D, "camera socket found")

	# First person arms on the viewmodel.
	var cam := Camera3D.new()
	root.add_child(cam)
	var vm: Node3D = ViewmodelArms.new()
	vm.set("read_input", false)
	root.add_child(vm)
	vm.call("attach", cam)
	var arms_model: Node3D = FpArms.attach_to(vm, MODEL)
	check(arms_model != null, "fp arms model attached")
	if arms_model != null:
		vm.call("step", 1.0 / 60.0, {})
		arms_model.call("sync")
		var segs: Dictionary = vm.get("segments")
		check(not (segs["r_upper"] as Node3D).visible, "code arm segments hidden")
		var ask: Skeleton3D = arms_model.get("skel")
		var to_skel: Transform3D = (arms_model.transform * (arms_model.get("model") as Node3D).transform).affine_inverse()
		var ends: Array = FpArms.segment_ends((segs["r_fore"] as Node3D).transform)
		var seg_dir: Vector3 = (to_skel * (ends[1] as Vector3) - to_skel * (ends[0] as Vector3)).normalized()
		var bone_dir := _dir(ask, "RightLowerArm", "RightHand", true)
		check(bone_dir.dot(seg_dir) > 0.99, "forearm on the solve (%.3f)" % bone_dir.dot(seg_dir))
		arms_model.queue_free()
	vm.queue_free()
	cam.queue_free()
	body.queue_free()
	_finish()


func _finish() -> void:
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(MODEL))
	print("PASS test_player_model_swap" if failures == 0 else "FAIL test_player_model_swap (%d)" % failures)
	quit(0 if failures == 0 else 1)
