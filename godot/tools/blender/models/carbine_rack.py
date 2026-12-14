"""MODEL JOB sm011: wall carbine rack holding four carbine silhouettes (kit part, prop).

Plain Python plus the KINETIC Blender helper library. Run through the background wrapper:
  & C:/Users/ethan/kinetic-refs/pipeline/blender/run-blender.ps1 -Script <this file> -Out <dir> -Res 1024
Units are meters, Blender Z up with +Y forward. Wall mounted steel rack: concrete back plate against the
wall, two horizontal rails with rubber lined cradles for four weapons, a retention bar across the front of
each cradle, mounting lugs on the back plate, and four simple carbine silhouette blocks (box stock,
receiver, barrel) so the rack reads as full. Team neutral: no team strip material. LOD0 stays under 3500
triangles, so the cradles use low segment counts and the bevel is capped at two segments.

Envelope: 1.2 m wide (+X), 0.25 m deep (+Y), 0.9 m tall (+Z). Origin is the centre of the back plate face
on the wall, so the rack stands proud of the wall in +Y and from z = -H/2 to z = +H/2.
"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import kinetic_lib as kl

A = kl.args()
kl.reset()
KIT = 'carbine_rack'

# Envelope
WIDE = 1.20                   # along +X
DEPTH = 0.25                  # along +Y, measured from the back plate face
TALL = 0.90                   # up +Z, back plate centred on z = 0

# Back plate and mounting
PLATE_T = 0.016               # steel plate thickness
CONC_T = 0.020                # concrete pad behind the plate, against the wall
CRADLE_YS = 0.118             # front plane of both rails, leaves room for the retention bar
RAIL_H = 0.056                # cradle cheek height above the rail deck
RAIL_T = 0.024                # rail deck thickness
CHEEK_T = 0.012               # cradle cheek plate thickness
PAD_T = 0.009                 # rubber liner pad on the rail deck
Z_LOWER = -0.230              # lower rail centreline height
Z_UPPER = 0.230               # upper rail centreline height

# Retention bar: flat steel strap over the front of each cradle, hinged on the upper side
BAR_T = 0.006                 # strap thickness
BAR_W = 0.024                 # strap width
POST_T = 0.012                # hinge post thickness, proud of the plate face
POST_H = 0.078                # hinge post height

# Four weapon positions across the rack
SLOTS = (-0.45, -0.15, 0.15, 0.45)            # x centres
STOCK = (0.036, 0.210, 0.078)                 # stock block: through the cheek pad, proud above the deck
RECV = (0.030, 0.190, 0.048)                  # receiver block, sits on the rubber pad
BARREL_R = 0.0125                              # barrel silhouette radius
BARREL_LEN = 0.260                             # barrel silhouette length
STOCK_ZC = -0.030                              # stock centre above the rail deck

# Materials: worn painted steel, concrete, rubber liner, dark polymer weapon blocks
paint = kl.material('painted_metal', 'cr_paint', color=(0.155, 0.165, 0.150), mask='R')
concrete = kl.material('concrete', 'cr_concrete', color=(0.26, 0.262, 0.252), mask='G')
rubber = kl.material('rubber', 'cr_rubber', color=(0.03, 0.032, 0.03))
steel = kl.material('parkerized_steel', 'cr_steel', color=(0.045, 0.048, 0.046), mask='0')
poly = kl.material('painted_polymer', 'cr_poly', color=(0.075, 0.08, 0.072), mask='0')


def M(m):
    return None if kl._HI else m


def weapon(i, zc):
    """Simple carbine silhouette: box stock, box receiver, round barrel, seated in the cradle."""
    x = SLOTS[i]
    o = []
    y_stock = CRADLE_YS - RAIL_H / 2.0 - STOCK[1] / 2.0
    y_recv = CRADLE_YS - RAIL_H / 2.0 - RECV[1] / 2.0
    z_deck = zc - RAIL_T / 2.0 + PAD_T
    o.append(kl.box('stock%d' % i, STOCK, (x, y_stock, z_deck + STOCK_ZC), M(poly), bevel=0.0015, segs=2))
    o.append(kl.box('recv%d' % i, RECV, (x, y_recv, z_deck + RECV[2] / 2.0), M(poly), bevel=0.0015, segs=2))
    o.append(kl.cyl('barrel%d' % i, BARREL_R, BARREL_LEN, 'Y', (x, y_recv + RECV[1] / 2.0 + BARREL_LEN / 2.0,
                   z_deck + RECV[2] / 2.0), M(steel), verts=12))
    return o


def cradle(i, zc):
    """Rubber lined cradle: rubber pad on the deck plus a cheek plate behind the weapon body."""
    x = SLOTS[i]
    z_deck = zc - RAIL_T / 2.0 + PAD_T / 2.0
    o = [kl.box('pad%d' % i, (0.115, 0.135, PAD_T), (x, CRADLE_YS - RAIL_H / 2.0 - 0.0675, z_deck), M(rubber),
                 bevel=0.0012, segs=1)]
    o.append(kl.box('cheek%d' % i, (0.115, CHEEK_T, RAIL_H), (x, CRADLE_YS - RAIL_H / 2.0 + CHEEK_T / 2.0, zc),
                    M(paint), bevel=0.0015, segs=2))
    return o


def build():
    o = []

    # Back plate against the wall, with a concrete pad behind it so the mount reads as facility work.
    o.append(kl.box('back_plate', (WIDE, PLATE_T, TALL), (0.0, PLATE_T / 2.0, 0.0), M(paint), bevel=0.0015, segs=2))
    o.append(kl.box('wall_pad', (WIDE - 0.04, CONC_T, TALL - 0.04), (0.0, -CONC_T / 2.0, 0.0), M(concrete),
                    bevel=0.0018, segs=2))

    # Mounting lugs: four bolt pads on the plate face, one near each corner.
    for i, (x, z) in enumerate(((-WIDE / 2.0 + 0.075, -TALL / 2.0 + 0.075), (WIDE / 2.0 - 0.075, -TALL / 2.0 + 0.075),
                                (-WIDE / 2.0 + 0.075, TALL / 2.0 - 0.075), (WIDE / 2.0 - 0.075, TALL / 2.0 - 0.075))):
        o.append(kl.box('lug%d' % i, (0.046, 0.014, 0.046), (x, PLATE_T + 0.007, z), M(steel), bevel=0.0010, segs=1))

    # Two horizontal rails: deck plus cradle cheek and rubber pad for each of the four positions.
    for zc in (Z_LOWER, Z_UPPER):
        o.append(kl.box('rail%d' % int((zc + 0.5) * 100), (WIDE - 0.06, RAIL_H, RAIL_T),
                        (0.0, CRADLE_YS - RAIL_H / 2.0, zc), M(paint), bevel=0.0015, segs=2))
    for i in range(4):
        o.extend(cradle(i, Z_LOWER))
        o.extend(cradle(i, Z_UPPER))

    # Retention bar: one flat steel strap across the front of each cradle row, held by hinge posts.
    for zc in (Z_LOWER, Z_UPPER):
        y_bar = CRADLE_YS + BAR_W / 2.0
        o.append(kl.box('bar_%d' % int((zc + 0.5) * 100), (WIDE - 0.08, BAR_T, BAR_W), (0.0, y_bar, zc), M(steel),
                        bevel=0.0012, segs=1))
        for x in (-WIDE / 2.0 + 0.055, WIDE / 2.0 - 0.055):
            o.append(kl.box('post_%d' % int((x + 0.6) * 100), (POST_T, POST_T, POST_H),
                            (x, PLATE_T + POST_T / 2.0, zc), M(steel), bevel=0.0012, segs=1))

    # Four carbine silhouettes so the rack reads as full.
    for i in range(4):
        o.extend(weapon(i, Z_LOWER))
        o.extend(weapon(i, Z_UPPER))

    return o


low, high = kl.lowhigh(build)

part = kl.finalize_part(low, 'carbine_rack', KIT, 'prop_rack', mount=None, high=high, order=0, tags=['prop'],
                        provides={}, stats={'tris_budget': 3500, 'width_m': WIDE, 'depth_m': DEPTH, 'height_m': TALL,
                        'weapons': 4, 'team_marking': 'none'}, kind='prop')

kl.export_part(part, A.out, res=A.res, samples=A.samples, cpu=A.cpu, team=A.team, agent=A.agent,
               preview=not A.no_preview, preview_dir=A.preview_dir, bake=not A.no_bake, order_count=1, lods=(0.5, 0.15))
print('MODEL DONE carbine_rack')
