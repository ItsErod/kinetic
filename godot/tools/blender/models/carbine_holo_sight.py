"""MODEL JOB sm002: holographic sight for the carbine rail (kit part, mounts socket_optic).

Plain Python plus the KINETIC Blender helper library. Run through the background wrapper:
  & C:/Users/ethan/kinetic-refs/pipeline/blender/run-blender.ps1 -Script <this file> -Out <dir> -Res 1024
Units are meters, Blender Z up with +Y forward. Boxed polymer and aluminium hood over a picatinny
clamp base, glass window front and rear, thumb screw on the side, battery cap, one team strip on top.
LOD0 stays under 2500 triangles.
"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import kinetic_lib as kl

A = kl.args()
kl.reset()
KIT = 'carbine_holo_sight'

# Overall envelope: 0.09 long (+Y), 0.045 wide (+X), 0.06 tall (+Z). Origin is the rail mount face.
LEN = 0.09
WIDE = 0.045
TALL = 0.06

CLAMP_LEN = 0.036            # clamp base runs from the rear of the sight forward
CLAMP_T = 0.010              # clamp base thickness, sits on the rail top
RAIL_TOP = 0.0075            # picatinny slot crest height above the rail base
TOWER_H = 0.038              # hood height above the clamp base
TOWER_T = 0.006              # hood wall thickness
GLASS_T = 0.0015             # window glass thickness
SCREW_R = 0.0045
SCREW_LEN = 0.012
CAP_R = 0.0075
CAP_H = 0.006
STRIP_T = 0.0015

alu = kl.material('anodized_aluminum', 'hs_alu', color=(0.042, 0.046, 0.05), mask='0')
paint = kl.material('painted_metal', 'hs_paint', color=(0.13, 0.14, 0.125), mask='R')
poly = kl.material('painted_polymer', 'hs_poly', color=(0.075, 0.08, 0.072), mask='0')
steel = kl.material('parkerized_steel', 'hs_steel')
rubber = kl.material('rubber', 'hs_rubber', color=(0.03, 0.032, 0.03))
lens = kl.material('lens', 'hs_lens')
strip = kl.material('team_strip', 'hs_strip', team=A.team)


def M(m):
    return None if kl._HI else m


def build():
    o = []

    # Clamp base: rail plate with clamping lips that hook over the picatinny slot crests.
    zc = RAIL_TOP + CLAMP_T / 2.0
    o.append(kl.box('clamp', (WIDE * 0.86, CLAMP_LEN, CLAMP_T), (0.0, CLAMP_LEN / 2.0, zc), M(paint), bevel=0.0008, segs=2))
    for i in range(3):
        y = 0.01016 * (i + 0.5)
        if y > CLAMP_LEN - 0.004:
            break
        o.append(kl.box('lip%d' % i, (WIDE * 0.80, 0.0048, 0.0035), (0.0, y, RAIL_TOP + 0.0016), M(paint), bevel=0.0005, segs=1))

    # Thumb screw on the right side of the clamp base, head outboard and plain shaft through the plate.
    o.append(kl.cyl('screw_shaft', SCREW_R, SCREW_LEN, 'X', (WIDE * 0.43 + SCREW_LEN / 2.0, 0.016, zc), M(steel), verts=12))
    knurl = [('head', 0.0075, 0.0040), ('cap', 0.0090, 0.0035)]
    zz = zc
    for nm, r, h in knurl:
        o.append(kl.cyl(nm, r, h, 'X', (WIDE * 0.43 + SCREW_LEN + h / 2.0, 0.016, zz), M(steel), verts=14))
        zz += h

    # Hood: rear tower carries the glass, front ring frame carries the objective window.
    zt = zc + CLAMP_T / 2.0 + TOWER_H / 2.0
    o.append(kl.box('tower', (WIDE, TOWER_T, TOWER_H), (0.0, 0.010, zt), M(poly), bevel=0.0012, segs=2))
    zf = zc + CLAMP_T / 2.0 + TOWER_H * 0.46
    frame_w = WIDE - 2.0 * TOWER_T
    for i in range(4):
        if i == 0:
            o.append(kl.box('frame_top', (frame_w, LEN - CLAMP_LEN, TOWER_T), (0.0, CLAMP_LEN + (LEN - CLAMP_LEN) / 2.0, zf + TOWER_H * 0.30), M(poly), bevel=0.0010, segs=2))
        elif i == 1:
            o.append(kl.box('frame_bot', (frame_w, LEN - CLAMP_LEN, TOWER_T), (0.0, CLAMP_LEN + (LEN - CLAMP_LEN) / 2.0, zf - TOWER_H * 0.34), M(poly), bevel=0.0010, segs=2))
        elif i == 2:
            o.append(kl.box('frame_left', (TOWER_T, LEN - CLAMP_LEN, TOWER_H * 0.64), (-frame_w / 2.0, CLAMP_LEN + (LEN - CLAMP_LEN) / 2.0, zf), M(poly), bevel=0.0010, segs=2))
        else:
            o.append(kl.box('frame_right', (TOWER_T, LEN - CLAMP_LEN, TOWER_H * 0.64), (frame_w / 2.0, CLAMP_LEN + (LEN - CLAMP_LEN) / 2.0, zf), M(poly), bevel=0.0010, segs=2))

    # Glass windows: rear eyepiece and front objective, set inside the frame openings.
    o.append(kl.box('glass_rear', (frame_w - 0.004, GLASS_T, TOWER_H - 2.0 * TOWER_T), (0.0, 0.010, zt), M(lens)))
    o.append(kl.box('glass_front', (frame_w - 0.004, GLASS_T, TOWER_H * 0.60), (0.0, LEN - 0.004, zf), M(lens)))

    # Battery cap on the right side of the hood, low profile with a thin rubber gasket line.
    o.append(kl.cyl('cap', CAP_R, CAP_H, 'X', (WIDE / 2.0 + CAP_H / 2.0, 0.016, zt), M(poly), verts=16))
    o.append(kl.box('gasket', (0.0015, 0.017, 0.019), (WIDE / 2.0 - 0.0008, 0.016, zt), M(rubber), bevel=0.0004, segs=1))

    # Team marking: mask channel R paint, team_strip material on the top face of the hood.
    o.append(kl.box('strip', (frame_w - 0.010, LEN - CLAMP_LEN - 0.012, STRIP_T),
                    (0.0, CLAMP_LEN + (LEN - CLAMP_LEN) / 2.0, zf + TOWER_H * 0.30 + TOWER_T / 2.0 + STRIP_T / 2.0), M(strip), bevel=0.0004, segs=1))
    return o


low, high = kl.lowhigh(build)
part = kl.finalize_part(low, 'carbine_holo_sight', KIT, 'optic', mount='socket_optic', high=high, order=0,
                        tags=['weapon', 'optic'], provides={}, stats={'tris_budget': 2500, 'eye_relief_m': 0.030,
                        'window_mm': '26x31', 'mount': 'picatinny clamp'}, kind='weapon')

kl.export_part(part, A.out, res=A.res, samples=A.samples, cpu=A.cpu, team=A.team, agent=A.agent,
               preview=not A.no_preview, preview_dir=A.preview_dir, bake=not A.no_bake, order_count=1, lods=(0.5, 0.15))
print('MODEL DONE carbine_holo_sight')
