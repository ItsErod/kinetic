"""MODEL JOB sm022: stackable briefing room chair (prop).

Plain Python plus the KINETIC Blender helper library. Run through the background wrapper:
  & C:/Users/ethan/kinetic-refs/pipeline/blender/run-blender.ps1 -Script <this file> -Out <dir> -Res 1024

Units are meters, Z up, forward along +Y. Facility briefing room stacking chair: moulded polymer seat pan
and back panel over a welded tube steel frame. Four round tube legs splay slightly outward for stack
stability, one horizontal cross bar under the seat ties them together, and the front rails bend up so the
front edge of the pan sits above the front leg. Rubber feet cap the leg bottoms so stacked chairs sit flat
on concrete. A narrow team strip runs across the top edge of the back panel on mask channel G, so Godot can
tint it per team later without changing the albedo.

Envelope: 0.50 m wide (X), 0.50 m deep (Y), 0.85 m tall (Z). Origin is the centre of the footprint at ground
level. LOD0 stays inside 1800 triangles: single segment bevels on the panels, small vertex counts on the
tube cylinders, about 20 objects and a rough LOD0 count near 900 triangles.
"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import kinetic_lib as kl

A = kl.args()
kl.reset()
KIT = 'briefing_chair'

# Envelope
WID = 0.50                    # X, left to right
DEP = 0.50                    # Y, front to back
TALL = 0.85                   # Z, ground to top of the team strip

# Frame geometry: seat pan height, back panel, tube sizes
SEAT_H = 0.445                # centreline height of the seat pan
SEAT_T = 0.016                # moulded panel thickness
BACK_H = 0.285                # back panel height above the seat pan
BACK_T = 0.014
BACK_Y = -0.215               # centre plane of the back panel, rearward in Y
LEG_R = 0.016                 # leg tube radius
RAIL_R = 0.017                # front rail tube radius, slightly heavier
BAR_R = 0.014                 # cross bar tube radius
FOOT_R = 0.022                # rubber foot radius
FOOT_T = 0.012                # rubber foot thickness
LEG_Z0 = 0.018                # centre height of the lowest leg point, so the feet sit on the floor

# Front rail bend: horizontal run then an upswept segment carrying the front edge of the pan up
RAIL_Y0 = -0.235              # rear end of the horizontal rail run, welded to the cross bar
RAIL_X_IN = 0.165             # x where the rail starts to bend upward
RAIL_X_OUT = 0.242            # outer leg line, front tip of the rail
RAIL_RISE = 0.038             # vertical lift from the rail centreline to the seat pan centre

# Team strip on the back top edge
STRIP_T = 0.004               # strip proud of the rear face of the back panel
STRIP_W = 0.034               # strip band height in Z
STRIP_INSET = 0.06            # inset from each side edge

# Materials: worn painted polymer panels, parkerized tube steel, rubber feet, team accent strip
panel_paint = kl.material('painted_polymer', 'bc_panel_paint', color=(0.175, 0.185, 0.18), mask='R')
frame_paint = kl.material('painted_metal', 'bc_frame_paint', color=(0.16, 0.17, 0.165), mask='R')
hardware = kl.material('parkerized_steel', 'bc_hardware')
foot_rubber = kl.material('rubber', 'bc_foot')
strip_mat = kl.material('team_strip', 'bc_team_strip', team=A.team)


def M(m):
    return None if kl._HI else m


def build():
    o = []

    # Seat pan: moulded plate, front lip band that overhangs the frame, and a shallow dish pad underneath.
    o.append(kl.box('seat_pan', (WID - 0.04, DEP - 0.10, SEAT_T), (0.0, -0.02, SEAT_H), M(panel_paint), bevel=0.0012, segs=1))
    o.append(kl.box('seat_lip', (WID - 0.04, 0.030, SEAT_T + 0.006), (0.0, DEP / 2 - 0.055, SEAT_H - 0.003), M(panel_paint), bevel=0.0010, segs=1))
    o.append(kl.box('seat_pad', (WID - 0.12, DEP - 0.16, 0.008), (0.0, -0.02, SEAT_H - SEAT_T / 2 - 0.004), M(panel_paint), bevel=0.0, segs=1))

    # Back panel: moulded plate with a stiffening rib on the rear face and a top edge cap.
    back_c = SEAT_H + BACK_H / 2
    o.append(kl.box('back_panel', (WID - 0.06, BACK_T, BACK_H), (0.0, BACK_Y, back_c), M(panel_paint), bevel=0.0012, segs=1))
    o.append(kl.box('back_cap', (WID - 0.06, BACK_T + 0.006, 0.024), (0.0, BACK_Y, SEAT_H + BACK_H - 0.012), M(panel_paint), bevel=0.0008, segs=1))
    for name, rx in (('rib_l', -0.150), ('rib_r', 0.150)):
        o.append(kl.box(name, 0.024, 0.010, BACK_H - 0.07, (rx, BACK_Y - BACK_T / 2 - 0.005, back_c), M(panel_paint), bevel=0.0, segs=1))

    # Team strip across the top edge of the back panel: thin band on the rear face, mask channel G.
    strip_z = SEAT_H + BACK_H - STRIP_W / 2 - 0.012
    o.append(kl.box('team_strip', (WID - 2 * STRIP_INSET, STRIP_T, STRIP_W),
                    (0.0, BACK_Y - BACK_T / 2 - STRIP_T / 2, strip_z), M(strip_mat), bevel=0.0004, segs=1))

    # Cross bar under the seat: one tube along X tying the four legs together.
    o.append(kl.cyl('cross_bar', BAR_R, 0.430, 'X', (0.0, RAIL_Y0, LEG_Z0 + 0.020), M(hardware), verts=12, bevel=0.0006, segs=1))

    # Front rails: horizontal run welded to the cross bar, then upswept to the front edge of the pan.
    for sx in (1.0, -1.0):
        o.append(kl.cyl('rail_run', RAIL_R, RAIL_X_OUT - RAIL_X_IN, 'X',
                        (sx * (RAIL_X_IN + RAIL_X_OUT) / 2, RAIL_Y0, LEG_Z0 + 0.020), M(hardware), verts=12, bevel=0.0006, segs=1))
        o.append(kl.cyl('rail_rise', RAIL_R, RAIL_RISE, 'Z',
                        (sx * RAIL_X_OUT, RAIL_Y0, LEG_Z0 + 0.020 + RAIL_RISE / 2), M(hardware), verts=12, bevel=0.0006, segs=1))

    # Rear legs: straight tubes down to the floor, slightly outward so stacked chairs do not tip.
    for sx in (1.0, -0.0):
        lx = 0.238 if sx > 0 else -0.238
        o.append(kl.cyl('leg_rear', LEG_R, 0.427, 'Z', (lx, BACK_Y + 0.020, LEG_Z0 + 0.427 / 2), M(hardware), verts=12, bevel=0.0006, segs=1))

    # Rubber feet at the four contact points: flat discs with a chamfered edge.
    for name, fx, fy in (('foot_rear_l', -0.238, BACK_Y + 0.020), ('foot_rear_r', 0.238, BACK_Y + 0.020),
                         ('foot_front_l', -0.242, RAIL_Y0), ('foot_front_r', 0.242, RAIL_Y0)):
        o.append(kl.cyl(name, FOOT_R, FOOT_T, 'Z', (fx, fy, FOOT_T / 2), M(foot_rubber), verts=12, bevel=0.0005, segs=1))

    # Seat hanger brackets: small plates that carry the pan onto the rear legs.
    for name, bx in (('bracket_l', -0.196), ('bracket_r', 0.196)):
        o.append(kl.box(name, (0.022, 0.070, 0.014), (bx, BACK_Y + 0.035, SEAT_H - SEAT_T / 2 - 0.007), M(hardware), bevel=0.0004, segs=1))

    return o


low, high = kl.lowhigh(build)
part = kl.finalize_part(low, 'briefing_chair', KIT, 'prop_chair', mount=None, high=high, order=0, tags=['prop'], provides={},
                        stats={'tris_budget': 1800, 'width_m': WID, 'depth_m': DEP, 'height_m': TALL}, kind='prop')

kl.export_part(part, A.out, res=A.res, samples=A.samples, cpu=A.cpu, team=A.team, agent=A.agent,
               preview=not A.no_preview, preview_dir=A.preview_dir, bake=not A.no_bake, order_count=1, lods=(0.5, 0.15))
print('MODEL DONE briefing_chair')
