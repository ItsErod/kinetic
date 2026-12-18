"""pm01: build a CC0 male body through the background Blender wrapper.

Read models/SOURCES.md for source inspection and invocation. Source selection,
forward axis and source arm angle are explicit because bundle names and poses
can change. This script never substitutes a procedural figure for a human mesh.
"""

import argparse
from datetime import datetime, timezone
import hashlib
from html.parser import HTMLParser
import json
import math
from pathlib import Path
import shutil
import struct
import sys
from urllib.parse import urljoin, urlparse
from urllib.request import Request, urlopen
import zipfile


ASSETS = Path(r"C:\Users\ethan\kinetic-refs\assets")
SOURCE_ROOT = ASSETS / "source"
SOURCE_DIR = SOURCE_ROOT / "human_base_meshes"
OUTPUT_DIR = ASSETS / "models" / "player"
SOURCE_PAGE = "https://www.blender.org/download/demo-files/"
MAKEHUMAN_PAGE = "https://static.makehumancommunity.org/about/license.html"
LICENSE_URL = "https://creativecommons.org/publicdomain/zero/1.0/"
HEIGHT = 1.80
TEXTURE_SIZE = 2048
PREVIEW_SIZE = 1024
MIN_TRIS = 6000
MAX_TRIS = 9000
TARGET_TRIS = 7800
MAX_DOWNLOAD = 2 * 1024 * 1024 * 1024


def require(condition, message):
	if not condition:
		raise RuntimeError(message)


def external_path(value, root):
	path = Path(value).expanduser().resolve()
	require(path.is_relative_to(root.resolve()), f"Path must be under {root}: {path}")
	return path


def sha256(path):
	with path.open("rb") as stream:
		return hashlib.file_digest(stream, "sha256").hexdigest()


class BundleLinks(HTMLParser):
	def __init__(self):
		super().__init__()
		self.links = set()

	def handle_starttag(self, tag, attrs):
		if tag != "a":
			return
		url = urljoin(SOURCE_PAGE, dict(attrs).get("href", ""))
		parsed = urlparse(url)
		name = parsed.path.lower()
		if (parsed.scheme == "https" and parsed.hostname == "download.blender.org"
				and "human" in name and "base" in name and name.endswith(".zip")):
			self.links.add(url)


def request(url):
	return urlopen(Request(url, headers={"User-Agent": "KINETIC-pm01/1.0"}), timeout=60)


def acquire_bundle():
	"""Use the official page, keep the archive and provenance outside the repo."""
	SOURCE_DIR.mkdir(parents=True, exist_ok=True)
	archive = SOURCE_DIR / "human_base_meshes_bundle.zip"
	receipt_path = SOURCE_DIR / "bundle_source.json"
	if archive.is_file() and receipt_path.is_file():
		receipt = json.loads(receipt_path.read_text(encoding="utf-8"))
		require(sha256(archive) == receipt["sha256"], "Cached source checksum changed")
	else:
		with request(SOURCE_PAGE) as response:
			page = response.read(4 * 1024 * 1024).decode("utf-8")
		parser = BundleLinks()
		parser.feed(page)
		require(len(parser.links) == 1,
			"The official page must identify one Human Base Meshes bundle; inspect the page before retrying")
		url = next(iter(parser.links))
		partial = archive.with_suffix(".download")
		try:
			with request(url) as response, partial.open("wb") as stream:
				require(urlparse(response.url).hostname == "download.blender.org",
					"Unexpected source download redirect")
				total = 0
				while chunk := response.read(1024 * 1024):
					total += len(chunk)
					require(total <= MAX_DOWNLOAD, "Source bundle exceeds 2 GiB")
					stream.write(chunk)
			require(zipfile.is_zipfile(partial), "Source response is not a ZIP archive")
			partial.replace(archive)
		finally:
			partial.unlink(missing_ok=True)
		receipt = {"url": url, "page": SOURCE_PAGE, "license": "CC0-1.0",
			"license_url": LICENSE_URL, "sha256": sha256(archive),
			"downloaded_at": datetime.now(timezone.utc).isoformat()}
		receipt_path.write_text(json.dumps(receipt, indent=2) + "\n", encoding="utf-8")
	with zipfile.ZipFile(archive) as bundle:
		require(sum(item.file_size for item in bundle.infolist()) <= MAX_DOWNLOAD,
			"Expanded source bundle exceeds 2 GiB")
		for item in bundle.infolist():
			path = external_path(SOURCE_DIR / item.filename, SOURCE_DIR)
			if item.is_dir():
				continue
			# Only the authoring sources and their license/readme files are needed.
			if path.suffix.lower() not in (".blend", ".txt", ".md", ".pdf"):
				continue
			path.parent.mkdir(parents=True, exist_ok=True)
			with bundle.open(item) as source, path.open("wb") as destination:
				shutil.copyfileobj(source, destination)
	return receipt


def arguments():
	parser = argparse.ArgumentParser(description=__doc__)
	parser.add_argument("--download-only", action="store_true")
	parser.add_argument("--list-source", action="store_true")
	parser.add_argument("--source-blend", type=Path)
	parser.add_argument("--makehuman-blend", type=Path,
		help="Local CC0 MakeHuman export to use only if the Blender bundle is unavailable")
	parser.add_argument("--body-object", help="Exact realistic male mesh object name from --list-source")
	parser.add_argument("--source-forward", choices=("+Y", "-Y", "+X", "-X"))
	parser.add_argument("--source-arm-down", type=float,
		help="Measured source angle below horizontal: 0 for T pose, 45 for A pose")
	parser.add_argument("--shoulder-x", type=float, default=0.18,
		help="Shoulder pivot from centre, metres after height normalization")
	parser.add_argument("--shoulder-height", type=float, default=1.47)
	parser.add_argument("--out", type=Path, default=OUTPUT_DIR)
	parser.add_argument("--res", type=int, choices=(1024,), default=1024,
		help="Preview size; body maps always use 2048")
	parser.add_argument("--cpu", action="store_true")
	argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
	return parser.parse_args(argv)


def source_file(args):
	if args.source_blend:
		path = external_path(args.source_blend, SOURCE_DIR)
		receipt_path = SOURCE_DIR / "bundle_source.json"
		require(receipt_path.is_file(), "Download the official bundle first to record its provenance")
		receipt = json.loads(receipt_path.read_text(encoding="utf-8"))
		archive = SOURCE_DIR / "human_base_meshes_bundle.zip"
		require(archive.is_file() and sha256(archive) == receipt["sha256"], "Source archive checksum mismatch")
		with zipfile.ZipFile(archive) as bundle:
			member = path.relative_to(SOURCE_DIR.resolve()).as_posix()
			with bundle.open(member) as stream:
				expected = hashlib.file_digest(stream, "sha256").hexdigest()
		require(path.is_file() and sha256(path) == expected, "Selected file differs from the CC0 bundle")
	else:
		try:
			receipt = acquire_bundle()
		except (OSError, RuntimeError, ValueError, zipfile.BadZipFile) as error:
			if args.makehuman_blend is None:
				raise RuntimeError("Bundle unavailable. Supply a local CC0 MakeHuman export with --makehuman-blend") from error
			path = external_path(args.makehuman_blend, SOURCE_ROOT)
			require(path.is_file() and path.suffix.lower() == ".blend", "MakeHuman fallback must be a .blend export")
			return path, {"page": MAKEHUMAN_PAGE, "license": "CC0-1.0",
				"license_url": LICENSE_URL, "kind": "MakeHuman export", "sha256": sha256(path)}
		files = sorted(SOURCE_DIR.rglob("*.blend"))
		if args.download_only:
			print(json.dumps({"source": receipt, "blend_files": [str(path) for path in files]}, indent=2))
			return None, receipt
		if len(files) != 1:
			for path in files:
				print("SOURCE_BLEND", path)
			raise RuntimeError("Select the realistic body library with --source-blend")
		path = files[0]
	return path, receipt


def select(bpy, objects, active=None):
	bpy.ops.object.select_all(action="DESELECT")
	for obj in objects:
		obj.hide_set(False)
		obj.select_set(True)
	bpy.context.view_layer.objects.active = active or objects[0]


def append_body(bpy, source, name):
	with bpy.data.libraries.load(str(source), link=False) as (available, loaded):
		require(name in available.objects, f"Object {name!r} is absent; use --list-source")
		loaded.objects = [name]
	body = loaded.objects[0]
	require(body is not None and body.type == "MESH", "Select one complete realistic male body mesh")
	bpy.context.scene.collection.objects.link(body)
	world = body.matrix_world.copy()
	body.parent = None
	body.animation_data_clear()
	body.constraints.clear()
	body.matrix_world = world
	body.hide_viewport = False
	body.hide_render = False
	select(bpy, [body])
	# Work on the base topology, never a viewport subdivision or posed armature.
	for modifier in list(body.modifiers):
		if modifier.type in ("SUBSURF", "MULTIRES", "ARMATURE"):
			body.modifiers.remove(modifier)
		else:
			bpy.ops.object.modifier_apply(modifier=modifier.name)
	if body.data.shape_keys:
		bpy.ops.object.shape_key_remove(all=True, apply_mix=True)
	bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
	body.vertex_groups.clear()
	body.name = "base_body"
	body.data.name = "base_body_mesh"
	return body


def smoothstep(value):
	value = min(1.0, max(0.0, value))
	return value * value * (3.0 - 2.0 * value)


def bounds(body):
	points = [vertex.co for vertex in body.data.vertices]
	return ([min(point[i] for point in points) for i in range(3)],
		[max(point[i] for point in points) for i in range(3)])


def shape_body(body, args):
	from mathutils import Matrix, Vector
	rotation = {"+Y": 0, "-Y": 180, "+X": 90, "-X": -90}[args.source_forward]
	body.data.transform(Matrix.Rotation(math.radians(rotation), 4, "Z"))
	low, high = bounds(body)
	require(high[2] > low[2], "Source has no vertical extent")
	scale = HEIGHT / (high[2] - low[2])
	centre_x = (low[0] + high[0]) / 2
	# The origin is between the foot soles, not the centre of the torso.
	foot_points = [v.co for v in body.data.vertices if v.co.z < low[2] + 0.04 / scale]
	centre_y = (min(v.y for v in foot_points) + max(v.y for v in foot_points)) / 2
	for vertex in body.data.vertices:
		vertex.co = (vertex.co - Vector((centre_x, centre_y, low[2]))) * scale
	# Restrained torso shaping, at most 2 percent, preserves source anatomy.
	for vertex in body.data.vertices:
		point = vertex.co
		torso = 1.0 - smoothstep((abs(point.x) - 0.13) / 0.10)
		chest = math.exp(-((point.z - 1.36) / 0.13) ** 2)
		waist = math.exp(-((point.z - 1.08) / 0.11) ** 2)
		point.x *= 1.0 + torso * (0.02 * chest - 0.015 * waist)
		point.y *= 1.0 + torso * 0.015 * chest
	# Rotate each whole arm, hand included, rigidly around its shoulder joint.
	# Membership comes from the angle around the joint in the frontal plane:
	# the torso and legs hang straight below it, the arm leans outward. Weight
	# ramps in near the joint so the deltoid and armpit stretch like skin.
	fits = {}
	for side, label in ((1.0, "right"), (-1.0, "left")):
		fits[label] = fit_arm(body, side, args)
	angle_fit = [fits[label]["down_degrees"] for label in fits]
	require(all(abs(value - args.source_arm_down) < 8.0 for value in angle_fit),
		f"Measured source arm angles {angle_fit} disagree with --source-arm-down {args.source_arm_down}")
	moved_low = 0.0
	for vertex in body.data.vertices:
		point = vertex.co.copy()
		side = 1.0 if point.x >= 0.0 else -1.0
		fit = fits["right" if side > 0 else "left"]
		pivot = Vector((side * fit["pivot_x"], 0.0, args.shoulder_height))
		weight = arm_weight(point, side, pivot)
		if weight <= 0.0:
			continue
		# Rotate by the measured angle of this side so both arms end at 45.
		angle = math.radians(45.0 - fit["down_degrees"])
		rotated = pivot + Matrix.Rotation(side * angle, 3, "Y") @ (point - pivot)
		vertex.co = point.lerp(rotated, weight)
		if point.z < 0.75:
			moved_low = max(moved_low, (vertex.co - point).length)
	require(moved_low < 0.001, f"Arm pose moved leg or foot vertices by {moved_low:.4f} m")
	body.data.update()
	low, high = bounds(body)
	require(abs(low[2]) < 0.001 and abs(high[2] - HEIGHT) < 0.001,
		"Pose changed height or ground contact; inspect source and shoulder settings")
	require(0.85 < high[0] - low[0] < 1.65, "Unexpected A-pose width; inspect source orientation and pose")
	# Confirm the head occupies a human-sized envelope after normalization.
	head = [v.co for v in body.data.vertices if v.co.z > 1.58]
	head_width = max(v.x for v in head) - min(v.x for v in head)
	require(0.12 < head_width < 0.28, "Source does not have realistic adult head proportions")
	posed = {label: fit_arm(body, side, args) for side, label in ((1.0, "right"), (-1.0, "left"))}
	for label, fit in posed.items():
		require(abs(fit["down_degrees"] - 45.0) < 4.0,
			f"{label} arm ended at {fit['down_degrees']:.1f} degrees, expected 45")
	require(abs(posed["right"]["down_degrees"] - posed["left"]["down_degrees"]) < 2.0
		and abs(posed["right"]["elbow_bend_degrees"] - posed["left"]["elbow_bend_degrees"]) < 4.0,
		f"Arms are not symmetric: {posed}")
	forward = forward_sign(body)
	require(forward > 0, "Toes do not point to Blender +Y (Godot -Z); check --source-forward")
	return {"height_m": high[2] - low[2], "bounds_blender": [low, high],
		"head_width_m": head_width, "source_arm_down_degrees": args.source_arm_down,
		"source_arm_fit": fits, "posed_arm_fit": posed,
		"target_arm_down_degrees": 45, "shoulder_pivot_m": [args.shoulder_x, args.shoulder_height],
		"visual_pose_review": "required", "forward_blender": "+Y", "forward_godot": "-Z", "up_godot": "+Y"}


def arm_weight(point, side, pivot):
	"""1 on the arm, 0 on torso, legs, neck and head, blended at the joint."""
	dx = side * (point.x - pivot.x)
	dz = point.z - pivot.z
	phi = math.degrees(math.atan2(dx, -dz))
	radius = math.hypot(dx, dz)
	# Straight down is 0 degrees: torso and thigh sides sit at or below about
	# 2.5 degrees, the arm surface from about 5 degrees outward.
	membership = smoothstep((phi - 2.5) / 3.0)
	# Taper the top of the shoulder cap so the trapezius never moves.
	membership *= 1.0 - smoothstep((phi - 100.0) / 50.0)
	# Fingertips sit about 0.72 m from the joint; legs and feet are further
	# away and lie on nearly the same angle, so they must stay out.
	membership *= 1.0 - smoothstep((radius - 0.85) / 0.10)
	return membership * smoothstep((radius - 0.02) / 0.13)


def fit_arm(body, side, args):
	"""Frontal plane line fit of the upper arm and forearm of one side."""
	from mathutils import Vector
	pivot = Vector((side * args.shoulder_x, 0.0, args.shoulder_height))

	def segment(low, high):
		points = []
		for vertex in body.data.vertices:
			point = vertex.co
			dx = side * (point.x - pivot.x)
			dz = point.z - pivot.z
			radius = math.hypot(dx, dz)
			phi = math.degrees(math.atan2(dx, -dz))
			if low <= radius <= high and 6.0 <= phi <= 80.0:
				points.append((dx, dz))
		require(len(points) > 50, "Too few arm vertices to measure the pose")
		mx = sum(p[0] for p in points) / len(points)
		mz = sum(p[1] for p in points) / len(points)
		sxx = sum((p[0] - mx) ** 2 for p in points)
		szz = sum((p[1] - mz) ** 2 for p in points)
		sxz = sum((p[0] - mx) * (p[1] - mz) for p in points)
		theta = 0.5 * math.atan2(2.0 * sxz, sxx - szz)
		ux, uz = math.cos(theta), math.sin(theta)
		if uz > 0.0:
			ux, uz = -ux, -uz
		return (mx, mz), (ux, uz)

	(umx, umz), (uux, uuz) = segment(0.10, 0.28)
	(fmx, fmz), (fux, fuz) = segment(0.34, 0.55)
	(amx, amz), (aux, auz) = segment(0.10, 0.55)
	down = math.degrees(math.atan2(-auz, aux))
	bend = math.degrees(math.acos(max(-1.0, min(1.0, uux * fux + uuz * fuz))))
	# Joint centre: where the fitted arm axis crosses the shoulder height.
	pivot_x = args.shoulder_x
	if abs(auz) > 1e-6:
		pivot_x = args.shoulder_x + amx - amz * aux / auz
	require(0.12 <= pivot_x <= 0.24, f"Fitted shoulder joint x {pivot_x:.3f} m is unrealistic")
	return {"down_degrees": round(down, 2), "elbow_bend_degrees": round(bend, 2),
		"pivot_x": round(pivot_x, 4)}


def forward_sign(body):
	"""+1 when the toes point to Blender +Y, measured against the ankles."""
	feet = [v.co for v in body.data.vertices if v.co.z < 0.04]
	ankles = [v.co for v in body.data.vertices if 0.07 < v.co.z < 0.11 and abs(v.co.x) < 0.2]
	require(feet and ankles, "Cannot find feet to measure the facing direction")
	ankle_y = sum(v.y for v in ankles) / len(ankles)
	front = max(v.y for v in feet) - ankle_y
	back = ankle_y - min(v.y for v in feet)
	return 1 if front > back else -1


def prepare_mesh(bpy, kl, body):
	import bmesh
	select(bpy, [body])
	mesh = bmesh.new()
	mesh.from_mesh(body.data)
	bmesh.ops.remove_doubles(mesh, verts=list(mesh.verts), dist=0.00001)
	bmesh.ops.dissolve_degenerate(mesh, edges=list(mesh.edges), dist=0.000001)
	bmesh.ops.recalc_face_normals(mesh, faces=list(mesh.faces))
	mesh.to_mesh(body.data)
	mesh.free()
	if kl.tri_count(body) < MIN_TRIS:
		modifier = body.modifiers.new("body_surface", "SUBSURF")
		modifier.levels = 1
		bpy.ops.object.modifier_apply(modifier=modifier.name)
	high = body.copy()
	high.data = body.data.copy()
	high.name = "body_bake_source"
	bpy.context.scene.collection.objects.link(high)
	count = kl.tri_count(body)
	if count > TARGET_TRIS:
		modifier = body.modifiers.new("body_budget", "DECIMATE")
		modifier.ratio = TARGET_TRIS / count
		modifier.use_symmetry = True
		modifier.symmetry_axis = "X"
		bpy.ops.object.modifier_apply(modifier=modifier.name)
	count = kl.tri_count(body)
	require(MIN_TRIS <= count <= MAX_TRIS, f"Body budget failed: {count} tris")
	for obj in (body, high):
		for face in obj.data.polygons:
			face.use_smooth = True
	while body.data.uv_layers:
		body.data.uv_layers.remove(body.data.uv_layers[0])
	kl.uv_unwrap(body, "smart", TEXTURE_SIZE, margin_px=16)
	body.data.uv_layers[0].name = "body_uv"
	body.data.calc_loop_triangles()
	uv = body.data.uv_layers[0].data
	for triangle in body.data.loop_triangles:
		points = [uv[index].uv for index in triangle.loops]
		a, b, c = points
		area = abs((b.x - a.x) * (c.y - a.y) - (b.y - a.y) * (c.x - a.x))
		require(area > 1e-12, "Collapsed UV triangle")
		require(all(-1e-6 <= axis <= 1.000001 for point in points for axis in point),
			"Body UV lies outside the single texture tile")
	return high


def texture_body(bpy, kl, body, high, cpu):
	"""One packed 2048 set: neutral albedo, baked normals and packed AO/R/M."""
	import numpy as np
	kl.setup_cycles(samples=32, cpu=cpu, res=TEXTURE_SIZE)
	material = bpy.data.materials.new("body_neutral")
	material.use_nodes = True
	body.data.materials.clear()
	body.data.materials.append(material)
	high.data.materials.clear()
	high.data.materials.append(material.copy())
	for obj in (body, high):
		for face in obj.data.polygons:
			face.material_index = 0
	nodes = material.node_tree.nodes
	links = material.node_tree.links
	shader = nodes.get("Principled BSDF")
	shader.inputs["Roughness"].default_value = 0.8
	images = {}
	for name, color, srgb in (
		("albedo", (0.34, 0.29, 0.25, 1.0), True),
		("normal", (0.5, 0.5, 1.0, 1.0), False),
		("orm", (1.0, 0.8, 0.0, 1.0), False),
	):
		image = bpy.data.images.new("base_body_" + name, TEXTURE_SIZE, TEXTURE_SIZE, alpha=False)
		image.generated_color = color
		image.colorspace_settings.name = "sRGB" if srgb else "Non-Color"
		images[name] = image
		node = nodes.new("ShaderNodeTexImage")
		node.image = image
		node.name = "body_" + name
	select(bpy, [high, body], body)
	nodes.active = nodes["body_normal"]
	bpy.context.scene.render.bake.use_clear = False
	bpy.ops.object.bake(type="NORMAL", normal_space="TANGENT", use_selected_to_active=True,
		cage_extrusion=0.015, max_ray_distance=0.03)
	# Bake AO on the final mesh so the bake source cannot occlude its surface.
	high.hide_render = True
	select(bpy, [body])
	nodes.active = nodes["body_orm"]
	bpy.ops.object.bake(type="AO", use_selected_to_active=False)
	pixels = np.empty(TEXTURE_SIZE * TEXTURE_SIZE * 4, dtype=np.float32)
	images["orm"].pixels.foreach_get(pixels)
	pixels = pixels.reshape(-1, 4)
	pixels[:, 1] = 0.8
	pixels[:, 2] = 0.0
	pixels[:, 3] = 1.0
	images["orm"].pixels.foreach_set(pixels.ravel())
	links.new(nodes["body_albedo"].outputs["Color"], shader.inputs["Base Color"])
	normal = nodes.new("ShaderNodeNormalMap")
	links.new(nodes["body_normal"].outputs["Color"], normal.inputs["Color"])
	links.new(normal.outputs["Normal"], shader.inputs["Normal"])
	separate = nodes.new("ShaderNodeSeparateColor")
	links.new(nodes["body_orm"].outputs["Color"], separate.inputs["Color"])
	links.new(separate.outputs["Green"], shader.inputs["Roughness"])
	links.new(separate.outputs["Blue"], shader.inputs["Metallic"])
	group = bpy.data.node_groups.new("glTF Material Output", "ShaderNodeTree")
	group.interface.new_socket("Occlusion", in_out="INPUT", socket_type="NodeSocketFloat")
	occlusion = nodes.new("ShaderNodeGroup")
	occlusion.node_tree = group
	links.new(separate.outputs["Red"], occlusion.inputs["Occlusion"])
	for image in images.values():
		image.pack()
	bpy.data.objects.remove(high, do_unlink=True)
	return {name: [int(v) for v in image.size] for name, image in images.items()}


def inspect_glb(path, expected_tris):
	"""Check the actual export, not just Blender's pre-export mesh count."""
	with path.open("rb") as stream:
		magic, version, length = struct.unpack("<4sII", stream.read(12))
		require(magic == b"glTF" and version == 2 and length == path.stat().st_size,
			"Invalid GLB header")
		size, kind = struct.unpack("<II", stream.read(8))
		require(kind == 0x4E4F534A, "GLB JSON chunk missing")
		data = json.loads(stream.read(size))
	require(all("uri" not in buffer for buffer in data.get("buffers", [])), "External GLB buffer")
	require(len(data.get("images", [])) == 3, "Expected three embedded body maps")
	require(all("bufferView" in image and "uri" not in image for image in data["images"]),
		"Body textures must be embedded")
	count = 0
	for mesh in data["meshes"]:
		for primitive in mesh["primitives"]:
			require(primitive.get("mode", 4) == 4, "Non-triangle primitive")
			require("TEXCOORD_0" in primitive["attributes"], "Exported body lacks UVs")
			count += data["accessors"][primitive["indices"]]["count"] // 3
	require(count == expected_tris, f"GLB triangle mismatch: {count} != {expected_tris}")
	return count


def build(args, source, receipt):
	import bpy
	sys.path.insert(0, str(Path(__file__).resolve().parent))
	import kinetic_lib as kl
	if args.list_source:
		with bpy.data.libraries.load(str(source), link=False) as (available, _loaded):
			for name in sorted(available.objects):
				print("SOURCE_OBJECT", repr(name))
		return
	require(args.body_object and args.source_forward and args.source_arm_down is not None,
		"Build requires --body-object, --source-forward and --source-arm-down after source inspection")
	require(0 <= args.source_arm_down <= 80, "Source arm angle must be between T pose (0) and 80 degrees down")
	require(0.14 <= args.shoulder_x <= 0.23 and 1.40 <= args.shoulder_height <= 1.53,
		"Shoulder settings are outside the realistic adult range")
	out = external_path(args.out, OUTPUT_DIR)
	out.mkdir(parents=True, exist_ok=True)
	kl.reset()
	body = append_body(bpy, source, args.body_object)
	geometry = shape_body(body, args)
	high = prepare_mesh(bpy, kl, body)
	textures = texture_body(bpy, kl, body, high, args.cpu)
	low, high_bounds = bounds(body)
	# Subdivision/decimation can move the extrema. Normalize the final surface.
	factor = HEIGHT / (high_bounds[2] - low[2])
	for vertex in body.data.vertices:
		vertex.co.z -= low[2]
		vertex.co *= factor
	body.data.update()
	geometry["bounds_blender"] = bounds(body)
	geometry["height_m"] = HEIGHT
	count = kl.tri_count(body)
	body["source_license"] = "CC0-1.0"
	body["target_arm_down_degrees"] = 45.0
	select(bpy, [body])
	blend = out / "base_body.blend"
	glb = out / "base_body.glb"
	bpy.context.preferences.filepaths.save_version = 0
	bpy.ops.wm.save_as_mainfile(filepath=str(blend), check_existing=False)
	bpy.ops.export_scene.gltf(filepath=str(glb), export_format="GLB", use_selection=True,
		export_yup=True, export_apply=True, export_texcoords=True, export_normals=True,
		export_materials="EXPORT", export_image_format="AUTO", export_animations=False,
		export_skins=False, export_cameras=False, export_lights=False, export_extras=True)
	count = inspect_glb(glb, count)
	manifest = {"name": "base_body", "kind": "character", "tris": count,
		"tris_per_lod": {"LOD0": count}, "body_budget": [MIN_TRIS, MAX_TRIS],
		"full_soldier_budget": [8000, 20000], "materials": ["body_neutral"],
		"texture_res": TEXTURE_SIZE, "texture_sizes": textures, "source": receipt,
		"source_blend_sha256": sha256(source), "source_object": args.body_object,
		"license": "CC0-1.0", "date": datetime.now(timezone.utc).date().isoformat(),
		"geometry": geometry, "glb": str(glb), "blend": str(blend),
		"godot_import": "not_run", "lod_note": "Base rest mesh; soldier LODs belong to the gear build"}
	# The library's camera is on -Y. Rotate only for the preview so the front
	# faces that camera. The saved blend and GLB keep Blender +Y forward.
	body.rotation_euler.z = math.pi
	bpy.context.view_layer.update()
	try:
		preview = kl.render_preview([body], "base_body_preview", "", str(out),
			manifest, "pm01", size=PREVIEW_SIZE)
	finally:
		body.rotation_euler.z = 0.0
		bpy.context.view_layer.update()
	manifest["preview"] = preview["image"]
	require(Path(manifest["preview"]).is_file(), "Required preview is missing")
	(out / "base_body.json").write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")
	print("PM01 EXPORTED", count, "tris", glb)
	print("PREVIEW", manifest["preview"])
	print("REVIEW REQUIRED: proportions, shoulder deformation, A pose and headless Godot import")


def main():
	args = arguments()
	source, receipt = source_file(args)
	if not args.download_only:
		build(args, source, receipt)


if __name__ == "__main__":
	try:
		main()
	except Exception as error:
		print("PM01 FAILED:", error, file=sys.stderr)
		raise SystemExit(1) from error
