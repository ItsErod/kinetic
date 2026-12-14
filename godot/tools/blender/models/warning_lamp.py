"""MODEL JOB sm029: rotating warning lamp.

Run through the wrapper:
    run-blender.ps1 -Script godot/tools/blender/models/warning_lamp.py -Out <dir> -Res 1024

Units are meters, Z up, forward along +Y. Origin is the mounting surface at the centre of the base plate,
so the whole lamp stands above it. Overall size about 0.18 m wide and 0.20 m tall. A painted steel base
plate with four bolts, a caged rotor hub, an open bar cage, a translucent lens dome over an inner
reflector disc, and an emissive ready disc named bulb. Team neutral: no team marking on this asset.
"""
import sys, os, math
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import kinetic_lib as kl

A = kl.args()
kl.reset()
KIT = 'warning_lamp'

# ---- dimensions (meters) ----
BASE_R = 0.090              # base plate radius, gives the 0.18 m width
BASE_T = 0.014              # base plate thickness
BOLT_R = 0.0075             # bolt head radius
BOLT_H = 0.008              # bolt head height
BOLT_RING = 0.072           # bolt circle radius
RIM_T = 0.016               # rim band height above the plate
HUB_R = 0.034               # rotor hub radius
HUB_T = 0.012               # rotor hub thickness
CAGE_R = 0.082              # cage bar circle radius
BAR_R = 0.0045              # cage bar radius
RING_R = 0.086              # cage end ring radius, proud of the bars
RING_T = 0.010              # cage end ring tube thickness
CAGE_BASE = BASE_T + RIM_T + HUB_T
CAGE_TOP = CAGE_BASE + 0.128
TOP_Z = 0.200               # overall height, dome crown
DOME_R = 0.078              # dome radius at the reflector seat
REFLECTOR_T = 0.004         # inner reflector disc thickness
LENS_T = 0.012              # lens shell thickness
LENS_CUP_Z = CAGE_TOP - 0.030   # plane where the open lens cup meets the reflector seat
WING_LEN = 0.052            # rotor wing length along Y
WING_W = 0.014              # rotor wing width along X
WING_T = 0.006              # rotor wing thickness
WING_Y = 0.038              # wing offset from the hub centre
CABLE_R = 0.005             # conduit stub radius
CABLE_LEN = 0.022           # conduit stub length
CABLE_Z = BASE_T + 0.030    # conduit stub height on the rear side

# ---- materials ----
paint = kl.material('painted_metal', 'lamp_paint', color=(0.17, 0.185, 0.19), mask='R')
hardware = kl.material('parkerized_steel', 'lamp_hardware')
alu = kl.material('anodized_aluminum', 'lamp_alu', color=(0.05, 0.055, 0.06), mask='G')
lens = kl.material('lens', 'lamp_lens')
bulb_mat = kl.material('team_strip', 'lamp_bulb', team=A.team)

# ---- triangle estimate for LOD0, budget 1500 ----
BASE_TRIS = {'box': 18, 'ring': 36, 'cup': 42}
VERTS = {'hub': 16, 'reflector': 16, 'bulb': 12, 'bolt': 10, 'conduit': 10, 'bar': 8}


def est_tris():
    total = 0
    for key in ('base', 'rim', 'hub', 'reflector', 'bulb', 'conduit'):
        total += BASE_TRIS['box'] if key in ('base', 'rim', 'conduit') else VERTS.get(key, 12) * 4
    total += VERTS['bolt'] * 4 * 4
    total += BASE_TRIS['ring'] * 2
    total += BASE_TRIS['cup']
    total += VERTS['bar'] * 4 * 6
    total += BASE_TRIS['box'] * 3
    return total


def M(m):
    return None if kl._HI else m


def build():
    o = []

    # Base plate: shallow disc with a proud rim band and four hex bolt heads on a bolt circle.
    o.append(kl.cyl('base', BASE_R, BASE_T, 'Z', (0, 0, BASE_T / 2), M(paint), verts=16, bevel=0.0012, segs=1))
    o.append(kl.cyl('rim', BASE_R + 0.004, RIM_T, 'Z', (0, 0, BASE_T + RIM_T / 2), M(paint), r2=BASE_R - 0.004, verts=16, bevel=0.0010, segs=1))
    for i in range(4):
        a = math.radians(90 + i * 90)
        x = BOLT_RING * math.cos(a)
        y = BOLT_RING * math.sin(a)
        o.append(kl.cyl('bolt_%d' % i, BOLT_R, BOLT_H, 'Z', (x, y, BASE_T + RIM_T + BOLT_H / 2), M(hardware), verts=10, bevel=0.0004, segs=1))

    # Conduit stub leaving the rear of the plate: short tube plus a gland nut.
    o.append(kl.cyl('conduit', CABLE_R, CABLE_LEN, 'Y', (0, -BASE_R + CABLE_LEN / 2, CABLE_Z), M(hardware), verts=10, bevel=0.0004, segs=1))
    o.append(kl.cyl('gland', 0.009, 0.010, 'Y', (0, -BASE_R + CABLE_LEN + 0.005, CABLE_Z), M(hardware), verts=10, bevel=0.0004, segs=1))

    # Rotor hub under the cage: disc with a small axle stub through the top.
    hub_z = CAGE_BASE + HUB_T / 2
    o.append(kl.cyl('hub', HUB_R, HUB_T, 'Z', (0, 0, hub_z), M(alu), verts=16, bevel=0.0008, segs=1))
    o.append(kl.cyl('axle', 0.006, 0.020, 'Z', (0, 0, hub_z + HUB_T / 2 + 0.010), M(hardware), verts=8, bevel=0.0003, segs=1))

    # Three rotor wings on the hub: flat plates with a small chamfer, no text.
    for i in range(3):
        a = math.radians(i * 120)
        x = WING_Y * math.cos(a)
        y = WING_Y * math.sin(a)
        rot = (0, 0, a)
        o.append(kl.box('wing_%d' % i, (WING_W, WING_LEN, WING_T), (x, y, hub_z), M(alu), rot=rot, bevel=0.0005, segs=1))

    # Open cage: six bars and two end rings. Bars are thin tubes, rings are square section so they stay cheap.
    for i in range(6):
        a = math.radians(i * 60)
        x = CAGE_R * math.cos(a)
        y = CAGE_R * math.sin(a)
        o.append(kl.cyl('bar_%d' % i, BAR_R, CAGE_TOP - CAGE_BASE, 'Z', (x, y, (CAGE_BASE + CAGE_TOP) / 2), M(hardware), verts=8, bevel=0.0004, segs=1))
    for z in (CAGE_BASE, CAGE_TOP):
        o.append(kl.cyl('ring_%d' % int(round(z * 1000)), RING_R, RING_T, 'Z', (0, 0, z), M(hardware), verts=9, bevel=0.0004, segs=1))

    # Inner reflector disc seated on the hub, then the emissive ready disc just above it.
    o.append(kl.cyl('reflector', DOME_R - 0.006, REFLECTOR_T, 'Z', (0, 0, LENS_CUP_Z - REFLECTOR_T / 2), M(alu), verts=16, bevel=0.0006, segs=1))
    o.append(kl.cyl('bulb', 0.022, 0.004, 'Z', (0, 0, LENS_CUP_Z + 0.004), M(bulb_mat), verts=12, bevel=0.0003, segs=1))

    # Translucent lens: open cup from the reflector seat up to the crown, thin square section shell.
    o.append(kl.cyl('lens', DOME_R, TOP_Z - LENS_CUP_Z, 'Z', (0, 0, (LENS_CUP_Z + TOP_Z) / 2), M(lens), r2=DOME_R - 0.014, verts=14, bevel=0.0008, segs=1))

    return o


low, high = kl.lowhigh(build)

EST = est_tris()
print('estimated tris', EST, 'budget 1500')
if EST > 1500:
    print('WARNING over budget')

part = kl.finalize_part(low, 'warning_lamp', KIT, 'prop_warnlamp', mount=None, high=high, order=0, tags=['prop'],
                        provides={}, stats={'tris_budget': 1500, 'width_m': 2 * BASE_R, 'height_m': TOP_Z,
                                           'cage_bars': 6, 'bolts': 4}, kind='prop')

kl.export_part(part, A.out, res=A.res, samples=A.samples, cpu=A.cpu, team=A.team, agent=A.agent,
               preview=not A.no_preview, preview_dir=A.preview_dir, bake=not A.no_bake, order_count=1,
               lods=(0.5, 0.15))
print('MODEL DONE warning_lamp')
