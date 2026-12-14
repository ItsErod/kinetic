"""MODEL JOB sm004: combat knife with a sheath ready handle (kit part, melee).

Plain Python plus the KINETIC Blender helper library. Run through the background wrapper:
  & C:/Users/ethan/kinetic-refs/pipeline/blender/run-blender.ps1 -Script <this file> -Out <dir> -Res 1024
Units are meters, Blender Z up with +Y forward. Parkerized drop point blade with a fuller and a
partial serration, aluminium guard, rubber grip with finger grooves and a lanyard hole, pommel cap.
Blade runs along +Y, spine is the +Z edge. LOD0 stays under 3000 triangles.
"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import kinetic_lib as kl

A = kl.args()
kl.reset()
KIT = 'combat_knife'

# Overall envelope: 0.28 m from pommel cap to blade tip. Origin is the front face of the guard.
TOTAL_LEN = 0.28
GRIP_LEN = 0.105            # rubber grip, rear end at -Y
BLADE_LEN = 0.16            # blade body from the guard to the tip apex
GRIP_W = 0.021              # grip width (+X), tapers toward the pommel
GRIP_H = 0.030              # grip height (+Z) at the front, flattened on the underside
BLADE_W = 0.027             # blade width just inboard of the tip
BLADE_T = 0.0045            # blade thickness at the spine, thinned by the bevel grind
GUARD_W = 0.038
GUARD_T = 0.010
GUARD_H = 0.014             # guard height (+Z), sits slightly above the blade centreline
POMMEL_LEN = 0.025          # aluminium pommel block between grip and cap
CAP_LEN = 0.010             # pommel cap carrying the team strip
FULLER_Y0 = 0.018           # fuller starts here, runs to the tip flat
FULLER_Y1 = 0.148
SERR_Y0 = 0.020             # partial serration: edge teeth start here
SERR_Y1 = 0.078
POMMEL_BORE_R = 0.005       # lanyard hole through the pommel block

alu = kl.material('anodized_aluminum', 'ck_alu', color=(0.042, 0.046, 0.05), mask='0')
steel = kl.material('parkerized_steel', 'ck_steel', color=(0.035, 0.038, 0.036), mask='R')
rubber = kl.material('rubber', 'ck_rubber', color=(0.028, 0.03, 0.029), mask='G')
strip = kl.material('team_strip', 'ck_strip', team=A.team)


def M(m):
    return None if kl._HI else m


def blade():
    o = []
    # Main flat: parkerized body with the bevel grind along the cutting edge, spine left square.
    # Side view profile in (y, z), extruded across X. Tip apex is a single point so the triangle
    # count stays small while the tip is still sharp.
    prof = [(0.0, 0.0075), (BLADE_LEN - 0.012, 0.0068), (BLADE_LEN, 0.0054),
            (BLADE_LEN - 0.012, -0.0020), (0.040, -0.0060), (0.0, -0.0060)]
    o.append(kl.prism('blade', prof, BLADE_W, (0.0, 0.0, 0.0), M(steel), bevel=0.0012, segs=2))

    # Fuller: shallow channel along the flat, raised ribs so it reads as a ground groove.
    fz = -0.0036
    fl = FULLER_Y1 - FULLER_Y0
    o.append(kl.box('fuller', (BLADE_T * 0.42, fl, 0.0080), (0.0, FULLER_Y0 + fl / 2.0, fz), M(steel), bevel=0.0010, segs=2))
    for i in range(2):
        x = -BLADE_T * 0.21 if i == 0 else BLADE_T * 0.21
        o.append(kl.box('fuller_rib%d' % i, (0.0014, fl, 0.0016), (x, FULLER_Y0 + fl / 2.0, fz - 0.0034), M(steel), bevel=0.0005, segs=1))

    # Partial serration: eight scallop teeth on the cutting edge, plain blade forward of them.
    teeth = 8
    span = SERR_Y1 - SERR_Y0
    for i in range(teeth):
        y = SERR_Y0 + span * (i + 0.5) / float(teeth)
        o.append(kl.cyl('serr%d' % i, 0.0026, BLADE_T * 0.90, 'X', (0.0, y, -0.0048), M(steel), verts=10, bevel=0.0004, segs=1))

    # Edge bevel: thin grind flat under the cutting edge, chamfered so it catches light.
    bev_len = BLADE_LEN - 0.012
    o.append(kl.box('edge_bevel', (BLADE_T * 0.55, bev_len, 0.0016), (0.0, bev_len / 2.0 + 0.004, -0.0052), M(steel), bevel=0.0005, segs=1))

    # Swedge along the spine near the tip: small chamfer that keeps the spine from reading flat.
    o.append(kl.box('swedge', (BLADE_T * 0.60, 0.048, 0.0022), (0.0, BLADE_LEN - 0.030, 0.0066), M(steel), bevel=0.0005, segs=1))
    return o


def guard():
    o = []
    # Guard plate: slight asymmetry, longer on the knife side so it protects the knuckles.
    front = GUARD_T / 2.0
    o.append(kl.box('guard', (GUARD_W, GUARD_T, GUARD_H), (-0.002, front, 0.0035), M(alu), bevel=0.0010, segs=2))
    o.append(kl.box('guard_quill', (0.012, 0.010, 0.008), (-GUARD_W / 2.0 + 0.006, front + 0.004, 0.0035), M(alu), bevel=0.0006, segs=1))
    return o


def grip():
    o = []
    # Rubber over the tang: tapered slab, flattened underside for the palm, four finger grooves.
    zc = 0.0035
    o.append(kl.box('grip', (GRIP_W, GRIP_LEN, GRIP_H), (0.0, -GRIP_LEN / 2.0, zc), M(rubber), bevel=0.0014, segs=2))
    for i in range(4):
        y = -0.014 - 0.020 * i
        x = -GRIP_W / 2.0
        o.append(kl.cyl('groove_l%d' % i, 0.0055, GRIP_W * 0.86, 'X', (x - 0.0016, y, zc - 0.0090), M(rubber), verts=10, bevel=0.0004, segs=1))
        o.append(kl.cyl('groove_r%d' % i, 0.0055, GRIP_W * 0.86, 'X', (-x + 0.0016, y, zc - 0.0090), M(rubber), verts=10, bevel=0.0004, segs=1))

    # Lanyard hole: small tube through the rear of the grip into the pommel block.
    ly = -GRIP_LEN + 0.006
    o.append(kl.cyl('lanyard_tube', POMMEL_BORE_R + 0.0018, 0.0075, 'Y', (0.0, ly, zc), M(alu), verts=12, bevel=0.0004, segs=1))
    o.append(kl.box('lanyard_lip', (GRIP_W * 0.62, 0.0035, GRIP_H * 0.55), (0.0, ly - 0.0045, zc), M(rubber), bevel=0.0005, segs=1))

    # Pommel block and cap. Cap carries the team strip on its rear face.
    py = -GRIP_LEN - POMMEL_LEN / 2.0
    o.append(kl.box('pommel', (GRIP_W * 0.92, POMMEL_LEN, GRIP_H * 0.86), (0.0, py, zc), M(alu), bevel=0.0010, segs=2))
    cy = -GRIP_LEN - POMMEL_LEN - CAP_LEN / 2.0
    o.append(kl.box('cap', (GRIP_W * 0.86, CAP_LEN, GRIP_H * 0.74), (0.0, cy, zc), M(alu), bevel=0.0009, segs=2))
    strip_t = 0.0015
    o.append(kl.box('strip', (GRIP_W * 0.60, strip_t, GRIP_H * 0.46), (0.0, cy - CAP_LEN / 2.0 - strip_t / 2.0, zc), M(strip), bevel=0.0004, segs=1))
    return o


def build():
    o = []
    for fn in (blade, guard, grip):
        o.extend(fn())
    return o


low, high = kl.lowhigh(build)
part = kl.finalize_part(low, 'combat_knife', KIT, 'melee', mount=None, high=high, order=0, tags=['weapon'],
                        provides={}, stats={'tris_budget': 3000, 'length_m': TOTAL_LEN, 'blade_m': BLADE_LEN,
                        'weight_kg': 0.42, 'edge': 'drop point, partial serration', 'kind_note': 'sheath ready handle'},
                        kind='weapon')

kl.export_part(part, A.out, res=A.res, samples=A.samples, cpu=A.cpu, team=A.team, agent=A.agent,
               preview=not A.no_preview, preview_dir=A.preview_dir, bake=not A.no_bake, order_count=1, lods=(0.5, 0.15))
print('MODEL DONE combat_knife')
