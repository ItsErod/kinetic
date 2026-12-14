extends SceneTree
## Headless self test for scripts/game/soldier_body.gd.
## Run: godot --headless --path godot -s res://tests/duet/test_soldier_body.gd (exits 0 on pass).

const SoldierBody = preload("res://scripts/game/soldier_body.gd")

var failures := 0


func check(cond: bool, what: String) -> void:
	if not cond:
		failures += 1
		print("FAIL: " + what)


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	var body: SoldierBody = SoldierBody.new()
	root.add_child(body)
	await process_frame
	check(body.is_in_group("soldier_bodies"), "joins group soldier_bodies")
	check(body.skeleton != null and body.skeleton.name == "Skeleton3D", "has a Skeleton3D child")
	check(body.skeleton.get_bone_count() == SoldierBody.BONE_COUNT, "bone count %d" % body.skeleton.get_bone_count())
	for n in ["Hips", "Spine", "Chest", "Neck", "Head", "LeftShoulder", "LeftUpperArm", "LeftLowerArm", "LeftHand",
			"RightShoulder", "RightUpperArm", "RightLowerArm", "RightHand", "LeftUpperLeg", "LeftLowerLeg", "LeftFoot",
			"RightUpperLeg", "RightLowerLeg", "RightFoot"]:
		check(body.bone_index(n) >= 0, "bone " + n)
	check(body.skeleton.get_bone_parent(body.bone_index("Hips")) == -1, "Hips is the root")
	check(body.skeleton.get_bone_parent(body.bone_index("LeftHand")) == body.bone_index("LeftLowerArm"), "hand parent")
	var tris := body.tri_count()
	print("soldier tris: %d" % tris)
	check(tris >= 300 and tris <= 800, "triangle count in 300 to 800, got %d" % tris)
	check(body.parts.size() == SoldierBody.BONE_COUNT, "one mesh per bone")
	# Feet near the floor, head near eye height.
	var head_y := body.bone_global_position("Head").y
	var foot_y := body.bone_global_position("LeftFoot").y
	check(absf(foot_y - 0.07) < 0.05, "foot near the floor, got %.2f" % foot_y)
	check(head_y > 1.45 and head_y < 1.7, "head near eye height, got %.2f" % head_y)
	# Normals face outward: the chest's front plate normal at its front face points -Z.
	var chest: MeshInstance3D = body.parts["Chest"]
	var arr := chest.mesh.surface_get_arrays(0)
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var norms: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var outward := 0
	var center := Vector3(0, 0.12, 0)
	for i in verts.size():
		if norms[i].dot(verts[i] - center) > 0.0:
			outward += 1
	check(outward > verts.size() * 0.8, "chest normals point outward (%d of %d)" % [outward, verts.size()])
	# Team colors.
	var seen: Array = []
	body.team_changed.connect(func(t: String) -> void: seen.append(t))
	body.team = "red"
	check(body.material("strip").emission.is_equal_approx(Color("#ff2a3a")), "red strips")
	body.team = "blue"
	check(body.material("strip").albedo_color.is_equal_approx(Color("#2a7bff")), "blue strips")
	body.team = "green"
	check(body.get_team() == "", "unknown team falls back to neutral")
	check(seen == ["red", "blue", ""], "team_changed fires each time")
	# First person keeps the head shadow only.
	body.set_first_person(true)
	var head: MeshInstance3D = body.parts["Head"]
	check(head.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY, "first person hides the head")
	body.set_first_person(false)
	check(head.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON, "third person shows the head")
	body.set_part_visible("LeftHand", false)
	check(not (body.parts["LeftHand"] as MeshInstance3D).visible, "set_part_visible")
	# Posing a bone moves its attachment.
	var hand_before := (body.parts["LeftHand"] as MeshInstance3D).global_position
	body.skeleton.set_bone_pose_rotation(body.bone_index("LeftUpperArm"), Quaternion(Vector3.RIGHT, 1.2))
	body.skeleton.force_update_all_bone_transforms()
	await process_frame
	var hand_after := (body.parts["LeftHand"] as MeshInstance3D).global_position
	check(hand_after.distance_to(hand_before) > 0.2, "posing the arm moves the hand")
	check(hand_after.z < hand_before.z, "positive X rotation swings the arm forward (-Z)")
	body.set_visual_layer(20)
	check((body.parts["Chest"] as MeshInstance3D).layers == 1 << 19, "visual layer 20")
	check(not body.set_anim_state({}), "no controller, set_anim_state returns false")
	check(SoldierBody.bone_names().size() == SoldierBody.BONE_COUNT, "bone_names")
	body.queue_free()
	await process_frame
	if failures == 0:
		print("PASS test_soldier_body")
	quit(1 if failures > 0 else 0)
