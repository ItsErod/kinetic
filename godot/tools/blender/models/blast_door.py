"""MODEL JOB sm027: spawn bay blast door (double sliding leaf).

Run through the wrapper: run-blender.ps1 -Script <this file> -Out <dir> -Res 1024
Writes GLB, LODs, blast_door.json and a preview. This file is the model builder source only.

Asset: two heavy sliding leaves with stiffening ribs and recessed panels, a central seam with a rubber
seal, a thick steel frame with a track rail at the top, hazard stripes on the leaf edges, a status light
box above the door with a flat emissive-ready quad named status_light, and a team strip running down the
central seam on both leaves.

Units are meters, 1 unit = 1 m, Z up, forward along +Y. Origin is the centre of the doorway at floor level,
so the frame sits above z = 0 and the leaves slide along X.
"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import kinetic_lib as kl

A = kl.args()
kl.reset()
KIT = 'blast_door'

# ---- dimensions (meters) ----
W = 4.00                  # overall width along X
T = 0.500                 # depth along Y
H = 3.200                 # height along Z
LEAF_W = 1.970            # each leaf width, leaves meet at the centre seam
LEAF_T = 0.110            # leaf plate thickness
LEAF_Z0 = 0.085           # bottom gap: leaves ride above the floor lip
SEAM = 0.006              # half gap of the central seam
SEAL_T = 0.022            # rubber seal thickness
SEAL_W = 0.045            # rubber seal width
PANEL_IN = 0.030          # recessed panel depth (inset face sits back from the leaf front)
RIB_W = 0.075             # stiffening rib width
RIB_D = 0.055             # stiffening rib depth behind the leaf plate
FRAME_T = 0.160           # frame jamb thickness along X
FRAME_D = 0.340           # frame depth along Y
HEAD_Z0 = H + 0.020       # head (lintel) lower edge
HEAD_H = 0.220            # head height
TRACK_Y = -0.170          # track rail plane, hung on the rear face of the head
TRACK_H = 0.130           # track rail height
BLOCK_W = 0.085           # stop block width
STOP_W = 0.140            # bumper plate width
STOP_H = 0.120            # bumper plate height
HING_X = LEAF_W / 2.0 - 0.075   # hanger carriage line on each leaf
STATUS_W = 0.360          # status light box width
STATUS_H = 0.240          # status light box height
STATUS_T = 0.110          # status light box depth
LED_Z = HEAD_Z0 + HEAD_H + 0.185    # status box centre height
FACE_Y = -T / 2.0         # front face plane of the door (the -Y side faces the bay)

# ---- materials ----
paint = kl.material('painted_metal', 'blr_paint', color=(0.19, 0.205, 0.20), mask='R')
concrete = kl.material('concrete', 'blr_concrete', color=(0.26, 0.26, 0.25), mask='0')
steel = kl.material('parkerized_steel', 'blr_steel')
alu = kl.material('anodized_aluminum', 'blr_alu', color=(0.05, 0.055, 0.06), mask='0')
rubber = kl.material('rubber', 'blr_rubber')
hazard = kl.material('decal_stripes', 'blr_hazard', count=12.0, mask='G')
strip = kl.material('team_strip', 'blr_strip', team=A.team)
lens = kl.material('lens', 'blr_lens')


def M(m):
    return None if kl._HI else m


def build():
    o = []

    # Threshold sill and the concrete surround behind the frame.
    o.append(kl.box('sill', (W, T, 0.060), (0.0, 0.0, 0.030), M(concrete), bevel=0.0012, segs=2))
    o.append(kl.box('wall_back', (W + 0.240, 0.070, H + 0.340), (0.0, T / 2.0 - 0.035, (H + 0.340) / 2.0), M(concrete), bevel=0.0015, segs=2))

    # Frame jambs and head: thick steel, small bevel on every edge.
    for x in (-W / 2.0 + FRAME_T / 2.0, W / 2.0 - FRAME_T / 2.0):
        tag = int(abs(x) * 100)
        o.append(kl.box('jamb_%d' % tag, (FRAME_T, FRAME_D, H + HEAD_H), (x, 0.0, (H + HEAD_H) / 2.0), M(steel), bevel=0.0015, segs=2))
        o.append(kl.box('jamb_lip_%d' % tag, (0.030, 0.040, H - LEAF_Z0), (x - (FRAME_T / 2.0 - 0.015) * (1 if x > 0 else -1), FACE_Y + LEAF_T / 2.0 + 0.020, LEAF_Z0 + (H - LEAF_Z0) / 2.0), M(steel), bevel=0.0010, segs=2))
    o.append(kl.box('head', (W, FRAME_D, HEAD_H), (0.0, 0.0, HEAD_Z0 + HEAD_H / 2.0), M(steel), bevel=0.0015, segs=2))

    # Track rail at the top: channel with a lip on both sides and end stops.
    o.append(kl.box('track', (W - FRAME_T, TRACK_H, 0.030), (0.0, TRACK_Y, HEAD_Z0 + TRACK_H / 2.0), M(steel), bevel=0.0010, segs=2))
    for side in (-1, 1):
        o.append(kl.box('track_lip_%d' % side, (W - FRAME_T, 0.028, 0.045), (0.0, TRACK_Y + 0.014 * side, HEAD_Z0 + TRACK_H / 2.0 + 0.030), M(steel), bevel=0.0008, segs=1))
        o.append(kl.box('track_stop_%d' % side, (0.050, 0.060, TRACK_H + 0.040), (side * (W / 2.0 - FRAME_T / 2.0 - 0.030), TRACK_Y, HEAD_Z0 + TRACK_H / 2.0 + 0.010), M(steel), bevel=0.0008, segs=1))

    # Two leaves: plate plus recessed panel field and stiffening ribs on the rear face.
    for side in (-1, 1):
        tag = int(abs(side * LEAF_W / 2.0) * 100)
        cx = side * (SEAM + LEAF_W / 2.0)
        cz = LEAF_Z0 + (H - LEAF_Z0) / 2.0

        # Leaf plate.
        o.append(kl.box('leaf_%d' % tag, (LEAF_W, LEAF_T, H - LEAF_Z0), (cx, FACE_Y + LEAF_T / 2.0, cz), M(paint), bevel=0.0015, segs=2))

        # Recessed panel: inset face and a raised border frame on the front.
        o.append(kl.box('panel_%d' % tag, (LEAF_W - 0.360, 0.014, H - LEAF_Z0 - 0.360), (cx, FACE_Y + LEAF_T - PANEL_IN, cz), M(paint), bevel=0.0010, segs=2))
        for dy in (LEAF_T - PANEL_IN - 0.018, LEAF_T - 0.018):
            sub = int(dy * 1000)
            o.append(kl.box('border_%d_%d' % (tag, sub), (LEAF_W - 0.320, 0.036, 0.050), (cx, FACE_Y + dy, cz + (H - LEAF_Z0) / 2.0 - 0.180), M(paint), bevel=0.0008, segs=1))
            o.append(kl.box('border_%d_%d' % (tag, sub), (LEAF_W - 0.320, 0.036, 0.050), (cx, FACE_Y + dy, cz - (H - LEAF_Z0) / 2.0 + 0.180), M(paint), bevel=0.0008, segs=1))

        # Stiffening ribs on the rear face: one vertical pair, two horizontal cross ribs.
        for rx in (-LEAF_W / 2.0 + 0.230, LEAF_W / 2.0 - 0.230):
            sub = int(abs(rx) * 100)
            o.append(kl.box('rib_v_%d_%d' % (tag, sub), (RIB_W, RIB_D, H - LEAF_Z0 - 0.240), (cx + rx, FACE_Y + LEAF_T + RIB_D / 2.0, cz), M(steel), bevel=0.0010, segs=2))
        for rz in (-1.150, 0.980):
            sub = int(abs(rz) * 100)
            o.append(kl.box('rib_h_%d_%d' % (tag, sub), (LEAF_W - 0.460, RIB_D, RIB_W), (cx, FACE_Y + LEAF_T + RIB_D / 2.0, cz + rz), M(steel), bevel=0.0010, segs=2))

        # Central seam: rubber seal and team strip on the inner edge of each leaf.
        o.append(kl.box('seal_%d' % tag, (SEAL_W, SEAL_T, H - LEAF_Z0 - 0.040), (side * (SEAM + SEAL_W / 2.0), FACE_Y + LEAF_T + SEAL_T / 2.0, cz), M(rubber), bevel=0.0008, segs=1))
        o.append(kl.box('strip_%d' % tag, (0.055, 0.004, H - LEAF_Z0 - 0.300), (side * (SEAM + 0.0275), FACE_Y - 0.002, cz + 0.100), M(strip), bevel=0.0004, segs=1))

        # Hazard stripe band on the outer leaf edge and a bumper plate near the bottom.
        o.append(kl.box('hazard_%d' % tag, (0.120, 0.006, H - LEAF_Z0 - 0.340), (side * (W / 2.0 - FRAME_T - 0.085), FACE_Y - 0.002, cz + 0.120), M(hazard), bevel=0.0006, segs=1))
        o.append(kl.box('bumper_%d' % tag, (STOP_W, 0.024, STOP_H), (cx, FACE_Y - 0.012, LEAF_Z0 + 0.130), M(steel), bevel=0.0008, segs=1))

        # Hanger carriage: block and two rollers on the track.
        hx = side * (W / 2.0 - FRAME_T - HING_X)
        o.append(kl.box('hanger_%d' % tag, (0.090, 0.120, 0.075), (hx, TRACK_Y - 0.060, HEAD_Z0 - 0.045), M(steel), bevel=0.0010, segs=2))
        o.append(kl.box('hanger_stay_%d' % tag, (0.030, 0.030, 0.130), (hx, FACE_Y + LEAF_T + RIB_D + 0.015, cz + 1.360), M(steel), bevel=0.0008, segs=1))
        for i in (-1, 1):
            o.append(kl.cyl('roller_%d_%d' % (tag, i), 0.045, 0.026, 'Y', (hx + i * 0.030, TRACK_Y, HEAD_Z0 + TRACK_H / 2.0), M(alu), verts=16, bevel=0.0008, segs=1))

    # Status light box above the door: housing, bezel and flat emissive-ready quad.
    o.append(kl.box('status_box', (STATUS_W, STATUS_T, STATUS_H), (0.0, FACE_Y + STATUS_T / 2.0 + 0.030, LED_Z), M(steel), bevel=0.0012, segs=2))
    o.append(kl.box('status_bezel', (STATUS_W - 0.050, 0.018, STATUS_H - 0.050), (0.0, FACE_Y + 0.030, LED_Z), M(alu), bevel=0.0008, segs=1))
    o.append(kl.box('status_light', (STATUS_W - 0.110, 0.004, STATUS_H - 0.110), (0.0, FACE_Y + 0.026, LED_Z), M(lens), bevel=0.0003, segs=1))
    o.append(kl.box('status_bracket', (0.045, 0.050, 0.110), (0.0, FACE_Y + STATUS_T / 2.0 + 0.055, LED_Z - STATUS_H / 2.0 - 0.045), M(steel), bevel=0.0008, segs=1))
    return o


def est_tris(objs):
    """Plain Python estimate for the game mesh: each quad face is 2 tris, each bevel edge adds about 1."""
    total = 0
    for ob in objs:
        name = ob.name
        if name.startswith('roller'):
            faces, edges = 16, 24
        else:
            faces, edges = 6, 12
        total += faces * 2 + edges
    return total


low, high = kl.lowhigh(build)

# Guard: the game mesh must stay under the 7000 triangle budget for LOD0.
EST = est_tris(low)
print('estimated tris', EST, 'budget 7000')
if EST > 7000:
    print('WARNING over budget')

part = kl.finalize_part(low, 'blast_door', KIT, 'prop_door', mount=None, high=high, order=0, tags=['prop'],
                        provides={}, stats={'tris_budget': 7000, 'width_m': W, 'height_m': H, 'depth_m': T,
                                           'leaves': 2, 'status_light': 'flat emissive quad'}, kind='prop')

kl.export_part(part, A.out, res=A.res, samples=A.samples, cpu=A.cpu, team=A.team, agent=A.agent,
               preview=not A.no_preview, preview_dir=A.preview_dir, bake=not A.no_bake, order_count=1,
               lods=(0.5, 0.15))
print('MODEL DONE blast_door')
