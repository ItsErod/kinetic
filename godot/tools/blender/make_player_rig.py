"""pm02: skin the pm01 A-pose body to Godot's 56-bone humanoid profile.

One batched background Blender session builds, checks, exports and previews:
  pm-run.ps1 -Script make_player_rig.py -A '--bone-map','<checkout>/godot/tools/blender/models/bone_map_humanoid.json'
or directly through C:/Users/ethan/kinetic-refs/pipeline/blender/run-blender.ps1 with
  -Script <dir with kinetic_lib.py>/make_player_rig.py -Out C:/Users/ethan/kinetic-refs/assets/models/player
kinetic_lib.py must sit beside this file (Blender ignores PYTHONPATH).

Ordinary Python modes (no Blender):
  --fit            refit every rest landmark from base_body.glb and rewrite bone_map_humanoid.json
  --check-map      check the manifest against SkeletonProfileHumanoid in headless Godot
  --validate-only  recheck an exported player_rigged.glb in headless Godot (BoneMap + retarget pose)

Rest landmarks in models/bone_map_humanoid.json are metres in Blender space, +Z up,
+Y forward (glTF/Godot -Z), anatomical left on -X. They are fitted to the real
pm01 mesh by --fit: torso and leg centres from slab extents, arm chain from slices
along the measured arm axis, hand frame from the hand point cloud, fingers from
their tips. Beyond the 56 humanoid bones the rig carries 4 sockets
(camera_socket, weapon_r, weapon_l, tablet_mount) and 4 animation helpers
(hand_ik_target_l/r and elbow_pole_l/r, parented to Root) so the animation pass
can pin a hand flat on a wall plane during a wall run. Blender IK constraints on
the lower arms use them at influence 0 in the rest file; the test actions
wallrun_hand_r, wallrun_hand_l and tablet_raise are saved in player_rigged.blend.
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
HELPERS = {"hand_ik_target_l", "hand_ik_target_r", "elbow_pole_l", "elbow_pole_r"}
TABLET_FROM_WRIST = 0.06


def require(condition, message):
	if not condition:
		raise RuntimeError(message)


def external_path(path):
	resolved = path.expanduser().resolve()
	require(resolved.is_relative_to(ASSET_ROOT.resolve()),
		f"Asset paths must stay under {ASSET_ROOT}: {resolved}")
	return resolved


# ---- small vector helpers (plain Python, shared by --fit and the Blender build) ----

def v_add(a, b): return tuple(x + y for x, y in zip(a, b))
def v_sub(a, b): return tuple(x - y for x, y in zip(a, b))
def v_mul(a, s): return tuple(x * s for x in a)
def v_dot(a, b): return sum(x * y for x, y in zip(a, b))
def v_len(a): return math.sqrt(v_dot(a, a))
def v_norm(a): return v_mul(a, 1.0 / v_len(a))
def v_round(a): return [round(x, 4) for x in a]


def v_cross(a, b):
	return (a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0])


def v_mean(points):
	count = len(points)
	return tuple(sum(p[i] for p in points) / count for i in range(3))


def v_perp(a, axis):
	return v_norm(v_sub(a, v_mul(axis, v_dot(a, axis))))


def principal_axes(points):
	centre = v_mean(points)
	cov = [[0.0] * 3 for _ in range(3)]
	for p in points:
		d = v_sub(p, centre)
		for i in range(3):
			for j in range(3):
				cov[i][j] += d[i] * d[j]
	axes = []
	for seed in ((1, 0.3, 0.1), (0.2, 1, 0.3), (0.1, 0.2, 1)):
		x = v_norm(seed)
		for _ in range(200):
			y = tuple(sum(cov[i][j] * x[j] for j in range(3)) for i in range(3))
			for u in axes:
				y = v_sub(y, v_mul(u, v_dot(y, u)))
			x = v_norm(y)
		axes.append(x)
	return centre, axes


def mid_extent(points, axis):
	values = [v_dot(p, axis) for p in points]
	return (min(values) + max(values)) / 2


# ---- landmark fitting ----

def load_glb_vertices(path):
	"""POSITION data of every primitive, converted back to Blender axes."""
	data = path.read_bytes()
	size = struct.unpack_from("<I", data, 12)[0]
	gltf = json.loads(data[20:20 + size])
	binary = data[20 + size + 8:]
	points = set()
	for node in gltf["nodes"]:
		require(not any(key in node for key in ("matrix", "rotation", "scale", "translation")),
			"Fit expects an untransformed pm01 node")
	for mesh in gltf["meshes"]:
		for primitive in mesh["primitives"]:
			accessor = gltf["accessors"][primitive["attributes"]["POSITION"]]
			view = gltf["bufferViews"][accessor["bufferView"]]
			offset = view.get("byteOffset", 0) + accessor.get("byteOffset", 0)
			stride = view.get("byteStride", 12)
			for index in range(accessor["count"]):
				x, y, z = struct.unpack_from("<3f", binary, offset + stride * index)
				points.add((round(x, 6), round(-z, 6), round(y, 6)))
	return sorted(points)


def fit_landmarks(points):
	"""Return bones, sockets and helpers fitted to the pm01 A-pose surface."""
	top = max(p[2] for p in points)
	require(abs(top - 1.8) < 0.02 and abs(min(p[2] for p in points)) < 0.005,
		"Fit expects the grounded 1.80 m pm01 body")
	Y, Z = (0.0, 1.0, 0.0), (0.0, 0.0, 1.0)

	def slab(predicate, low, high):
		found = [p for p in points if low <= p[2] <= high and predicate(p)]
		require(len(found) >= 3, f"Too few surface points between {low} and {high}")
		return found

	def torso_y(z, half, width):
		found = slab(lambda p: abs(p[0]) < width, z - half, z + half)
		return mid_extent(found, Y)

	bones = {}

	def bone(name, parent, head, tail, up, deform=True):
		bones[name] = {"parent": parent, "head": v_round(head), "tail": v_round(tail),
			"up": v_round(v_norm(up)), "deform": deform}

	# Spine: joint heights from adult proportions, depth centred in the body.
	hips_z, spine_z, chest_z, upper_z, neck_z, head_z = 0.95, 1.06, 1.19, 1.33, 1.49, 1.61
	spine = {z: torso_y(z, 0.04, 0.10) for z in (hips_z, spine_z, chest_z, upper_z)}
	spine[neck_z] = torso_y(1.52, 0.025, 0.07)
	# The jaw biases slabs near the skull base forward; the atlas sits just ahead of the neck centre.
	spine[head_z] = spine[neck_z] + 0.012
	head_centre = torso_y(1.73, 0.03, 0.09)
	bone("Root", "", (0, 0, 0), (0, 0, 0.1), Y, False)
	chain = [("Hips", hips_z, spine_z), ("Spine", spine_z, chest_z), ("Chest", chest_z, upper_z),
		("UpperChest", upper_z, neck_z), ("Neck", neck_z, head_z)]
	parent = "Root"
	for name, low, high in chain:
		bone(name, parent, (0, spine[low], low), (0, spine[high], high), Y)
		parent = name
	bone("Head", "Neck", (0, spine[head_z], head_z), (0, head_centre, top), Y)

	# Face: chin, eye line half way between chin and crown, eyes behind the lid surface.
	face = [p for p in points if abs(p[0]) < 0.03 and p[1] > 0.08 and 1.45 < p[2] < 1.66]
	chin_z = min(p[2] for p in face)
	chin_y = max(p[1] for p in face if p[2] < chin_z + 0.02)
	eye_z = (chin_z + top) / 2
	lid = [p for p in points if abs(abs(p[0]) - 0.033) < 0.012 and abs(p[2] - eye_z) < 0.01 and p[1] > 0]
	eye_y = max(p[1] for p in lid) - 0.014
	for side, name in ((-1, "LeftEye"), (1, "RightEye")):
		head = (0.032 * side, eye_y, eye_z)
		bone(name, "Head", head, v_add(head, (0, 0.025, 0)), Z, False)
	bone("Jaw", "Head", (0, head_centre - 0.02, eye_z - 0.05), (0, chin_y - 0.015, chin_z + 0.012), Z, False)

	sockets, helpers, report = {}, {}, {"chin_z": chin_z, "eye_z": eye_z, "eye_y": eye_y}
	sockets["camera_socket"] = {"parent": "Head", "position": v_round((0, eye_y, eye_z)),
		"direction": [0, 1, 0], "up": [0, 0, 1],
		"note": "between the eyes; bone +Y = view forward (Godot -Z), +Z = up"}

	for side in (-1, 1):
		label = "Left" if side < 0 else "Right"
		tag = "l" if side < 0 else "r"
		medial = (-side, 0.0, 0.0)
		mine = [p for p in points if p[0] * side > 0.015]

		# Leg: hip, knee and ankle centres from slabs, foot from the sole.
		def leg_centre(low, high, extra=lambda p: True):
			found = [p for p in mine if low <= p[2] <= high and extra(p)]
			require(len(found) >= 3, f"{label} leg slab {low}-{high} is empty")
			return mid_extent(found, (1, 0, 0)), mid_extent(found, Y)
		hx, hy = leg_centre(0.80, 0.88, lambda p: p[0] * side < 0.22)
		kx, ky = leg_centre(0.46, 0.54)
		ax_, ay = leg_centre(0.07, 0.12)
		sole = [p for p in mine if p[2] < 0.05]
		toe_y = max(p[1] for p in sole)
		ball_y = toe_y - 0.072
		bx = mid_extent([p for p in sole if abs(p[1] - ball_y) < 0.025], (1, 0, 0))
		tx = mid_extent([p for p in sole if p[1] > toe_y - 0.03], (1, 0, 0))
		hip, knee, ankle = (hx, hy, 0.915), (kx, ky, 0.50), (ax_, ay, 0.09)
		ball, toe = (bx, ball_y, 0.03), (tx, toe_y - 0.005, 0.025)
		bone(label + "UpperLeg", "Hips", hip, knee, Y)
		bone(label + "LowerLeg", label + "UpperLeg", knee, ankle, Y)
		bone(label + "Foot", label + "LowerLeg", ankle, ball, Z)
		bone(label + "Toes", label + "Foot", ball, toe, Z)

		# Arm: pm01 rotated the arm about this shoulder pivot (base_body.json).
		pivot0 = (0.18 * side, 0.0, 1.47)
		axis = v_norm((side, 0.0, -1.0))
		across = v_norm(v_cross(axis, Y))

		def arm_coords(p):
			d = v_sub(p, pivot0)
			t = v_dot(d, axis)
			return t, math.sqrt(max(0.0, v_dot(d, d) - t * t))
		arm = [p for p in mine if p[0] * side > 0.12 and p[2] > 0.85 and arm_coords(p)[1] < 0.17]
		tip_t = max(arm_coords(p)[0] for p in arm)
		wrist_t = tip_t - 0.20
		elbow_t = wrist_t * 0.186 / (0.186 + 0.146)

		def arm_centre(t0, half, radius=0.09):
			found = [p for p in arm if abs(arm_coords(p)[0] - t0) < half and arm_coords(p)[1] < radius]
			require(len(found) >= 3, f"{label} arm slice at {t0:.2f} is empty")
			centre = v_add(pivot0, v_mul(axis, t0))
			centre = v_add(centre, v_mul(across, mid_extent(found, across) - v_dot(pivot0, across)))
			return (centre[0], mid_extent(found, Y), centre[2])
		shoulder_y = arm_centre(0.12, 0.04)[1]
		shoulder = (pivot0[0], shoulder_y, pivot0[2])
		elbow = arm_centre(elbow_t, 0.025)
		wrist = arm_centre(wrist_t, 0.015, 0.07)
		bone(label + "Shoulder", "UpperChest", (0.03 * side, shoulder_y, 1.455), shoulder, Y)
		bone(label + "UpperArm", label + "Shoulder", shoulder, elbow, Y)
		bone(label + "LowerArm", label + "UpperArm", elbow, wrist, Y)

		# Hand frame: d wrist to fingertips, b across the knuckles toward the thumb, n palm normal.
		hand = [p for p in arm if arm_coords(p)[0] > wrist_t - 0.005]
		far = [p for p in hand if arm_coords(p)[0] > tip_t - 0.05]
		d = v_norm(v_sub(v_mean(far), wrist))
		_, (_, second, _) = principal_axes(hand)
		b = v_perp(second, d)
		if b[1] < 0:
			b = v_mul(b, -1)
		n = v_norm(v_cross(d, b))
		if v_dot(n, medial) < 0:
			n = v_mul(n, -1)
		local = [(v_dot(v_sub(p, wrist), d), v_dot(v_sub(p, wrist), b), v_dot(v_sub(p, wrist), n)) for p in hand]
		length = max(q[0] for q in local)
		scale = length / 0.205

		def to_world(dd, bb, nn):
			return v_add(wrist, v_add(v_mul(d, dd), v_add(v_mul(b, bb), v_mul(n, nn))))

		def depth(dd, bb, fallback=0.0):
			near = [q[2] for q in local if abs(q[0] - dd) < 0.012 and abs(q[1] - bb) < 0.010]
			return (min(near) + max(near)) / 2 if len(near) >= 2 else fallback

		fingers = {"Index": ((0.094, 0.027), (0.183, 0.048)), "Middle": ((0.100, 0.008), (0.200, 0.022)),
			"Ring": ((0.095, -0.011), (0.193, -0.009)), "Little": ((0.086, -0.029), (0.172, -0.052))}
		finger_report = {}
		for finger, ((md, mb), (td, tb)) in fingers.items():
			md, mb, td, tb = md * scale, mb * scale, td * scale, tb * scale
			band = [q for q in local if q[0] > md + 0.03
				and abs(q[1] - (mb + (tb - mb) * (q[0] - md) / (td - md))) < 0.012]
			if band:
				td = max(q[0] for q in band)
				tb = sum(q[1] for q in band if q[0] > td - 0.015) / len([q for q in band if q[0] > td - 0.015])
			joints = []
			for f in (0.0, 0.47, 0.76, 1.0):
				dd = md + (td - 0.004 - md) * f
				bb = mb + (tb - mb) * f
				joints.append(to_world(dd, bb, depth(dd, bb)))
			names = [label + finger + part for part in ("Proximal", "Intermediate", "Distal")]
			parent = label + "Hand"
			for name, head, tail in zip(names, joints, joints[1:]):
				bone(name, parent, head, tail, n)
				parent = name
			finger_report[finger] = {"tip_d": round(td, 4), "tip_b": round(tb, 4), "fitted": bool(band)}
			if finger == "Middle":
				knuckle = joints[0]
		thumb_pool = [q for q in local if q[0] < 0.16 * scale]
		thumb_tip = max(thumb_pool, key=lambda q: q[1])
		cmc = (0.022 * scale, 0.020 * scale, 0.012)
		joints = []
		for f in (0.0, 0.42, 0.72, 1.0):
			dd = cmc[0] + (thumb_tip[0] - cmc[0]) * f
			bb = cmc[1] + (thumb_tip[1] - 0.004 - cmc[1]) * f
			joints.append(to_world(dd, bb, depth(dd, bb, 0.012) if f > 0 else cmc[2]))
		parent = label + "Hand"
		for name, head, tail in zip([label + "Thumb" + part for part in ("Metacarpal", "Proximal", "Distal")],
				joints, joints[1:]):
			bone(name, parent, head, tail, n)
			parent = name
		bone(label + "Hand", label + "LowerArm", wrist, knuckle, n)

		# Sockets. Weapon grips: bone +Y barrel forward (along the hand), +Z toward the index side.
		grip = to_world(0.065 * scale, 0.0, 0.03)
		sockets["weapon_" + tag] = {"parent": label + "Hand", "position": v_round(grip),
			"direction": v_round(d), "up": v_round(b),
			"note": ("RightHand grip" if side > 0 else "LeftHand support") +
				"; bone +Y = barrel forward, +Z = index/thumb side"}
		if side < 0:
			forearm = v_norm(v_sub(wrist, elbow))
			dorsal = v_perp(v_mul(n, -1), forearm)
			centre = v_sub(wrist, v_mul(forearm, TABLET_FROM_WRIST))
			ring = [p for p in arm if abs(v_dot(v_sub(p, centre), forearm)) < 0.015
				and v_len(v_sub(v_sub(p, centre), v_mul(forearm, v_dot(v_sub(p, centre), forearm)))) < 0.08]
			surface = max(v_dot(v_sub(p, centre), dorsal) for p in ring)
			sockets["tablet_mount"] = {"parent": "LeftLowerArm",
				"position": v_round(v_add(centre, v_mul(dorsal, surface))),
				"direction": v_round(dorsal), "up": v_round(v_perp(b, dorsal)),
				"note": "back of the left forearm, 6 cm from the wrist, on the skin; bone +Y = screen normal "
					"out of the forearm, +Z = screen up (thumb side), screen right runs toward the hand"}
		helpers["hand_ik_target_" + tag] = {"parent": "Root", "position": v_round(wrist),
			"direction": v_round(v_norm(v_sub(knuckle, wrist))), "up": v_round(n),
			"length": round(v_len(v_sub(knuckle, wrist)), 4), "copies": label + "Hand",
			"note": "IK goal for " + label + "LowerArm (chain 2) plus rotation goal for " + label +
				"Hand; bone +Z is the palm normal, so place it on a wall plane with +Z into the wall"}
		pole = v_add(elbow, (0.0, -0.30, 0.0))
		helpers["elbow_pole_" + tag] = {"parent": "Root", "position": v_round(pole),
			"direction": [0, -1, 0], "up": [0, 0, 1], "length": 0.05,
			"note": "IK pole behind the " + label.lower() + " elbow"}
		report[label.lower()] = {"tip_t": round(tip_t, 4), "wrist_t": round(wrist_t, 4),
			"elbow_t": round(elbow_t, 4), "hand_length": round(length, 4),
			"hand_frame": {"d": v_round(d), "b": v_round(b), "n": v_round(n)}, "fingers": finger_report,
			"thumb_tip": v_round(to_world(*thumb_tip))}
	return bones, sockets, helpers, report


def run_fit(args):
	glb = external_path(args.source.with_suffix(".glb"))
	require(glb.is_file(), f"pm01 GLB is missing: {glb}")
	bones, sockets, helpers, report = fit_landmarks(load_glb_vertices(glb))
	data = json.loads(args.bone_map.read_text(encoding="utf-8"))
	order = list(data["bone_map"].values())
	ordered, pending = {}, dict(bones)
	while pending:
		for name in list(pending):
			if not pending[name]["parent"] or pending[name]["parent"] in ordered:
				ordered[name] = pending.pop(name)
	require(set(ordered) == set(order), "Fit produced a different bone set")
	data["bones"] = ordered
	data["sockets"] = sockets
	data["helpers"] = helpers
	data["socket_bone_count"] = len(sockets)
	data["helper_bone_count"] = len(helpers)
	data["total_bone_count"] = len(ordered) + len(sockets) + len(helpers)
	data["landmark_status"] = ("fitted to base_body.glb by make_player_rig.py --fit on " +
		datetime.now(timezone.utc).date().isoformat())
	data["fit_report"] = report
	data["source_glb_sha256"] = hashlib.sha256(glb.read_bytes()).hexdigest()
	args.bone_map.write_text(json.dumps(data, indent=2) + "\n", encoding="utf-8")
	read_map(args.bone_map)
	print("PM02 FIT OK:", len(ordered), "bones,", len(sockets), "sockets,", len(helpers), "helpers")
	print(json.dumps(report, indent=1))


def read_map(path):
	data = json.loads(path.read_text(encoding="utf-8"))
	mapping = data["bone_map"]
	bones = data["bones"]
	require(data["profile"] == "SkeletonProfileHumanoid", "Wrong skeleton profile")
	require(len(mapping) == 56 and len(set(mapping.values())) == 56,
		"Expected 56 one-to-one humanoid mappings")
	require(set(mapping.values()) == set(bones), "Rest landmarks and mapping differ")
	require(set(data["sockets"]) == SOCKETS, "Socket names do not match the contract")
	require(set(data.get("helpers", {})) == HELPERS, "Helper bone names do not match the contract")
	require(data["total_bone_count"] == 56 + len(SOCKETS) + len(HELPERS), "Wrong total bone count")
	seen = set()
	for name, bone in bones.items():
		require(not bone["parent"] or bone["parent"] in seen,
			f"Parent must precede child: {name}")
		for key in ("head", "tail"):
			require(len(bone[key]) == 3 and all(math.isfinite(x) for x in bone[key]),
				f"Invalid {key}: {name}")
		require(math.dist(bone["head"], bone["tail"]) > 0.004, f"Zero length bone: {name}")
		seen.add(name)
	for name, socket in list(data["sockets"].items()) + list(data["helpers"].items()):
		require(socket["parent"] in bones, f"Unknown socket parent: {name}")
	return data


# Headless Godot: imports the real GLB through GLTFDocument (no editor, no .tscn,
# no window), maps it with a SkeletonProfileHumanoid BoneMap, logs the mapped bone
# count, then retargets a short test pose from a profile-reference source skeleton.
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
		var profile_name := profile.get_bone_name(index)
		if not mapping.has(String(profile_name)):
			fail("Missing profile bone: " + String(profile_name))
			return
		bone_map.set_skeleton_bone_name(profile_name, StringName(mapping[String(profile_name)]))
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
	var skinned := 0
	var pending: Array[Node] = [imported]
	while not pending.is_empty():
		var node: Node = pending.pop_back()
		if node is Skeleton3D:
			skeletons.append(node)
		if node is MeshInstance3D and node.skin != null:
			skinned += 1
		if node is ImporterMeshInstance3D and node.skin != null:
			skinned += 1
		for child in node.get_children():
			pending.append(child)
	if skeletons.size() != 1 or skinned == 0:
		fail("Expected one skeleton and a skinned mesh, got %d and %d" % [skeletons.size(), skinned])
		return
	var target: Skeleton3D = skeletons[0]
	var extras: Array = parsed["sockets"].keys() + parsed["helpers"].keys()
	if target.get_bone_count() != profile.bone_size + extras.size():
		fail("Unexpected imported bone count %d" % target.get_bone_count())
		return
	var mapped := 0
	var mapped_required := 0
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
		mapped += 1
		if profile.is_required(index):
			mapped_required += 1
	for extra_name in extras:
		var spec: Dictionary = parsed["sockets"][extra_name] if parsed["sockets"].has(extra_name) else parsed["helpers"][extra_name]
		var extra_index := target.find_bone(extra_name)
		if extra_index < 0 or target.get_bone_parent(extra_index) != target.find_bone(spec["parent"]):
			fail("Missing or incorrectly parented socket or helper: " + extra_name)
			return
	print("PM02 BONEMAP OK: %d/%d mapped, %d/%d required, sockets %s, helpers %s, skeleton bones %d" % [mapped, profile.bone_size, mapped_required, required, ",".join(parsed["sockets"].keys()), ",".join(parsed["helpers"].keys()), target.get_bone_count()])
	# Animate a canonical profile-reference source, then transfer global rotation
	# deltas through the BoneMap to the imported A-pose skeleton (proportions kept).
	var source := Skeleton3D.new()
	source.name = "SourceHumanoid"
	root.add_child(source)
	for index in range(profile.bone_size):
		source.add_bone(profile.get_bone_name(index))
		var parent_name := profile.get_bone_parent(index)
		if not String(parent_name).is_empty():
			source.set_bone_parent(index, source.find_bone(parent_name))
		source.set_bone_rest(index, profile.get_reference_pose(index))
	source.reset_bone_poses()
	target.reset_bone_poses()
	var animation := Animation.new()
	animation.length = 1.0
	var bends := {"LeftUpperArm": 18.0, "RightUpperArm": -18.0,
		"LeftLowerArm": -55.0, "RightLowerArm": -55.0,
		"LeftUpperLeg": -25.0, "RightUpperLeg": -15.0,
		"LeftLowerLeg": 45.0, "RightLowerLeg": 30.0, "Spine": 8.0}
	for bone_name in bends:
		var index := source.find_bone(bone_name)
		var rest := source.get_bone_rest(index).basis.get_rotation_quaternion()
		var axis := Vector3.FORWARD if "UpperArm" in bone_name else Vector3.RIGHT
		var track := animation.add_track(Animation.TYPE_ROTATION_3D)
		animation.track_set_path(track, NodePath("SourceHumanoid:" + bone_name))
		animation.rotation_track_insert_key(track, 0.0, rest)
		animation.rotation_track_insert_key(track, 0.5, rest * Quaternion(axis, deg_to_rad(bends[bone_name])))
		animation.rotation_track_insert_key(track, 1.0, rest)
	var library := AnimationLibrary.new()
	library.add_animation("pose", animation)
	var player := AnimationPlayer.new()
	root.add_child(player)
	player.add_animation_library("", library)
	player.play("pose")
	# Parent-first order, whatever order the importer used.
	var order: Array[int] = []
	var placed := {}
	while order.size() < target.get_bone_count():
		for index in range(target.get_bone_count()):
			var parent := target.get_bone_parent(index)
			if not placed.has(index) and (parent < 0 or placed.has(parent)):
				order.append(index)
				placed[index] = true
	var hand_index := target.find_bone(bone_map.get_skeleton_bone_name("LeftHand"))
	var hand_rest := target.get_bone_global_rest(hand_index).origin
	var max_hand_motion := 0.0
	for frame in range(31):
		player.seek(float(frame) / 30.0, true)
		source.force_update_all_bone_transforms()
		for index in order:
			var profile_name := bone_map.find_profile_bone_name(target.get_bone_name(index))
			if String(profile_name).is_empty():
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
	print("PM02 RETARGET POSE OK: 31 frames, hand motion %.3f m, no stretched limbs" % max_hand_motion)
	quit(0)
'''


def godot_check(executable, map_path, glb=None, log_path=None):
	require(executable.is_file(), f"Headless Godot is missing: {executable}")
	with tempfile.TemporaryDirectory(prefix="kinetic_pm02_") as folder:
		folder = Path(folder)
		(folder / "project.godot").write_text("config_version=5\n", encoding="utf-8")
		script = folder / "check_humanoid.gd"
		script.write_text(GODOT_CHECK, encoding="utf-8")
		command = [str(executable), "--headless", "--path", str(folder),
			"--log-file", str(folder / "godot.log"), "--script", str(script), "--", str(map_path)]
		if glb is not None:
			command.append(str(glb))
		creationflags = getattr(subprocess, "CREATE_NO_WINDOW", 0)
		result = subprocess.run(command, capture_output=True, text=True, timeout=300,
			creationflags=creationflags)
		log = result.stdout + result.stderr
		print(log, end="")
		if log_path is not None:
			Path(log_path).write_text(log, encoding="utf-8")
		require(result.returncode == 0 and "SCRIPT ERROR" not in log and "Parse Error" not in log,
			"Headless Godot validation failed")
		require("PM02 PROFILE OK:" in log, "Godot did not finish profile validation")
		if glb is not None:
			require("PM02 BONEMAP OK:" in log and "PM02 RETARGET POSE OK:" in log,
				"Godot did not finish import and retarget validation")
		return [line for line in log.splitlines() if line.startswith("PM02")]


# ---- Blender build ----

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
		# Bone Z follows the fitted hint: front for trunk and limbs, palm for hands.
		bone.align_roll(Vector(spec["up"]))
		bone.use_deform = spec.get("deform", True)
	for group in ("sockets", "helpers"):
		for name, spec in data[group].items():
			bone = armature.edit_bones.new(name)
			bone.parent = armature.edit_bones[spec["parent"]]
			bone.head = Vector(spec["position"])
			bone.tail = bone.head + Vector(spec["direction"]).normalized() * spec.get("length", 0.025)
			bone.align_roll(Vector(spec["up"]))
			bone.use_deform = False
	bpy.ops.object.mode_set(mode="OBJECT")
	rig.show_in_front = True
	for name, spec in data["helpers"].items():
		if "copies" in spec:
			copy = rig.data.bones[spec["copies"]]
			helper = rig.data.bones[name]
			require((copy.matrix_local.to_translation() - helper.matrix_local.to_translation()).length < 1e-4
				and copy.matrix_local.to_quaternion().rotation_difference(
					helper.matrix_local.to_quaternion()).angle < 0.01,
				f"{name} must match the rest of {spec['copies']}")
	return rig


def segment_distance(point, head, tail):
	axis = tail - head
	t = max(0.0, min(1.0, (point - head).dot(axis) / max(axis.length_squared, 1e-12)))
	return (point - (head + axis * t)).length


def bind_body(bpy, body, rig):
	select(bpy, [body, rig], rig)
	bpy.ops.object.parent_set(type="ARMATURE_AUTO")
	modifiers = [modifier for modifier in body.modifiers if modifier.type == "ARMATURE"]
	require(len(modifiers) == 1 and modifiers[0].object == rig, "Automatic skin binding failed")
	# Use linear skinning, matching glTF/Godot. Do not validate a DQ-only pose.
	modifiers[0].use_deform_preserve_volume = False
	smoothed = False
	try:
		select(bpy, [body], body)
		bpy.ops.object.mode_set(mode="WEIGHT_PAINT")
		bpy.ops.object.vertex_group_smooth(group_select_mode="BONE_DEFORM", factor=0.5, repeat=2)
		smoothed = True
	except Exception as error:
		print("PM02 NOTE: weight smoothing skipped:", error)
	finally:
		if bpy.context.object and bpy.context.object.mode != "OBJECT":
			bpy.ops.object.mode_set(mode="OBJECT")
	deform = [bone for bone in rig.data.bones if bone.use_deform]
	deform_names = {bone.name for bone in deform}
	group_names = {group.index: group.name for group in body.vertex_groups}
	segments = {bone.name: (bone.head_local.copy(), bone.tail_local.copy()) for bone in deform}

	def nearest(point, count):
		ranked = sorted((segment_distance(point, *segments[name]), name) for name in segments)[:count]
		weights = [(name, 1.0 / max(dist, 0.004) ** 4) for dist, name in ranked]
		total = sum(w for _, w in weights)
		return [(name, w / total) for name, w in weights]

	# Weights are kept by bone name from here on.
	clean = []
	fallback = 0
	for vertex in body.data.vertices:
		weights = [(group_names[group.group], group.weight) for group in vertex.groups
			if group_names[group.group] in deform_names and group.weight > 0.0001]
		weights.sort(key=lambda item: item[1], reverse=True)
		weights = weights[:4]
		total = sum(weight for _, weight in weights)
		if not (math.isfinite(total) and total > 0.001):
			weights, total, fallback = nearest(vertex.co, 2), 1.0, fallback + 1
		clean.append([(name, weight / total) for name, weight in weights])
	# Any deform bone heat left empty (tiny finger segments on a low poly hand)
	# takes over the vertices whose nearest bone segment it is.
	used = {name for weights in clean for name, _ in weights}
	repaired = sorted(deform_names - used)
	for name in repaired:
		for vi, vertex in enumerate(body.data.vertices):
			if nearest(vertex.co, 1)[0][0] == name:
				others = [(g, w * 0.4) for g, w in clean[vi] if g != name][:3]
				clean[vi] = [(name, 0.6)] + others
				total = sum(w for _, w in clean[vi])
				clean[vi] = [(g, w / total) for g, w in clean[vi]]
	used = {name for weights in clean for name, _ in weights}
	missing = sorted(deform_names - used)
	require(not missing, f"No skin influence for {missing}; correct the landmarks")
	# No leakage across the body: heat can bleed between the inner thighs. Off the
	# midline, drop opposite side limb weights and renormalize, then verify.
	stripped = 0
	for index, (vertex, weights) in enumerate(zip(body.data.vertices, clean)):
		if abs(vertex.co.x) < 0.03:
			continue
		wrong = "Right" if vertex.co.x < 0 else "Left"
		kept = [(name, weight) for name, weight in weights if not name.startswith(wrong)]
		if len(kept) < len(weights) and sum(w for _, w in kept) > 0.001:
			total = sum(w for _, w in kept)
			clean[index] = [(name, weight / total) for name, weight in kept]
			stripped += 1
	for vertex, weights in zip(body.data.vertices, clean):
		if abs(vertex.co.x) < 0.03:
			continue
		wrong = "Right" if vertex.co.x < 0 else "Left"
		leak = sum(weight for name, weight in weights if name.startswith(wrong))
		require(leak < 0.05, f"Cross-body skin influence at vertex {vertex.index} {tuple(vertex.co)} {weights}")
	body.vertex_groups.clear()
	groups = {name: body.vertex_groups.new(name=name) for name in sorted(deform_names)}
	for index, weights in enumerate(clean):
		for name, weight in weights:
			groups[name].add([index], weight, "REPLACE")
	print(f"PM02 WEIGHTS OK: {len(clean)} vertices, top 4 normalized, {fallback} fallback, "
		f"{stripped} cross-side stripped, repaired {repaired}")
	return {"vertices": len(clean), "max_influences": 4, "normalized": True, "smoothed": smoothed,
		"cross_side_stripped_vertices": stripped,
		"heat_fallback_vertices": fallback, "repaired_bones": repaired,
		"method": "Blender bone heat, smoothed, top four normalized; unweighted vertices take the two "
			"nearest bone segments"}


def check_sockets(rig, data):
	bones = rig.data.bones
	for name in SOCKETS | HELPERS:
		require(name in bones, f"Missing socket or helper bone {name}")
	forearm = bones["LeftLowerArm"]
	tablet = bones["tablet_mount"]
	axis = (forearm.tail_local - forearm.head_local).normalized()
	axial = (forearm.tail_local - tablet.head_local).dot(axis)
	require(abs(axial - TABLET_FROM_WRIST) < 0.001, f"tablet_mount is {axial:.4f} m from the wrist, want 0.06")
	palm = bones["LeftHand"].matrix_local.to_3x3().col[2]
	offset = tablet.head_local - (forearm.tail_local - axis * axial)
	require(offset.dot(palm) < -0.01, "tablet_mount must sit on the back (dorsal side) of the forearm")
	camera = bones["camera_socket"].head_local
	eyes = (bones["LeftEye"].head_local + bones["RightEye"].head_local) / 2
	require((camera - eyes).length < 0.005, "camera_socket must sit between the eyes")
	print(f"PM02 SOCKETS OK: {sorted(SOCKETS)}; tablet_mount {axial:.3f} m from the wrist, dorsal "
		f"{-offset.dot(palm):.3f} m; helpers {sorted(HELPERS)}")
	return {"tablet_from_wrist_m": round(axial, 4), "tablet_dorsal_offset_m": round(-offset.dot(palm), 4)}


def add_ik(bpy, rig):
	"""IK on each lower arm (chain 2) with pole, and hand rotation from the target. Influence 0 at rest."""
	import math as m
	report = {}
	for tag, label in (("l", "Left"), ("r", "Right")):
		lower = rig.pose.bones[label + "LowerArm"]
		ik = lower.constraints.new("IK")
		ik.name = "IK_hand"
		ik.target = rig
		ik.subtarget = "hand_ik_target_" + tag
		ik.pole_target = rig
		ik.pole_subtarget = "elbow_pole_" + tag
		ik.chain_count = 2
		ik.use_tail = True
		ik.influence = 1.0
		hand = rig.pose.bones[label + "Hand"]
		rot = hand.constraints.new("COPY_ROTATION")
		rot.name = "IK_hand_rotation"
		rot.target = rig
		rot.subtarget = "hand_ik_target_" + tag
		rot.influence = 1.0
		# Pick the pole angle that keeps the rest pose with the target at rest.
		best = None
		for degrees in range(-180, 180, 5):
			ik.pole_angle = m.radians(degrees)
			bpy.context.view_layer.update()
			error = 0.0
			for name in (label + "UpperArm", label + "LowerArm"):
				pose = rig.pose.bones[name].matrix
				rest = rig.data.bones[name].matrix_local
				error += pose.to_quaternion().rotation_difference(rest.to_quaternion()).angle
			if best is None or error < best[0]:
				best = (error, degrees)
		ik.pole_angle = m.radians(best[1])
		bpy.context.view_layer.update()
		require(best[0] < m.radians(2.0), f"{label} IK cannot hold the rest pose (error {m.degrees(best[0]):.2f} deg)")
		report[label + "LowerArm"] = {"pole_angle_degrees": best[1], "rest_error_degrees": round(m.degrees(best[0]), 3)}
		ik.influence = 0.0
		rot.influence = 0.0
	bpy.context.view_layer.update()
	print("PM02 IK OK:", report)
	return report


def frame_of(rig, name):
	"""Armature-space axes of a pose bone: (head, y axis, z axis)."""
	matrix = rig.pose.bones[name].matrix
	return matrix.to_translation(), matrix.to_3x3().col[1].normalized(), matrix.to_3x3().col[2].normalized()


def measure_mesh(bpy, body, rest, edges, lengths, label):
	evaluated = body.evaluated_get(bpy.context.evaluated_depsgraph_get())
	mesh = evaluated.to_mesh()
	try:
		require(len(mesh.vertices) == len(rest), "Skinning changed vertex count")
		positions = [vertex.co.copy() for vertex in mesh.vertices]
		require(all(math.isfinite(axis) for point in positions for axis in point), f"{label}: non-finite vertex")
		low, high, bad = 10.0, 0.0, 0
		for (a, b), length in zip(edges, lengths):
			if length < 0.001:
				continue
			ratio = (positions[b] - positions[a]).length / length
			low, high = min(low, ratio), max(high, ratio)
			bad += not (0.2 < ratio < 2.2)
		require(low > 0.08 and high < 3.0 and bad <= len(edges) // 500,
			f"{label}: joint deformation failed, edge ratio {low:.3f} to {high:.3f}, {bad} outliers")
		rest_error = max((a - b).length for a, b in zip(rest, positions))
		return {"min_edge_ratio": round(low, 3), "max_edge_ratio": round(high, 3), "outlier_edges": bad,
			"max_move_m": round(rest_error, 3)}
	finally:
		evaluated.to_mesh_clear()


def reset_pose(bpy, rig):
	for bone in rig.pose.bones:
		bone.matrix_basis.identity()
		for constraint in bone.constraints:
			constraint.influence = 0.0
	bpy.context.view_layer.update()


def deformation_check(bpy, body, rig):
	from mathutils import Quaternion
	rest = [vertex.co.copy() for vertex in body.data.vertices]
	edges = [(edge.vertices[0], edge.vertices[1]) for edge in body.data.edges]
	lengths = [(rest[b] - rest[a]).length for a, b in edges]
	angles = {"LeftUpperArm": 25, "RightUpperArm": -25,
		"LeftLowerArm": -70, "RightLowerArm": -70,
		"LeftUpperLeg": -35, "RightUpperLeg": -20,
		"LeftLowerLeg": 70, "RightLowerLeg": 45, "Spine": 8, "Neck": 10}
	worst = {"min_edge_ratio": 1.0, "max_edge_ratio": 1.0, "outlier_edges": 0}
	try:
		for step in range(9):
			factor = math.sin(math.pi * step / 8)
			for name, degrees in angles.items():
				bone = rig.pose.bones[name]
				bone.rotation_mode = "QUATERNION"
				axis = (0, 0, 1) if "UpperArm" in name else (1, 0, 0)
				bone.rotation_quaternion = Quaternion(axis, math.radians(degrees) * factor)
			bpy.context.view_layer.update()
			stats = measure_mesh(bpy, body, rest, edges, lengths, f"joint sweep step {step}")
			if step in (0, 8):
				require(stats["max_move_m"] < 0.0001, "Skin bind changes the rest mesh")
			worst["min_edge_ratio"] = min(worst["min_edge_ratio"], stats["min_edge_ratio"])
			worst["max_edge_ratio"] = max(worst["max_edge_ratio"], stats["max_edge_ratio"])
			worst["outlier_edges"] = max(worst["outlier_edges"], stats["outlier_edges"])
	finally:
		reset_pose(bpy, rig)
	print("PM02 SKIN POSE OK: shoulders, elbows, hips, knees, neck, 9 samples", worst)
	return dict(worst, samples=9, rest_error_limit_m=0.0001)


def pose_matrix_like(rest_matrix, from_axes, to_axes, position):
	"""Rotate rest_matrix so the two rest axes in from_axes land on to_axes, then move it."""
	from mathutils import Matrix
	def basis(a, b):
		a = a.normalized()
		b = (b - a * b.dot(a)).normalized()
		return Matrix((a, b, a.cross(b))).transposed()
	turn = basis(*to_axes) @ basis(*from_axes).inverted()
	matrix = (turn @ rest_matrix.to_3x3()).to_4x4()
	matrix.translation = position
	return matrix


def wall_run_pose(bpy, rig, tag):
	"""Pin one hand flat on a wall plane beside the body with the IK target."""
	from mathutils import Vector
	label = "Left" if tag == "l" else "Right"
	side = -1.0 if tag == "l" else 1.0
	target = rig.pose.bones["hand_ik_target_" + tag]
	rest = rig.data.bones["hand_ik_target_" + tag].matrix_local
	shoulder = rig.data.bones[label + "UpperArm"].head_local
	wall_x = side * 0.50
	wall_normal = Vector((side, 0.0, 0.0))  # palm presses outward into the wall
	palm_depth = 0.025
	wrist = Vector((wall_x - side * palm_depth, shoulder.y + 0.16, shoulder.z + 0.04))
	fingers = Vector((0.0, 0.45, 0.89))
	# Rest hand frame: bone +Y toward the fingers, bone +Z the palm normal.
	from_axes = (rest.to_3x3().col[1], rest.to_3x3().col[2])
	target.matrix = pose_matrix_like(rest, from_axes, (fingers, wall_normal), wrist)
	for name in (label + "LowerArm", label + "Hand"):
		for constraint in rig.pose.bones[name].constraints:
			if constraint.name.startswith("IK_hand"):
				constraint.influence = 1.0
	bpy.context.view_layer.update()
	head, along, palm = frame_of(rig, label + "Hand")
	reach_error = (head - wrist).length
	palm_dot = palm.dot(wall_normal)
	palm_point = head + along * 0.07 + palm * palm_depth
	require(reach_error < 0.01, f"wallrun_{tag}: hand misses the IK target by {reach_error:.3f} m")
	require(palm_dot > 0.95, f"wallrun_{tag}: palm is not flat on the wall (dot {palm_dot:.3f})")
	return {"wall_plane_x": wall_x, "wrist_target": [round(x, 3) for x in wrist],
		"hand_error_m": round(reach_error, 4), "palm_dot_wall_normal": round(palm_dot, 4),
		"palm_centre_from_wall_m": round(abs(palm_point.x - wall_x), 4)}


def tablet_raise_pose(bpy, rig):
	"""FK: left forearm swings up in front of the chest and rolls so the tablet faces the eyes."""
	from mathutils import Vector, Quaternion
	bones = rig.data.bones
	camera = bones["camera_socket"].head_local
	shoulder = bones["LeftUpperArm"].head_local
	upper_len = bones["LeftUpperArm"].length
	fore_len = bones["LeftLowerArm"].length
	wrist = Vector((0.05, 0.36, 1.56))
	reach = (wrist - shoulder).length
	require(reach < upper_len + fore_len - 0.01, "Tablet raise wrist is out of reach")
	# Elbow on the circle of the two bone solution, pushed down and out.
	axis = (wrist - shoulder).normalized()
	a = (upper_len ** 2 - fore_len ** 2 + reach ** 2) / (2 * reach)
	radius = math.sqrt(max(upper_len ** 2 - a ** 2, 0.0))
	hint = Vector((-0.6, 0.1, -1.0))
	hint = (hint - axis * hint.dot(axis)).normalized()
	elbow = shoulder + axis * a + hint * radius

	def aim(name, head, tail, roll_to=None):
		pose = rig.pose.bones[name]
		rest = bones[name].matrix_local
		old = rest.to_3x3().col[1]
		new = (tail - head).normalized()
		turn = old.rotation_difference(new)
		matrix = (turn.to_matrix() @ rest.to_3x3())
		if roll_to is not None:
			local, want = roll_to
			now = matrix @ local
			now = (now - new * now.dot(new)).normalized()
			want = (want - new * want.dot(new)).normalized()
			angle = math.atan2(now.cross(want).dot(new), now.dot(want))
			matrix = Quaternion(new, angle).to_matrix() @ matrix
		matrix = matrix.to_4x4()
		matrix.translation = head
		pose.matrix = matrix
		bpy.context.view_layer.update()

	aim("LeftUpperArm", shoulder, elbow)
	forearm_rest = bones["LeftLowerArm"].matrix_local.to_3x3()
	tablet_rest = bones["tablet_mount"].matrix_local.to_3x3().col[1]
	local_normal = forearm_rest.inverted() @ tablet_rest
	mount_guess = elbow + (wrist - elbow).normalized() * (fore_len - TABLET_FROM_WRIST)
	aim("LeftLowerArm", elbow, wrist, (local_normal, camera - mount_guess))
	head, normal, up = frame_of(rig, "tablet_mount")
	to_camera = camera - head
	distance = to_camera.length
	facing = normal.dot(to_camera.normalized())
	view_angle = math.degrees(Vector((0, 1, 0)).angle(-to_camera))
	require(0.18 < distance < 0.6, f"tablet_raise: tablet is {distance:.3f} m from the camera")
	require(facing > 0.8, f"tablet_raise: screen does not face the camera (dot {facing:.3f})")
	require(view_angle < 40.0, f"tablet_raise: tablet is {view_angle:.1f} deg off the view axis")
	elbow_bend = math.degrees(rig.pose.bones["LeftUpperArm"].matrix.to_3x3().col[1].angle(
		rig.pose.bones["LeftLowerArm"].matrix.to_3x3().col[1]))
	return {"wrist": [round(x, 3) for x in wrist], "tablet_mount": [round(x, 3) for x in head],
		"camera_distance_m": round(distance, 3), "screen_facing_dot": round(facing, 3),
		"angle_below_view_axis_degrees": round(view_angle, 1), "elbow_bend_degrees": round(elbow_bend, 1)}


def store_action(bpy, rig, name, bones, constraint_bones=()):
	action = bpy.data.actions.new(name)
	action.use_fake_user = True
	rig.animation_data_create()
	rig.animation_data.action = action
	for bone_name in bones:
		pose = rig.pose.bones[bone_name]
		basis = pose.matrix_basis.copy()
		pose.rotation_mode = "QUATERNION"
		pose.matrix_basis = basis
		pose.keyframe_insert("location", frame=1, group=bone_name)
		pose.keyframe_insert("rotation_quaternion", frame=1, group=bone_name)
	for bone_name in constraint_bones:
		for constraint in rig.pose.bones[bone_name].constraints:
			constraint.keyframe_insert("influence", frame=1)
	rig.animation_data.action = None
	return action.name


def pose_tests(bpy, body, rig):
	rest = [vertex.co.copy() for vertex in body.data.vertices]
	edges = [(edge.vertices[0], edge.vertices[1]) for edge in body.data.edges]
	lengths = [(rest[b] - rest[a]).length for a, b in edges]
	results, actions = {}, []
	for tag, label in (("r", "Right"), ("l", "Left")):
		try:
			result = wall_run_pose(bpy, rig, tag)
			result["skin"] = measure_mesh(bpy, body, rest, edges, lengths, "wallrun_" + tag)
			actions.append(store_action(bpy, rig, "wallrun_hand_" + tag, ["hand_ik_target_" + tag],
				[label + "LowerArm", label + "Hand"]))
			results["wallrun_hand_" + tag] = result
			print(f"PM02 WALLRUN {tag.upper()} OK:", result)
		finally:
			reset_pose(bpy, rig)
	try:
		result = tablet_raise_pose(bpy, rig)
		result["skin"] = measure_mesh(bpy, body, rest, edges, lengths, "tablet_raise")
		actions.append(store_action(bpy, rig, "tablet_raise", ["LeftUpperArm", "LeftLowerArm"]))
		results["tablet_raise"] = result
		print("PM02 TABLET RAISE OK:", result)
	finally:
		reset_pose(bpy, rig)
	return results, actions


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
	expected = set(data["bone_map"].values()) | SOCKETS | HELPERS
	require(expected == joints, f"Export omitted or renamed bones: {sorted(expected ^ joints)}")
	count = 0
	for mesh in gltf["meshes"]:
		for primitive in mesh["primitives"]:
			require(primitive.get("mode", 4) == 4, "Non-triangle primitive")
			attributes = primitive["attributes"]
			require({"JOINTS_0", "WEIGHTS_0", "TEXCOORD_0"} <= attributes.keys(),
				"Exported mesh lacks skin weights or UVs")
			count += gltf["accessors"][primitive["indices"]]["count"] // 3
	require(count == expected_tris, f"Rig export changed the triangle count: {count} != {expected_tris}")
	return count, len(joints)


def build(args, data, out):
	source = external_path(args.source)
	require(source.is_file(), f"pm01 source is missing: {source}")
	receipt_path = source.with_suffix(".json")
	require(receipt_path.is_file(), "pm01 provenance manifest is missing")
	receipt = json.loads(receipt_path.read_text(encoding="utf-8"))
	require(receipt.get("license") == "CC0-1.0", "Expected the CC0 pm01 source")
	import bpy
	sys.path.insert(0, str(Path(__file__).resolve().parent))
	import kinetic_lib as kl
	body = load_body(bpy, source)
	rig = build_armature(bpy, data)
	weights = bind_body(bpy, body, rig)
	sockets = check_sockets(rig, data)
	deformation = deformation_check(bpy, body, rig)
	ik = add_ik(bpy, rig)
	poses, actions = pose_tests(bpy, body, rig)
	textures = {}
	for material in body.data.materials:
		require(material and material.use_nodes, "Body material must use nodes")
		for node in material.node_tree.nodes:
			if node.type == "TEX_IMAGE" and node.image:
				image = node.image
				if not image.has_data:
					image.pixels[0]  # appended packed images load lazily
				require(image.has_data and min(image.size) > 0, f"Missing texture: {image.name}")
				image.pack()
				textures[image.name] = list(image.size)
	require(textures, "No packed source textures found")
	out.mkdir(parents=True, exist_ok=True)
	blend = out / "player_rigged.blend"
	glb = out / "player_rigged.glb"
	reset_pose(bpy, rig)
	select(bpy, [body, rig], rig)
	bpy.context.preferences.filepaths.save_version = 0
	bpy.ops.wm.save_as_mainfile(filepath=str(blend), check_existing=False)
	bpy.ops.export_scene.gltf(filepath=str(glb), export_format="GLB", use_selection=True,
		export_yup=True, export_apply=False, export_texcoords=True, export_normals=True,
		export_materials="EXPORT", export_image_format="AUTO", export_animations=False,
		export_skins=True, export_def_bones=False, export_all_influences=False,
		export_cameras=False, export_lights=False, export_extras=True)
	body.data.calc_loop_triangles()
	tris, joint_count = inspect_glb(glb, data, len(body.data.loop_triangles))
	print(f"PM02 GLB OK: {tris} tris, {joint_count} joints")
	manifest = {"name": "player_rigged", "kind": "character", "profile": data["profile"],
		"humanoid_bone_count": 56, "socket_bone_count": len(SOCKETS), "helper_bone_count": len(HELPERS),
		"total_bone_count": joint_count, "bone_map": data["bone_map"], "sockets": data["sockets"],
		"helpers": data["helpers"], "rest_pose": "A",
		"tris_per_lod": {"LOD0": tris}, "tris": tris,
		"materials": [material.name for material in body.data.materials],
		"texture_sizes": textures, "source": receipt.get("source"),
		"source_blend_sha256": hashlib.sha256(source.read_bytes()).hexdigest(),
		"license": receipt["license"], "date": datetime.now(timezone.utc).date().isoformat(),
		"weights": weights, "socket_checks": sockets, "deformation_test": deformation,
		"ik": ik, "pose_tests": poses, "blend_actions": actions,
		"glb": str(glb), "blend": str(blend),
		"godot_import": "not_run", "preview": "not_rendered"}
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
		preview = kl.render_preview([body], "player_rigged_preview", "", str(out),
			manifest, "pm02", size=1024)
		# Second still: right hand pinned to a wall plane plus the left wrist tablet raise.
		wall_run_pose(bpy, rig, "r")
		tablet_raise_pose(bpy, rig)
		pose_preview = kl.render_preview([body], "player_rigged_pose_preview", "", str(out),
			manifest, "pm02", size=1024)
	finally:
		reset_pose(bpy, rig)
		rig.rotation_euler.z = 0.0
		kl._git_info = old_git_info
		bpy.context.view_layer.update()
	require(Path(preview["image"]).is_file(), "Required A-pose preview is missing")
	manifest["preview"] = preview["image"]
	manifest["pose_preview"] = pose_preview["image"]
	manifest_path.write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")
	lines = godot_check(args.godot, args.bone_map, glb, out / "player_rigged_godot.log")
	manifest["godot_import"] = {"status": "passed", "godot": "4.8.stable headless", "lines": lines,
		"log": str(out / "player_rigged_godot.log")}
	manifest["suggested_commit_message"] = (
		f"pm02: rig {joint_count} bones (56 humanoid, 4 sockets, 4 IK helpers); preview {preview['image']}")
	manifest_path.write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")
	print(f"PM02 EXPORTED: 56 humanoid bones, 4 sockets, 4 helpers, {joint_count} total")
	print("PREVIEW", preview["image"])
	print("POSE PREVIEW", pose_preview["image"])


def main():
	parser = argparse.ArgumentParser(description=__doc__)
	parser.add_argument("--source", type=Path, default=OUTPUT / "base_body.blend")
	parser.add_argument("--out", type=Path, default=OUTPUT)
	parser.add_argument("--bone-map", type=Path, default=MAP_PATH)
	parser.add_argument("--godot", type=Path, default=GODOT)
	parser.add_argument("--res", type=int, choices=(1024,), default=1024)
	parser.add_argument("--cpu", action="store_true")
	parser.add_argument("--fit", action="store_true")
	parser.add_argument("--check-map", action="store_true")
	parser.add_argument("--validate-only", action="store_true")
	argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
	args = parser.parse_args(argv)
	args.bone_map = args.bone_map.resolve()
	if args.fit:
		run_fit(args)
		return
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
