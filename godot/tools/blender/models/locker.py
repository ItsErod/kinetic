"""MODEL JOB sm015: single door steel locker (prop).

Plain Python plus the KINETIC Blender helper library. Run through the background wrapper:
  & C:/Users/ethan/kinetic-refs/pipeline/blender/run-blender.ps1 -Script <this file> -Out <dir> -Res 1024
Units are meters, Blender Z up with +Y forward. Gym style military facility locker: sheet steel carcass
with a rolled hem around the front opening, louvre slots top and bottom (6 recessed slats each), door
panel proud of the frame, pull handle, latch plate with hook and catch staples, flat number plate on the
upper door, four feet, and a team colour band across the top of the door. The builder bakes the mask so
Godot tints the strip per team.

Envelope: 0.45 m wide (+X), 0.50 m deep (+Y), 1.95 m tall (+Z). Origin is the centre of the footprint at
ground level, so the carcass runs from z = FOOT_H to z = TALL and y from -DEPTH/2 to +DEPTH/2. The door
faces +Y. LOD0 stays inside 2500 triangles: single segment bevels on the big panels, small vertex counts
on cylinders, and about 90 objects.
"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import kinetic_lib as kl

A = kl.args()
kl.reset()
KIT = 'locker'

# Envelope
WIDE = 0.45                   # along +X
DEPTH = 0.50                  # along +Y, door face at +Y
TALL = 1.95                   # up +Z, ground level at z = 0

# Carcass panels and the rolled hem around the opening
PANEL_T = 0.012               # sheet steel thickness
BACK_T = 0.014                # back panel, slightly heavier
FOOT_H = 0.060                # plinth height, feet blocks under it
HEM_T = 0.018                 # front frame width around the opening
DOOR_T = 0.010                # door panel thickness

# Door geometry: hinge side is the left edge (negative X)
DOOR_X0 = -WIDE / 2 + HEM_T
DOOR_X1 = WIDE / 2 - HEM_T
DOOR_Z0 = FOOT_H + HEM_T
DOOR_Z1 = TALL - HEM_T
DOOR_W = DOOR_X1 - DOOR_X0
DOOR_H = DOOR_Z1 - DOOR_Z0
DOOR_Y = DEPTH / 2 - PANEL_T - DOOR_T / 2.0

# Louvre field: recessed slats punched into the door, 6 slots top and 6 bottom
LOUVRE_INSET = 0.018          # door panel band reserved for each louvre field
SLAT_T = 0.004                # recess depth inside the panel band
SLAT_W = 0.020                # slat height
SLAT_GAP = 0.016              # gap between slats, kept solid so LOD0 keeps its edges
LOUVRE_X0 = DOOR_X0 + 0.045
LOUVRE_X1 = DOOR_X1 - 0.045

# Hardware: pull handle, latch plate, hook, catch staples, hinge pills, feet
HANDLE_W = 0.060
HANDLE_T = 0.022
HANDLE_R = 0.008
LATCH_W = 0.070
LATCH_T = 0.014
FOOT_W = 0.050
FOOT_D = 0.070

# Materials: worn painted steel body, darker recessed slats, dark steel hardware, rubber foot pads
body_paint = kl.material('painted_metal', 'lk_body_paint', color=(0.165, 0.185, 0.175), mask='R')
slat_paint = kl.material('painted_metal', 'lk_slat_paint', color=(0.115, 0.128, 0.122), mask='R')
plate_paint = kl.material('painted_polymer', 'lk_number_plate', color=(0.20, 0.20, 0.19), mask='G')
strip_mat = kl.material('team_strip', 'lk_team_strip', team=A.team)
hardware = kl.material('parkerized_steel', 'lk_hardware')
rubber_foot = kl.material('rubber', 'lk_foot')


def M(m):
    return None if kl._HI else m


def louvre_field(name, z0, mat):
    """Six recessed slats: one recessed back plate plus six thin bars that read as punched louvres."""
    o = []
    cx = (LOUVRE_X0 + LOUVRE_X1) / 2.0
    span = LOUVRE_X1 - LOUVRE_X0
    cy = DOOR_Y + SLAT_T / 2.0
    cz = z0 + (6 * SLAT_W + 5 * SLAT_GAP) / 2.0
    o.append(kl.box(name + '_recess', (span, SLAT_T, 6 * SLAT_W + 5 * SLAT_GAP), (cx, cy, cz), M(mat), bevel=0.0004, segs=1))
    for i in range(6):
        z = z0 + SLAT_W / 2.0 + i * (SLAT_W + SLAT_GAP)
        o.append(kl.box(name + '_slat_%d' % i, (span, SLAT_T + 0.001, SLAT_W), (cx, cy, z), M(slat_paint), bevel=0.0004, segs=1))
    return o


def build():
    o = []

    # Carcass: back panel, top and bottom plates, two side panels, all sheet steel with small bevels
    mid_z = FOOT_H + (TALL - FOOT_H) / 2.0
    o.append(kl.box('back_panel', (WIDE - 2 * PANEL_T, BACK_T, TALL - FOOT_H), (0, -DEPTH / 2 + BACK_T / 2, mid_z), M(body_paint), bevel=0.0010, segs=1))
    o.append(kl.box('bottom_panel', (WIDE, DEPTH - PANEL_T, PANEL_T), (0, -PANEL_T / 2, FOOT_H + PANEL_T / 2), M(body_paint), bevel=0.0010, segs=1))
    o.append(kl.box('top_panel', (WIDE, DEPTH - PANEL_T, PANEL_T), (0, -PANEL_T / 2, TALL - PANEL_T / 2), M(body_paint), bevel=0.0010, segs=1))
    for sx in (-1, 1):
        o.append(kl.box('side_panel_%d' % sx, (PANEL_T, DEPTH - 2 * PANEL_T, TALL - FOOT_H - 2 * PANEL_T),
                        (sx * (WIDE / 2 - PANEL_T / 2), 0, FOOT_H + PANEL_T + (TALL - FOOT_H - 2 * PANEL_T) / 2.0),
                        M(body_paint), bevel=0.0010, segs=1))

    # Front hem: four flat bars around the opening with a rolled lip on the outer edge
    hem_cy = DEPTH / 2 - HEM_T / 2.0
    o.append(kl.box('hem_top', (WIDE, HEM_T, HEM_T), (0, hem_cy, TALL - HEM_T / 2.0), M(body_paint), bevel=0.0006, segs=1))
    o.append(kl.box('hem_bottom', (WIDE, HEM_T, HEM_T), (0, hem_cy, FOOT_H + HEM_T / 2.0), M(body_paint), bevel=0.0006, segs=1))
    for sx in (-1, 1):
        x = sx * (WIDE / 2 - HEM_T / 2.0)
        side_h = TALL - FOOT_H - 2 * HEM_T
        o.append(kl.box('hem_side_%d' % sx, (HEM_T, HEM_T, side_h), (x, hem_cy, FOOT_H + HEM_T + side_h / 2.0), M(body_paint), bevel=0.0006, segs=1))
        o.append(kl.box('hem_lip_%d' % sx, (HEM_T, 0.006, side_h), (x, DEPTH / 2 + 0.003, FOOT_H + HEM_T + side_h / 2.0), M(body_paint), bevel=0.0004, segs=1))

    # Feet: four blocks under the plinth, each with a small rubber pad
    for sx in (-1, 1):
        for sy in (-1, 1):
            x = sx * (WIDE / 2 - FOOT_W / 2.0)
            y = sy * (DEPTH / 2 - FOOT_D / 2.0)
            o.append(kl.box('foot_%d%d' % (sx, sy), (FOOT_W, FOOT_D, FOOT_H), (x, y, FOOT_H / 2.0), M(hardware), bevel=0.0008, segs=1))
            o.append(kl.box('foot_pad_%d%d' % (sx, sy), (FOOT_W - 0.014, FOOT_D - 0.018, 0.005), (x, y, 0.0025), M(rubber_foot), bevel=0.0003, segs=1))

    # Door panel: single sheet with a small rebate lip along the free edge
    o.append(kl.box('door_panel', (DOOR_W, DOOR_T, DOOR_H), ((DOOR_X0 + DOOR_X1) / 2.0, DOOR_Y, (DOOR_Z0 + DOOR_Z1) / 2.0), M(body_paint), bevel=0.0008, segs=1))
    o.append(kl.box('door_lip', (0.006, DOOR_T + 0.003, DOOR_H - 0.04), (DOOR_X1 - 0.003, DOOR_Y, (DOOR_Z0 + DOOR_Z1) / 2.0), M(body_paint), bevel=0.0004, segs=1))

    # Louvre fields: recessed slots near the top and bottom of the door
    o.extend(louvre_field('louvre_top', DOOR_Z1 - LOUVRE_INSET - 6 * SLAT_W - 5 * SLAT_GAP, slat_paint))
    o.extend(louvre_field('louvre_bottom', DOOR_Z0 + LOUVRE_INSET, slat_paint))

    # Team colour band across the top of the door, team strip mask so the builder tints it per team
    band_z = DOOR_Z1 - 0.045
    o.append(kl.box('team_band', (DOOR_W - 0.060, 0.002, 0.030), ((DOOR_X0 + DOOR_X1) / 2.0, DEPTH / 2 - PANEL_T + 0.001, band_z), M(strip_mat), bevel=0.0003, segs=1))

    # Flat number plate on the upper door between the band and the top louvre field
    np_z = band_z - 0.048
    o.append(kl.box('number_plate', (0.075, 0.002, 0.036), (-DOOR_W * 0.22, DEPTH / 2 - PANEL_T + 0.001, np_z), M(plate_paint), bevel=0.0003, segs=1))
    for sx in (-1, 1):
        o.append(kl.cyl('plate_screw_%d' % sx, 0.004, 0.004, 'Y', (-DOOR_W * 0.22 + sx * 0.030, DEPTH / 2 - PANEL_T + 0.003, np_z), M(hardware), verts=10, bevel=0.0003, segs=1))

    # Pull handle on the free edge: base plate, grip bar, two posts
    handle_z = DOOR_Z0 + DOOR_H * 0.46
    hx = DOOR_X1 - 0.038
    o.append(kl.box('handle_plate', (HANDLE_W, HANDLE_T, 0.026), (hx, DEPTH / 2 - PANEL_T + HANDLE_T / 2.0, handle_z), M(hardware), bevel=0.0005, segs=1))
    grip_z = handle_z + 0.030
    o.append(kl.cyl('handle_bar', HANDLE_R, 0.070, 'Z', (hx - 0.004, DEPTH / 2 - PANEL_T + HANDLE_T + 0.012, grip_z), M(hardware), verts=12, bevel=0.0004, segs=1))
    for sz in (-1, 1):
        o.append(kl.box('handle_post_%d' % sz, (0.010, 0.014, 0.022), (hx - 0.004, DEPTH / 2 - PANEL_T + HANDLE_T / 2.0 + 0.007, handle_z + sz * 0.026), M(hardware), bevel=0.0003, segs=1))

    # Latch: plate on the door, swing hook, pivot pin, two catch staples on the hem
    latch_z = DOOR_Z0 + DOOR_H * 0.40
    lx = DOOR_X1 - 0.055
    o.append(kl.box('latch_plate', (LATCH_W, LATCH_T, 0.048), (lx, DEPTH / 2 - PANEL_T + LATCH_T / 2.0, latch_z), M(hardware), bevel=0.0005, segs=1))
    o.append(kl.box('latch_hook', (0.036, 0.010, 0.024), (lx + 0.012, DEPTH / 2 - PANEL_T + LATCH_T + 0.005, latch_z - 0.020), M(hardware), bevel=0.0004, segs=1))
    o.append(kl.cyl('latch_pin', 0.005, 0.010, 'Y', (lx - 0.020, DEPTH / 2 - PANEL_T + LATCH_T + 0.005, latch_z + 0.006), M(hardware), verts=10, bevel=0.0003, segs=1))
    for sz in (-1, 1):
        o.append(kl.box('catch_staple_%d' % sz, (0.024, 0.010, 0.014), (lx + 0.016, DEPTH / 2 - HEM_T / 2.0, latch_z + sz * 0.034), M(hardware), bevel=0.0003, segs=1))

    # Hinge line on the left edge: barrel plus three pills
    hy = DEPTH / 2 - PANEL_T - 0.012
    hinge_x = DOOR_X0 + 0.010
    for i in range(3):
        z = DOOR_Z0 + DOOR_H * (0.16 + 0.34 * i)
        o.append(kl.cyl('hinge_barrel_%d' % i, 0.008, 0.024, 'Z', (hinge_x, hy, z), M(hardware), verts=12, bevel=0.0004, segs=1))
        o.append(kl.box('hinge_pill_%d' % i, (0.020, 0.012, 0.030), (hinge_x + 0.016, hy + 0.006, z), M(hardware), bevel=0.0004, segs=1))

    return o


low, high = kl.lowhigh(build)
part = kl.finalize_part(low, 'locker', KIT, 'prop_locker', mount=None, high=high, order=0, tags=['prop'], provides={},
                        stats={'tris_budget': 2500, 'width_m': WIDE, 'depth_m': DEPTH, 'height_m': TALL}, kind='prop')

kl.export_part(part, A.out, res=A.res, samples=A.samples, cpu=A.cpu, team=A.team, agent=A.agent,
               preview=not A.no_preview, preview_dir=A.preview_dir, bake=not A.no_bake, order_count=1, lods=(0.5, 0.15))
print('MODEL DONE locker')
