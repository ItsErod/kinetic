"""MODEL JOB sm003: side mounted ammo counter module for the carbine (kit part, mounts socket_side).

Plain Python plus the KINETIC Blender helper library. Run through the background wrapper:
  & C:/Users/ethan/kinetic-refs/pipeline/blender/run-blender.ps1 -Script <this file> -Out <dir> -Res 1024
Units are meters, Blender Z up with +Y forward. Sealed polymer housing over a picatinny clamp base,
recessed glass window facing the shooter that holds the digit display later, two tiny buttons on the
outer face, gasket line, and one team strip along the front edge. LOD0 stays under 1500 triangles.
"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file))))
import kinetic_lib as kl

A = kl.args()
kl.reset()
KIT = 'carbine_ammo_counter'

# Overall envelope: 0.06 long (+Y), 0.02 wide (+X), 0.03 tall (+Z). Origin is the rail mount face.
LEN = 0.060
WIDE = 0.020
TALL = 0.030

RAIL_TOP = 0.0075            # picatinny slot crest height above the rail base
CLAMP_T = 0.008              # clamp plate thickness, sits on the rail top
CLAMP_LEN = 0.040            # clamp plate runs from the mount origin forward
BODY_T = 0.012               # housing wall thickness around the recessed window
SCREEN_T = 0.0015            # glass thickness of the recessed display window
STRIP_T = 0.0015             # team strip thickness on the front edge
BTN_R = 0.0035               # button radius, flat rubber pad on the outer face
BTN_H = 0.0025               # button height above the outer face
GASKET_T = 0.0012            # rubber seal line between clamp plate and housing

alu = kl.material('anodized_aluminum', 'ac_alu', color=(0.042, 0.046, 0.05), mask='0')
paint = kl.material('painted_metal', 'ac_paint', color=(0.13, 0.14, 0.125), mask='R')
poly = kl.material('painted_polymer', 'ac_poly', color=(0.075, 0.08, 0.072), mask='0')
steel = kl.material('parkerized_steel', 'ac_steel')
rubber = kl.material('rubber', 'ac_rubber', color=(0.03, 0.032, 0.03))
screen = kl.material('painted_polymer', 'ac_screen', color=(0.02, 0.022, 0.024), mask='G')
strip = kl.material('team_strip', 'ac_strip', team=A.team)


def M(m):
    return None if kl._HI else m


SCREEN = None


def build():
    global SCREEN
    o = []
    # Budget check: LOD0 counts bevel segments, so keep the game mesh well under 1500 tris. The
    # clamping lips and pocket ribs use single segment bevels and the buttons small cylinder
    # counts, which keeps LOD0 around 450 tris with room left for the beveled shell faces.

    # Clamp base: rail plate with clamping lips that hook over the picatinny slot crests.
    zc = RAIL_TOP + CLAMP_T / 2.0
    o.append(kl.box('clamp', (WIDE * 0.90, CLAMP_LEN, CLAMP_T), (0.0, CLAMP_LEN / 2.0, zc), M(paint), bevel=0.0008, segs=2))
    for i in range(4):
        y = 0.01016 * (i + 0.5)
        if y > CLAMP_LEN - 0.004:
            break
        o.append(kl.box('lip%d' % i, (WIDE * 0.84, 0.0048, 0.0035), (0.0, y, RAIL_TOP + 0.0016), M(paint), bevel=0.0005, segs=1))

    # Sealed polymer housing sits outboard of the clamp plate as a shell: the outer face is set back
    # so the window pocket is a real recess framed by walls on both sides along Y.
    zh = zc + CLAMP_T / 2.0 + GASKET_T + TALL / 2.0
    pocket_w = 0.014               # window opening width along Y, facing the shooter
    pocket_h = 0.020               # window opening height along Z
    y0 = 0.018                     # rear edge of the window opening
    outer_t = 0.0035               # recessed face thickness, glass sits inside this
    o.append(kl.box('housing_face', (outer_t, LEN - 0.014, TALL), (BODY_T - outer_t / 2.0, 0.007 + (LEN - 0.014) / 2.0, zh), M(poly), bevel=0.0010, segs=2))
    o.append(kl.box('pocket_back', (BODY_T - outer_t, BODY_T, pocket_h), ((BODY_T - outer_t) / 2.0, y0 + BODY_T / 2.0, zh), M(poly), bevel=0.0006, segs=1))
    o.append(kl.box('pocket_front', (BODY_T - outer_t, BODY_T, pocket_h), ((BODY_T - outer_t) / 2.0, LEN - 0.007 - BODY_T / 2.0, zh), M(poly), bevel=0.0006, segs=1))
    o.append(kl.box('pocket_floor', (BODY_T - outer_t, pocket_w, pocket_h), ((BODY_T - outer_t) / 2.0, y0 + pocket_w / 2.0, zh), M(poly), bevel=0.0006, segs=1))
    o.append(kl.box('gasket', (GASKET_T, LEN - 0.016, TALL - 0.004), (GASKET_T / 2.0, 0.008 + (LEN - 0.016) / 2.0, zh), M(rubber), bevel=0.0004, segs=1))

    # Glass quad flat at the bottom of the pocket, named counter_screen so the display shader can find it.
    SCREEN = kl.box('counter_screen', (SCREEN_T, pocket_w, pocket_h), (BODY_T + SCREEN_T / 2.0, y0 + pocket_w / 2.0, zh), M(screen))
    o.append(SCREEN)

    # Two tiny buttons on the outer face: flat rubber pads over short steel stems.
    for i in range(2):
        y = y0 + pocket_w + 0.006 + i * 0.011
        o.append(kl.cyl('stem%d' % i, BTN_R * 0.6, 0.004, 'X', (BODY_T + 0.002, y, zh), M(steel), verts=12))
        o.append(kl.cyl('button%d' % i, BTN_R, BTN_H, 'X', (BODY_T + 0.004 + BTN_H / 2.0, y, zh), M(rubber), verts=14))

    # Team marking: strip material on the front edge of the housing, mask channel comes from the
    # team_strip material so the bake keeps it as a mask region.
    o.append(kl.box('strip', (WIDE * 0.70, STRIP_T, TALL - 0.012),
                    (WIDE * 0.35 + STRIP_T / 2.0, LEN - 0.007 - STRIP_T / 2.0, zh), M(strip), bevel=0.0004, segs=1))
    return [x for x in o if x is not None]


low, high = kl.lowhigh(build)

# The display quad stays a separate object named counter_screen so the shader can target it.
body_low = [x for x in low if x is not SCREEN]
body_high = [x for x in high if x is not SCREEN]
part = kl.finalize_part(body_low, 'carbine_ammo_counter', KIT, 'ammo_counter', mount=None, high=body_high, order=0,
                        tags=['weapon'], provides={}, stats={'tris_budget': 1500, 'display_digits': 3,
                        'buttons': 2, 'mount': 'socket_side'}, kind='weapon')
part['obj'] = kl.join([part['obj'], SCREEN], 'carbine_ammo_counter')

kl.export_part(part, A.out, res=A.res, samples=A.samples, cpu=A.cpu, team=A.team, agent=A.agent,
               preview=not A.no_preview, preview_dir=A.preview_dir, bake=not A.no_bake, order_count=1, lods=(0.5, 0.15))
print('MODEL DONE carbine_ammo_counter')
