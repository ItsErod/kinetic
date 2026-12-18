extends SceneTree
## Headless self test for scripts/game/soldier_body.gd.
## Run: godot --headless --path godot -s res://tests/duet/test_soldier_body.gd (exits 0 on pass).

const SoldierBody = preload("res://scripts/game/soldier_body.gd")
const SoldierArmor = preload("res://scripts/game/soldier_armor.gd")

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
	check(tris >= 6000 and tris <= 20000, "triangle count in 6000 to 20000 (realistic budget), got %d" % tris)
	check(body.parts.size() == SoldierBody.BONE_COUNT, "one mesh per bone")
	# Feet near the floor, head near eye height.
	var head_y := body.bone_global_position("Head").y
	var foot_y := body.bone_global_position("LeftFoot").y
	check(absf(foot_y - 0.07) < 0.05, "foot near the floor, got %.2f" % foot_y)
	check(head_y > 1.45 and head_y < 1.7, "head near eye height, got %.2f" % head_y)
	# Normals face outward and triangles wind as Godot front faces (clockwise seen from outside).
	for bone in ["Chest", "LeftUpperLeg", "Head"]:
		var mi: MeshInstance3D = body.parts[bone]
		var arr := mi.mesh.surface_get_arrays(0)
		var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var norms: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		var center := Vector3.ZERO
		for v in verts:
			center += v
		center /= float(verts.size())
		var outward := 0
		for i in verts.size():
			if norms[i].dot(verts[i] - center) > 0.0:
				outward += 1
		check(outward > verts.size() * 0.9, bone + " normals point outward (%d of %d)" % [outward, verts.size()])
		var front := 0
		for t in range(0, idx.size(), 3):
			var a := verts[idx[t]]
			var face := (verts[idx[t + 1]] - a).cross(verts[idx[t + 2]] - a)
			if face.dot(norms[idx[t]] + norms[idx[t + 1]] + norms[idx[t + 2]]) <= 0.0:
				front += 1
		check(front >= idx.size() / 3 - 2, bone + " winding is clockwise from outside (%d of %d)" % [front, idx.size() / 3])
		check(arr[Mesh.ARRAY_TANGENT] != null and arr[Mesh.ARRAY_TEX_UV] != null, bone + " has UVs and tangents for PBR")
	# Realistic proportions: shoulder width and head top.
	var shoulders := body.bone_global_position("LeftUpperArm").distance_to(body.bone_global_position("RightUpperArm"))
	check(shoulders > 0.34 and shoulders < 0.46, "shoulder joint spacing realistic, got %.2f" % shoulders)
	var aabb := AABB()
	var first := true
	for bone in body.parts:
		var mi2: MeshInstance3D = body.parts[bone]
		var box := mi2.global_transform * mi2.get_aabb()
		aabb = box if first else aabb.merge(box)
		first = false
	check(aabb.position.y > -0.03 and aabb.position.y < 0.02, "boots on the floor, got %.3f" % aabb.position.y)
	check(aabb.end.y > 1.68 and aabb.end.y < 1.8, "body height realistic, got %.3f" % aabb.end.y)
	# Materials are PBR with anisotropic mipmapped filtering.
	check(body.material("armor").texture_filter == BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC,
		"armor uses anisotropic filtering")
	check(body.material("fabric").normal_enabled, "fabric has a detail normal map")
	# Armor: four slots with defaults, swapping, unknown ids, none.
	check(body.get_armor() == {"helmet": "operator", "torso": "plate_carrier", "arms": "guards", "legs": "knee_guards"},
		"default armor, got %s" % str(body.get_armor()))
	for slot in SoldierBody.ARMOR_SLOTS:
		check((body.armor_meshes[slot] as Array).size() > 0, slot + " armor built")
	var swaps: Array = []
	body.armor_changed.connect(func(s: String, i: String) -> void: swaps.append([s, i]))
	var helm_before := body.tri_count()
	check(body.set_armor("helmet", "recon"), "swap helmet")
	check(body.get_armor()["helmet"] == "recon", "helmet is recon")
	check(not body.set_armor("helmet", "tophat"), "unknown helmet refused")
	check(not body.set_armor("cape", "red"), "unknown slot refused")
	check(body.set_armor("arms", "none"), "take arm armor off")
	check((body.armor_meshes["arms"] as Array).is_empty(), "no arm armor meshes")
	check(swaps == [["helmet", "recon"], ["arms", "none"]], "armor_changed fires, got %s" % str(swaps))
	await process_frame
	check(body.tri_count() != helm_before, "tri count follows the armor")
	var head_meshes := body.bone_meshes("Head")
	check(head_meshes.size() >= 2, "head carries the body and the helmet")
	body.set_armor("arms", "guards")
	for slot in SoldierBody.ARMOR_SLOTS:
		for id in SoldierArmor.ids(slot):
			check(body.set_armor(slot, str(id)), "build %s %s" % [slot, id])
			var piece := 0
			for mi3 in body.armor_meshes[slot]:
				piece += SoldierBody.MeshKit.tri_count((mi3 as MeshInstance3D).mesh)
			check(piece > 50 and piece <= 4000, "%s %s within 4k tris, got %d" % [slot, id, piece])
	print("armor piece budget checked")
	body.set_armor("helmet", "operator")
	body.set_armor("arms", "guards")
	# Team colors.
	var seen: Array = []
	body.team_changed.connect(func(t: String) -> void: seen.append(t))
	body.team = "red"
	check(body.material("strip").emission.is_equal_approx(Color("#ff2a3a")), "red strips")
	body.team = "blue"
	check(body.material("strip").albedo_color.is_equal_approx(Color("#2a7bff")), "blue strips")
	check(body.material("accent").albedo_color.b > body.material("accent").albedo_color.r, "blue accent paint")
	body.team = "green"
	check(body.get_team() == "", "unknown team falls back to neutral")
	check(seen == ["red", "blue", ""], "team_changed fires each time")
	# First person keeps the head shadow only.
	body.set_first_person(true)
	var head: MeshInstance3D = body.parts["Head"]
	check(head.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY, "first person hides the head")
	for mi4 in body.armor_meshes["helmet"]:
		check((mi4 as MeshInstance3D).cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY, "first person hides the helmet")
	body.set_part_shadow_only("LeftHand", true)
	check((body.parts["LeftHand"] as MeshInstance3D).cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY, "set_part_shadow_only")
	body.set_part_shadow_only("LeftHand", false)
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
	for mi5 in body.armor_meshes["torso"]:
		check((mi5 as MeshInstance3D).layers == 1 << 19, "armor on layer 20")
	body.set_armor("torso", "light_rig")
	for mi6 in body.armor_meshes["torso"]:
		check((mi6 as MeshInstance3D).layers == 1 << 19, "new armor keeps layer 20")
	check(not body.set_anim_state({}), "no controller, set_anim_state returns false")
	check(SoldierBody.bone_names().size() == SoldierBody.BONE_COUNT, "bone_names")
	body.queue_free()
	await process_frame
	if failures == 0:
		print("PASS test_soldier_body")
	quit(1 if failures > 0 else 0)
