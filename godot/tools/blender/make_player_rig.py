"""pm02: skin the pm01 A-pose body to Godot's 56-bone humanoid profile.

Build only through C:/Users/ethan/kinetic-refs/pipeline/blender/run-blender.ps1:
  -Script <checkout>/godot/tools/blender/make_player_rig.py
  -Out C:/Users/ethan/kinetic-refs/assets/models/player -Res 1024
The wrapper supplies kinetic_lib through -LibDir if it is not beside this file.
Use --check-map with ordinary Python to check the manifest against headless Godot.
Use --validate-only with ordinary Python to recheck an existing exported GLB.

The editable rest landmarks in models/bone_map_humanoid.json are metres in
Blender space, +Z up, +Y forward, anatomical left on -X. They describe the
1.80 m pm01 body. Inspect their placement on the actual source before accepting
the render. Heat weighting must succeed; there is no nearest-bone fallback.
The test pose checks deformation numerically, not visual approval of anatomy.
No runtime game files or source assets are changed. No git commands are run.
"""

import argparse
from datetime import datetime, timezone
import hashlib
import json
import math
from pathlib import Path
import struct
import subprocess
import sys
import tempfile


ASSET_ROOT = Path(r"C:\Users\ethan\kinetic-refs\assets\models")
OUTPUT = ASSET_ROOT / "player"
MAP_PATH = Path(__file__).resolve().parent / "models" / "bone_map_humanoid.json"
GODOT = Path(r"C:\Users\ethan\tools\godot\Godot_v4.8-stable_win64_console.exe")
SOCKETS = {"camera_socket", "weapon_r", "weapon_l", "tablet_mount"}


def require(condition, message):
	if not condition:
		raise RuntimeError(message)


def external_path(path):
	resolved = path.expanduser().resolve()
	require(resolved.is_relative_to(ASSET_ROOT.resolve()),
		f"Asset paths must stay under {ASSET_ROOT}: {resolved}")
	return resolved


def read_map(path):
	data = json.loads(path.read_text(encoding="utf-8"))
	mapping = data["bone_map"]
	bones = data["bones"]
	require(data["profile"] == "SkeletonProfileHumanoid", "Wrong skeleton profile")
	require(len(mapping) == 56 and len(set(mapping.values())) == 56,
		"Expected 56 one-to-one humanoid mappings")
	require(set(mapping.values()) == set(bones), "Rest landmarks and mapping differ")
	require(set(data["sockets"]) == SOCKETS, "Socket names do not match the contract")
	seen = set()
	for name, bone in bones.items():
		require(not bone["parent"] or bone["parent"] in seen,
			f"Parent must precede child: {name}")
		for key in ("head", "tail"):
			require(len(bone[key]) == 3 and all(math.isfinite(x) for x in bone[key]),
				f"Invalid {key}: {name}")
		require(math.dist(bone["head"], bone["tail"]) > 0.001, f"Zero length bone: {name}")
		seen.add(name)
	for name, socket in data["sockets"].items():
		require(socket["parent"] in bones, f"Unknown socket parent: {name}")
	return data


# This temporary script imports the actual GLB directly through GLTFDocument.
# It needs no editor, .tscn, import sidecars, renderer, or game window.
GODOT_CHECK = r'''extends SceneTree

func fail(message: String) -> void:
	printerr("PM02 FAIL: " + message)
	quit(1)

func _initialize() -> void:
	call_deferred("run_checks")

func run_checks() -> void:
	var args := OS.get_cmdline_user_args()
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(args[0]))
	if not parsed is Dictionary:
		fail("Invalid bone map JSON")
		return
	var mapping: Dictionary = parsed["bone_map"]
	var profile := SkeletonProfileHumanoid.new()
	var bone_map := BoneMap.new()
	bone_map.profile = profile
	var required := 0
	for index in range(profile.bone_size):
		var name := profile.get_bone_name(index)
		if not mapping.has(String(name)):
			fail("Missing profile bone: " + String(name))
			return
		bone_map.set_skeleton_bone_name(name, StringName(mapping[String(name)]))
		if profile.is_required(index):
			required += 1
	if mapping.size() != profile.bone_size:
		fail("Unexpected profile entries")
		return
	print("PM02 PROFILE OK: %d profile bones, %d required" % [profile.bone_size, required])
	if args.size() == 1:
		quit(0)
		return
	var document := GLTFDocument.new()
	var state := GLTFState.new()
	var error := document.append_from_file(args[1], state)
	if error != OK:
		fail("GLB import failed: " + str(error))
		return
	var imported := document.generate_scene(state)
	if imported == null:
		fail("GLB scene is null")
		return
	root.add_child(imported)
	var skeletons: Array[Skeleton3D] = []
	var meshes: Array[MeshInstance3D] = []
	var pending: Array[Node] = [imported]
	while not pending.is_empty():
		var node: Node = pending.pop_back()
		if node is Skeleton3D:
			skeletons.append(node)
		if node is MeshInstance3D and node.skin != null:
			meshes.append(node)
		for child in node.get_children():
			pending.append(child)
	if skeletons.size() != 1 or meshes.is_empty():
		fail("Expected one skeleton and a skinned mesh")
		return
	var target: Skeleton3D = skeletons[0]
	if target.get_bone_count() != profile.bone_size + parsed["sockets"].size():
		fail("Unexpected imported bone count")
		return
	for index in range(profile.bone_size):
		var profile_name := profile.get_bone_name(index)
		var target_name := bone_map.get_skeleton_bone_name(profile_name)
		var target_index := target.find_bone(target_name)
		if target_index < 0:
			fail("Unmapped imported bone: " + String(profile_name))
			return
		var expected_parent: String = parsed["bones"][String(target_name)]["parent"]
		if target.get_bone_parent(target_index) != target.find_bone(expected_parent):
			fail("Wrong imported parent: " + String(target_name))
			return
	for socket_name in parsed["sockets"]:
		var socket_index := target.find_bone(socket_name)
		var parent_name: String = parsed["sockets"][socket_name]["parent"]
		if socket_index < 0 or target.get_bone_parent(socket_index) != target.find_bone(parent_name):
			fail("Missing or incorrectly parented socket: " + socket_name)
			return
	for mesh in meshes:
		if mesh.get_node_or_null(mesh.skeleton) != target:
			fail("Mesh is not bound to imported skeleton")
			return
		for bind in range(mesh.skin.get_bind_count()):
			var bind_name := mesh.skin.get_bind_name(bind)
			var bone := target.find_bone(bind_name) if not bind_name.is_empty() else mesh.skin.get_bind_bone(bind)
			if bone < 0 or bone >= target.get_bone_count():
				fail("Invalid imported skin bind")
				return
	print("PM02 BONEMAP OK: %d/%d mapped, %d/%d required, 4 sockets" % [profile.bone_size, profile.bone_size, required, required])
	# Animate a separate canonical T-pose source, then transfer rotation deltas
	# through BoneMap to the imported A-pose skeleton, preserving its proportions.
	var source := Skeleton3D.new()
	source.name = "SourceHumanoid"
	root.add_child(source)
	for index in range(profile.bone_size):
		source.add_bone(profile.get_bone_name(index))
		var parent := profile.get_bone_parent(index)
		if not parent.is_empty():
			source.set_bone_parent(index, source.find_bone(parent))
		source.set_bone_rest(index, profile.get_reference_pose(index))
	source.reset_bone_poses()
	target.reset_bone_poses()
	var animation := Animation.new()
	animation.length = 1.0
	var bends := {"LeftUpperArm": 18.0, "RightUpperArm": -18.0,
		"LeftLowerArm": -55.0, "RightLowerArm": -55.0,
		"LeftUpperLeg": -25.0, "RightUpperLeg": -15.0,
		"LeftLowerLeg": 45.0, "RightLowerLeg": 30.0, "Spine": 8.0}
	for name in bends:
		var index := source.find_bone(name)
		var rest := source.get_bone_rest(index).basis.get_rotation_quaternion()
		var axis := Vector3.FORWARD if "UpperArm" in name else Vector3.RIGHT
		var track := animation.add_track(Animation.TYPE_ROTATION_3D)
		animation.track_set_path(track, NodePath("SourceHumanoid:" + name))
		animation.rotation_track_insert_key(track, 0.0, rest)
		animation.rotation_track_insert_key(track, 0.5, rest * Quaternion(axis, deg_to_rad(bends[name])))
		animation.rotation_track_insert_key(track, 1.0, rest)
	var library := AnimationLibrary.new()
	library.add_animation("pose", animation)
	var player := AnimationPlayer.new()
	root.add_child(player)
	player.add_animation_library("", library)
	player.play("pose")
	var hand_index := target.find_bone(bone_map.get_skeleton_bone_name("LeftHand"))
	var hand_rest := target.get_bone_global_rest(hand_index).origin
	var max_hand_motion := 0.0
	# Imported glTF bones are parent-first. Assert this before using that order.
	for index in range(target.get_bone_count()):
		if target.get_bone_parent(index) >= index:
			fail("Imported bones are not parent-first")
			return
	for frame in range(31):
		player.seek(float(frame) / 30.0, true)
		source.force_update_all_bone_transforms()
		for index in range(target.get_bone_count()):
			var name := target.get_bone_name(index)
			var profile_name := bone_map.find_profile_bone_name(name)
			if profile_name.is_empty():
				continue
			var source_index := source.find_bone(profile_name)
			var source_rest := source.get_bone_global_rest(source_index).basis.orthonormalized()
			var source_pose := source.get_bone_global_pose(source_index).basis.orthonormalized()
			var desired := source_pose * source_rest.inverse() * target.get_bone_global_rest(index).basis.orthonormalized()
			var parent := target.get_bone_parent(index)
			var parent_basis := Basis.IDENTITY
			if parent >= 0:
				parent_basis = target.get_bone_global_pose(parent).basis.orthonormalized()
			target.set_bone_pose_rotation(index, (parent_basis.inverse() * desired).get_rotation_quaternion())
			target.force_update_all_bone_transforms()
		for index in range(target.get_bone_count()):
			var pose := target.get_bone_global_pose(index)
			var parent := target.get_bone_parent(index)
			if not pose.is_finite() or absf(pose.basis.determinant() - 1.0) > 0.01:
				fail("Invalid retargeted transform")
				return
			if parent >= 0:
				var length := pose.origin.distance_to(target.get_bone_global_pose(parent).origin)
				if absf(length - target.get_bone_rest(index).origin.length()) > 0.001:
					fail("Retarget stretched a limb")
					return
		max_hand_motion = maxf(max_hand_motion, target.get_bone_global_pose(hand_index).origin.distance_to(hand_rest))
		await process_frame
	if max_hand_motion < 0.03:
		fail("Retarget test did not move the hand")
		return
	player.stop()
	target.reset_bone_poses()
	target.force_update_all_bone_transforms()
	print("PM02 RETARGET POSE OK: 31 frames, hand motion %.3f m" % max_hand_motion)
	quit(0)
'''


def godot_check(executable, map_path, glb=None):
	require(executable.is_file(), f"Headless Godot is missing: {executable}")
	with tempfile.TemporaryDirectory(prefix="kinetic_pm02_") as folder:
		folder = Path(folder)
		script = folder / "check_humanoid.gd"
		script.write_text(GODOT_CHECK, encoding="utf-8")
		command = [str(executable), "--headless", "--path", str(folder),
			"--log-file", str(folder / "godot.log"), "--script", str(script), "--", str(map_path)]
		if glb is not None:
			command.append(str(glb))
		creationflags = getattr(subprocess, "CREATE_NO_WINDOW", 0)
		result = subprocess.run(command, capture_output=True, text=True, timeout=180,
			creationflags=creationflags)
		log = result.stdout + result.stderr
		print(log, end="")
		require(result.returncode == 0 and "SCRIPT ERROR" not in log and "Parse Error" not in log,
			"Headless Godot validation failed")
		require("PM02 PROFILE OK:" in log, "Godot did not finish profile validation")
		if glb is not None:
			require("PM02 BONEMAP OK:" in log and "PM02 RETARGET POSE OK:" in log,
				"Godot did not finish import and retarget validation")
		return log


def select(bpy, objects, active):
	bpy.ops.object.select_all(action="DESELECT")
	for obj in objects:
		obj.hide_set(False)
		obj.select_set(True)
	bpy.context.view_layer.objects.active = active


def load_body(bpy, source):
	# Append only the body, so pm01 preview lights and cameras cannot leak in.
	bpy.ops.wm.read_factory_settings(use_empty=True)
	with bpy.data.libraries.load(str(source), link=False) as (available, loaded):
		require("base_body" in available.objects, "pm01 base_body mesh is missing")
		loaded.objects = ["base_body"]
	body = loaded.objects[0]
	require(body is not None and body.type == "MESH", "base_body is not a mesh")
	bpy.context.scene.collection.objects.link(body)
	world = body.matrix_world.copy()
	body.parent = None
	body.matrix_world = world
	body.animation_data_clear()
	body.constraints.clear()
	require(not body.data.shape_keys, "Prepare source shape keys before rigging")
	for modifier in list(body.modifiers):
		require(modifier.type == "ARMATURE", "Apply pm01 geometry modifiers before rigging")
		body.modifiers.remove(modifier)
	select(bpy, [body], body)
	bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
	body.vertex_groups.clear()
	low = min(vertex.co.z for vertex in body.data.vertices)
	high = max(vertex.co.z for vertex in body.data.vertices)
	require(abs(low) < 0.005 and abs(high - 1.8) < 0.02,
		"Expected the grounded, 1.80 m pm01 A-pose body")
	require(abs(float(body.get("target_arm_down_degrees", -1)) - 45.0) < 0.01,
		"Source must declare the pm01 45 degree A pose")
	require(body.data.uv_layers and body.data.materials, "Source must retain its UVs and materials")
	return body


def build_armature(bpy, data):
	from mathutils import Vector
	armature = bpy.data.armatures.new("Humanoid")
	rig = bpy.data.objects.new("PlayerRig", armature)
	bpy.context.scene.collection.objects.link(rig)
	select(bpy, [rig], rig)
	bpy.ops.object.mode_set(mode="EDIT")
	for name, spec in data["bones"].items():
		bone = armature.edit_bones.new(name)
		bone.head = spec["head"]
		bone.tail = spec["tail"]
		if spec["parent"]:
			bone.parent = armature.edit_bones[spec["parent"]]
			bone.use_connect = (bone.head - bone.parent.tail).length < 0.00001
		# Local Z points toward the front. Limbs bend about local X.
		bone.align_roll(Vector((0, 1, 0)))
		bone.use_deform = spec.get("deform", True)
	bpy.ops.object.mode_set(mode="OBJECT")
	rig.show_in_front = True
	return rig


def bind_body(bpy, body, rig):
	select(bpy, [body, rig], rig)
	bpy.ops.object.parent_set(type="ARMATURE_AUTO")
	modifiers = [modifier for modifier in body.modifiers if modifier.type == "ARMATURE"]
	require(len(modifiers) == 1 and modifiers[0].object == rig, "Automatic skin binding failed")
	# Use linear skinning, matching glTF/Godot. Do not validate a DQ-only pose.
	modifiers[0].use_deform_preserve_volume = False
	deform = {bone.name for bone in rig.data.bones if bone.use_deform}
	group_names = {group.index: group.name for group in body.vertex_groups}
	clean = []
	used = set()
	for vertex in body.data.vertices:
		weights = [(group.group, group.weight) for group in vertex.groups
			if group_names[group.group] in deform and group.weight > 0.00001]
		weights.sort(key=lambda item: item[1], reverse=True)
		weights = weights[:4]
		total = sum(weight for _, weight in weights)
		require(math.isfinite(total) and total > 0.001,
			f"Unweighted vertex {vertex.index}; inspect landmarks and source topology")
		weights = [(group, weight / total) for group, weight in weights]
		used.update(group_names[group] for group, _ in weights)
		clean.append(weights)
	for name in deform:
		require(name in used, f"No skin influence for {name}; correct its landmarks")
	indices = list(range(len(body.data.vertices)))
	for group in body.vertex_groups:
		group.remove(indices)
	for index, weights in enumerate(clean):
		for group, weight in weights:
			body.vertex_groups[group].add([index], weight, "REPLACE")
	# Check leakage between widely separated legs and between hands.
	for vertex, weights in zip(body.data.vertices, clean):
		if abs(vertex.co.x) < 0.06 or 0.85 < vertex.co.z < 1.25:
			continue
		wrong = "Right" if vertex.co.x < 0 else "Left"
		leak = sum(weight for group, weight in weights if group_names[group].startswith(wrong))
		require(leak < 0.05, f"Cross-body skin influence at vertex {vertex.index}")
	return {"vertices": len(clean), "max_influences": 4, "normalized": True,
		"method": "Blender bone heat, top four normalized, no fallback"}


def add_sockets(bpy, rig, data):
	from mathutils import Vector
	select(bpy, [rig], rig)
	bpy.ops.object.mode_set(mode="EDIT")
	for name, spec in data["sockets"].items():
		parent = rig.data.edit_bones[spec["parent"]]
		bone = rig.data.edit_bones.new(name)
		bone.parent = parent
		bone.head = Vector(spec["position"])
		bone.tail = bone.head + Vector(spec["direction"]).normalized() * 0.025
		bone.align_roll(Vector(spec["up"]))
		bone.use_deform = False
	bpy.ops.object.mode_set(mode="OBJECT")
	forearm = rig.data.bones["LeftLowerArm"]
	tablet = rig.data.bones["tablet_mount"]
	axis = (forearm.tail_local - forearm.head_local).normalized()
	require(abs((forearm.tail_local - tablet.head_local).dot(axis) - 0.06) < 0.001,
		"tablet_mount must be 6 cm proximal to the wrist")
	require(tablet.head_local.y < forearm.tail_local.y, "Tablet must sit on the back of the forearm")


def deformation_check(bpy, body, rig):
	from mathutils import Quaternion
	rest = [vertex.co.copy() for vertex in body.data.vertices]
	edges = [(edge.vertices[0], edge.vertices[1]) for edge in body.data.edges]
	lengths = [(rest[b] - rest[a]).length for a, b in edges]
	angles = {"LeftUpperArm": 20, "RightUpperArm": -20,
		"LeftLowerArm": -65, "RightLowerArm": -65,
		"LeftUpperLeg": -30, "RightUpperLeg": -20,
		"LeftLowerLeg": 60, "RightLowerLeg": 40, "Spine": 8}
	maximum = 1.0
	try:
		for step in range(9):
			factor = math.sin(math.pi * step / 8)
			for name, degrees in angles.items():
				bone = rig.pose.bones[name]
				bone.rotation_mode = "QUATERNION"
				axis = (0, 0, 1) if "UpperArm" in name else (1, 0, 0)
				bone.rotation_quaternion = Quaternion(axis, math.radians(degrees) * factor)
			bpy.context.view_layer.update()
			evaluated = body.evaluated_get(bpy.context.evaluated_depsgraph_get())
			mesh = evaluated.to_mesh()
			try:
				require(len(mesh.vertices) == len(rest), "Skinning changed vertex count")
				positions = [vertex.co.copy() for vertex in mesh.vertices]
				require(all(math.isfinite(axis) for point in positions for axis in point),
					"Non-finite posed vertex")
				if step in (0, 8):
					require(max((a - b).length for a, b in zip(rest, positions)) < 0.0001,
						"Skin bind changes the rest mesh")
				for (a, b), length in zip(edges, lengths):
					if length < 0.001:
						continue
					ratio = (positions[b] - positions[a]).length / length
					maximum = max(maximum, ratio)
					require(0.12 < ratio < 2.5,
						f"Joint deformation failed on edge {a}:{b}, ratio {ratio:.3f}")
			finally:
				evaluated.to_mesh_clear()
	finally:
		for bone in rig.pose.bones:
			bone.matrix_basis.identity()
		bpy.context.view_layer.update()
	print("PM02 SKIN POSE OK: shoulders, elbows, hips and knees, 9 samples")
	return {"samples": 9, "max_edge_stretch": maximum, "rest_error_limit_m": 0.0001,
		"visual_review": "required"}


def inspect_glb(path, data, expected_tris):
	with path.open("rb") as stream:
		magic, version, length = struct.unpack("<4sII", stream.read(12))
		require(magic == b"glTF" and version == 2 and length == path.stat().st_size,
			"Invalid GLB header")
		size, kind = struct.unpack("<II", stream.read(8))
		require(kind == 0x4E4F534A, "GLB JSON chunk missing")
		gltf = json.loads(stream.read(size))
	require(not gltf.get("animations"), "Rest export must not contain animations")
	require(all("uri" not in buffer for buffer in gltf.get("buffers", [])), "External GLB buffer")
	images = gltf.get("images", [])
	require(images and all("bufferView" in item and "uri" not in item for item in images),
		"All textures must be embedded in the GLB")
	skins = gltf.get("skins", [])
	require(len(skins) == 1, "Expected one exported skin")
	nodes = gltf["nodes"]
	joints = {nodes[index]["name"] for index in skins[0]["joints"]}
	require(set(data["bone_map"].values()) | SOCKETS == joints, "Export omitted or renamed bones")
	count = 0
	for mesh in gltf["meshes"]:
		for primitive in mesh["primitives"]:
			require(primitive.get("mode", 4) == 4, "Non-triangle primitive")
			attributes = primitive["attributes"]
			require({"JOINTS_0", "WEIGHTS_0", "TEXCOORD_0"} <= attributes.keys(),
				"Exported mesh lacks skin weights or UVs")
			count += gltf["accessors"][primitive["indices"]]["count"] // 3
	require(count == expected_tris, "Rig export changed the triangle count")
	return count


def build(args, data, out):
	source = external_path(args.source)
	require(source.is_file(), f"pm01 source is missing: {source}")
	receipt_path = source.with_suffix(".json")
	require(receipt_path.is_file(), "pm01 provenance manifest is missing")
	receipt = json.loads(receipt_path.read_text(encoding="utf-8"))
	require(receipt.get("license") == "CC0-1.0", "Expected the CC0 pm01 source")
	import bpy
	import kinetic_lib as kl
	body = load_body(bpy, source)
	rig = build_armature(bpy, data)
	weights = bind_body(bpy, body, rig)
	add_sockets(bpy, rig, data)
	deformation = deformation_check(bpy, body, rig)
	textures = {}
	for material in body.data.materials:
		require(material and material.use_nodes, "Body material must use nodes")
		for node in material.node_tree.nodes:
			if node.type == "TEX_IMAGE" and node.image:
				image = node.image
				require(image.has_data and min(image.size) > 0, f"Missing texture: {image.name}")
				image.pack()
				textures[image.name] = list(image.size)
	require(textures, "No packed source textures found")
	out.mkdir(parents=True, exist_ok=True)
	blend = out / "player_rigged.blend"
	glb = out / "player_rigged.glb"
	select(bpy, [body, rig], rig)
	bpy.context.preferences.filepaths.save_version = 0
	bpy.ops.wm.save_as_mainfile(filepath=str(blend), check_existing=False)
	bpy.ops.export_scene.gltf(filepath=str(glb), export_format="GLB", use_selection=True,
		export_yup=True, export_apply=False, export_texcoords=True, export_normals=True,
		export_materials="EXPORT", export_image_format="PNG", export_animations=False,
		export_skins=True, export_def_bones=False, export_all_influences=False,
		export_cameras=False, export_lights=False, export_extras=True)
	body.data.calc_loop_triangles()
	tris = inspect_glb(glb, data, len(body.data.loop_triangles))
	manifest = {"name": "player_rigged", "kind": "character", "profile": data["profile"],
		"humanoid_bone_count": 56, "socket_bone_count": 4, "total_bone_count": 60,
		"bone_map": data["bone_map"], "sockets": data["sockets"], "rest_pose": "A",
		"tris_per_lod": {"LOD0": tris}, "tris": tris,
		"materials": [material.name for material in body.data.materials],
		"texture_sizes": textures, "source": receipt,
		"source_blend_sha256": hashlib.sha256(source.read_bytes()).hexdigest(),
		"license": receipt["license"], "date": datetime.now(timezone.utc).date().isoformat(),
		"weights": weights, "deformation_test": deformation,
		"godot_import": "not_run", "preview": "not_rendered", "visual_review": "required"}
	manifest_path = out / "player_rigged.json"
	manifest_path.write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")
	# The library preview camera faces -Y. Rotate the whole rig only for preview.
	# Suppress its optional git metadata query to honor the no-git contract.
	old_git_info = kl._git_info
	kl._git_info = lambda: {"branch": "", "commit": ""}
	rig.rotation_euler.z = math.pi
	bpy.context.view_layer.update()
	try:
		kl.setup_cycles(samples=48, cpu=args.cpu, res=1024)
		preview = kl.render_preview([body, rig], "player_rigged_preview", "", str(out),
			manifest, "pm02", size=1024)
	finally:
		rig.rotation_euler.z = 0.0
		kl._git_info = old_git_info
		bpy.context.view_layer.update()
	require(Path(preview["image"]).is_file(), "Required A-pose preview is missing")
	manifest["preview"] = preview["image"]
	manifest_path.write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")
	log = godot_check(args.godot, args.bone_map, glb)
	manifest["godot_import"] = "passed"
	manifest["godot_validation_log"] = log
	manifest["suggested_commit_message"] = (
		f"pm02: rig 56 humanoid bones plus 4 sockets; preview {preview['image']}")
	manifest_path.write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")
	print("PM02 EXPORTED: 56 humanoid bones, 4 sockets, 60 total")
	print("PREVIEW", preview["image"])
	print("VISUAL REVIEW REQUIRED: landmark placement and joint silhouettes")


def main():
	parser = argparse.ArgumentParser(description=__doc__)
	parser.add_argument("--source", type=Path, default=OUTPUT / "base_body.blend")
	parser.add_argument("--out", type=Path, default=OUTPUT)
	parser.add_argument("--bone-map", type=Path, default=MAP_PATH)
	parser.add_argument("--godot", type=Path, default=GODOT)
	parser.add_argument("--res", type=int, choices=(1024,), default=1024)
	parser.add_argument("--cpu", action="store_true")
	parser.add_argument("--check-map", action="store_true")
	parser.add_argument("--validate-only", action="store_true")
	argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
	args = parser.parse_args(argv)
	args.bone_map = args.bone_map.resolve()
	data = read_map(args.bone_map)
	if args.check_map:
		godot_check(args.godot, args.bone_map)
	elif args.validate_only:
		glb = external_path(args.out) / "player_rigged.glb"
		require(glb.is_file(), f"Rig GLB is missing: {glb}")
		godot_check(args.godot, args.bone_map, glb)
	else:
		build(args, data, external_path(args.out))


if __name__ == "__main__":
	try:
		main()
	except Exception as error:
		print("PM02 FAILED:", error, file=sys.stderr)
		raise SystemExit(1) from error
