"""MODEL JOB sm010: armory cage wall section with a hinged gate (kit part, prop).

Plain Python plus the KINETIC Blender helper library. Run through the background wrapper:
  & C:/Users/ethan/kinetic-refs/pipeline/blender/run-blender.ps1 -Script <this file> -Out <dir> -Res 1024
Units are meters, Blender Z up with +Y forward. Welded steel mesh cage wall: square tube frame top and
bottom plus verticals, crossed thin bars for the wire mesh, a hinged gate on the left third with hinge
pills and a padlock hasp, a counter shelf at 1.0 m supported by two brackets, and a red warning stencil
panel across the top rail. Team neutral: no team strip material. LOD0 stays under 4500 triangles, so the
mesh bars are single segment bevels and the bar count is capped at 32.

Envelope: 3.0 m wide (+X), 0.4 m deep (+Y), 2.8 m tall (+Z). Origin is the centre of the wall footprint
at ground level, so the frame sits from z = 0 to z = TALL.
"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import kinetic_lib as kl

A = kl.args()
kl.reset()
KIT = 'armory_cage'

# Envelope
WIDE = 3.0                    # along +X, left edge at -1.5, right edge at +1.5
DEPTH = 0.4                   # along +Y, front face at +Y
TALL = 2.8                    # up +Z, ground level at z = 0

# Frame: square tube members
POST = 0.060                  # square tube edge length
TOP_Y = DEPTH * 0.45          # frame plane, slightly back from the front face so mesh and shelf read proud
CROSS_Z0 = 0.90               # mid horizontal rail height, keeps the lower panel open for the gate

# Gate: left third of the wall, opening from x = -1.36 to x = -0.24
GATE_X0 = -1.36
GATE_X1 = -0.24
GATE_Z0 = 0.12                # bottom rail of the gate leaf, sill gap below it
GATE_Z1 = 2.20                # top rail of the gate leaf
GATE_POST = 0.050             # gate frame tube edge length
GATE_MID_Z = 1.30             # gate mid rail

# Mesh bars: crossed thin flat bars, capped so LOD0 stays inside the triangle budget
BAR_T = 0.006                 # bar thickness
BAR_W = 0.022                 # bar width
V_COUNT = 9                   # vertical bars in the right panel
H_COUNT = 8                   # horizontal bars in the right panel

# Counter shelf at 1.0 m
SHELF_Z = 1.00                # top face of the shelf deck
DECK_T = 0.025                # steel deck thickness
BRACKET_T = 0.008             # angle bracket plate thickness
BRACKET_D = 0.170             # bracket depth along Y
BRACKET_H = 0.200             # bracket height up the frame plane

# Padlock hasp: two flat plates meeting at a padlug on the gate stile and frame post
HAS_P_T = 0.005               # hasp plate thickness
HAS_P_W = 0.034               # hasp plate width
HAS_P_LEN = 0.120             # hasp plate length along Y
HAS_LUG_R = 0.011             # padlug ring radius
HAS_LUG_T = 0.008             # padlug bar thickness

# Red warning stencil panel across the top rail
STENCIL_T = 0.004             # decal plate thickness, proud of the front face
STENCIL_H = 0.220             # stencil band height
STENCIL_X0 = -1.30            # stencil runs from here to x = +1.40 so it clears the gate opening
STENCIL_ZC = 2.56

frame = kl.material('painted_metal', 'ac_paint', color=(0.155, 0.165, 0.150), mask='R')
mesh = kl.material('parkerized_steel', 'ac_mesh', color=(0.045, 0.048, 0.046), mask='0')
shelf = kl.material('painted_metal', 'ac_shelf', color=(0.13, 0.138, 0.125), mask='R')
concrete = kl.material('concrete', 'ac_concrete', color=(0.26, 0.262, 0.252), mask='G')
stencil = kl.material('decal_stripes', 'ac_stencil', a=(0.82, 0.14, 0.10), b=(0.03, 0.03, 0.03), count=6.0, mask='G')


def M(m):
    return None if kl._HI else m


def bar(name, size, loc, mat):
    """Thin mesh bar: single segment bevel keeps it inside the LOD0 triangle budget."""
    return kl.box(name, size, loc, M(mat), bevel=0.0012, segs=1)


def build():
    o = []

    # Right panel span, from the gate post to the right end post, with a small inset for the bars.
    x0 = GATE_X1 + POST / 2.0 + 0.05
    x1 = WIDE / 2.0 - POST / 2.0 - 0.05
    xc = (x0 + x1) / 2.0
    xspan = x1 - x0

    # Frame plane: the welded mesh sits at TOP_Y along Y and is proud of it by one tube width.
    zc_bot = POST / 2.0
    zc_top = TALL - POST / 2.0
    o.append(kl.box('rail_bottom', (WIDE, POST, POST), (0.0, TOP_Y, zc_bot), M(frame), bevel=0.0015, segs=2))
    o.append(kl.box('rail_top', (WIDE, POST, POST), (0.0, TOP_Y, zc_top), M(frame), bevel=0.0015, segs=2))
    o.append(kl.box('cross_mid', (xspan, POST * 0.8, POST * 0.8), (xc, TOP_Y, CROSS_Z0), M(frame), bevel=0.0012, segs=2))

    # Vertical posts: one at each end and one on the gate side of the opening.
    for x in (-WIDE / 2.0 + POST / 2.0, GATE_X1 + POST / 2.0, WIDE / 2.0 - POST / 2.0):
        o.append(kl.box('post_%d' % int((x + 1.5) * 100), (POST, POST, TALL - POST), (x, TOP_Y, TALL / 2.0),
                        M(frame), bevel=0.0015, segs=2))

    # Gate leaf frame: bottom, top and mid rails plus the hinge stile and the latch stile.
    gx = (GATE_X0 + GATE_X1) / 2.0
    gz = (GATE_Z0 + GATE_Z1) / 2.0
    o.append(kl.box('gate_bottom', (GATE_X1 - GATE_X0, POST * 0.8, POST * 0.8), (gx, TOP_Y, GATE_Z0), M(frame), bevel=0.0012, segs=2))
    o.append(kl.box('gate_top', (GATE_X1 - GATE_X0, POST * 0.8, POST * 0.8), (gx, TOP_Y, GATE_Z1), M(frame), bevel=0.0012, segs=2))
    o.append(kl.box('gate_mid', (GATE_X1 - GATE_X0 - GATE_POST, POST * 0.7, POST * 0.7), (gx, TOP_Y, GATE_MID_Z), M(frame), bevel=0.0012, segs=2))
    o.append(kl.box('gate_stile_hinge', (GATE_POST, POST * 0.9, GATE_Z1 - GATE_Z0), (GATE_X0 + GATE_POST / 2.0, TOP_Y, gz), M(frame), bevel=0.0012, segs=2))
    o.append(kl.box('gate_stile_latch', (GATE_POST, POST * 0.9, GATE_Z1 - GATE_Z0), (GATE_X1 - GATE_POST / 2.0, TOP_Y, gz), M(frame), bevel=0.0012, segs=2))

    # Hinge pills: three short barrels on the hinge stile, half on the leaf and half on the frame post.
    for i in range(3):
        z = 0.45 + i * 0.62
        o.append(kl.cyl('hinge_%d' % i, 0.018, 0.070, 'Z', (GATE_X0 + GATE_POST / 2.0, TOP_Y, z), M(mesh), verts=14))

    # Crossed mesh bars in the right panel only, since the gate leaf carries its own bars.
    for i in range(V_COUNT):
        x = x0 + xspan * i / float(V_COUNT - 1)
        o.append(bar('vbar%d' % i, (BAR_W, BAR_T, TALL - POST * 2.0), (x, TOP_Y, TALL / 2.0), mesh))
    for i in range(H_COUNT):
        z = POST + 0.18 + i * 0.25
        if z > TALL - POST - 0.05:
            break
        o.append(bar('hbar%d' % i, (xspan, BAR_T, BAR_W), (xc, TOP_Y, z), mesh))

    # Gate leaf mesh: three verticals and four horizontals inside the leaf frame.
    gx0 = GATE_X0 + GATE_POST
    gx1 = GATE_X1 - GATE_POST
    for i in range(3):
        x = gx0 + (gx1 - gx0) * i / 2.0
        o.append(bar('gvbar%d' % i, (BAR_W, BAR_T, GATE_Z1 - GATE_Z0 - GATE_POST), (x, TOP_Y, gz), mesh))
    for i in range(4):
        z = GATE_Z0 + 0.22 + i * 0.30
        if z > GATE_Z1 - GATE_POST:
            break
        o.append(bar('ghbar%d' % i, (gx1 - gx0, BAR_T, BAR_W), ((gx0 + gx1) / 2.0, TOP_Y, z), mesh))

    # Counter shelf: steel deck at 1.0 m on two angle brackets welded to the frame plane.
    deck_x0 = x0 + 0.01
    deck_x1 = x1 - 0.01
    o.append(kl.box('shelf_deck', (deck_x1 - deck_x0, DEPTH - TOP_Y - 0.02, DECK_T),
                    ((deck_x0 + deck_x1) / 2.0, (TOP_Y + DEPTH - 0.02) / 2.0, SHELF_Z - DECK_T / 2.0), M(shelf), bevel=0.0015, segs=2))
    for x in (deck_x0 + 0.10, deck_x1 - 0.10):
        o.append(kl.box('bracket_%d' % int((x + 1.5) * 100), (BAR_W, BRACKET_D, BRACKET_T),
                        (x, TOP_Y + BAR_T / 2.0, SHELF_Z - DECK_T - BRACKET_H / 2.0), M(shelf), bevel=0.0010, segs=1))
        o.append(kl.box('bracket_riser_%d' % int((x + 1.5) * 100), (BAR_W, BAR_T, BRACKET_H),
                        (x, TOP_Y + BAR_T / 2.0, SHELF_Z - DECK_T - BRACKET_H / 2.0), M(shelf), bevel=0.0010, segs=1))

    # Padlock hasp on the latch side: plate on the frame post meets a shorter plate on the gate stile,
    # with a padlug ring standing proud of the front face so a padlock can hang from it.
    hx = WIDE / 2.0 - POST + HAS_P_T / 2.0
    o.append(kl.box('hasp_post', (HAS_P_T, HAS_P_LEN, HAS_P_W), (hx, TOP_Y + HAS_P_LEN / 2.0, GATE_MID_Z), M(mesh), bevel=0.0010, segs=1))
    hg = GATE_X1 - GATE_POST + HAS_P_T / 2.0
    o.append(kl.box('hasp_gate', (HAS_P_T, HAS_P_LEN * 0.75, HAS_P_W), (hg, TOP_Y + HAS_P_LEN * 0.375, GATE_MID_Z - 0.14), M(mesh), bevel=0.0010, segs=1))
    o.append(kl.cyl('hasp_lug', HAS_LUG_R, HAS_LUG_T, 'Y', (hg, TOP_Y + HAS_P_LEN * 0.75 + HAS_LUG_R, GATE_MID_Z - 0.14), M(mesh), verts=16))

    # Red warning stencil panel on the front face of the top rail, clear of the gate opening.
    sx = (STENCIL_X0 + WIDE / 2.0 - POST / 2.0) / 2.0
    o.append(kl.box('stencil_panel', (WIDE / 2.0 - POST / 2.0 - STENCIL_X0, STENCIL_T, STENCIL_H),
                    (sx, TOP_Y + POST / 2.0 + STENCIL_T / 2.0, STENCIL_ZC), M(stencil), bevel=0.0010, segs=1))

    # Concrete curb at the foot of the wall on the front side: grounds the asset as a facility floor.
    o.append(kl.box('curb', (WIDE, DEPTH - TOP_Y - POST / 2.0, 0.055),
                    (0.0, (TOP_Y + POST / 2.0 + DEPTH) / 2.0, 0.0275), M(concrete), bevel=0.0018, segs=2))

    return o


low, high = kl.lowhigh(build)

part = kl.finalize_part(low, 'armory_cage', KIT, 'prop_armory', mount=None, high=high, order=0, tags=['prop'],
                        provides={}, stats={'tris_budget': 4500, 'width_m': WIDE, 'depth_m': DEPTH, 'height_m': TALL,
                        'mesh_bars': 32, 'gate_open': True, 'team_marking': 'none'}, kind='prop')

kl.export_part(part, A.out, res=A.res, samples=A.samples, cpu=A.cpu, team=A.team, agent=A.agent,
               preview=not A.no_preview, preview_dir=A.preview_dir, bake=not A.no_bake, order_count=1, lods=(0.5, 0.15))
print('MODEL DONE armory_cage')
