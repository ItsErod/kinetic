"""MODEL JOB sm007: wrist grapple gadget, the hook launcher strapped on the left forearm (kit part, weapon).

Plain Python plus the KINETIC Blender helper library. Run through the background wrapper:
  & C:/Users/ethan/kinetic-refs/pipeline/blender/run-blender.ps1 -Script <this file> -Out <dir> -Res 1024
Units are meters, Blender Z up with +Y forward, nozzle along +Y. Boxy anodized aluminium and polymer
housing over a forearm strap pad, short barrel nozzle with the folded grapple head visible inside it,
recessed spool cover on the underside, status light bar on the front flank, two velcro straps,
short picatinny strip on top carrying the team marking. LOD0 stays under 7000 triangles.

Envelope: 0.22 m long (+Y), 0.09 m wide (+X), 0.08 m tall (+Z). Origin is the centre of the housing,
which is also the mount point on the forearm.
"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file))))
import kinetic_lib as kl

A = kl.args()
kl.reset()
KIT = 'grapple_gadget'

# Envelope and housing shell
LEN = 0.22                    # along +Y, rear face at -Y, nozzle face at +Y
WIDE = 0.09                   # across +X
TALL = 0.08                   # up +Z
BEVEL_S = 0.0012              # machined edge bevel
SIDE_T = 0.014                # polymer side plate thickness
TOP_T = 0.010                 # top plate thickness
BOTTOM_T = 0.012               # bottom plate thickness
PAD_T = 0.010                 # strap pad under the housing, sits against the forearm

# Nozzle: short barrel along +Y, bore visible at the face
NOZ_Y0 = 0.062                # nozzle base on the front face of the housing
NOZ_LEN = 0.048               # barrel length, muzzle face at NOZ_Y0 + NOZ_LEN
NOZ_R = 0.0235                # outer radius
BORE_R = 0.0165               # inner bore radius
CROWN_T = 0.007               # wall thickness between bore and outer radius

# Folded grapple head inside the nozzle, drawn back so it reads through the bore
GRAPPLE_Y = 0.086             # centre of the folded head
HEAD_W = 0.021                # cross section width
HEAD_H = 0.014                # cross section height
HOOK_R = 0.0075               # hook eye ring radius
HOOK_BAR = 0.0032             # ring bar thickness

# Spool cover on the underside: recessed disc with a cap screw
SPOOL_Y = -0.048              # spool centre along Y
SPOOL_R = 0.031               # cover radius
SPOOL_T = 0.006               # cover raised above the bottom plate
SCREW_R = 0.0055
SCREW_T = 0.004

# Status light bar: flat emissive-ready strip on the front left flank
LIGHT_LEN = 0.058             # along Y
LIGHT_WIDE = 0.016            # across Z
LIGHT_T = 0.0035              # proud of the side plate
LIGHT_Y = 0.020               # bar centre along Y

# Straps: velcro bands wrapping around the housing in X, two positions along Y
STRAP_T = 0.006               # strap thickness, outside the side plates
STRAP_W = 0.034               # strap width along Y
VELCRO_T = 0.0018             # velcro closure tab
TRIPLE_R = 0.005              # keeper loop on the second strap

# Team strip: thin plate on the top flat, carried by the picatinny strip
RAIL_LEN = 0.062              # short rail on the top plate, starts at the rear
STRIP_Y = 0.018               # team strip centre along Y
STRIP_LEN = 0.044
STRIP_WIDE = 0.014
STRIP_T = 0.0028

alu = kl.material('anodized_aluminum', 'gg_alu', color=(0.043, 0.046, 0.05), mask='0')
paint = kl.material('painted_metal', 'gg_paint', color=(0.15, 0.16, 0.14), mask='R')
trim = kl.material('painted_polymer', 'gg_trim', color=(0.085, 0.09, 0.095), mask='G')
fabric = kl.material('fabric', 'gg_fabric', color=(0.10, 0.11, 0.09), mask='G')
rubber = kl.material('rubber', 'gg_rubber', color=(0.026, 0.028, 0.027), mask='0')
steel = kl.material('parkerized_steel', 'gg_steel', color=(0.035, 0.038, 0.036), mask='0')
light = kl.material('lens', 'status_light')
strip = kl.material('team_strip', 'gg_strip', team=A.team)


def M(m):
    return None if kl._HI else m


def housing():
    o = []
    # Core block: painted metal, the main mass of the launcher body.
    o.append(kl.box('core', (WIDE - 2 * SIDE_T, LEN - 0.010, TALL - TOP_T - BOTTOM_T), (0.0, 0.005, 0.004), M(paint),
                    bevel=BEVEL_S, segs=2))

    # Polymer side plates, chamfered so they read as separate covers rather than a solid block.
    for i in range(2):
        x = -WIDE / 2.0 + SIDE_T / 2.0 if i == 0 else WIDE / 2.0 - SIDE_T / 2.0
        o.append(kl.box('side%d' % i, (SIDE_T, LEN - 0.026, TALL - 0.018), (x, -0.004, 0.0), M(trim), bevel=BEVEL_S, segs=2))

    # Top plate with a step at the rear so the profile is not a plain slab.
    o.append(kl.box('top', (WIDE - 2 * SIDE_T, LEN - 0.040, TOP_T), (0.0, 0.010, TALL / 2.0 - TOP_T / 2.0), M(trim),
                    bevel=BEVEL_S, segs=2))
    o.append(kl.box('top_rear', (WIDE - 2 * SIDE_T, 0.034, TOP_T + 0.004), (0.0, -LEN / 2.0 + 0.026, TALL / 2.0 - TOP_T / 2.0 + 0.002),
                    M(paint), bevel=BEVEL_S, segs=2))

    # Bottom plate and the strap pad that presses against the forearm.
    o.append(kl.box('bottom', (WIDE - 2 * SIDE_T, LEN - 0.030, BOTTOM_T), (0.0, -0.005, -TALL / 2.0 + BOTTOM_T / 2.0),
                    M(paint), bevel=BEVEL_S, segs=2))
    o.append(kl.box('pad', (WIDE - 0.012, LEN - 0.048, PAD_T), (0.0, -0.006, -TALL / 2.0 - PAD_T / 2.0), M(rubber),
                    bevel=0.0014, segs=2))

    # Corner gussets at the front: small blocks that tie side plates to the nozzle base.
    for i in range(2):
        x = -WIDE / 2.0 + SIDE_T / 2.0 if i == 0 else WIDE / 2.0 - SIDE_T / 2.0
        o.append(kl.box('gusset%d' % i, (SIDE_T, 0.018, TALL - 0.034), (x, NOZ_Y0 - 0.016, 0.0), M(alu),
                        bevel=0.0008, segs=2))
    return o


def nozzle():
    o = []
    # Barrel: ring wall around the bore so the inside is visible from the front.
    o.append(kl.cyl('barrel', NOZ_R, NOZ_LEN, 'Y', (0.0, NOZ_Y0 + NOZ_LEN / 2.0, 0.0), M(alu), verts=24,
                    bevel=BEVEL_S, segs=2))

    # Bore floor at the back of the barrel so the cavity has a bottom to read against.
    o.append(kl.cyl('bore_floor', BORE_R, 0.003, 'Y', (0.0, NOZ_Y0 + 0.004, 0.0), M(paint), verts=16, bevel=0.0005, segs=1))

    # Front crown: thin ring proud of the barrel, chamfered edge catches the light.
    o.append(kl.cyl('crown', NOZ_R + 0.002, 0.006, 'Y', (0.0, NOZ_Y0 + NOZ_LEN - 0.003, 0.0), M(alu), verts=24,
                    bevel=0.0008, segs=2))

    # Grapple collar inside the bore: plate the folded head sits on.
    o.append(kl.box('head_plate', (HEAD_W, 0.012, HEAD_H + 0.004), (0.0, GRAPPLE_Y - 0.010, 0.0), M(steel),
                    bevel=0.0006, segs=1))

    # Folded grapple head: flat bar folded back on itself, hook eye ring at the top.
    o.append(kl.box('hook_bar', (HEAD_W * 0.55, 0.030, HEAD_H), (0.0, GRAPPLE_Y + 0.006, -HEAD_H / 2.0 + 0.004), M(steel),
                    bevel=0.0006, segs=1))
    o.append(kl.box('hook_fold', (HEAD_W * 0.55, 0.014, HEAD_H * 0.70), (0.0, GRAPPLE_Y - 0.012, HEAD_H / 2.0 - 0.003),
                    M(steel), bevel=0.0005, segs=1))
    o.append(kl.cyl('hook_eye', HOOK_R, HOOK_BAR, 'Y', (0.0, GRAPPLE_Y + 0.021, 0.002), M(steel), verts=12,
                    bevel=0.0005, segs=1))

    # Two pawl teeth that hold the folded head in the bore.
    for i in range(2):
        x = -BORE_R + 0.004 if i == 0 else BORE_R - 0.004
        o.append(kl.box('pawl%d' % i, (0.005, 0.010, 0.006), (x, GRAPPLE_Y + 0.002, 0.0), M(steel),
                        bevel=0.0004, segs=1))
    return o


def spool():
    o = []
    # Recessed spool cover on the underside: disc plus rim so it reads as a service hatch.
    zc = -TALL / 2.0 + BOTTOM_T + SPOOL_T / 2.0
    o.append(kl.cyl('spool_cover', SPOOL_R, SPOOL_T, 'Z', (0.0, SPOOL_Y, zc), M(trim), verts=24, bevel=0.0008, segs=2))
    o.append(kl.cyl('spool_rim', SPOOL_R + 0.003, 0.004, 'Z', (0.0, SPOOL_Y, zc - 0.002), M(alu), verts=24,
                    bevel=0.0006, segs=1))

    # Cap screw head sitting proud of the cover centre.
    o.append(kl.cyl('cap_screw', SCREW_R, SCREW_T, 'Z', (0.0, SPOOL_Y, zc + SPOOL_T / 2.0 + SCREW_T / 2.0), M(steel),
                    verts=12, bevel=0.0004, segs=1))

    # Cable exit slot on the rear flank: shallow channel so the line has a believable path out.
    o.append(kl.box('cable_slot', (WIDE - 2 * SIDE_T + 0.006, 0.010, 0.008), (0.0, -LEN / 2.0 + 0.014, -0.012), M(paint),
                    bevel=0.0005, segs=1))
    return o


def status_light():
    o = []
    # Flat emissive-ready strip named status_light: recessed frame plus the light plate.
    x = -WIDE / 2.0 + SIDE_T + LIGHT_T / 2.0
    o.append(kl.box('light_frame', (LIGHT_T, LIGHT_LEN, LIGHT_WIDE), (x, LIGHT_Y, 0.006), M(alu), bevel=0.0006, segs=1))
    o.append(kl.box('status_light', (0.002, LIGHT_LEN - 0.008, LIGHT_WIDE - 0.006), (x + LIGHT_T / 2.0, LIGHT_Y, 0.006),
                    M(light), bevel=0.0004, segs=1))

    # Small bezel pins at each end of the bar so it is not a plain rectangle.
    for i in range(2):
        y = LIGHT_Y - LIGHT_LEN / 2.0 + 0.004 if i == 0 else LIGHT_Y + LIGHT_LEN / 2.0 - 0.004
        o.append(kl.cyl('bezel%d' % i, 0.0035, 0.004, 'X', (x + LIGHT_T / 2.0 + 0.002, y, 0.006), M(alu), verts=10,
                        bevel=0.0004, segs=1))
    return o


def straps():
    o = []
    # Two velcro bands wrapping the housing in X. Outer faces clear the side plates so the
    # straps read as fabric wrapped around the body, not as part of it.
    xs = (-WIDE / 2.0 - STRAP_T / 2.0, WIDE / 2.0 + STRAP_T / 2.0)
    ys = (-0.058, 0.034)
    for si, y in enumerate(ys):
        for i, x in enumerate(xs):
            o.append(kl.box('strap%d_%d' % (si, i), (STRAP_T, STRAP_W, TALL - 0.026), (x, y, 0.0), M(fabric),
                            bevel=0.0012, segs=2))

        # Velcro closure tab hanging off the left band, folded over.
        tab_y = y - STRAP_W / 2.0 - 0.014
        o.append(kl.box('velcro%d' % si, (STRAP_T, 0.022, TALL - 0.038), (xs[0], tab_y, 0.0), M(fabric),
                        bevel=0.0008, segs=1))

        # Keeper loop on the rear strap so the free end has somewhere to fasten.
        if si == 0:
            o.append(kl.cyl('keeper%d' % si, TRIPLE_R, STRAP_T + 0.002, 'X', (xs[0], tab_y - 0.012, 0.0), M(fabric),
                            verts=10, bevel=0.0005, segs=1))

    # Buckle plate on the front strap: small aluminium block where the band anchors.
    o.append(kl.box('buckle', (STRAP_T + 0.004, 0.020, 0.024), (xs[1], ys[1] + STRAP_W / 2.0 - 0.010, 0.0), M(alu),
                    bevel=0.0006, segs=1))
    return o


def team_marking():
    o = []
    # Short picatinny strip on the top flat; loc is the rail start at the base.
    rail_z = TALL / 2.0 - TOP_T / 2.0 + 0.001
    o.extend(kl.picatinny('rail', RAIL_LEN, (0.0, -LEN / 2.0 + 0.048, rail_z), M(alu)))

    # Team marking plate beside the rail, flat on the top surface. Mask channel comes from the
    # team_strip material so the builder bakes it, never albedo alone.
    zc = TALL / 2.0 - TOP_T + STRIP_T / 2.0 + 0.001
    o.append(kl.box('team_strip', (STRIP_WIDE, STRIP_LEN, STRIP_T), (WIDE / 2.0 - SIDE_T - STRIP_WIDE / 2.0 - 0.004,
                    STRIP_Y, zc), M(strip), bevel=0.0004, segs=1))
    return o


def build():
    o = []
    for fn in (housing, nozzle, spool, status_light, straps, team_marking):
        o.extend(fn())
    return o


low, high = kl.lowhigh(build)
part = kl.finalize_part(low, 'grapple_gadget', KIT, 'gadget', mount=None, high=high, order=0, tags=['weapon'],
                        provides={}, stats={'tris_budget': 7000, 'length_m': LEN, 'width_m': WIDE, 'tall_m': TALL,
                        'weight_kg': 0.62, 'mount': 'left forearm', 'nozzle_axis': '+Y'}, kind='weapon')

kl.export_part(part, A.out, res=A.res, samples=A.samples, cpu=A.cpu, team=A.team, agent=A.agent,
               preview=not A.no_preview, preview_dir=A.preview_dir, bake=not A.no_bake, order_count=1, lods=(0.5, 0.15))
print('MODEL DONE grapple_gadget')
