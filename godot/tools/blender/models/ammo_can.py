"""MODEL JOB sm012: steel ammo can.

Run through the wrapper:
    run-blender.ps1 -Script godot/tools/blender/models/ammo_can.py -Out <dir> -Res 1024

Units are meters, Z up, forward along +Y. The asset is a classic military ammo can: rolled steel box
with stiffening ribs on the broad sides, hinged lid with a latch and carry handle, rubber gasket line,
and a flat stencilled panel. Team neutral.
"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import kinetic_lib as kl

A = kl.args()
kl.reset()
KIT = 'ammo_can'

# Overall can body dimensions.
LEN = 0.30                # X, left to right
WID = 0.15                # Y, front to back
HGT = 0.19                # Z, base to top of body

# Wall, lid and detail thicknesses.
WALL = 0.004
RIB_D = 0.0025
BASE_T = 0.006
LID_T = 0.005
GASKET_T = 0.0018
HING_W = 0.030
HING_T = 0.004
LATCH_T = 0.006
PANEL_T = 0.0012

# Carry handle: two uprights plus a flat bar with a rubber grip pad.
HND_H = 0.045
HND_W = 0.100
HND_BAR_T = 0.006
HND_UP_T = 0.005

# Materials. Olive drab painted steel, dark steel hardware, rubber gasket.
paint = kl.material('painted_metal', 'can_paint', color=(0.145, 0.165, 0.128), mask='R')
hardware = kl.material('parkerized_steel', 'can_hardware')
gasket = kl.material('rubber', 'can_gasket')
panel = kl.material('painted_metal', 'can_stencil_panel', color=(0.16, 0.175, 0.14), mask='G')


def M(m):
    return None if kl._HI else m


def build():
    o = []

    # Body: base plate plus four thin walls so the rolled seams read as real sheet metal.
    top_wall_z = BASE_T + (HGT - BASE_T - LID_T) / 2
    o.append(kl.box('base', (LEN, WID, BASE_T), (0, 0, BASE_T / 2), M(paint), bevel=0.001, segs=1))
    o.append(kl.box('front_wall', (LEN - 2 * WALL, WALL, HGT - BASE_T - LID_T), (0, WID / 2 - WALL / 2, top_wall_z), M(paint), bevel=0.0008, segs=1))
    o.append(kl.box('back_wall', (LEN - 2 * WALL, WALL, HGT - BASE_T - LID_T), (0, -WID / 2 + WALL / 2, top_wall_z), M(paint), bevel=0.0008, segs=1))
    o.append(kl.box('left_wall', (WALL, WID - 2 * WALL, HGT - BASE_T - LID_T), (-LEN / 2 + WALL / 2, 0, top_wall_z), M(paint), bevel=0.0008, segs=1))
    o.append(kl.box('right_wall', (WALL, WID - 2 * WALL, HGT - BASE_T - LID_T), (LEN / 2 - WALL / 2, 0, top_wall_z), M(paint), bevel=0.0008, segs=1))

    # Rolled edge beads along the four vertical corners.
    for sx in (-1, 1):
        for sy in (-1, 1):
            o.append(kl.box('bead_%d%d' % (sx, sy), (WALL * 1.4, WALL * 1.4, HGT - BASE_T - LID_T),
                            (sx * (LEN / 2 - WALL / 2), sy * (WID / 2 - WALL / 2), top_wall_z),
                            M(paint), bevel=0.0006, segs=1))

    # Stiffening ribs on both broad faces: one horizontal band plus two vertical ribs each side.
    rib_z = BASE_T + (HGT - BASE_T - LID_T) * 0.52
    o.append(kl.box('rib_front_band', (LEN - 4 * WALL, RIB_D, 0.018), (0, WID / 2 + RIB_D / 2 - WALL, rib_z), M(paint), bevel=0.0005, segs=1))
    o.append(kl.box('rib_back_band', (LEN - 4 * WALL, RIB_D, 0.018), (0, -WID / 2 - RIB_D / 2 + WALL, rib_z), M(paint), bevel=0.0005, segs=1))
    for x in (-LEN * 0.26, LEN * 0.26):
        o.append(kl.box('rib_front_col', (0.014, RIB_D, HGT - BASE_T - LID_T - 0.03), (x, WID / 2 + RIB_D / 2 - WALL, rib_z), M(paint), bevel=0.0005, segs=1))
        o.append(kl.box('rib_back_col', (0.014, RIB_D, HGT - BASE_T - LID_T - 0.03), (x, -WID / 2 - RIB_D / 2 + WALL, rib_z), M(paint), bevel=0.0005, segs=1))

    # Flat stencilled panel on the front face, no text.
    o.append(kl.box('stencil_panel', (LEN * 0.46, PANEL_T, HGT * 0.28), (-LEN * 0.16, WID / 2 + RIB_D - PANEL_T / 2, rib_z + 0.004), M(panel), bevel=0.0003, segs=1))

    # Lid: flat plate over the top with a proud rim and the gasket line just under it.
    lid_z = HGT - LID_T / 2
    o.append(kl.box('lid', (LEN, WID, LID_T), (0, 0, lid_z), M(paint), bevel=0.001, segs=1))
    o.append(kl.box('lid_rim_front', (LEN + 0.004, 0.003, LID_T + 0.002), (0, WID / 2 + 0.0015, lid_z), M(paint), bevel=0.0005, segs=1))
    o.append(kl.box('lid_rim_back', (LEN + 0.004, 0.003, LID_T + 0.002), (0, -WID / 2 - 0.0015, lid_z), M(paint), bevel=0.0005, segs=1))
    o.append(kl.box('lid_rim_left', (0.003, WID + 0.004, LID_T + 0.002), (-LEN / 2 - 0.0015, 0, lid_z), M(paint), bevel=0.0005, segs=1))
    o.append(kl.box('lid_rim_right', (0.003, WID + 0.004, LID_T + 0.002), (LEN / 2 + 0.0015, 0, lid_z), M(paint), bevel=0.0005, segs=1))
    gasket_z = HGT - LID_T - GASKET_T / 2
    o.append(kl.box('gasket_front', (LEN - 3 * WALL, GASKET_T, 0.004), (0, WID / 2 - WALL / 2, gasket_z), M(gasket), bevel=0.0004, segs=1))
    o.append(kl.box('gasket_back', (LEN - 3 * WALL, GASKET_T, 0.004), (0, -WID / 2 + WALL / 2, gasket_z), M(gasket), bevel=0.0004, segs=1))

    # Hinge line on the back edge: barrel plus three knuckles and two pins.
    hy = -WID / 2 - HING_T / 2
    hinge_z = HGT - LID_T * 0.5
    o.append(kl.cyl('hinge_barrel', 0.008, LEN - 4 * WALL, 'X', (0, hy, hinge_z), M(hardware), verts=12, bevel=0.0004, segs=1))
    for x in (-LEN * 0.36, 0.0, LEN * 0.36):
        o.append(kl.box('knuckle', (0.018, HING_T, 0.016), (x, hy + HING_T / 2, hinge_z), M(hardware), bevel=0.0004, segs=1))
    for x in (-LEN * 0.18, LEN * 0.18):
        o.append(kl.cyl('hinge_pin', 0.0035, 0.012, 'Y', (x, hy - 0.006, hinge_z), M(hardware), verts=10, bevel=0.0003, segs=1))

    # Latch on the front edge: plate, swing lever, pivot screw and the catch stud on the body.
    latch_x = LEN * 0.22
    latch_z = HGT - LID_T - 0.012
    o.append(kl.box('latch_plate', (0.030, LATCH_T, 0.022), (latch_x, WID / 2 + LATCH_T / 2, latch_z), M(hardware), bevel=0.0005, segs=1))
    o.append(kl.box('latch_lever', (0.024, 0.005, 0.016), (latch_x, WID / 2 + LATCH_T + 0.0025, latch_z - 0.014), M(hardware), bevel=0.0004, segs=1))
    o.append(kl.cyl('latch_screw', 0.0045, 0.006, 'Y', (latch_x, WID / 2 + LATCH_T + 0.003, latch_z), M(hardware), verts=12, bevel=0.0003, segs=1))
    o.append(kl.box('catch_stud', (0.020, 0.006, 0.010), (latch_x, WID / 2 + WALL / 2, latch_z - 0.030), M(hardware), bevel=0.0004, segs=1))

    # Carry handle on the lid: two uprights bolted to the top, flat bar, rubber grip pad.
    bar_z = HGT + HND_H
    o.append(kl.box('handle_bar', (HND_W, 0.022, HND_BAR_T), (0, 0, bar_z), M(hardware), bevel=0.0006, segs=1))
    o.append(kl.box('handle_pad', (HND_W * 0.58, 0.024, 0.004), (0, 0, bar_z + HND_BAR_T / 2 + 0.002), M(gasket), bevel=0.0004, segs=1))
    for x in (-HND_W / 2 + 0.006, HND_W / 2 - 0.006):
        o.append(kl.box('handle_upright', (HND_UP_T, 0.014, HND_H), (x, 0, HGT + HND_H / 2), M(hardware), bevel=0.0005, segs=1))
        o.append(kl.cyl('handle_bolt', 0.004, 0.006, 'Z', (x, 0, HGT + 0.003), M(hardware), verts=12, bevel=0.0003, segs=1))

    return o


low, high = kl.lowhigh(build)
part = kl.finalize_part(low, 'ammo_can', KIT, 'prop_ammo', mount=None, high=high, order=0, tags=['prop'], provides={},
                        stats={'tris_budget': 1800, 'length_m': LEN, 'width_m': WID, 'height_m': HGT}, kind='prop')

kl.export_part(part, A.out, res=A.res, samples=A.samples, cpu=A.cpu, team=A.team, agent=A.agent,
               preview=not A.no_preview, preview_dir=A.preview_dir, bake=not A.no_bake, order_count=1, lods=(0.5, 0.15))
print('MODEL DONE ammo_can')
