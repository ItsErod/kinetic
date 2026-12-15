"""KINETIC contractor soldier kit, fitted to the UE5 mannequin (Manny) so the engine's rifle animations and PA_Mannequin
ragdoll work unchanged.

  blender --background --factory-startup --python build_soldier.py -- --manny <SKM_Manny_Simple.fbx> --out <dir> [--render]

Design decisions (docs/DESIGN_DECISIONS.md, Dec 15 2026):
  - modern helmet with goggles and a balaclava (no sealed visor), both teams
  - team shown by coloured armbands and a helmet band (slot M_Team, tinted in engine), no glow strips
  - MultiCam style camo uniform and plate carrier for both teams

Output in --out:
  SKM_Soldier.fbx        skinned to the Manny skeleton (import with Skeleton = SK_Mannequin)
  tex/*.png              baked albedo and normal maps for the body halves and the gear
  soldier.json           slot names, texture files, triangle counts
  renders/*.png          with --render, Cycles previews (red and blue)

All geometry is procedural. Coordinates in meters, Z up, the mannequin faces -Y.
"""
import argparse
import json
import math
import os
import sys
import time

import bmesh
import bpy
from mathutils import Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import kinetic_lib as kl  # noqa: E402

argv = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
ap = argparse.ArgumentParser()
ap.add_argument('--manny', required=True)
ap.add_argument('--out', required=True)
ap.add_argument('--tex', type=int, default=2048)
ap.add_argument('--render', action='store_true')
ap.add_argument('--samples', type=int, default=96)
ap.add_argument('--res', type=int, default=1280)
A = ap.parse_args(argv)
T0 = time.time()
OUT = os.path.abspath(A.out)
TEX = os.path.join(OUT, 'tex')
os.makedirs(TEX, exist_ok=True)

# ---------------------------------------------------------------- scene and mannequin
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.fbx(filepath=A.manny)
arm = next(o for o in bpy.context.scene.objects if o.type == 'ARMATURE')
body = next(o for o in bpy.context.scene.objects if o.type == 'MESH')
holder = arm.parent
# Bake the FBX unit empty (scale 0.01) into the armature and mesh so everything is plain meters.
for o in (arm, body):
    mw = o.matrix_world.copy()
    o.parent = None if o is arm else o.parent
    o.matrix_world = mw
if holder is not None:
    bpy.data.objects.remove(holder)
kl._select([arm, body])
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
body.parent = arm
arm.name = 'Armature'      # UE skips an FBX node called Armature
# Blender's FBX import turns Manny's "root" bone into the armature object, so the bone tree starts at pelvis and UE
# cannot merge it into SK_Mannequin. Put a real root bone back at the origin (identity, like the engine's).
if 'root' not in arm.data.bones:
    kl._select([arm])
    bpy.ops.object.mode_set(mode='EDIT')
    eb = arm.data.edit_bones
    rb = eb.new('root')
    rb.head = (0.0, 0.0, 0.0)
    rb.tail = (0.0, 0.1, 0.0)
    rb.roll = 0.0
    for b in eb:
        if b.parent is None and b.name != 'root':
            b.parent = rb
    bpy.ops.object.mode_set(mode='OBJECT')
body.name = 'SKM_Soldier'


def bone_head(name):
    return arm.matrix_world @ arm.data.bones[name].head_local


VG = {g.name: g.index for g in body.vertex_groups}
BW = [body.matrix_world @ v.co for v in body.data.vertices]


def group_weight(v, names):
    s = 0.0
    for g in v.groups:
        n = body.vertex_groups[g.group].name
        if n in names:
            s += g.weight
    return s


def verts_of(names, wmin=0.5):
    out = []
    for v in body.data.vertices:
        if group_weight(v, names) >= wmin:
            out.append(BW[v.index])
    return out


# ---------------------------------------------------------------- materials
def lin(hexs):
    h = hexs.lstrip('#')
    c = [int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4)]
    return tuple(((x / 12.92) if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4) for x in c) + (1.0,)


CAMO = {  # MultiCam style palette (approximate, original pattern)
    'base': lin('#9C8C6C'), 'green': lin('#6F7048'), 'brown': lin('#6A4C33'),
    'dark': lin('#3E3125'), 'cream': lin('#BEB28F'),
}


def camo_tree(mat, scale=1.0, with_regions=False):
    """Procedural MultiCam style camo in object space, plus fabric bump. Regions (balaclava, gloves, boots) come from a
    color attribute on the body."""
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    out = nt.nodes.new('ShaderNodeOutputMaterial')
    bsdf = nt.nodes.new('ShaderNodeBsdfPrincipled')
    nt.links.new(bsdf.outputs[0], out.inputs[0])
    tc = nt.nodes.new('ShaderNodeTexCoord')
    # Stretch vertically a little: MultiCam reads as upright brush strokes.
    mp = nt.nodes.new('ShaderNodeMapping')
    mp.inputs['Scale'].default_value = (1.0 * scale, 1.0 * scale, 0.62 * scale)
    nt.links.new(tc.outputs['Object'], mp.inputs[0])

    def blob(sc, thr, soft, seed, detail=3.0, distort=0.6):
        n = nt.nodes.new('ShaderNodeTexNoise')
        n.inputs['Scale'].default_value = sc
        n.inputs['Detail'].default_value = detail
        n.inputs['Roughness'].default_value = 0.55
        n.inputs['Distortion'].default_value = distort
        off = nt.nodes.new('ShaderNodeVectorMath')
        off.operation = 'ADD'
        off.inputs[1].default_value = (seed * 7.13, seed * 3.31, seed * 1.79)
        nt.links.new(mp.outputs[0], off.inputs[0])
        nt.links.new(off.outputs[0], n.inputs['Vector'])
        r = nt.nodes.new('ShaderNodeMapRange')
        r.inputs['From Min'].default_value = thr - soft
        r.inputs['From Max'].default_value = thr + soft
        nt.links.new(n.outputs['Fac'], r.inputs['Value'])
        return r.outputs['Result']

    def mix(fac, a, b):
        m = nt.nodes.new('ShaderNodeMix')
        m.data_type = 'RGBA'
        nt.links.new(fac, m.inputs['Factor'])
        for sock, val in ((m.inputs[6], a), (m.inputs[7], b)):
            if isinstance(val, tuple):
                sock.default_value = val
            else:
                nt.links.new(val, sock)
        return m.outputs[2]

    c = mix(blob(5.5, 0.50, 0.03, 1.3), CAMO['base'], CAMO['green'])
    c = mix(blob(7.0, 0.58, 0.025, 4.1), c, CAMO['brown'])
    c = mix(blob(9.0, 0.63, 0.02, 7.7, 4.0, 0.9), c, CAMO['dark'])
    c = mix(blob(14.0, 0.66, 0.02, 2.9), c, CAMO['cream'])
    # Fabric: weave and slight dirt variation.
    weave = nt.nodes.new('ShaderNodeTexNoise')
    weave.inputs['Scale'].default_value = 900.0
    weave.inputs['Detail'].default_value = 1.0
    nt.links.new(tc.outputs['Object'], weave.inputs['Vector'])
    dirt = nt.nodes.new('ShaderNodeTexNoise')
    dirt.inputs['Scale'].default_value = 3.0
    nt.links.new(tc.outputs['Object'], dirt.inputs['Vector'])
    shade = nt.nodes.new('ShaderNodeMapRange')
    shade.inputs['To Min'].default_value = 0.78
    shade.inputs['To Max'].default_value = 1.05
    nt.links.new(dirt.outputs['Fac'], shade.inputs['Value'])
    mul = nt.nodes.new('ShaderNodeMix')
    mul.data_type = 'RGBA'
    mul.blend_type = 'MULTIPLY'
    mul.inputs['Factor'].default_value = 1.0
    nt.links.new(c, mul.inputs[6])
    nt.links.new(shade.outputs['Result'], mul.inputs[7])
    col = mul.outputs[2]

    if with_regions:
        attr = nt.nodes.new('ShaderNodeAttribute')
        attr.attribute_type = 'GEOMETRY'
        attr.attribute_name = 'kin_region'
        sep = nt.nodes.new('ShaderNodeSeparateColor')
        nt.links.new(attr.outputs['Color'], sep.inputs[0])
        # R balaclava (black knit), G gloves (dark coyote), B boots (coyote leather).
        col = mix(sep.outputs[0], col, lin('#1E1E1C'))
        col = mix(sep.outputs[1], col, lin('#3B3328'))
        col = mix(sep.outputs[2], col, lin('#5E4A36'))
    nt.links.new(col, bsdf.inputs['Base Color'])
    bsdf.inputs['Roughness'].default_value = 0.88

    # Bump: wrinkles plus weave.
    wr = nt.nodes.new('ShaderNodeTexNoise')
    wr.inputs['Scale'].default_value = 22.0
    wr.inputs['Detail'].default_value = 6.0
    nt.links.new(tc.outputs['Object'], wr.inputs['Vector'])
    add = nt.nodes.new('ShaderNodeMath')
    add.operation = 'MULTIPLY_ADD'
    nt.links.new(weave.outputs['Fac'], add.inputs[0])
    add.inputs[1].default_value = 0.25
    nt.links.new(wr.outputs['Fac'], add.inputs[2])
    bump = nt.nodes.new('ShaderNodeBump')
    bump.inputs['Strength'].default_value = 0.35
    bump.inputs['Distance'].default_value = 0.004
    nt.links.new(add.outputs[0], bump.inputs['Height'])
    nt.links.new(bump.outputs[0], bsdf.inputs['Normal'])
    return mat


def flat_mat(name, color, rough=0.6, metal=0.0, emit=None):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes['Principled BSDF']
    b.inputs['Base Color'].default_value = color
    b.inputs['Roughness'].default_value = rough
    b.inputs['Metallic'].default_value = metal
    return m


# Body: keep the mannequin's two slots (their UVs overlap across slots), each gets its own baked texture.
body_mats = []
for slot in body.material_slots:
    want = slot.material.name if slot.material else 'M_Body'
    if slot.material:
        slot.material.name = want + '_src'
    m = bpy.data.materials.new(want)
    camo_tree(m, 1.0, with_regions=True)
    slot.material = m
    body_mats.append(m)

M_GEAR = camo_tree(bpy.data.materials.new('M_Gear'), 1.15)
M_HARD = flat_mat('M_Hard', lin('#242522'), 0.55)
M_LENS = flat_mat('M_Lens', lin('#1A140C'), 0.08, 0.3)
M_TEAM = flat_mat('M_Team', (0.75, 0.04, 0.03, 1.0), 0.7)

# Region colors on the body from the skin weights.
HEAD = {'head', 'neck_02', 'neck_01'}
HANDS = {g for g in VG if g.startswith(('hand_', 'index_', 'middle_', 'ring_', 'pinky_', 'thumb_'))}
FEET = {'foot_l', 'foot_r', 'ball_l', 'ball_r'}
ca = body.data.color_attributes.new('kin_region', 'FLOAT_COLOR', 'POINT')
for v in body.data.vertices:
    h = group_weight(v, HEAD)
    p = BW[v.index]
    # The balaclava covers the neck down to the collar.
    h = min(1.0, h + (1.0 if p.z > 1.52 and abs(p.x) < 0.11 else 0.0))
    g = group_weight(v, HANDS)
    f = group_weight(v, FEET) + (1.0 if p.z < 0.16 else 0.0)
    ca.data[v.index].color = (min(h, 1.0), min(g * 1.5, 1.0), min(f, 1.0), 1.0)

# ---------------------------------------------------------------- geometry helpers


def ellipse_ring(name, cx, cy, z, rx, ry, height, thick, mat, a0=0.0, a1=360.0, segs=48, tilt=0.0):
    """Band around Z: an elliptical strip (optionally partial, angles in degrees, 0 = +X, 270 = front -Y)."""
    bm = bmesh.new()
    full = abs(a1 - a0) >= 359.9
    n = segs if full else max(4, int(segs * abs(a1 - a0) / 360.0))
    rows = []
    for k in range(n + (0 if full else 1)):
        a = math.radians(a0 + (a1 - a0) * k / n)
        ring = []
        for (dz, dr) in ((-height / 2, 0.0), (height / 2, 0.0), (height / 2, thick), (-height / 2, thick)):
            x = cx + (rx + dr) * math.cos(a)
            y = cy + (ry + dr) * math.sin(a)
            ring.append(bm.verts.new((x, y, z + dz + tilt * math.sin(a))))
        rows.append(ring)
    m = len(rows)
    for i in range(m - (0 if full else 1)):
        r0, r1 = rows[i], rows[(i + 1) % m]
        for j in range(4):
            bm.faces.new((r0[j], r1[j], r1[(j + 1) % 4], r0[(j + 1) % 4]))
    if not full:
        bm.faces.new(rows[0][::-1])
        bm.faces.new(rows[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    ob = kl._link(name, bm)
    ob.data.materials.append(mat)
    return kl.finish(ob, 0.0015, 1)


def ring_around(name, a, b, t, radius, width, thick, mat, segs=32):
    """Band around the limb segment a->b at fraction t."""
    c = a.lerp(b, t)
    d = (b - a).normalized()
    ob = kl.cyl(name, radius + thick, width, 'Z', (0, 0, 0), mat, verts=segs, bevel=0.0)
    inner = kl.cyl(name + '_in', radius, width * 1.2, 'Z', (0, 0, 0), None, verts=segs, bevel=0.0)
    m = ob.modifiers.new('b', 'BOOLEAN')
    m.operation = 'DIFFERENCE'
    m.object = inner
    kl._apply_mod(ob, m)
    bpy.data.objects.remove(inner)
    ob.matrix_world = Matrix.Translation(c) @ d.to_track_quat('Z', 'Y').to_matrix().to_4x4()
    kl.apply_transforms(ob)
    kl._select([ob])
    bpy.ops.object.transform_apply(location=True)
    return kl.finish(ob, 0.002, 1)


def limb_radius(names, a, b, t, band=0.02):
    c = a.lerp(b, t)
    d = (b - a).normalized()
    ds = []
    for p in verts_of(names, 0.5):
        q = p - c
        if abs(q.dot(d)) < band:
            ds.append((q - d * q.dot(d)).length)
    if not ds:
        return 0.0
    ds.sort()
    return ds[int(len(ds) * 0.5)]


def bend(ob, angle_deg, axis='Z'):
    m = ob.modifiers.new('bend', 'SIMPLE_DEFORM')
    m.deform_method = 'BEND'
    m.deform_axis = axis
    m.angle = math.radians(angle_deg)
    kl._apply_mod(ob, m)
    return ob


# ---------------------------------------------------------------- helmet, goggles (rigid to head)
hc = Vector((0.0, -0.022, 1.705))
RX, RY, RZ = 0.128, 0.140, 0.126


def helmet_bottom(ang):
    """Height of the helmet edge (relative to its center) at azimuth ang; -90 deg is the front."""
    front = max(0.0, -math.sin(ang))
    back = max(0.0, math.sin(ang))
    return -0.045 + 0.062 * front ** 1.5 - 0.028 * back


bm = bmesh.new()
NA, NR = 64, 18
pole = bm.verts.new((0.0, 0.0, RZ))
rows = []
for i in range(1, NR + 1):
    row = []
    for j in range(NA):
        a = 2 * math.pi * j / NA
        lat_min = math.asin(max(-0.99, min(0.99, helmet_bottom(a) / RZ)))
        lat = math.pi / 2 + (lat_min - math.pi / 2) * (i / NR) ** 0.9
        row.append(bm.verts.new((RX * math.cos(lat) * math.cos(a), RY * math.cos(lat) * math.sin(a), RZ * math.sin(lat))))
    rows.append(row)
for j in range(NA):
    bm.faces.new((pole, rows[0][j], rows[0][(j + 1) % NA]))
for i in range(NR - 1):
    for j in range(NA):
        bm.faces.new((rows[i][j], rows[i + 1][j], rows[i + 1][(j + 1) % NA], rows[i][(j + 1) % NA]))
bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
shell = kl._link('helmet_shell', bm, hc)
shell.data.materials.append(M_GEAR)
m = shell.modifiers.new('s', 'SOLIDIFY')
m.thickness = 0.013
m.offset = 1.0
kl._apply_mod(shell, m)
kl.finish(shell, 0.003, 2)

head_parts = [shell]
# Team helmet band, just above the brow line.
head_parts.append(ellipse_ring('helmet_band', hc.x, hc.y, hc.z + 0.040, 0.1255, 0.1375, 0.026, 0.006, M_TEAM, tilt=-0.012))
# Side rails and the NVG shroud.
for s in (-1, 1):
    head_parts.append(kl.box('helmet_rail_%d' % s, (0.012, 0.085, 0.017), (s * 0.133, hc.y + 0.01, hc.z + 0.005), M_HARD, bevel=0.002, segs=1))
head_parts.append(kl.box('helmet_shroud', (0.045, 0.016, 0.034), (0.0, hc.y - 0.146, hc.z + 0.072), M_HARD, (math.radians(-20), 0, 0), bevel=0.003, segs=1))
# Goggles: frame across the eyes, lens, and the strap around the helmet sides and back.
gz = 1.690
head_parts.append(ellipse_ring('goggle_frame', 0.0, hc.y + 0.006, gz, 0.118, 0.131, 0.052, 0.014, M_HARD, 215, 325, 64))
head_parts.append(ellipse_ring('goggle_lens', 0.0, hc.y + 0.006, gz + 0.001, 0.131, 0.1445, 0.036, 0.003, M_LENS, 222, 318, 64))
head_parts.append(ellipse_ring('goggle_strap', 0.0, hc.y, gz + 0.004, 0.1335, 0.1455, 0.024, 0.004, M_HARD, -40, 220, 48))
helmet = kl.join(head_parts, 'kit_head')

# ---------------------------------------------------------------- plate carrier and pouches (skinned from the body)
gear = []
front = kl.box('plate_front', (0.27, 0.034, 0.30), (0.0, -0.183, 1.275), M_GEAR, (math.radians(-5), 0, 0), bevel=0.012, segs=2)
bend(front, -32, 'Z')
gear.append(front)
back = kl.box('plate_back', (0.28, 0.034, 0.32), (0.0, 0.158, 1.275), M_GEAR, (math.radians(6), 0, 0), bevel=0.012, segs=2)
bend(back, 30, 'Z')
gear.append(back)
gear.append(ellipse_ring('cummerbund', 0.0, -0.035, 1.165, 0.158, 0.138, 0.13, 0.018, M_GEAR, 0, 360, 48))
for s in (-1, 1):
    x = s * 0.092
    gear.append(kl.box('strap_f%d' % s, (0.052, 0.018, 0.11), (x, -0.153, 1.445), M_GEAR, (math.radians(-18), 0, 0), bevel=0.004, segs=1))
    gear.append(kl.box('strap_t%d' % s, (0.052, 0.19, 0.018), (x, 0.012, 1.505), M_GEAR, bevel=0.004, segs=1))
    gear.append(kl.box('strap_b%d' % s, (0.052, 0.018, 0.10), (x, 0.142, 1.45), M_GEAR, (math.radians(15), 0, 0), bevel=0.004, segs=1))
# Three rifle mag pouches with flaps, and a utility pouch above them.
for i, x in enumerate((-0.074, 0.0, 0.074)):
    gear.append(kl.box('pouch_%d' % i, (0.066, 0.042, 0.115), (x, -0.222, 1.185), M_GEAR, bevel=0.008, segs=2))
    gear.append(kl.box('flap_%d' % i, (0.07, 0.046, 0.03), (x, -0.224, 1.248), M_GEAR, bevel=0.006, segs=2))
    gear.append(kl.box('flaptab_%d' % i, (0.022, 0.006, 0.02), (x, -0.248, 1.232), M_HARD, bevel=0.002, segs=1))
gear.append(kl.box('admin_pouch', (0.17, 0.03, 0.075), (0.0, -0.212, 1.345), M_GEAR, bevel=0.008, segs=2))
gear.append(kl.box('radio_pouch', (0.06, 0.045, 0.13), (-0.155, 0.03, 1.17), M_GEAR, bevel=0.008, segs=2))
gear.append(kl.box('radio', (0.04, 0.03, 0.05), (-0.157, 0.03, 1.255), M_HARD, bevel=0.004, segs=1))
gear.append(kl.cyl('antenna', 0.004, 0.16, 'Z', (-0.162, 0.035, 1.36), M_HARD, verts=8, bevel=0.0))
gear.append(kl.box('hydration', (0.2, 0.045, 0.24), (0.0, 0.198, 1.285), M_GEAR, (math.radians(6), 0, 0), bevel=0.014, segs=2))
# Belt with a dump pouch.
gear.append(ellipse_ring('belt', 0.0, -0.02, 0.985, 0.17, 0.128, 0.045, 0.012, M_GEAR, 0, 360, 48))
gear.append(kl.box('dump_pouch', (0.08, 0.06, 0.1), (0.17, 0.05, 0.95), M_GEAR, bevel=0.012, segs=2))

# Team armbands on both upper arms, sized to the arm.
for side in ('l', 'r'):
    ua, la = bone_head('upperarm_' + side), bone_head('lowerarm_' + side)
    r = limb_radius({'upperarm_twist_01_' + side, 'upperarm_twist_02_' + side}, ua, la, 0.5) or 0.055
    gear.append(ring_around('armband_' + side, ua, la, 0.5, r + 0.002, 0.055, 0.005, M_TEAM))
    # Knee pads on the front of the knee.
    th, kn = bone_head('thigh_' + side), bone_head('calf_' + side)
    s = 1 if side == 'l' else -1
    pad = kl.box('kneepad_' + side, (0.10, 0.032, 0.12), (kn.x, kn.y - 0.088, kn.z + 0.005), M_HARD, bevel=0.012, segs=2)
    bend(pad, 50, 'Z')
    gear.append(pad)
    an = bone_head('foot_' + side)
    kr = limb_radius({'calf_' + side, 'calf_twist_01_' + side}, kn, an, 0.1) or 0.06
    gear.append(ring_around('kneestrap_' + side, kn, an, 0.1, kr + 0.002, 0.022, 0.004, M_HARD))

# Wrist tablet on the left forearm, on the back of the wrist.
la, ha = bone_head('lowerarm_l'), bone_head('hand_l')
d = (ha - la).normalized()
c = la.lerp(ha, 0.62)
r = limb_radius({'lowerarm_twist_01_l', 'lowerarm_twist_02_l', 'lowerarm_l'}, la, ha, 0.62) or 0.045
out = d.cross(Vector((0, 0, 1))).normalized()
if out.x < 0:
    out = -out
up = (Vector((0, 0, 1)) - d * d.z).normalized()
n = (up * 0.6 + out * 0.4).normalized()
tab = kl.box('wrist_tablet', (0.07, 0.012, 0.095), (0, 0, 0), M_HARD, bevel=0.004, segs=1)
screen = kl.box('wrist_screen', (0.058, 0.003, 0.075), (0, -0.0065, 0), M_LENS, bevel=0.0, segs=1)
tabj = kl.join([tab, screen], 'wrist_tablet')
basis = Matrix((n.cross(d).normalized(), -n, d)).transposed().to_4x4()
tabj.matrix_world = Matrix.Translation(c + n * (r + 0.008)) @ basis
kl._select([tabj])
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
gear.append(tabj)

kit = kl.join(gear, 'kit_body')

# ---------------------------------------------------------------- UVs and bakes
kl.setup_cycles(samples=8, res=A.tex)
for o in (kit, helmet):
    kl.uv_unwrap(o, 'smart', A.tex, 8)
# helmet shares the gear texture space: put it in its own UV quarter by joining before unwrap
gearall = kl.join([kit, helmet], 'kit_gear_tmp')
kl.uv_unwrap(gearall, 'smart', A.tex, 8)


def bake_images(ob, mats, tag):
    """Albedo and tangent normal for one object; mats share the images."""
    res = {}
    for kind, btype, srgb in (('albedo', 'DIFFUSE', True), ('normal', 'NORMAL', False)):
        img = kl._new_image('%s_%s' % (tag, kind), A.tex, srgb)
        for m in mats:
            kl._target(m, img)
        kl._select([ob])
        if btype == 'DIFFUSE':
            bpy.ops.object.bake(type='DIFFUSE', pass_filter={'COLOR'}, margin=8)
        else:
            bpy.ops.object.bake(type='NORMAL', normal_space='TANGENT', margin=8)
        path = os.path.join(TEX, '%s_%s.png' % (tag, kind))
        img.filepath_raw = path
        img.file_format = 'PNG'
        img.save()
        res[kind] = os.path.basename(path)
        print('BAKED', tag, kind, round(time.time() - T0, 1), 's', flush=True)
    return res


# Gear camo only affects M_Gear faces; hard, lens and team faces keep flat colors in engine.
textures = {}
textures['M_Gear'] = bake_images(gearall, [M_GEAR, M_HARD, M_LENS, M_TEAM], 'soldier_gear')
# Body: one bake per slot, since the two slots' UVs overlap.
for i, m in enumerate(body_mats):
    others = [x for j, x in enumerate(body_mats) if j != i]
    # Temporarily give the other slot a throwaway target so it does not paint over this image.
    junk = kl._new_image('junk_%d' % i, 64, True)
    for o in others:
        kl._target(o, junk)
    tag = 'soldier_' + m.name.lower().replace('m_', 'body_')
    img_set = {}
    for kind, btype, srgb in (('albedo', 'DIFFUSE', True), ('normal', 'NORMAL', False)):
        img = kl._new_image('%s_%s' % (tag, kind), A.tex, srgb)
        kl._target(m, img)
        for o in others:
            kl._target(o, junk)
        kl._select([body])
        if btype == 'DIFFUSE':
            bpy.ops.object.bake(type='DIFFUSE', pass_filter={'COLOR'}, margin=8)
        else:
            bpy.ops.object.bake(type='NORMAL', normal_space='TANGENT', margin=8)
        path = os.path.join(TEX, '%s_%s.png' % (tag, kind))
        img.filepath_raw = path
        img.file_format = 'PNG'
        img.save()
        img_set[kind] = os.path.basename(path)
        print('BAKED', tag, kind, round(time.time() - T0, 1), 's', flush=True)
    textures[m.name] = img_set

# ---------------------------------------------------------------- skinning
gearall.name = 'kit_gear'
# Head kit is rigid on the head bone; everything else copies the body's weights from the nearest surface.
head_idx = set()
hb = bmesh.new()
hb.from_mesh(gearall.data)
hb.faces.ensure_lookup_table()
hb.free()
for g in list(gearall.vertex_groups):
    gearall.vertex_groups.remove(g)
dt = gearall.modifiers.new('dt', 'DATA_TRANSFER')
dt.object = body
dt.use_vert_data = True
dt.data_types_verts = {'VGROUP_WEIGHTS'}
dt.vert_mapping = 'POLYINTERP_NEAREST'
dt.layers_vgroup_select_src = 'ALL'
dt.layers_vgroup_select_dst = 'NAME'
kl._select([gearall])
bpy.ops.object.datalayout_transfer(modifier=dt.name)
kl._apply_mod(gearall, dt)
# Override: anything above the collar and near the head center goes 100 percent to the head bone.
headg = gearall.vertex_groups.get('head') or gearall.vertex_groups.new(name='head')
for v in gearall.data.vertices:
    p = gearall.matrix_world @ v.co
    if p.z > 1.60 and abs(p.x) < 0.2 and -0.25 < p.y < 0.2:
        for g in list(v.groups):
            gearall.vertex_groups[g.group].remove([v.index])
        headg.add([v.index], 1.0, 'REPLACE')
gearall.parent = arm
am = gearall.modifiers.new('Armature', 'ARMATURE')
am.object = arm

# ---------------------------------------------------------------- export
info = {
    'name': 'KINETIC contractor', 'slots': [s.material.name for s in body.material_slots if s.material] + [m.name for m in gearall.data.materials if m],
    'textures': textures,
    'tris': {'body': sum(len(p.vertices) - 2 for p in body.data.polygons), 'gear': sum(len(p.vertices) - 2 for p in gearall.data.polygons)},
}

if A.render:
    # Preview renders before the join so the rig stays in rest pose. Build a simple studio.
    sc = bpy.context.scene
    sc.cycles.samples = A.samples
    sc.render.resolution_x = A.res
    sc.render.resolution_y = A.res * 9 // 16 if False else A.res
    sc.view_settings.view_transform = 'AgX'
    try:
        sc.view_settings.look = 'AgX - Medium High Contrast'
    except Exception:
        pass
    # Use the baked textures on the gear so the preview shows what the engine gets.
    world = bpy.data.worlds.new('w')
    world.use_nodes = True
    world.node_tree.nodes['Background'].inputs[0].default_value = (0.02, 0.022, 0.026, 1)
    world.node_tree.nodes['Background'].inputs[1].default_value = 0.6
    sc.world = world
    bpy.ops.mesh.primitive_plane_add(size=8, location=(0, 0, 0))
    floor = bpy.context.object
    floor.data.materials.append(flat_mat('floor', (0.02, 0.02, 0.021, 1), 0.8))

    def light(name, loc, energy, size, color=(1, 1, 1)):
        ld = bpy.data.lights.new(name, 'AREA')
        ld.energy = energy
        ld.size = size
        ld.color = color
        lo = bpy.data.objects.new(name, ld)
        sc.collection.objects.link(lo)
        lo.location = loc
        tgt = Vector((0, 0, 1.1))
        lo.rotation_euler = (tgt - Vector(loc)).to_track_quat('-Z', 'Y').to_euler()
    light('key', (1.8, -2.4, 2.8), 380, 2.0, (1.0, 0.92, 0.82))
    light('fill', (-2.6, -1.6, 1.6), 90, 3.0, (0.8, 0.88, 1.0))
    light('rim', (-0.6, 2.6, 2.4), 400, 1.0)
    cam_d = bpy.data.cameras.new('cam')
    cam_d.lens = 50
    cam = bpy.data.objects.new('cam', cam_d)
    sc.collection.objects.link(cam)
    sc.camera = cam
    os.makedirs(os.path.join(OUT, 'renders'), exist_ok=True)
    for team, colr in (('red', (0.75, 0.04, 0.03, 1)), ('blue', (0.03, 0.12, 0.75, 1))):
        M_TEAM.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value = colr
        for vname, loc, tgt in (('front', (1.6, -3.6, 1.55), (0, 0, 0.95)), ('head', (0.55, -1.0, 1.75), (0, -0.02, 1.62))):
            cam.location = loc
            cam.rotation_euler = (Vector(tgt) - Vector(loc)).to_track_quat('-Z', 'Y').to_euler()
            sc.render.filepath = os.path.join(OUT, 'renders', 'soldier_%s_%s.png' % (vname, team))
            bpy.ops.render.render(write_still=True)
            print('RENDERED', sc.render.filepath, round(time.time() - T0, 1), 's', flush=True)
    bpy.data.objects.remove(floor)
    for o in [o for o in sc.objects if o.type in ('LIGHT', 'CAMERA')]:
        bpy.data.objects.remove(o)
    M_TEAM.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value = (1, 1, 1, 1)

# One UV layer for the whole mesh: the engine samples UV channel 0, and two differently named layers would leave the
# body and the gear each with an empty channel.
uvname = body.data.uv_layers[0].name
while len(gearall.data.uv_layers) > 1:
    gearall.data.uv_layers.remove(gearall.data.uv_layers[-1])
gearall.data.uv_layers[0].name = uvname
while len(body.data.uv_layers) > 1:
    body.data.uv_layers.remove(body.data.uv_layers[-1])
kl._select([body, gearall], active=body)
bpy.ops.object.join()
assert len(bpy.context.view_layer.objects.active.data.uv_layers) == 1, 'soldier should have one UV layer'
soldier = bpy.context.view_layer.objects.active
soldier.name = 'SKM_Soldier'
info['tris']['total'] = sum(len(p.vertices) - 2 for p in soldier.data.polygons)
fbx = os.path.join(OUT, 'SKM_Soldier.fbx')
# Export in centimeters: scene unit 0.01 and the rig scaled up 100x and applied, so no bone carries a scale.
# (Exporting a meter rig leaves a 0.01 scale on the root bone; the engine's animations then shrink the body 100x.)
soldier.parent = None
bpy.context.scene.unit_settings.system = 'METRIC'
bpy.context.scene.unit_settings.scale_length = 0.01
for o in (arm, soldier):
    o.scale = (100.0, 100.0, 100.0)
    o.location = (0.0, 0.0, 0.0)
    kl._select([o])
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
soldier.parent = arm
for md in soldier.modifiers:
    if md.type == 'ARMATURE':
        md.object = arm
kl._select([arm, soldier], active=arm)
bpy.ops.export_scene.fbx(filepath=fbx, use_selection=True, object_types={'ARMATURE', 'MESH'}, apply_unit_scale=True,
                         global_scale=1.0, apply_scale_options='FBX_SCALE_NONE', add_leaf_bones=False, use_armature_deform_only=False,
                         primary_bone_axis='Y', secondary_bone_axis='X', bake_anim=False, mesh_smooth_type='FACE',
                         use_tspace=True, path_mode='STRIP')
json.dump(info, open(os.path.join(OUT, 'soldier.json'), 'w'), indent=1)
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, 'soldier.blend'))
print('EXPORTED', fbx, info['tris'], round(time.time() - T0, 1), 's')
print('SOLDIER DONE')
