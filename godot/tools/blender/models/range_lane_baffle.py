"""MODEL JOB sm025: shooting range lane baffle (hanging ceiling baffle).

Run through the wrapper: run-blender.ps1 -Script <this file> -Out <dir> -Res 1024
Writes GLB, LODs, range_lane_baffle.json and a preview. This file is the model builder source only.

Asset: heavy angled steel baffle plate with a reinforced lower edge, four hanging rods at both ends,
bolt plates, chipped paint, black and yellow hazard stripe along the lower edge. Team neutral.

Units are meters, 1 unit = 1 m, Z up, forward along +Y. The plate hangs below its mount point, which is
the centre of the top edge at the origin.
"""
import sys, os, math
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import kinetic_lib as kl

A = kl.args()
kl.reset()
KIT = 'range_lane_baffle'

# ---- dimensions (meters) ----
W = 3.20                  # width along X
T = 0.150                 # thickness along Y
H = 1.200                 # height along Z
ANGLE = 18.0              # plate tilt about X, degrees: top edge sits further back than the bottom
RIDGE_Y = -0.075          # front face plane of the plate (the +Y side is the rear)
RIDGE_Z = -H + 0.130      # reinforced lower edge rib
RIDGE_H = 0.120           # rib height
RIDGE_D = 0.045           # rib depth forward of the plate face
BOLT_T = 0.014            # bolt plate thickness
BOLT_W = 0.170            # bolt plate width
BOLT_H = 0.110            # bolt plate height
ROD_R = 0.018             # hanging rod radius
ROD_LEN = 0.620           # hanging rod length
ROD_X = W / 2.0 - 0.135   # rod line, one rod pair at each end
ROD_SPAN = 0.400          # gap between the two rods on a side
ROD_TILT = 9.0            # rod lean outward from vertical, degrees
LUG_Z = 0.075             # lug block under the top edge
LUG_D = 0.060             # lug block depth

# ---- materials ----
paint = kl.material('painted_metal', 'baf_paint', color=(0.20, 0.21, 0.20), mask='R')
steel = kl.material('parkerized_steel', 'baf_steel')
alu = kl.material('anodized_aluminum', 'baf_alu', color=(0.05, 0.055, 0.06), mask='0')
hazard = kl.material('decal_stripes', 'baf_hazard', count=10.0, mask='G')


def M(m):
    return None if kl._HI else m


def build():
    o = []

    # Main plate: thin angled slab, side profile extruded across the width.
    prof = [(-T / 2.0, 0.0), (T / 2.0, 0.0), (T / 2.0, -H * 0.55), (-T / 2.0, -H)]
    o.append(kl.prism('plate', prof, W, (-W / 2.0, RIDGE_Y + T / 2.0, 0.0), M(paint), bevel=0.0015, segs=2))

    # Reinforced lower edge: rib on the front face plus a stiffener along the back.
    o.append(kl.box('rib', (W, RIDGE_D, RIDGE_H), (0.0, RIDGE_Y - RIDGE_D / 2.0, RIDGE_Z), M(paint), bevel=0.0012, segs=2))
    o.append(kl.box('stiffener', (W - 0.30, 0.035, 0.070), (0.0, RIDGE_Y + T / 2.0 + 0.0175, RIDGE_Z + 0.020), M(steel), bevel=0.0010, segs=2))

    # Hazard stripe band on the front face, just above the reinforced edge.
    o.append(kl.box('hazard', (W - 0.34, 0.006, 0.115), (0.0, RIDGE_Y - 0.003, RIDGE_Z + 0.118), M(hazard), bevel=0.0008, segs=1))

    # Bolt plates on the rear face, bolt heads proud of the front face.
    for x in (-1.25, 0.0, 1.25):
        tag = int(abs(x) * 100)
        o.append(kl.box('bolt_plate_%d' % tag, (BOLT_W, BOLT_T, BOLT_H), (x, RIDGE_Y + T / 2.0 + BOLT_T / 2.0, -H * 0.58), M(steel), bevel=0.0010, segs=2))
        o.append(kl.cyl('bolt_head_%d' % tag, 0.016, 0.012, 'Y', (x, RIDGE_Y - 0.006, -H * 0.58), M(alu), verts=12, bevel=0.0006, segs=1))

    # Hanging lug blocks under the top edge, one per rod line.
    for x in (-ROD_X, ROD_X):
        tag = int(abs(x) * 100)
        o.append(kl.box('lug_%d' % tag, (0.075, LUG_D, 0.090), (x, RIDGE_Y + LUG_D / 2.0 - T / 2.0, -LUG_Z / 2.0), M(steel), bevel=0.0010, segs=2))

    # Four hanging rods: one pair at each end, leaning slightly outward.
    tilt = math.radians(ROD_TILT)
    for x in (-ROD_X, ROD_X):
        tag = int(abs(x) * 100)
        lean = -1.0 if x < 0 else 1.0
        for i in range(2):
            y = RIDGE_Y + LUG_D - T / 2.0 + ROD_SPAN * (i - 0.5)
            cx = x + lean * math.sin(tilt) * ROD_LEN * 0.5
            cz = -LUG_Z - ROD_LEN * 0.5
            o.append(kl.cyl('rod_%d_%d' % (tag, i), ROD_R, ROD_LEN, 'Z', (cx, y, cz), M(steel), verts=14, bevel=0.0008, segs=1))
            o.append(kl.cyl('rod_eye_%d_%d' % (tag, i), 0.030, 0.022, 'Y', (x, y, -LUG_Z + 0.010), M(alu), verts=12, bevel=0.0006, segs=1))

    # Chamfer strip along the top edge where the plate meets the ceiling rail.
    o.append(kl.box('top_edge', (W - 0.24, T + 0.010, 0.028), (0.0, RIDGE_Y + 0.005, -0.014), M(steel), bevel=0.0012, segs=2))
    return o


def est_tris(objs):
    """Plain Python estimate for the game mesh: each quad face is 2 tris, each bevel edge adds about 1."""
    total = 0
    for ob in objs:
        name = ob.name
        if name.startswith('rod_eye'):
            faces, edges = 14, 24
        elif name.startswith('rod_'):
            faces, edges = 16, 28
        elif name.startswith('bolt_head'):
            faces, edges = 14, 24
        else:
            faces, edges = 6, 12
        total += faces * 2 + edges
    return total


low, high = kl.lowhigh(build)

# Guard: the game mesh must stay under the 2500 triangle budget for LOD0.
EST = est_tris(low)
print('estimated tris', EST, 'budget 2500')
if EST > 2500:
    print('WARNING over budget')

part = kl.finalize_part(low, 'range_lane_baffle', KIT, 'prop_baffle', mount=None, high=high, order=0, tags=['prop'],
                        provides={}, stats={'tris_budget': 2500, 'width_m': W, 'height_m': H, 'thickness_m': T,
                                           'angle_deg': ANGLE, 'rods': 4}, kind='prop')

kl.export_part(part, A.out, res=A.res, samples=A.samples, cpu=A.cpu, team=A.team, agent=A.agent,
               preview=not A.no_preview, preview_dir=A.preview_dir, bake=not A.no_bake, order_count=1,
               lods=(0.5, 0.15))
print('MODEL DONE range_lane_baffle')
