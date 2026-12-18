"""MODEL JOB sm028: freestanding spawn bay weapon rack (kit part, prop).

Plain Python plus the KINETIC Blender helper library. Run through the background wrapper:
  & C:/Users/ethan/kinetic-refs/pipeline/blender/run-blender.ps1 -Script <this file> -Out <dir> -Res 1024
Units are meters, Blender Z up with +Y forward. Freestanding steel frame rack: bolted base plate with four
feet, two uprights, two shelves with rubber lined cradles for three carbines each, a flat header panel at the
top carrying the team strip, and three simple carbine silhouettes per shelf so the rack reads as full.
LOD0 stays under 4500 triangles, so cylinders use low segment counts and bevels are capped at two segments.

Envelope: 1.4 m wide (+X), 0.5 m deep (+Y), 1.6 m tall (+Z). Origin is the centre of the footprint on the
floor, so the rack stands from z = 0 upward and faces +Y.
"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import kinetic_lib as kl

A = kl.args()
kl.reset()
KIT = 'weapon_rack_spawn'

# Envelope
WIDE = 1.40                   # along +X
DEPTH = 0.50                  # along +Y, front face at +Y
TALL = 1.60                   # up +Z from the floor

# Base and feet
BASE_T = 0.020                # steel base plate thickness
CONC_T = 0.014                # concrete pad under the base plate
FOOT_H = 0.030                # rubber foot pad height
FOOT = (0.090, 0.110, FOOT_H)
BOLT_R = 0.011                # anchor bolt head radius
BOLT_H = 0.016

# Frame
POST_W = 0.055                # upright section width along X
POST_D = 0.045                # upright section depth along Y
POST_T = 0.006                # steel plate thickness for uprights and shelves
SILL_Y = 0.235                # shelf deck centre depth, leaves room for the cradle cheek
RAIL_H = 0.050                # cradle cheek height above the shelf deck
PAD_T = 0.009                 # rubber liner pad on the deck
Z_LOWER = 0.640               # lower shelf deck centreline height
Z_UPPER = 1.075               # upper shelf deck centreline height

# Header panel
HDR_H = 0.230                 # header panel height
HDR_Z = 1.445                 # header panel centre height
STRIP_T = 0.006               # team strip thickness, proud of the header front face
STRIP_W = 0.078               # team strip band height

# Weapon positions across each shelf
SLOTS = (-0.44, 0.0, 0.44)
STOCK = (0.036, 0.210, 0.078)                 # stock block, proud above the deck
RECV = (0.030, 0.190, 0.048)                  # receiver block, sits on the rubber pad
BARREL_R = 0.0125                              # barrel silhouette radius
BARREL_LEN = 0.260                             # barrel silhouette length
STOCK_ZC = -0.030                              # stock centre above the deck

# Materials: worn painted steel, concrete floor pad, rubber liner, dark polymer weapon blocks
paint = kl.material('painted_metal', 'wrs_paint', color=(0.150, 0.160, 0.148), mask='R')
concrete = kl.material('concrete', 'wrs_concrete', color=(0.255, 0.258, 0.248), mask='G')
rubber = kl.material('rubber', 'wrs_rubber', color=(0.030, 0.032, 0.030), mask='0')
steel = kl.material('parkerized_steel', 'wrs_steel', color=(0.045, 0.048, 0.046), mask='0')
poly = kl.material('painted_polymer', 'wrs_poly', color=(0.075, 0.080, 0.072), mask='0')
strip = kl.material('team_strip', 'wrs_strip', team=A.team)


def M(m):
    return None if kl._HI else m


def weapon(i, zc):
    """Simple carbine silhouette: box stock, box receiver, round barrel, seated in the cradle."""
    x = SLOTS[i]
    z_deck = zc - POST_T / 2.0 + PAD_T
    y_stock = SILL_Y - RAIL_H / 2.0 - STOCK[1] / 2.0
    y_recv = SILL_Y - RAIL_H / 2.0 - RECV[1] / 2.0
    o = []
    o.append(kl.box('stock%d' % i, STOCK, (x, y_stock, z_deck + STOCK_ZC), M(poly), bevel=0.0015, segs=2))
    o.append(kl.box('recv%d' % i, RECV, (x, y_recv, z_deck + RECV[2] / 2.0), M(poly), bevel=0.0015, segs=2))
    o.append(kl.cyl('barrel%d' % i, BARREL_R, BARREL_LEN, 'Y',
                    (x, y_recv + RECV[1] / 2.0 + BARREL_LEN / 2.0, z_deck + RECV[2] / 2.0), M(steel), verts=12))
    return o


def cradle(i, zc):
    """Rubber lined cradle: rubber pad on the deck plus a cheek plate behind the weapon body."""
    x = SLOTS[i]
    z_deck = zc - POST_T / 2.0 + PAD_T / 2.0
    o = [kl.box('pad%d' % i, (0.115, 0.135, PAD_T), (x, SILL_Y - RAIL_H / 2.0 - 0.0675, z_deck), M(rubber),
                 bevel=0.0012, segs=1)]
    o.append(kl.box('cheek%d' % i, (0.115, POST_T, RAIL_H), (x, SILL_Y - RAIL_H / 2.0 + POST_T / 2.0, zc),
                    M(paint), bevel=0.0015, segs=2))
    return o


def build():
    o = []

    # Base: concrete pad on the floor, steel plate above it, four rubber feet, four anchor bolt heads.
    o.append(kl.box('floor_pad', (WIDE - 0.06, DEPTH - 0.06, CONC_T), (0.0, DEPTH / 2.0, CONC_T / 2.0), M(concrete),
                    bevel=0.0018, segs=2))
    o.append(kl.box('base_plate', (WIDE - 0.04, DEPTH - 0.04, BASE_T), (0.0, DEPTH / 2.0, CONC_T + BASE_T / 2.0),
                    M(paint), bevel=0.0015, segs=2))
    for i, (x, y) in enumerate(((-WIDE / 2.0 + 0.075, DEPTH / 2.0 - 0.060), (WIDE / 2.0 - 0.075, DEPTH / 2.0 - 0.060),
                                (-WIDE / 2.0 + 0.075, DEPTH / 2.0 + 0.060), (WIDE / 2.0 - 0.075, DEPTH / 2.0 + 0.060))):
        o.append(kl.box('foot%d' % i, FOOT, (x, y, CONC_T + BASE_T + FOOT_H / 2.0), M(rubber), bevel=0.0012, segs=1))
        o.append(kl.cyl('bolt%d' % i, BOLT_R, BOLT_H, 'Z', (x, y, CONC_T + BASE_T + FOOT_H + BOLT_H / 2.0),
                        M(steel), verts=6))

    # Two uprights with a top cap rail, braced by a lower cross member.
    z_base = CONC_T + BASE_T
    for x in (-WIDE / 2.0 + POST_W / 2.0, WIDE / 2.0 - POST_W / 2.0):
        o.append(kl.box('upright_%d' % int((x + 0.7) * 100), (POST_W, POST_D, TALL - z_base - HDR_H / 2.0 - STRIP_T),
                        (x, DEPTH / 2.0 - POST_D / 2.0, z_base + (TALL - z_base - HDR_H / 2.0 - STRIP_T) / 2.0),
                        M(paint), bevel=0.0015, segs=2))
    for i, x in enumerate((-WIDE / 2.0 + POST_W / 2.0, WIDE / 2.0 - POST_W / 2.0)):
        o.append(kl.box('brace%d' % i, (POST_W * 0.7, POST_D * 0.7, TALL - z_base), (x, DEPTH / 2.0 - POST_D / 2.0,
                        z_base + (TALL - z_base) / 2.0), M(steel), bevel=0.0012, segs=1))

    # Two shelves: deck spanning between the uprights, cradle cheek and rubber pad per weapon position.
    for zc in (Z_LOWER, Z_UPPER):
        o.append(kl.box('shelf_%d' % int((zc + 0.5) * 100), (WIDE - POST_W, POST_D, POST_T),
                        (0.0, DEPTH / 2.0 - POST_D / 2.0, zc), M(paint), bevel=0.0015, segs=2))
    for i in range(3):
        o.extend(cradle(i, Z_LOWER))
        o.extend(cradle(i, Z_UPPER))

    # Header panel: flat plate across the top, front face facing +Y for the team marking.
    o.append(kl.box('header', (WIDE - POST_W, POST_T, HDR_H), (0.0, DEPTH / 2.0 - POST_D / 2.0 + POST_T / 2.0, HDR_Z),
                    M(paint), bevel=0.0015, segs=2))
    o.append(kl.box('team_strip', (WIDE - POST_W - 0.120, STRIP_T, STRIP_W),
                    (0.0, DEPTH / 2.0 - POST_D / 2.0 + POST_T + STRIP_T / 2.0, HDR_Z), M(strip), bevel=0.0004, segs=1))

    # Three carbine silhouettes per shelf so the rack reads as full.
    for i in range(3):
        o.extend(weapon(i, Z_LOWER))
        o.extend(weapon(i, Z_UPPER))

    return o


low, high = kl.lowhigh(build)

part = kl.finalize_part(low, 'weapon_rack_spawn', KIT, 'prop_rack_spawn', mount=None, high=high, order=0, tags=['prop'],
                        provides={}, stats={'tris_budget': 4500, 'width_m': WIDE, 'depth_m': DEPTH, 'height_m': TALL,
                        'weapons': 6, 'team_marking': 'header strip'}, kind='prop')

kl.export_part(part, A.out, res=A.res, samples=A.samples, cpu=A.cpu, team=A.team, agent=A.agent,
               preview=not A.no_preview, preview_dir=A.preview_dir, bake=not A.no_bake, order_count=1, lods=(0.5, 0.15))
print('MODEL DONE weapon_rack_spawn')
