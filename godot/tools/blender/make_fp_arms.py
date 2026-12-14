"""pm05: first person arms with the LEFT wrist tablet, on the pm02 humanoid rig.

One batched background Blender session cuts, dresses, textures, LODs, exports, previews
and checks (headless Godot import) the arms:
  pm-run.ps1 -Script make_fp_arms.py -A '--bone-map','<checkout>/godot/tools/blender/models/bone_map_humanoid.json'
or through C:/Users/ethan/kinetic-refs/pipeline/blender/run-blender.ps1 -Script <dir>/make_fp_arms.py.
kinetic_lib.py and make_player_rig.py must sit beside this file (Blender ignores PYTHONPATH).

Input:  player_rigged.blend (pm02: 64 bones = 56 SkeletonProfileHumanoid + camera_socket, weapon_r,
        weapon_l, tablet_mount + hand_ik_target_l/r, elbow_pole_l/r) in assets/models/player.
        Optional pm04 tablet: assets/models/tablet/tablet.glb (needs a tablet_screen material and a
        ScreenAnchor node); when it is missing a rugged placeholder tablet is built here.
Output: assets/models/player/fp_arms.glb (one skeleton, meshes fp_arms_LOD0/1/2, empty ScreenAnchor
        on bone tablet_mount), fp_arms.blend, fp_arms.json, fp_arms_preview.png (first person camera,
        left tablet raised), fp_arms_wallrun_preview.png, fp_arms_rest_preview.png.

Art direction (Dec 14 2026): no neon; matte, worn, desaturated technical fabric, gloves and polymer
plates. The only colour accents are thin team bands (material team_emissive, vertex colour COLOR_0
red channel = 1) on the upper arms and forearm sleeves; the screen material tablet_screen stays neutral.
Rig support for the animation pass: hand_ik_target_l/r with IK (chain 2) on the lower arms and the
pm02 test actions wallrun_hand_l/r and tablet_raise stay in fp_arms.blend; the left tablet raise and a
right hand pinned to a wall are posed, skin checked and rendered here.
No git commands are run. No source asset or binary is written inside the repo.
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

HERE = Path(__file__).resolve().parent
if str(HERE) not in sys.path:
	sys.path.insert(0, str(HERE))
import make_player_rig as pm02  # noqa: E402  (pure python at import time)

ASSET_ROOT = pm02.ASSET_ROOT
OUTPUT = ASSET_ROOT / "player"
TABLET_GLB = ASSET_ROOT / "tablet" / "tablet.glb"
GODOT = pm02.GODOT
TEX = 2048
SIDES = (("Left", "l"), ("Right", "r"))

# Fractions along the bones (0 = head, 1 = tail).
GLOVE_FROM = 0.92          # glove cuff line on the forearm
BAND_UPPER = (0.14, 0.175) # team band near the shoulder
BAND_FORE = (0.30, 0.325)  # thin team band on the forearm sleeve
SHOULDER_CUT = 0.0         # metres medial of the shoulder joint, along the upper arm axis
ARMPIT_CUT = 0.06          # metres from the upper arm axis toward the torso
SKIN_TRIS = 5800           # arm skin (sleeves + gloves) before the cuff and band loops; gear adds about 3k

# Shell thickness pushed out of the skin (metres).
FATTEN = {"sleeve": 0.008, "glove": 0.0025, "band": 0.0095}

# Placeholder tablet (pm04 fallback): landscape 1280 x 800 screen, long side along the forearm.
TABLET = {"length": 0.115, "width": 0.075, "thick": 0.016, "screen": (0.096, 0.060)}

# Atlas rectangles (u0, v0, u1, v1) for the 2048 gear atlas.
ATLAS = {
	"fp_sleeve_fabric": (0.0, 0.5, 0.5, 1.0),
	"fp_glove": (0.5, 0.5, 1.0, 1.0),
	"fp_gear_polymer": (0.0, 0.0, 0.5, 0.5),
	"fp_gear_rubber": (0.5, 0.25, 1.0, 0.5),
	"fp_gear_metal": (0.5, 0.0, 0.75, 0.125),
}
FLAT = ("team_emissive", "tablet_screen")


def require(condition, message):
	if not condition:
		raise RuntimeError(message)


def log(*parts):
	print("PM05", *parts, flush=True)


# ---------------------------------------------------------------------------------------------
# Materials and the procedural 2048 atlas (worn, matte, desaturated)
# ---------------------------------------------------------------------------------------------

def value_noise(np, n, cells, rng):
	grid = rng.random((cells + 1, cells + 1))
	x = np.linspace(0.0, cells, n, endpoint=False)
	i = x.astype(np.int32)
	f = x - i
	f = f * f * (3.0 - 2.0 * f)
	a = grid[i][:, i]
	b = grid[i + 1][:, i]
	c = grid[i][:, i + 1]
	d = grid[i + 1][:, i + 1]
	fy = f[:, None]
	fx = f[None, :]
	return a * (1 - fy) * (1 - fx) + b * fy * (1 - fx) + c * (1 - fy) * fx + d * fy * fx


def fbm(np, n, rng, base, octaves):
	total = np.zeros((n, n))
	norm = 0.0
	for octave in range(octaves):
		amp = 0.5 ** octave
		total += value_noise(np, n, base * 2 ** octave, rng) * amp
		norm += amp
	return total / norm


def smoothstep(np, a, b, x):
	t = np.clip((x - a) / (b - a), 0.0, 1.0)
	return t * t * (3 - 2 * t)


def paint_atlas(np, size):
	"""Returns (albedo sRGB, orm linear) float arrays (size, size, 4). Row 0 is the bottom (UV v = 0)."""
	rng = np.random.default_rng(505)
	albedo = np.full((size, size, 4), 0.25)
	albedo[..., 3] = 1.0
	orm = np.zeros((size, size, 4))
	orm[..., 0] = 1.0
	orm[..., 1] = 0.85
	orm[..., 3] = 1.0

	def region(name):
		u0, v0, u1, v1 = ATLAS[name]
		return slice(int(v0 * size), int(v1 * size)), slice(int(u0 * size), int(u1 * size))

	def tint(base, *layers):
		value = np.ones(layers[0].shape + (3,)) * np.array(base)
		return value

	# Technical fabric: charcoal olive grey, fine weave, dust and grime mottling.
	rows, cols = region("fp_sleeve_fabric")
	h, w = rows.stop - rows.start, cols.stop - cols.start
	yy, xx = np.mgrid[0:h, 0:w]
	weave = np.sin(xx * (2 * np.pi / 5.0)) * np.sin(yy * (2 * np.pi / 5.0)) * 0.5 + 0.5
	mottle = fbm(np, max(h, w), rng, 6, 5)[:h, :w]
	dust = smoothstep(np, 0.55, 0.78, fbm(np, max(h, w), rng, 4, 5)[:h, :w])
	grime = smoothstep(np, 0.5, 0.8, fbm(np, max(h, w), rng, 10, 4)[:h, :w])
	col = tint((0.27, 0.28, 0.255), mottle)
	col *= (0.9 + 0.2 * mottle)[..., None] * (0.97 + 0.06 * weave)[..., None]
	col = col * (1 - 0.35 * dust[..., None]) + np.array((0.43, 0.41, 0.37)) * 0.35 * dust[..., None]
	col *= (1 - 0.25 * grime)[..., None]
	albedo[rows, cols, :3] = col
	orm[rows, cols, 1] = 0.9 + 0.06 * mottle - 0.05 * grime
	orm[rows, cols, 2] = 0.0

	# Gloves: dark synthetic leather with grain and pale abrasion on the knuckles and palm.
	rows, cols = region("fp_glove")
	h, w = rows.stop - rows.start, cols.stop - cols.start
	grain = rng.random((h, w))
	mottle = fbm(np, max(h, w), rng, 8, 5)[:h, :w]
	wear = smoothstep(np, 0.6, 0.8, fbm(np, max(h, w), rng, 5, 5)[:h, :w])
	col = tint((0.155, 0.155, 0.148), mottle) * (0.92 + 0.12 * mottle + 0.05 * grain)[..., None]
	col = col * (1 - 0.5 * wear[..., None]) + np.array((0.31, 0.30, 0.28)) * 0.5 * wear[..., None]
	albedo[rows, cols, :3] = col
	orm[rows, cols, 1] = 0.8 - 0.12 * wear + 0.04 * grain
	orm[rows, cols, 2] = 0.0

	# Polymer plates and tablet shell: desaturated grey green, scuffs and scratches.
	rows, cols = region("fp_gear_polymer")
	h, w = rows.stop - rows.start, cols.stop - cols.start
	mottle = fbm(np, max(h, w), rng, 5, 5)[:h, :w]
	scuff = smoothstep(np, 0.62, 0.82, fbm(np, max(h, w), rng, 12, 4)[:h, :w])
	scratch = np.zeros((h, w))
	for _ in range(900):
		x0, y0 = rng.random() * w, rng.random() * h
		angle = rng.random() * math.pi
		length = 8 + rng.random() * 60
		steps = int(length)
		xs = np.clip((x0 + np.cos(angle) * np.arange(steps)).astype(int), 0, w - 1)
		ys = np.clip((y0 + np.sin(angle) * np.arange(steps)).astype(int), 0, h - 1)
		scratch[ys, xs] = np.maximum(scratch[ys, xs], 0.4 + 0.6 * rng.random())
	col = tint((0.225, 0.232, 0.225), mottle) * (0.9 + 0.18 * mottle)[..., None]
	lift = np.clip(0.45 * scuff + 0.5 * scratch, 0.0, 0.8)[..., None]
	col = col * (1 - lift) + np.array((0.44, 0.44, 0.42)) * lift
	albedo[rows, cols, :3] = col
	orm[rows, cols, 1] = 0.66 - 0.15 * scuff - 0.12 * scratch + 0.05 * mottle
	orm[rows, cols, 2] = 0.0

	# Rubber straps and bumpers.
	rows, cols = region("fp_gear_rubber")
	h, w = rows.stop - rows.start, cols.stop - cols.start
	mottle = fbm(np, max(h, w), rng, 8, 4)[:h, :w]
	dust = smoothstep(np, 0.6, 0.85, fbm(np, max(h, w), rng, 5, 4)[:h, :w])
	col = tint((0.085, 0.085, 0.083), mottle) * (0.9 + 0.2 * mottle)[..., None]
	col = col * (1 - 0.4 * dust[..., None]) + np.array((0.3, 0.29, 0.27)) * 0.4 * dust[..., None]
	albedo[rows, cols, :3] = col
	orm[rows, cols, 1] = 0.9
	orm[rows, cols, 2] = 0.0

	# Gunmetal buckles.
	rows, cols = region("fp_gear_metal")
	h, w = rows.stop - rows.start, cols.stop - cols.start
	mottle = fbm(np, max(h, w), rng, 6, 4)[:h, :w]
	albedo[rows, cols, :3] = tint((0.33, 0.33, 0.32), mottle) * (0.85 + 0.3 * mottle)[..., None]
	orm[rows, cols, 1] = 0.42 + 0.15 * mottle
	orm[rows, cols, 2] = 1.0
	return np.clip(albedo, 0.0, 1.0), np.clip(orm, 0.0, 1.0)


def make_images(bpy, np, size):
	albedo, orm = paint_atlas(np, size)
	images = {}
	for name, data, srgb in (("fp_arms_albedo", albedo, True), ("fp_arms_orm", orm, False)):
		old = bpy.data.images.get(name)
		if old:
			bpy.data.images.remove(old)
		image = bpy.data.images.new(name, size, size, alpha=False)
		image.colorspace_settings.name = "sRGB" if srgb else "Non-Color"
		image.pixels.foreach_set(data.astype(np.float32).ravel())
		image.update()
		image.pack()
		images[name] = image
	return images


def new_material(bpy, name):
	old = bpy.data.materials.get(name)
	if old:
		bpy.data.materials.remove(old)
	material = bpy.data.materials.new(name)
	try:
		material.use_nodes = True
	except Exception:
		pass
	tree = material.node_tree
	tree.nodes.clear()
	out = tree.nodes.new("ShaderNodeOutputMaterial")
	bsdf = tree.nodes.new("ShaderNodeBsdfPrincipled")
	tree.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])
	return material, tree, bsdf


def make_materials(bpy, images):
	mats = {}
	for name in ATLAS:
		material, tree, bsdf = new_material(bpy, name)
		tex = tree.nodes.new("ShaderNodeTexImage")
		tex.image = images["fp_arms_albedo"]
		orm = tree.nodes.new("ShaderNodeTexImage")
		orm.image = images["fp_arms_orm"]
		sep = tree.nodes.new("ShaderNodeSeparateColor")
		tree.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
		tree.links.new(orm.outputs["Color"], sep.inputs["Color"])
		tree.links.new(sep.outputs["Green"], bsdf.inputs["Roughness"])
		tree.links.new(sep.outputs["Blue"], bsdf.inputs["Metallic"])
		material["kin_mask"] = "0"
		mats[name] = material
	material, tree, bsdf = new_material(bpy, "team_emissive")
	bsdf.inputs["Base Color"].default_value = (0.05, 0.05, 0.05, 1.0)
	bsdf.inputs["Roughness"].default_value = 0.55
	bsdf.inputs["Emission Color"].default_value = (0.8, 0.8, 0.8, 1.0)
	bsdf.inputs["Emission Strength"].default_value = 1.0
	material["kin_mask"] = "B"
	material["note"] = "neutral thin accent; the game tints it red #E3262E or blue #2E7DFF from COLOR_0.r"
	mats["team_emissive"] = material
	material, tree, bsdf = new_material(bpy, "tablet_screen")
	bsdf.inputs["Base Color"].default_value = (0.012, 0.013, 0.015, 1.0)
	bsdf.inputs["Roughness"].default_value = 0.3
	bsdf.inputs["Metallic"].default_value = 0.0
	material["kin_mask"] = "0"
	material["note"] = "neutral; the game puts the tablet SubViewport here (UV 0..1, top left = 0,0)"
	mats["tablet_screen"] = material
	return mats


# ---------------------------------------------------------------------------------------------
# Rig helpers
# ---------------------------------------------------------------------------------------------

def bone_frame(rig, name):
	bone = rig.data.bones[name]
	matrix = rig.matrix_world @ bone.matrix_local
	basis = matrix.to_3x3()
	head = matrix.to_translation()
	tail = rig.matrix_world @ bone.tail_local
	return {"head": head, "tail": tail, "axis": (tail - head).normalized(), "length": (tail - head).length,
		"x": basis.col[0].normalized(), "y": basis.col[1].normalized(), "z": basis.col[2].normalized()}


def side_bones(rig, label):
	root = rig.data.bones[label + "Shoulder"]
	names = {root.name} | {child.name for child in root.children_recursive}
	return {name for name in names if rig.data.bones[name].use_deform}


def hand_bones(rig, label):
	root = rig.data.bones[label + "Hand"]
	return {root.name} | {child.name for child in root.children_recursive if child.use_deform}


def fraction(point, frame):
	return (point - frame["head"]).dot(frame["axis"]) / frame["length"]


def open_rig(bpy, source):
	bpy.ops.wm.open_mainfile(filepath=str(source))
	rigs = [obj for obj in bpy.data.objects if obj.type == "ARMATURE"]
	require(len(rigs) == 1, "player_rigged.blend must hold exactly one armature")
	rig = rigs[0]
	body = bpy.data.objects.get("base_body")
	require(body is not None and body.type == "MESH", "player_rigged.blend has no base_body mesh")
	pm02.reset_pose(bpy, rig)
	require(rig.matrix_world.is_identity, "Expected the pm02 rig at the origin")
	for name in pm02.SOCKETS | pm02.HELPERS:
		require(name in rig.data.bones, f"pm02 rig lacks {name}")
	# Remove stray preview objects; keep the rig and body (body hidden, never exported).
	for obj in list(bpy.data.objects):
		if obj not in (rig, body) and obj.parent not in (rig,):
			if obj.type in {"CAMERA", "LIGHT"} or obj.name.startswith("KIN_prev"):
				bpy.data.objects.remove(obj)
	body.hide_render = True
	body.hide_set(True)
	return rig, body


def deform_weights(vert, layer, names):
	return {names[g]: w for g, w in vert[layer].items() if g in names and w > 0.0}


def link_mesh(bpy, name, bm, materials):
	mesh = bpy.data.meshes.new(name)
	bm.to_mesh(mesh)
	bm.free()
	for material in materials:
		mesh.materials.append(material)
	obj = bpy.data.objects.new(name, mesh)
	bpy.context.scene.collection.objects.link(obj)
	return obj


def rigid_group(obj, bone):
	group = obj.vertex_groups.new(name=bone)
	group.add(list(range(len(obj.data.vertices))), 1.0, "REPLACE")


# ---------------------------------------------------------------------------------------------
# Arms skin: cut from base_body, subdivided, cuff and band lines, fattened into sleeves and gloves
# ---------------------------------------------------------------------------------------------

def cut_arms(bpy, bmesh, body, rig, mats):
	from mathutils import Vector
	select = pm02.select
	arms = body.copy()
	arms.data = body.data.copy()
	arms.name = arms.data.name = "fp_arms_skin"
	bpy.context.scene.collection.objects.link(arms)
	arms.hide_set(False)
	arms.hide_render = False
	arms.modifiers.clear()
	arms.parent = None
	arms.matrix_world = body.matrix_world.copy()
	arms.animation_data_clear()
	select(bpy, [arms], arms)
	bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
	names = {group.index: group.name for group in arms.vertex_groups}
	sides = {label: side_bones(rig, label) for label, _ in SIDES}
	hands = set().union(*(hand_bones(rig, label) for label, _ in SIDES))

	bm = bmesh.new()
	bm.from_mesh(arms.data)
	layer = bm.verts.layers.deform.verify()
	doomed = []
	for vert in bm.verts:
		weights = deform_weights(vert, layer, names)
		total = sum(weights.values()) or 1.0
		if not any(sum(w for n, w in weights.items() if n in bones) / total >= 0.5 for bones in sides.values()):
			doomed.append(vert)
	bmesh.ops.delete(bm, geom=doomed, context="VERTS")
	# Clean round opening just past the shoulder.
	for label, _ in SIDES:
		upper = bone_frame(rig, label + "UpperArm")
		sign = -1.0 if label == "Left" else 1.0
		geom = [v for v in bm.verts if v.co.x * sign > 0] + [e for e in bm.edges if e.verts[0].co.x * sign > 0] \
			+ [f for f in bm.faces if f.calc_center_median().x * sign > 0]
		bmesh.ops.bisect_plane(bm, geom=geom, dist=0.0001, plane_co=upper["head"] - upper["axis"] * SHOULDER_CUT,
			plane_no=upper["axis"], clear_inner=True)
		# Armpit: drop flank tissue that carries arm weights, with a cut parallel to the upper arm axis
		# on the medial side (only around the upper arm, so the forearm and hand are untouched).
		medial = Vector((-sign, 0.0, 0.0))
		medial = (medial - upper["axis"] * medial.dot(upper["axis"])).normalized()
		region = lambda co: fraction(co, upper) < 0.85 and co.x * sign > 0
		geom = [v for v in bm.verts if region(v.co)] + [e for e in bm.edges if region(e.verts[0].co)
			and region(e.verts[1].co)] + [f for f in bm.faces if all(region(v.co) for v in f.verts)]
		bmesh.ops.bisect_plane(bm, geom=geom, dist=0.0001, plane_co=upper["head"] + medial * ARMPIT_CUT,
			plane_no=medial, clear_outer=True)
	# Keep only connected pieces that reach a hand.
	layer = bm.verts.layers.deform.verify()
	seen, keep = set(), set()
	for start in bm.verts:
		if start in seen:
			continue
		piece, stack, reaches = [], [start], False
		seen.add(start)
		while stack:
			vert = stack.pop()
			piece.append(vert)
			weights = deform_weights(vert, layer, names)
			if weights and max(weights, key=weights.get) in hands:
				reaches = True
			for edge in vert.link_edges:
				other = edge.other_vert(vert)
				if other not in seen:
					seen.add(other)
					stack.append(other)
		if reaches and len(piece) > 30:
			keep.update(piece)
	bmesh.ops.delete(bm, geom=[v for v in bm.verts if v not in keep], context="VERTS")
	bm.to_mesh(arms.data)
	bm.free()
	arms.data.calc_loop_triangles()
	cut_tris = len(arms.data.loop_triangles)
	require(cut_tris > 400, f"Arm cut left only {cut_tris} triangles")
	# Subdivide once (Catmull-Clark, weights and UVs interpolated) for a smooth close-up silhouette.
	levels = 1 if cut_tris < 3000 else 0
	if levels:
		modifier = arms.modifiers.new("fp_subd", "SUBSURF")
		modifier.levels = modifier.render_levels = levels
		try:
			modifier.uv_smooth = "PRESERVE_BOUNDARIES"
		except Exception:
			pass
		select(bpy, [arms], arms)
		bpy.ops.object.modifier_apply(modifier=modifier.name)
	arms.data.calc_loop_triangles()
	smooth_tris = len(arms.data.loop_triangles)
	# The pm01 body is triangulated, so one level gives about 5x: collapse back to the skin budget,
	# keeping the rounded silhouette (detail stays where the curvature is).
	if smooth_tris > SKIN_TRIS * 1.1:
		modifier = arms.modifiers.new("fp_budget", "DECIMATE")
		modifier.ratio = SKIN_TRIS / smooth_tris
		modifier.use_collapse_triangulate = True
		select(bpy, [arms], arms)
		bpy.ops.object.modifier_apply(modifier=modifier.name)
	arms.data.calc_loop_triangles()
	log(f"CUT OK: {cut_tris} tris from base_body, subdivision {levels} ({smooth_tris} tris), "
		f"now {len(arms.data.loop_triangles)} tris")

	# Cuff and band edge loops, then materials and shell thickness.
	bm = bmesh.new()
	bm.from_mesh(arms.data)
	layer = bm.verts.layers.deform.verify()
	frames = {}
	for label, _ in SIDES:
		upper = bone_frame(rig, label + "UpperArm")
		fore = bone_frame(rig, label + "LowerArm")
		frames[label] = (upper, fore)
		sign = -1.0 if label == "Left" else 1.0
		cuts = [(fore, GLOVE_FROM)] + [(upper, t) for t in BAND_UPPER] + [(fore, t) for t in BAND_FORE]
		for frame, t in cuts:
			geom = [v for v in bm.verts if v.co.x * sign > 0] + [e for e in bm.edges if e.verts[0].co.x * sign > 0] \
				+ [f for f in bm.faces if f.calc_center_median().x * sign > 0]
			bmesh.ops.bisect_plane(bm, geom=geom, dist=0.0001,
				plane_co=frame["head"] + frame["axis"] * (frame["length"] * t), plane_no=frame["axis"])
	material_index = {"sleeve": 0, "glove": 1, "band": 2}
	arms.data.materials.clear()
	for name in ("fp_sleeve_fabric", "fp_glove", "team_emissive"):
		arms.data.materials.append(mats[name])
	sides_by_bone = {name: label for label, _ in SIDES for name in sides[label]}
	hand_names = hands
	for face in bm.faces:
		centre = face.calc_center_median()
		label = "Left" if centre.x < 0 else "Right"
		upper, fore = frames[label]
		weights = {}
		for vert in face.verts:
			for name, w in deform_weights(vert, layer, names).items():
				weights[name] = weights.get(name, 0.0) + w
		dominant = max(weights, key=weights.get) if weights else label + "UpperArm"
		s_up, s_fore = fraction(centre, upper), fraction(centre, fore)
		kind = "sleeve"
		if dominant in hand_names or s_fore > GLOVE_FROM:
			kind = "glove"
		elif BAND_UPPER[0] < s_up < BAND_UPPER[1] and dominant in (label + "UpperArm", label + "Shoulder"):
			kind = "band"
		elif BAND_FORE[0] < s_fore < BAND_FORE[1] and dominant in (label + "LowerArm", label + "UpperArm"):
			kind = "band"
		face.material_index = material_index[kind]
		face.smooth = True
		require(sides_by_bone.get(dominant, label) == label, f"Cross-side face near {tuple(centre)}")
	# Weight hygiene after the cuts: every vertex has normalized top-four weights.
	group_of = {name: index for index, name in names.items()}
	fixed = 0
	for vert in bm.verts:
		weights = sorted(deform_weights(vert, layer, names).items(), key=lambda item: -item[1])[:4]
		total = sum(w for _, w in weights)
		if total < 0.001:
			for edge in vert.link_edges:
				neighbour = sorted(deform_weights(edge.other_vert(vert), layer, names).items(),
					key=lambda item: -item[1])[:4]
				if sum(w for _, w in neighbour) > 0.001:
					weights, total = neighbour, sum(w for _, w in neighbour)
					fixed += 1
					break
		require(total > 0.001, "Arm vertex without skin weights")
		vert[layer].clear()
		for name, weight in weights:
			vert[layer][group_of[name]] = weight / total
	bm.normal_update()
	push = {}
	for face in bm.faces:
		kind = ("sleeve", "glove", "band")[face.material_index]
		for vert in face.verts:
			push[vert] = max(push.get(vert, 0.0), FATTEN[kind])
	normals = {vert: vert.normal.copy() for vert in bm.verts}
	for vert, amount in push.items():
		vert.co += normals[vert] * amount
	bm.to_mesh(arms.data)
	bm.free()
	counts = {kind: sum(1 for p in arms.data.polygons if p.material_index == i) for kind, i in material_index.items()}
	require(all(counts.values()), f"Missing sleeve, glove or band faces: {counts}")
	log(f"SKIN OK: faces {counts}, weight fixes {fixed}")
	return arms, frames, {"cut_tris": cut_tris, "subdivision_levels": levels, "faces": counts}


def split_band(bpy, bmesh, arms):
	"""Separate the team band faces into their own skinned object (protects them from LOD decimation)."""
	band = arms.copy()
	band.data = arms.data.copy()
	band.name = band.data.name = "fp_arms_band"
	bpy.context.scene.collection.objects.link(band)
	for obj, keep_band in ((arms, False), (band, True)):
		bm = bmesh.new()
		bm.from_mesh(obj.data)
		bmesh.ops.delete(bm, geom=[f for f in bm.faces if (f.material_index == 2) != keep_band], context="FACES")
		bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
		bm.to_mesh(obj.data)
		bm.free()
	return band


# ---------------------------------------------------------------------------------------------
# Gear: shells that hug the dressed arm, straps, the tablet
# ---------------------------------------------------------------------------------------------

def hug_grid(np, points, head, axis, ref, s_range, a_range, nu, nv, closed):
	"""Radius map of the dressed arm around a bone axis: max radial distance per (s, angle) cell."""
	from mathutils import Vector
	e1 = (ref - axis * ref.dot(axis)).normalized()
	e2 = axis.cross(e1)
	rel = points - np.array(head)
	s = rel @ np.array(axis)
	x = rel @ np.array(e1)
	y = rel @ np.array(e2)
	radius = np.hypot(x, y)
	angle = np.arctan2(y, x)
	s0, s1 = s_range
	near = (s > s0 - 0.03) & (s < s1 + 0.03) & (radius < 0.12)
	s, radius, angle = s[near], radius[near], angle[near]
	require(len(s) > 20, "No arm surface around a gear piece")
	columns = nv if closed else nv + 1
	grid = np.full((nu + 1, columns), np.nan)
	ds = max((s1 - s0) / nu, 0.006) * 0.9
	for i in range(nu + 1):
		si = s0 + (s1 - s0) * i / nu
		for j in range(columns):
			theta = a_range[0] + (a_range[1] - a_range[0]) * j / nv
			diff = np.abs((angle - theta + np.pi) % (2 * np.pi) - np.pi)
			for width in (0.2, 0.35, 0.6):
				mask = (np.abs(s - si) < ds) & (diff < width)
				if mask.any():
					grid[i, j] = radius[mask].max()
					break
	fill = np.nanmax(grid) if np.isfinite(grid).any() else 0.04
	grid = np.where(np.isfinite(grid), grid, fill)
	smooth = grid.copy()
	for i in range(nu + 1):
		for j in range(columns):
			jj = [(j - 1) % columns, j, (j + 1) % columns] if closed else [max(j - 1, 0), j, min(j + 1, columns - 1)]
			ii = [max(i - 1, 0), i, min(i + 1, nu)]
			smooth[i, j] = max(grid[i, j], grid[np.ix_(ii, jj)].mean())
	def point(i, j, r):
		si = s0 + (s1 - s0) * i / nu
		theta = a_range[0] + (a_range[1] - a_range[0]) * j / nv
		return Vector(head) + Vector(axis) * si + (e1 * math.cos(theta) + e2 * math.sin(theta)) * r
	return smooth, point, columns


def hug_shell(bpy, bmesh, np, name, points, frame, ref, s_frac, a_range, nu, nv, gap, thick, material, bone,
		closed=False, material_slot_name=None):
	head, axis, length = frame["head"], frame["axis"], frame["length"]
	s_range = (s_frac[0] * length, s_frac[1] * length)
	grid, point, columns = hug_grid(np, points, head, axis, ref, s_range, a_range, nu, nv, closed)
	bm = bmesh.new()
	inner = [[bm.verts.new(point(i, j, grid[i, j] + gap)) for j in range(columns)] for i in range(nu + 1)]
	outer = [[bm.verts.new(point(i, j, grid[i, j] + gap + thick)) for j in range(columns)] for i in range(nu + 1)]
	spans = range(columns) if closed else range(columns - 1)
	for i in range(nu):
		for j in spans:
			k = (j + 1) % columns
			bm.faces.new((outer[i][j], outer[i + 1][j], outer[i + 1][k], outer[i][k]))
			bm.faces.new((inner[i][k], inner[i + 1][k], inner[i + 1][j], inner[i][j]))
	for i in (0, nu):
		for j in spans:
			k = (j + 1) % columns
			bm.faces.new((inner[i][j], inner[i][k], outer[i][k], outer[i][j]))
	if not closed:
		for j in (0, columns - 1):
			for i in range(nu):
				bm.faces.new((inner[i][j], inner[i + 1][j], outer[i + 1][j], outer[i][j]))
	bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
	for face in bm.faces:
		face.smooth = True
	obj = link_mesh(bpy, name, bm, [material])
	rigid_group(obj, bone)
	return obj, grid


def tablet_frame(rig, fore):
	"""Screen frame on tablet_mount: N out of the forearm, R toward the hand (long side), U thumb side."""
	mount = bone_frame(rig, "tablet_mount")
	normal = mount["y"]
	right = fore["axis"] - normal * fore["axis"].dot(normal)
	right.normalize()
	up = normal.cross(right)
	thumb = mount["z"]
	return {"origin": mount["head"], "N": normal, "R": right, "U": up,
		"up_vs_thumb_dot": round(up.dot(thumb), 3)}


def box(bmesh, bm, frame, centre, size, bevel=0.0, segments=2):
	"""Box in tablet frame coordinates: centre and size as (along R, along U, along N)."""
	from mathutils import Matrix, Vector
	basis = Matrix((frame["R"], frame["U"], frame["N"])).transposed()
	world = frame["origin"] + basis @ Vector(centre)
	matrix = Matrix.Translation(world) @ basis.to_4x4() @ Matrix.Diagonal((*size, 1.0))
	result = bmesh.ops.create_cube(bm, size=1.0, matrix=matrix)
	verts = result["verts"]
	if bevel > 0:
		edges = list({edge for vert in verts for edge in vert.link_edges})
		bmesh.ops.bevel(bm, geom=edges, offset=bevel, segments=segments, profile=0.5, affect="EDGES",
			clamp_overlap=True)
	return verts


def build_tablet_placeholder(bpy, bmesh, frame, base, mats):
	L, W, T = TABLET["length"], TABLET["width"], TABLET["thick"]
	sw, sh = TABLET["screen"]
	slots = ["fp_gear_polymer", "fp_gear_rubber", "fp_gear_metal", "tablet_screen"]
	bm = bmesh.new()

	def add(slot, *box_args, **box_kwargs):
		before = set(bm.faces)
		box(bmesh, bm, frame, *box_args, **box_kwargs)
		for face in bm.faces:
			if face not in before:
				face.material_index = slots.index(slot)
				face.smooth = False

	z0 = base
	add("fp_gear_polymer", (0, 0, z0 + T / 2), (L, W, T), bevel=0.003, segments=2)
	# Rubber bumper corners, side buttons, a gunmetal quick release latch.
	for sx in (-1, 1):
		for sy in (-1, 1):
			add("fp_gear_rubber", (sx * (L / 2 - 0.007), sy * (W / 2 - 0.007), z0 + T / 2),
				(0.018, 0.018, T + 0.004), bevel=0.003, segments=2)
	for k in range(3):
		add("fp_gear_rubber", (-0.025 + k * 0.016, W / 2 + 0.0012, z0 + T * 0.55), (0.009, 0.003, 0.004),
			bevel=0.0008, segments=1)
	add("fp_gear_metal", (L / 2 - 0.022, -W / 2 - 0.001, z0 + T * 0.5), (0.012, 0.004, 0.006),
		bevel=0.001, segments=1)
	# Screen quad, 0.4 mm proud of the top face, UV 0..1 (screen right = +u, screen up = +v).
	from mathutils import Vector
	top = z0 + T + 0.0004
	corners = [(-sw / 2, -sh / 2), (sw / 2, -sh / 2), (sw / 2, sh / 2), (-sw / 2, sh / 2)]
	verts = [bm.verts.new(frame["origin"] + frame["R"] * x + frame["U"] * y + frame["N"] * top) for x, y in corners]
	screen = bm.faces.new(verts)
	screen.material_index = slots.index("tablet_screen")
	screen.normal_update()
	if screen.normal.dot(frame["N"]) < 0:
		screen.normal_flip()
	uv = bm.loops.layers.uv.verify()
	for loop in screen.loops:
		local = loop.vert.co - frame["origin"]
		loop[uv].uv = (local.dot(frame["R"]) / sw + 0.5, local.dot(frame["U"]) / sh + 0.5)
	obj = link_mesh(bpy, "fp_tablet", bm, [mats[s] for s in slots])
	anchor = frame["origin"] + frame["N"] * top
	return obj, anchor, {"source": "placeholder (pm04 tablet.glb missing)", "size_m": [L, W, T],
		"screen_m": [sw, sh], "screen_aspect": "16:10 (1280 x 800)"}


def import_pm04_tablet(bpy, frame, base, mats):
	"""Use pm04's tablet.glb: map its ScreenAnchor onto our screen frame."""
	from mathutils import Matrix
	before = set(bpy.data.objects)
	bpy.ops.import_scene.gltf(filepath=str(TABLET_GLB))
	new = [obj for obj in bpy.data.objects if obj not in before]
	anchor = next((obj for obj in new if obj.name.startswith("ScreenAnchor")), None)
	meshes = [obj for obj in new if obj.type == "MESH" and "LOD1" not in obj.name and "LOD2" not in obj.name]
	require(anchor is not None and meshes, "pm04 tablet.glb lacks ScreenAnchor or meshes")
	require(any(slot.material and slot.material.name.startswith("tablet_screen")
		for obj in meshes for slot in obj.material_slots), "pm04 tablet.glb lacks the tablet_screen material")
	# Our anchor frame (Blender): X = screen right, Z = screen up, -Y = screen normal.
	target = Matrix((frame["R"], -frame["N"], frame["U"])).transposed().to_4x4()
	anchor_height = base + 0.017
	target.translation = frame["origin"] + frame["N"] * anchor_height
	fix = target @ anchor.matrix_world.inverted()
	for obj in meshes:
		obj.parent = None
		obj.matrix_world = fix @ obj.matrix_world
		pm02.select(bpy, [obj], obj)
		bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
	pm02.select(bpy, meshes, meshes[0])
	if len(meshes) > 1:
		bpy.ops.object.join()
	tablet = bpy.context.view_layer.objects.active
	tablet.name = "fp_tablet"
	for slot in tablet.material_slots:
		if slot.material and slot.material.name.startswith("tablet_screen"):
			slot.material = mats["tablet_screen"]
	for obj in new:
		if obj != tablet and obj.name in bpy.data.objects:
			bpy.data.objects.remove(obj)
	return tablet, target.translation.copy(), {"source": str(TABLET_GLB)}


def build_gear(bpy, bmesh, np, rig, arms, frames, mats):
	points = np.array([tuple(v.co) for v in arms.data.vertices])
	parts, notes = [], {}
	for label, tag in SIDES:
		upper, fore = frames[label]
		hand = bone_frame(rig, label + "Hand")
		dorsal = -hand["z"]  # pm02: hand bone +Z is the palm normal
		side_points = points[(points[:, 0] < 0) == (label == "Left")]
		# Hard knuckle guard on the glove.
		knuckle, _ = hug_shell(bpy, bmesh, np, f"fp_knuckle_{tag}", side_points, hand, dorsal, (0.55, 0.98),
			(-0.8, 0.8), 6, 8, 0.0012, 0.0035, mats["fp_gear_polymer"], label + "Hand")
		parts.append(knuckle)
		if label == "Right":
			# Forearm armour plate on the back of the right forearm.
			plate, _ = hug_shell(bpy, bmesh, np, "fp_forearm_plate_r", side_points, fore, dorsal, (0.38, 0.8),
				(-0.9, 0.9), 10, 10, 0.0015, 0.0045, mats["fp_gear_polymer"], "RightLowerArm")
			parts.append(plate)
			continue
		# LEFT: tablet cradle, two straps with a buckle, the tablet itself.
		frame = tablet_frame(rig, fore)
		mount_s = (frame["origin"] - fore["head"]).dot(fore["axis"]) / fore["length"]
		half = (TABLET["length"] / 2 + 0.004) / fore["length"]
		cradle, grid = hug_shell(bpy, bmesh, np, "fp_tablet_cradle", side_points, fore, frame["N"],
			(mount_s - half, mount_s + half), (-0.95, 0.95), 12, 10, 0.003, 0.004, mats["fp_gear_polymer"],
			"LeftLowerArm")
		parts.append(cradle)
		for k, offset in enumerate((-0.035, 0.035)):
			s = mount_s + offset / fore["length"]
			strap, _ = hug_shell(bpy, bmesh, np, f"fp_tablet_strap_{k}", side_points, fore, frame["N"],
				(s - 0.011 / fore["length"], s + 0.011 / fore["length"]), (0.0, 2 * math.pi), 2, 24,
				0.0012, 0.0022, mats["fp_gear_rubber"], "LeftLowerArm", closed=True)
			parts.append(strap)
		cradle_top = max((v.co - frame["origin"]).dot(frame["N"]) for v in cradle.data.vertices
			if abs((v.co - frame["origin"]).dot(frame["U"])) < TABLET["width"] / 2 - 0.01)
		base = cradle_top - 0.003
		if TABLET_GLB.is_file():
			tablet, anchor, info = import_pm04_tablet(bpy, frame, base, mats)
		else:
			tablet, anchor, info = build_tablet_placeholder(bpy, bmesh, frame, base, mats)
		rigid_group(tablet, "LeftLowerArm")
		parts.append(tablet)
		info.update({"mount_fraction_along_forearm": round(mount_s, 3), "base_above_mount_m": round(base, 4),
			"up_vs_tablet_mount_z_dot": frame["up_vs_thumb_dot"]})
		notes["tablet"] = info
		notes["screen_anchor"] = {"position": [round(x, 4) for x in anchor], "frame": frame}
	return parts, notes


def make_anchor(bpy, rig, notes):
	from mathutils import Matrix
	frame = notes["screen_anchor"]["frame"]
	anchor = bpy.data.objects.new("ScreenAnchor", None)
	anchor.empty_display_type = "ARROWS"
	anchor.empty_display_size = 0.03
	bpy.context.scene.collection.objects.link(anchor)
	anchor.parent = rig
	anchor.parent_type = "BONE"
	anchor.parent_bone = "tablet_mount"
	bpy.context.view_layer.update()
	# Blender X = screen right, Z = screen up, -Y = screen normal; in glTF/Godot +Z is the normal.
	matrix = Matrix((frame["R"], -frame["N"], frame["U"])).transposed().to_4x4()
	from mathutils import Vector
	matrix.translation = Vector(notes["screen_anchor"]["position"])
	anchor.matrix_world = matrix
	bpy.context.view_layer.update()
	require((anchor.matrix_world.translation - matrix.translation).length < 1e-4, "ScreenAnchor placement failed")
	notes["screen_anchor"] = {"parent_bone": "tablet_mount",
		"position": notes["screen_anchor"]["position"],
		"axes": "Godot: +Z screen normal (toward the eye), +Y screen up, +X screen right; QuadMesh faces +Z"}
	return anchor


# ---------------------------------------------------------------------------------------------
# UVs, LODs, team mask, export
# ---------------------------------------------------------------------------------------------

def assign_uvs(bpy, parts):
	users = {}
	for obj in parts:
		for index, material in enumerate(obj.data.materials):
			if material.name in ATLAS and any(p.material_index == index for p in obj.data.polygons):
				users.setdefault(material.name, []).append((obj, index))
	for name, entries in users.items():
		u0, v0, u1, v1 = ATLAS[name]
		count = len(entries)
		cols = math.ceil(math.sqrt(count))
		rows = math.ceil(count / cols)
		for k, (obj, index) in enumerate(entries):
			cu, cv = k % cols, k // cols
			cell = (u0 + (u1 - u0) * cu / cols, v0 + (v1 - v0) * cv / rows,
				u0 + (u1 - u0) * (cu + 1) / cols, v0 + (v1 - v0) * (cv + 1) / rows)
			mesh = obj.data
			if not mesh.uv_layers:
				mesh.uv_layers.new(name="UVMap")
			mesh.uv_layers.active_index = 0
			pm02.select(bpy, [obj], obj)
			bpy.ops.object.mode_set(mode="EDIT")
			bpy.ops.mesh.select_all(action="DESELECT")
			obj.active_material_index = index
			bpy.ops.object.material_slot_select()
			bpy.ops.uv.smart_project(angle_limit=math.radians(60), island_margin=0.02, scale_to_bounds=False)
			bpy.ops.object.mode_set(mode="OBJECT")
			uv = mesh.uv_layers[0].data
			loops = [li for p in mesh.polygons if p.material_index == index for li in p.loop_indices]
			us = [uv[li].uv[0] for li in loops]
			vs = [uv[li].uv[1] for li in loops]
			lo_u, lo_v = min(us), min(vs)
			span = max(max(us) - lo_u, max(vs) - lo_v, 1e-6)
			pad = 0.02 * (cell[2] - cell[0])
			scale = min(cell[2] - cell[0], cell[3] - cell[1]) - 2 * pad
			for li in loops:
				u, v = uv[li].uv
				uv[li].uv = (cell[0] + pad + (u - lo_u) / span * scale, cell[1] + pad + (v - lo_v) / span * scale)
	# Flat materials (team band) still need valid UVs: park them in an unused atlas corner.
	for obj in parts:
		mesh = obj.data
		if not mesh.uv_layers:
			mesh.uv_layers.new(name="UVMap")
		uv = mesh.uv_layers[0].data
		for p in mesh.polygons:
			if mesh.materials[p.material_index].name == "team_emissive":
				for li in p.loop_indices:
					uv[li].uv = (0.8, 0.2)


def copy_object(bpy, obj, name):
	clone = obj.copy()
	clone.data = obj.data.copy()
	clone.name = clone.data.name = name
	bpy.context.scene.collection.objects.link(clone)
	return clone


def decimate(bpy, obj, ratio):
	if ratio >= 0.999:
		return
	modifier = obj.modifiers.new("fp_lod", "DECIMATE")
	modifier.ratio = ratio
	modifier.use_collapse_triangulate = True
	pm02.select(bpy, [obj], obj)
	bpy.ops.object.modifier_apply(modifier=modifier.name)


def tris_of(obj):
	obj.data.calc_loop_triangles()
	return len(obj.data.loop_triangles)


def set_team_mask(np, obj):
	mesh = obj.data
	for attribute in list(mesh.color_attributes):
		mesh.color_attributes.remove(attribute)
	color = mesh.color_attributes.new(name="Color", type="BYTE_COLOR", domain="CORNER")
	values = np.zeros((len(mesh.loops), 4), dtype=np.float32)
	values[:, 3] = 1.0
	team = [i for i, m in enumerate(mesh.materials) if m.name == "team_emissive"]
	masked = 0
	for polygon in mesh.polygons:
		if polygon.material_index in team:
			values[list(polygon.loop_indices), 0] = 1.0
			masked += 1
	color.data.foreach_set("color", values.ravel())
	mesh.color_attributes.active_color = color
	try:
		mesh.color_attributes.render_color_index = mesh.color_attributes.active_color_index
	except Exception:
		pass
	return masked


def build_lods(bpy, bmesh, np, rig, skin, band, gear):
	lods = {}
	base_parts = [skin, band] + gear
	lod0_total = sum(tris_of(p) for p in base_parts)
	for level, target in ((0, 1.0), (1, 0.5), (2, 0.15)):
		copies = [copy_object(bpy, p, f"{p.name}_L{level}") for p in base_parts]
		skin_c, band_c, gear_c = copies[0], copies[1], copies[2:]
		if level:
			fixed = 0
			for obj in gear_c:
				keep = 1.0 if obj.name.startswith("fp_tablet_L") and "cradle" not in obj.name else max(target, 0.22)
				decimate(bpy, obj, keep)
				fixed += tris_of(obj)
			decimate(bpy, band_c, max(target, 0.35))
			fixed += tris_of(band_c)
			skin_target = max(target * lod0_total - fixed, 0.05 * tris_of(skin_c))
			decimate(bpy, skin_c, min(1.0, skin_target / tris_of(skin_c)))
		pm02.select(bpy, copies, skin_c)
		bpy.ops.object.join()
		obj = bpy.context.view_layer.objects.active
		obj.name = obj.data.name = f"fp_arms_LOD{level}"
		bm = bmesh.new()
		bm.from_mesh(obj.data)
		bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.0002)
		bm.to_mesh(obj.data)
		bm.free()
		masked = set_team_mask(np, obj)
		obj.parent = rig
		obj.matrix_parent_inverse = rig.matrix_world.inverted()
		modifier = obj.modifiers.new("Armature", "ARMATURE")
		modifier.object = rig
		modifier.use_deform_preserve_volume = False
		tris = tris_of(obj)
		per_material = {}
		for tri in obj.data.loop_triangles:
			name = obj.data.materials[tri.material_index].name
			per_material[name] = per_material.get(name, 0) + 1
		require(per_material.get("tablet_screen", 0) >= 2, f"LOD{level} lost the tablet_screen surface")
		require(per_material.get("team_emissive", 0) > 0 and masked, f"LOD{level} lost the team accent")
		lods[obj.name] = {"object": obj, "tris": tris, "ratio": round(tris / lod0_total, 3),
			"tris_per_material": per_material, "team_mask_faces": masked}
		log(f"LOD{level} OK: {tris} tris ({tris / lod0_total:.0%}), {per_material}")
	require(0.4 <= lods["fp_arms_LOD1"]["ratio"] <= 0.62, "LOD1 is not about 50 percent")
	require(0.1 <= lods["fp_arms_LOD2"]["ratio"] <= 0.24, "LOD2 is not about 15 percent")
	for p in base_parts:
		bpy.data.objects.remove(p)
	return lods


def export_glb(bpy, path, objects):
	pm02.select(bpy, objects, objects[0])
	options = dict(filepath=str(path), export_format="GLB", use_selection=True, export_yup=True,
		export_apply=False, export_texcoords=True, export_normals=True, export_materials="EXPORT",
		export_image_format="AUTO", export_animations=False, export_skins=True, export_def_bones=False,
		export_all_influences=False, export_cameras=False, export_lights=False, export_extras=True)
	for colors in ({"export_vertex_color": "ACTIVE"}, {"export_colors": True}):
		try:
			bpy.ops.export_scene.gltf(**options, **colors)
			return colors
		except TypeError:
			continue
	raise RuntimeError("glTF exporter rejected every vertex colour option")


def inspect_glb(path, data, lods):
	with path.open("rb") as stream:
		magic, version, length = struct.unpack("<4sII", stream.read(12))
		require(magic == b"glTF" and version == 2 and length == path.stat().st_size, "Invalid GLB header")
		size, kind = struct.unpack("<II", stream.read(8))
		require(kind == 0x4E4F534A, "GLB JSON chunk missing")
		gltf = json.loads(stream.read(size))
	require(not gltf.get("animations"), "Rest export must not contain animations")
	require(all("uri" not in item for item in gltf.get("images", [])), "Textures must be embedded")
	skins = gltf.get("skins", [])
	require(len(skins) == 1, f"Expected one skin, got {len(skins)}")
	nodes = gltf["nodes"]
	joints = {nodes[i]["name"] for i in skins[0]["joints"]}
	expected = set(data["bone_map"].values()) | pm02.SOCKETS | pm02.HELPERS
	require(expected == joints, f"Export omitted or renamed bones: {sorted(expected ^ joints)}")
	names = {node.get("name") for node in nodes}
	require("ScreenAnchor" in names, "ScreenAnchor node missing from the GLB")
	materials = [m["name"] for m in gltf.get("materials", [])]
	require("tablet_screen" in materials and "team_emissive" in materials, f"Materials: {materials}")
	result = {}
	for node in nodes:
		if node.get("name") in lods and "mesh" in node:
			require("skin" in node, f"{node['name']} is not skinned")
			count, colors = 0, True
			for primitive in gltf["meshes"][node["mesh"]]["primitives"]:
				attributes = primitive["attributes"]
				require({"JOINTS_0", "WEIGHTS_0", "TEXCOORD_0", "NORMAL"} <= attributes.keys(),
					f"{node['name']} lacks skin weights, normals or UVs")
				colors = colors and "COLOR_0" in attributes
				count += gltf["accessors"][primitive["indices"]]["count"] // 3
			require(colors, f"{node['name']} lacks COLOR_0 (team mask)")
			result[node["name"]] = count
	require(set(result) == set(lods), f"GLB LOD meshes: {sorted(result)}")
	for name, count in result.items():
		require(count == lods[name]["tris"], f"{name}: GLB {count} tris != Blender {lods[name]['tris']}")
	images = [(img.get("name"), img.get("mimeType")) for img in gltf.get("images", [])]
	return result, materials, images, len(joints)


# ---------------------------------------------------------------------------------------------
# Poses (rig support for the animation pass) and previews
# ---------------------------------------------------------------------------------------------

def aim(bpy, rig, name, head, tail, roll_to=None):
	from mathutils import Quaternion
	bones = rig.data.bones
	pose = rig.pose.bones[name]
	rest = bones[name].matrix_local
	new = (tail - head).normalized()
	turn = rest.to_3x3().col[1].rotation_difference(new)
	matrix = turn.to_matrix() @ rest.to_3x3()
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


def tablet_raise(bpy, rig, anchor):
	"""FK: left forearm lifts across the chest and rolls so the screen faces camera_socket."""
	from mathutils import Vector
	bones = rig.data.bones
	camera = bones["camera_socket"].head_local
	shoulder = bones["LeftUpperArm"].head_local
	upper_len, fore_len = bones["LeftUpperArm"].length, bones["LeftLowerArm"].length
	candidates = (Vector((0.07, 0.40, 1.47)), Vector((0.06, 0.38, 1.50)), Vector((0.05, 0.36, 1.53)),
		Vector((0.05, 0.36, 1.56)))

	def pose(wrist):
		pm02.reset_pose(bpy, rig)
		reach = (wrist - shoulder).length
		if reach > upper_len + fore_len - 0.01:
			return None
		axis = (wrist - shoulder).normalized()
		a = (upper_len ** 2 - fore_len ** 2 + reach ** 2) / (2 * reach)
		radius = math.sqrt(max(upper_len ** 2 - a ** 2, 0.0))
		hint = Vector((-0.6, 0.1, -1.0))
		hint = (hint - axis * hint.dot(axis)).normalized()
		elbow = shoulder + axis * a + hint * radius
		aim(bpy, rig, "LeftUpperArm", shoulder, elbow)
		local_normal = bones["LeftLowerArm"].matrix_local.to_3x3().inverted() @ \
			bones["tablet_mount"].matrix_local.to_3x3().col[1]
		guess = elbow + (wrist - elbow).normalized() * (fore_len - pm02.TABLET_FROM_WRIST)
		aim(bpy, rig, "LeftLowerArm", elbow, wrist, (local_normal, camera - guess))
		world = anchor.matrix_world
		screen = world.translation
		normal = -world.to_3x3().col[1].normalized()
		to_camera = camera - screen
		up = world.to_3x3().col[2].normalized()
		return {"wrist": [round(x, 3) for x in wrist], "screen_centre": [round(x, 3) for x in screen],
			"camera_distance_m": round(to_camera.length, 3),
			"screen_facing_dot": round(normal.dot(to_camera.normalized()), 3),
			"angle_below_view_axis_degrees": round(math.degrees(Vector((0, 1, 0)).angle(-to_camera)), 1),
			"screen_up_z": round(up.z, 3)}

	def in_view(r):
		return r and 0.2 < r["camera_distance_m"] < 0.5 and r["screen_facing_dot"] > 0.85 \
			and r["angle_below_view_axis_degrees"] < 42

	tried = []
	for strict in (True, False):
		for wrist in candidates:
			result = pose(wrist)
			tried.append(result)
			if in_view(result) and (not strict or result["screen_up_z"] > 0.3):
				result["screen_upright"] = strict
				return result
	raise RuntimeError(f"Tablet raise: no wrist candidate put the screen in view: {tried}")


def right_ready(bpy, rig):
	"""Right hand forward and low (weapon ready) through the IK target."""
	from mathutils import Vector
	target = rig.pose.bones["hand_ik_target_r"]
	rest = rig.data.bones["hand_ik_target_r"].matrix_local
	from_axes = (rest.to_3x3().col[1], rest.to_3x3().col[2])
	fingers = Vector((-0.25, 0.9, 0.2)).normalized()
	palm = Vector((-0.9, -0.1, 0.25)).normalized()
	target.matrix = pm02.pose_matrix_like(rest, from_axes, (fingers, palm), Vector((0.2, 0.42, 1.40)))
	for name in ("RightLowerArm", "RightHand"):
		for constraint in rig.pose.bones[name].constraints:
			if constraint.name.startswith("IK_hand"):
				constraint.influence = 1.0
	bpy.context.view_layer.update()
	head = pm02.frame_of(rig, "RightHand")[0]
	error = (head - Vector((0.2, 0.42, 1.40))).length
	require(error < 0.01, f"Right ready pose misses its IK target by {error:.3f} m")
	return {"wrist_target": [0.2, 0.42, 1.4], "hand_error_m": round(error, 4)}


def skin_check(bpy, obj, rest, edges, lengths, label):
	"""Edge stretch under a pose (pm02 limits), ignoring sub 3 mm slivers from the cut loops."""
	evaluated = obj.evaluated_get(bpy.context.evaluated_depsgraph_get())
	mesh = evaluated.to_mesh()
	try:
		require(len(mesh.vertices) == len(rest), "Skinning changed vertex count")
		positions = [v.co.copy() for v in mesh.vertices]
		require(all(math.isfinite(c) for p in positions for c in p), f"{label}: non-finite vertex")
		low, high, bad, worst = 10.0, 0.0, 0, None
		for (a, b), length in zip(edges, lengths):
			if length < 0.003:
				continue
			ratio = (positions[b] - positions[a]).length / length
			if ratio > high:
				worst = rest[a]
			low, high = min(low, ratio), max(high, ratio)
			bad += not (0.2 < ratio < 2.2)
		stats = {"min_edge_ratio": round(low, 3), "max_edge_ratio": round(high, 3), "outlier_edges": bad,
			"worst_at_rest": [round(c, 3) for c in worst] if worst else None, "max_move_m": round(
				max((p - r).length for p, r in zip(positions, rest)), 3)}
		require(low > 0.08 and high < 3.0 and bad <= len(edges) // 500, f"{label}: skin deformation failed {stats}")
		return stats
	finally:
		evaluated.to_mesh_clear()


def pose_tests(bpy, rig, lod0, anchor):
	rest = [v.co.copy() for v in lod0.data.vertices]
	edges = [(e.vertices[0], e.vertices[1]) for e in lod0.data.edges]
	lengths = [(rest[b] - rest[a]).length for a, b in edges]
	results = {}
	for tag in ("r", "l"):
		try:
			result = pm02.wall_run_pose(bpy, rig, tag)
			result["skin"] = skin_check(bpy, lod0, rest, edges, lengths, "wallrun_" + tag)
			results["wallrun_hand_" + tag] = result
			log(f"WALLRUN {tag.upper()} OK:", result)
		finally:
			pm02.reset_pose(bpy, rig)
	try:
		result = tablet_raise(bpy, rig, anchor)
		result["skin"] = skin_check(bpy, lod0, rest, edges, lengths, "tablet_raise")
		results["tablet_raise"] = result
		log("TABLET RAISE OK:", result)
		results["right_ready"] = right_ready(bpy, rig)
		results["right_ready"]["skin"] = skin_check(bpy, lod0, rest, edges, lengths, "fp_ready")
	finally:
		pm02.reset_pose(bpy, rig)
	return results


def preview_scene(bpy, wall_x=None):
	made = []
	scene = bpy.context.scene
	world = scene.world or bpy.data.worlds.new("fp_world")
	scene.world = world
	try:
		world.use_nodes = True
	except Exception:
		pass
	background = world.node_tree.nodes.get("Background")
	background.inputs["Color"].default_value = (0.085, 0.09, 0.095, 1.0)
	background.inputs["Strength"].default_value = 1.0
	concrete, tree, bsdf = new_material(bpy, "fp_preview_concrete")
	bsdf.inputs["Base Color"].default_value = (0.16, 0.16, 0.155, 1.0)
	bsdf.inputs["Roughness"].default_value = 0.92

	def plane(name, size, location, rotation):
		mesh = bpy.data.meshes.new(name)
		half = size / 2
		mesh.from_pydata([(-half, -half, 0), (half, -half, 0), (half, half, 0), (-half, half, 0)], [], [(0, 1, 2, 3)])
		mesh.materials.append(concrete)
		obj = bpy.data.objects.new(name, mesh)
		obj.location, obj.rotation_euler = location, rotation
		scene.collection.objects.link(obj)
		made.append(obj)

	plane("fp_prev_floor", 30, (0, 0, 0), (0, 0, 0))
	plane("fp_prev_back", 30, (0, 4.0, 0), (math.pi / 2, 0, 0))
	if wall_x is not None:
		plane("fp_prev_wall", 6, (wall_x + 0.003, 0.5, 1.5), (0, math.pi / 2, 0))

	def light(name, location, target, energy, size, color=(1.0, 0.97, 0.92)):
		from mathutils import Vector
		data = bpy.data.lights.new(name, "AREA")
		data.energy, data.size, data.color = energy, size, color
		obj = bpy.data.objects.new(name, data)
		obj.location = location
		obj.rotation_euler = (Vector(target) - Vector(location)).to_track_quat("-Z", "Y").to_euler()
		scene.collection.objects.link(obj)
		made.append(obj)

	light("fp_prev_key", (-0.8, -0.6, 2.6), (0.0, 0.35, 1.4), 40, 1.6)
	light("fp_prev_fill", (1.2, 0.8, 1.8), (0.0, 0.35, 1.4), 9, 2.0, (0.85, 0.9, 1.0))
	light("fp_prev_bounce", (0.0, 1.2, 0.3), (0.0, 0.3, 1.4), 4, 2.0)
	return made


def render_fp(bpy, rig, objects, path, yaw_deg, pitch_deg, wall_x=None):
	from mathutils import Euler, Vector
	scene = bpy.context.scene
	made = preview_scene(bpy, wall_x)
	keep = set(objects) | set(made)
	for obj in scene.objects:
		obj.hide_render = obj not in keep
	data = bpy.data.cameras.new("fp_prev_cam")
	data.lens, data.sensor_width, data.sensor_fit = 22.0, 36.0, "HORIZONTAL"
	data.clip_start = 0.01
	camera = bpy.data.objects.new("fp_prev_cam", data)
	scene.collection.objects.link(camera)
	eye = rig.matrix_world @ rig.data.bones["camera_socket"].head_local
	forward = Euler((math.radians(pitch_deg), 0.0, math.radians(-yaw_deg)), "XYZ").to_matrix() @ Vector((0, 1, 0))
	camera.location = eye
	camera.rotation_euler = forward.to_track_quat("-Z", "Y").to_euler()
	scene.camera = camera
	scene.render.resolution_x, scene.render.resolution_y = 1280, 720
	scene.render.resolution_percentage = 100
	scene.render.image_settings.file_format = "PNG"
	scene.cycles.samples = 64
	scene.cycles.use_denoising = True
	try:
		scene.view_settings.view_transform = "AgX"
	except Exception:
		pass
	scene.render.filepath = str(path)
	try:
		bpy.ops.render.render(write_still=True)
	finally:
		for obj in made + [camera]:
			bpy.data.objects.remove(obj)
		for obj in scene.objects:
			obj.hide_render = obj.name == "base_body"
	require(Path(path).is_file(), f"Preview not written: {path}")
	return str(path)


# ---------------------------------------------------------------------------------------------
# Headless Godot import check
# ---------------------------------------------------------------------------------------------

GODOT_CHECK = r'''extends SceneTree

func fail(message: String) -> void:
	printerr("PM05 FAIL: " + message)
	quit(1)

func _initialize() -> void:
	call_deferred("run_checks")

func surface_info(node: Node) -> Dictionary:
	var mesh = node.get("mesh")
	var info := {"tris": 0, "materials": [], "color": true, "skinned": node.get("skin") != null}
	if mesh == null:
		return info
	for index in range(mesh.get_surface_count()):
		var arrays: Array
		var material: Material
		if mesh is ImporterMesh:
			arrays = mesh.get_surface_arrays(index)
			material = mesh.get_surface_material(index)
		else:
			arrays = mesh.surface_get_arrays(index)
			material = mesh.surface_get_material(index)
		var indices = arrays[Mesh.ARRAY_INDEX]
		var count: int = indices.size() if indices != null else arrays[Mesh.ARRAY_VERTEX].size()
		info["tris"] += count / 3
		info["materials"].append(material.resource_name if material != null else "")
		if arrays[Mesh.ARRAY_COLOR] == null:
			info["color"] = false
	return info

func run_checks() -> void:
	var args := OS.get_cmdline_user_args()
	var spec = JSON.parse_string(FileAccess.get_file_as_string(args[0]))
	var document := GLTFDocument.new()
	var state := GLTFState.new()
	var error := document.append_from_file(args[1], state)
	if error != OK:
		fail("GLB import failed: " + str(error))
		return
	var scene := document.generate_scene(state)
	if scene == null:
		fail("GLB scene is null")
		return
	root.add_child(scene)
	await process_frame
	await process_frame
	var skeletons: Array = []
	var meshes := {}
	var anchor: Node3D = null
	var pending: Array[Node] = [scene]
	while not pending.is_empty():
		var node: Node = pending.pop_back()
		if node is Skeleton3D:
			skeletons.append(node)
		if node is MeshInstance3D or node is ImporterMeshInstance3D:
			meshes[String(node.name)] = node
		if String(node.name) == "ScreenAnchor":
			anchor = node
		for child in node.get_children():
			pending.append(child)
	if skeletons.size() != 1:
		fail("Expected one Skeleton3D, got %d" % skeletons.size())
		return
	var skeleton: Skeleton3D = skeletons[0]
	for bone in spec["bones"]:
		if skeleton.find_bone(bone) < 0:
			fail("Missing bone " + bone)
			return
	print("PM05 SKELETON OK: %d bones, sockets %s" % [skeleton.get_bone_count(), ",".join(spec["sockets"])])
	var screen_seen := false
	for lod in spec["lods"]:
		if not meshes.has(lod):
			fail("Missing mesh " + lod + " in " + str(meshes.keys()))
			return
		var info: Dictionary = surface_info(meshes[lod])
		if not info["skinned"] or info["tris"] != int(spec["lods"][lod]):
			fail("%s: skinned %s, %d tris, want %d" % [lod, info["skinned"], info["tris"], int(spec["lods"][lod])])
			return
		if not info["color"]:
			fail(lod + " has no COLOR_0 team mask")
			return
		if not info["materials"].has("tablet_screen") or not info["materials"].has("team_emissive"):
			fail(lod + " surfaces " + str(info["materials"]))
			return
		screen_seen = true
		print("PM05 LOD OK: %s %d tris, surfaces %s" % [lod, info["tris"], ",".join(info["materials"])])
	if anchor == null or not screen_seen:
		fail("ScreenAnchor missing")
		return
	var parent := anchor.get_parent()
	var mount := skeleton.find_bone("tablet_mount")
	var mount_origin := (skeleton.global_transform * skeleton.get_bone_global_pose(mount)).origin
	var distance := anchor.global_position.distance_to(mount_origin)
	if not (parent is BoneAttachment3D) or String(parent.get("bone_name")) != "tablet_mount" or distance > 0.06:
		fail("ScreenAnchor not on tablet_mount (parent %s, %.3f m)" % [parent.get_class(), distance])
		return
	var mount_normal := (skeleton.global_transform.basis * skeleton.get_bone_global_pose(mount).basis).y.normalized()
	var facing := anchor.global_transform.basis.z.normalized().dot(mount_normal)
	print("PM05 SCREEN ANCHOR OK: on BoneAttachment3D tablet_mount, %.3f m above the mount, +Z vs mount normal %.3f" % [distance, facing])
	quit(0)
'''


def godot_check(executable, glb, spec, log_path):
	require(Path(executable).is_file(), f"Headless Godot is missing: {executable}")
	with tempfile.TemporaryDirectory(prefix="kinetic_pm05_") as folder:
		folder = Path(folder)
		(folder / "project.godot").write_text("config_version=5\n", encoding="utf-8")
		(folder / "check_fp_arms.gd").write_text(GODOT_CHECK, encoding="utf-8")
		(folder / "spec.json").write_text(json.dumps(spec), encoding="utf-8")
		command = [str(executable), "--headless", "--path", str(folder), "--log-file", str(folder / "godot.log"),
			"--script", str(folder / "check_fp_arms.gd"), "--", str(folder / "spec.json"), str(glb)]
		result = subprocess.run(command, capture_output=True, text=True, timeout=300,
			creationflags=getattr(subprocess, "CREATE_NO_WINDOW", 0))
		text = result.stdout + result.stderr
		print(text, end="")
		Path(log_path).write_text(text, encoding="utf-8")
		require(result.returncode == 0 and "SCRIPT ERROR" not in text and "Parse Error" not in text
			and "PM05 SCREEN ANCHOR OK" in text, "Headless Godot import check failed")
		return [line for line in text.splitlines() if line.startswith("PM05")]


# ---------------------------------------------------------------------------------------------

def build(args, data, out):
	import bpy
	import bmesh
	import numpy as np
	import kinetic_lib as kl
	source = pm02.external_path(args.source)
	require(source.is_file(), f"pm02 rig is missing: {source}")
	rig_manifest = json.loads(source.with_suffix(".json").read_text(encoding="utf-8"))
	rig, body = open_rig(bpy, source)
	images = make_images(bpy, np, args.tex)
	mats = make_materials(bpy, images)
	arms, frames, skin_info = cut_arms(bpy, bmesh, body, rig, mats)
	gear, notes = build_gear(bpy, bmesh, np, rig, arms, frames, mats)
	band = split_band(bpy, bmesh, arms)
	assign_uvs(bpy, [arms] + gear)
	lods = build_lods(bpy, bmesh, np, rig, arms, band, gear)
	anchor = make_anchor(bpy, rig, notes)
	lod0 = lods["fp_arms_LOD0"]["object"]
	tris0 = lods["fp_arms_LOD0"]["tris"]
	require(7500 <= tris0 <= 11000, f"LOD0 is {tris0} tris, want about 8k to 10k")
	poses = pose_tests(bpy, rig, lod0, anchor)
	pm02.reset_pose(bpy, rig)

	out.mkdir(parents=True, exist_ok=True)
	blend, glb = out / "fp_arms.blend", out / "fp_arms.glb"
	lod_objects = [lods[name]["object"] for name in ("fp_arms_LOD0", "fp_arms_LOD1", "fp_arms_LOD2")]
	bpy.context.preferences.filepaths.save_version = 0
	bpy.ops.wm.save_as_mainfile(filepath=str(blend), check_existing=False)
	colour_option = export_glb(bpy, glb, [rig] + lod_objects + [anchor])
	glb_tris, materials, glb_images, joint_count = inspect_glb(glb, data, lods)
	log(f"GLB OK: {glb_tris}, {joint_count} joints, materials {materials}, images {glb_images}")

	manifest = {"name": "fp_arms", "kind": "fp_arms", "job": "pm05b", "profile": data["profile"],
		"skeleton": "pm02 player_rigged (56 humanoid + camera_socket, weapon_r, weapon_l, tablet_mount "
			"+ hand_ik_target_l/r, elbow_pole_l/r)", "total_bone_count": joint_count,
		"sockets": sorted(pm02.SOCKETS), "helpers": sorted(pm02.HELPERS),
		"lods": {name: {k: v for k, v in info.items() if k != "object"} for name, info in lods.items()},
		"tris_per_lod": {name.split("_")[-1]: info["tris"] for name, info in lods.items()},
		"tris": tris0, "budget": {"arms_target": "8k to 10k", "arms_plus_carbine_max": 20000,
			"brief_4k_ceiling_arms_with_tablet": 25000, "lods": "about 50 and 15 percent"},
		"materials": materials, "texture_sizes": {name: list(img.size) for name, img in images.items()},
		"glb_images": glb_images,
		"team_mask": "COLOR_0 red channel = 1 on team_emissive faces (thin bands: upper arms near the shoulder "
			"and forearm sleeves), 0 elsewhere",
		"godot_note": "Godot turns on vertex_color_use_as_albedo for primitives with COLOR_0; the pm06 "
			"team material override must turn it off and read COLOR.r as the team mask",
		"tablet": notes["tablet"], "screen_anchor": notes["screen_anchor"],
		"screen_material": "tablet_screen (neutral, UV 0..1 over the 16:10 screen)",
		"missing_dependencies": [d for d, ok in (("pm03 gear (gloves, sleeves and plates built here)", False),
			("pm04 tablet.glb (placeholder built here)", TABLET_GLB.is_file())) if not ok],
		"skin": skin_info, "pose_tests": poses,
		"animation_support": {"ik": "IK chain 2 on Left/RightLowerArm to hand_ik_target_l/r with elbow_pole_l/r, "
			"hand rotation copied from the target (influence 0 at rest); place the target on a wall plane with "
			"bone +Z into the wall", "blend_actions": [a.name for a in bpy.data.actions],
			"tablet_raise": "FK on LeftUpperArm/LeftLowerArm, forearm roll puts ScreenAnchor +Z toward camera_socket"},
		"source": rig_manifest.get("source"), "license": rig_manifest.get("license"),
		"source_rig_sha256": hashlib.sha256(source.read_bytes()).hexdigest(),
		"date": datetime.now(timezone.utc).date().isoformat(), "glb": str(glb), "blend": str(blend),
		"vertex_colour_export": colour_option, "godot_import": "not_run", "preview": "not_rendered"}
	manifest_path = out / "fp_arms.json"
	manifest_path.write_text(json.dumps(manifest, indent=2, default=str) + "\n", encoding="utf-8")

	# Previews: first person camera with the left tablet raised, a right hand wall plant, and a rest still.
	kl.setup_cycles(samples=64, cpu=args.cpu, res=1024)
	old_git_info = kl._git_info
	kl._git_info = lambda: {"branch": "", "commit": ""}
	try:
		tablet_raise(bpy, rig, anchor)
		right_ready(bpy, rig)
		preview = render_fp(bpy, rig, [lod0], out / "fp_arms_preview.png", yaw_deg=0, pitch_deg=-28)
		pm02.reset_pose(bpy, rig)
		pm02.wall_run_pose(bpy, rig, "r")
		wall = render_fp(bpy, rig, [lod0], out / "fp_arms_wallrun_preview.png", yaw_deg=62, pitch_deg=-10,
			wall_x=0.5)
		pm02.reset_pose(bpy, rig)
		rig.rotation_euler.z = math.pi
		bpy.context.scene.view_settings.exposure = -1.0
		bpy.context.view_layer.update()
		rest = kl.render_preview([lod0], "fp_arms_rest_preview", "", str(out), manifest, "pm05b", size=1024)
	finally:
		pm02.reset_pose(bpy, rig)
		rig.rotation_euler.z = 0.0
		kl._git_info = old_git_info
		bpy.context.view_layer.update()
	manifest["preview"] = preview
	manifest["wallrun_preview"] = wall
	manifest["rest_preview"] = rest["image"]
	spec = {"bones": sorted(set(data["bone_map"].values()) | pm02.SOCKETS | pm02.HELPERS),
		"sockets": sorted(pm02.SOCKETS), "lods": {name: info["tris"] for name, info in lods.items()}}
	lines = godot_check(args.godot, glb, spec, out / "fp_arms_godot.log")
	manifest["godot_import"] = {"status": "passed", "godot": "4.8.stable headless", "lines": lines,
		"log": str(out / "fp_arms_godot.log")}
	missing = ", ".join(manifest["missing_dependencies"]) or "none"
	manifest["suggested_commit_message"] = (
		f"pm05b: fp arms LOD0 {tris0} / LOD1 {lods['fp_arms_LOD1']['tris']} / LOD2 {lods['fp_arms_LOD2']['tris']} tris, "
		f"{joint_count} bones, left wrist tablet; missing: {missing}; preview {preview}")
	manifest_path.write_text(json.dumps(manifest, indent=2, default=str) + "\n", encoding="utf-8")
	log(f"EXPORTED: {glb}")
	print("PREVIEW", preview)
	print("WALLRUN PREVIEW", wall)
	print("REST PREVIEW", rest["image"])


def main():
	parser = argparse.ArgumentParser(description=__doc__)
	parser.add_argument("--source", type=Path, default=OUTPUT / "player_rigged.blend")
	parser.add_argument("--out", type=Path, default=OUTPUT)
	parser.add_argument("--bone-map", type=Path, default=pm02.MAP_PATH)
	parser.add_argument("--godot", type=Path, default=GODOT)
	parser.add_argument("--tex", type=int, choices=(1024, 2048), default=TEX)
	parser.add_argument("--res", type=int, default=1024)
	parser.add_argument("--cpu", action="store_true")
	argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
	args = parser.parse_args(argv)
	data = pm02.read_map(args.bone_map.resolve())
	build(args, data, pm02.external_path(args.out))


if __name__ == "__main__":
	try:
		main()
	except Exception as error:
		import traceback
		traceback.print_exc()
		print("PM05 FAILED:", error, file=sys.stderr)
		raise SystemExit(1) from error
