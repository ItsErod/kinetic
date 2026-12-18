"""MODEL JOB sm019: commercial coffee machine (prop).

Plain Python plus the KINETIC Blender helper library. Run through the background wrapper:
  & C:/Users/ethan/kinetic-refs/pipeline/blender/run-blender.ps1 -Script <this file> -Out <dir> -Res 1024
Units are meters, Blender Z up with +Y forward. A commercial group head machine on four short legs: a boxed
stainless body with a chamfered front face, two group heads with portafilter lugs under a dispensing shelf, a
water tank on the lid with a hinged lid plate and a fill cap, a drip tray with a bar grate and an open front
notch, a small control panel with buttons and a status light, a glass pot sitting on a warmer plate, and a
power cord loop at the back. Small bevels on every edge, no text on any surface.

Envelope: 0.35 m along X, 0.45 m along Y, 0.50 m tall. Origin is the centre of the footprint at ground level,
so z runs from 0 to TALL and the front face sits at +Y. LOD0 stays inside 3500 triangles: single segment
bevels on the big plates, low vertex counts on cylinders, about 40 objects and a rough LOD0 count near 1200
triangles. Team neutral: no team strip material, so later team colours come from the mask in Godot.
"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import kinetic_lib as kl

A = kl.args()
kl.reset()
KIT = 'coffee_machine'

# Envelope
W = 0.35                      # width along X
D = 0.45                      # depth along Y, front face at +Y
TALL = 0.50                   # overall height, ground level at z = 0
LEG_H = 0.060                 # leg height, so the body floor is above the drip tray underside
BODY_T = 0.018                # body shell plate thickness

# Front face layout
FACE_Z0 = LEG_H + BODY_T      # bottom of the front face
FACE_H = 0.345                # front face height, top of the face at about 0.423 m
PANEL_W = 0.190               # control panel width
PANEL_H = 0.085               # control panel height
PANEL_Y = D - BODY_T - 0.006  # panel front plane, proud of the shell face
DISP_Z = 0.245                # dispensing shelf height, group heads above it

# Group heads: two, mirrored across X, each with a portafilter lug hanging forward and down
GH_R = 0.052                  # group head radius
GH_Z = 0.318                  # group head centre height
GH_Y = D - 0.062              # group head axis station, proud of the front face
GH_X = 0.078                  # group head offset from centreline
PF_R = 0.045                  # portafilter basket radius
PF_Y = 0.048                  # portafilter handle length along +Y
GRATE_T = 0.006               # grate bar thickness

# Drip tray
TRAY_W = W - 2 * BODY_T       # inner tray width
TRAY_D = D - BODY_T - 0.030   # tray depth, front edge recessed for the dispensing notch
TRAY_RIM = 0.016              # rim height above the tray floor
TRAY_FLOOR = LEG_H + 0.020    # tray floor plate height

# Water tank on the lid
TANK_W = W - 0.045            # tank width, inset from the body shoulders
TANK_D = D - 0.075            # tank depth
TANK_Z0 = LEG_H + BODY_T      # tank bottom sits on the body top plate
TANK_H = TALL - TANK_Z0 - 0.016   # tank body height, lid plate above it
LID_T = 0.016                 # lid plate thickness

# Warmer plate and glass pot
WARMER_R = 0.072              # warmer plate radius
WARMER_T = 0.014              # warmer plate thickness
POT_R = 0.062                 # pot body radius
POT_H = 0.135                 # pot glass height
POT_X = -0.098                # pot station along X, left side; group heads sit on the right

# Materials: worn stainless shell, anodized trim, dark polymer buttons and handles, rubber feet, glass pot
shell = kl.material('parkerized_steel', 'cm_shell', color=(0.052, 0.056, 0.058), mask='R')
alu = kl.material('anodized_aluminum', 'cm_alu', color=(0.045, 0.05, 0.055), mask='G')
panel_poly = kl.material('painted_polymer', 'cm_panel', color=(0.13, 0.135, 0.13), mask='G')
grip_poly = kl.material('polymer', 'cm_grip', color=(0.055, 0.06, 0.058), mask='0')
tank_poly = kl.material('painted_polymer', 'cm_tank', color=(0.11, 0.115, 0.112), mask='R')
glass = kl.material('lens', 'cm_glass')
rubber_foot = kl.material('rubber', 'cm_foot')


def M(m):
    return None if kl._HI else m


def build():
    o = []

    # Body shell: top plate, back panel, two side cheeks, and the front face below the dispensing shelf.
    o.append(kl.box('top_plate', (W, D, BODY_T), (0, 0, TALL - TANK_H - LID_T - BODY_T / 2), M(shell), bevel=0.0012, segs=1))
    o.append(kl.box('back_panel', (W, BODY_T, FACE_H), (0, -(D - BODY_T) / 2, LEG_H + BODY_T + FACE_H / 2), M(shell), bevel=0.0012, segs=1))
    for sx in (-1, 1):
        o.append(kl.box('cheek_%d' % sx, (BODY_T, D - BODY_T, FACE_H), (sx * (W - BODY_T) / 2, 0, LEG_H + BODY_T + FACE_H / 2), M(shell), bevel=0.0012, segs=1))
    o.append(kl.box('face_low', (W, BODY_T, DISP_Z - FACE_Z0), (0, (D - BODY_T) / 2, (FACE_Z0 + DISP_Z) / 2), M(shell), bevel=0.0010, segs=1))

    # Legs and rubber feet: four corner posts with a small pad under each.
    for lx in (-1, 1):
        for ly in (-1, 1):
            px = lx * (W / 2 - 0.035)
            py = ly * (D / 2 - 0.045)
            o.append(kl.box('leg_%d_%d' % (lx, ly), (0.030, 0.034, LEG_H - 0.016), (px, py, (LEG_H - 0.016) / 2), M(alu), bevel=0.0008, segs=1))
            o.append(kl.cyl('foot_%d_%d' % (lx, ly), 0.020, 0.016, 'Z', (px, py, 0.008), M(rubber_foot), verts=12, bevel=0.0004, segs=1))

    # Dispensing shelf over the drip tray, with a chamfered lip on the front edge.
    o.append(kl.box('shelf', (W - BODY_T, 0.085, BODY_T), (0, D - 0.062, DISP_Z), M(alu), bevel=0.0010, segs=1))
    o.append(kl.box('shelf_lip', (W - BODY_T, 0.014, 0.010), (0, D - 0.020, DISP_Z + 0.005), M(alu), bevel=0.0006, segs=1))

    # Control panel: base plate, top cove, two buttons and a status light lens.
    o.append(kl.box('panel', (PANEL_W, 0.012, PANEL_H), (0, PANEL_Y, FACE_Z0 + FACE_H - PANEL_H / 2 - 0.012), M(panel_poly), bevel=0.0010, segs=1))
    o.append(kl.box('panel_cove', (PANEL_W, 0.014, 0.014), (0, PANEL_Y + 0.001, FACE_Z0 + FACE_H - PANEL_H + 0.007), M(panel_poly), bevel=0.0006, segs=1))
    o.append(kl.box('panel_sill', (PANEL_W - 0.020, 0.014, 0.010), (0, PANEL_Y + 0.001, FACE_Z0 + FACE_H - PANEL_H - 0.005), M(alu), bevel=0.0005, segs=1))
    for bx in (-0.082, 0.082):
        o.append(kl.box('switch_%d' % bx, 0.016, 0.010, 0.024, (bx, PANEL_Y + 0.005, FACE_Z0 + FACE_H - PANEL_H / 2 - 0.012), M(grip_poly), bevel=0.0005, segs=1))
    for bx in (-0.052, 0.052):
        o.append(kl.cyl('button_%d' % bx, 0.013, 0.010, 'Y', (bx, PANEL_Y + 0.011, FACE_Z0 + FACE_H - PANEL_H / 2 - 0.012), M(grip_poly), verts=14, bevel=0.0005, segs=1))
    o.append(kl.cyl('status_lens', 0.009, 0.006, 'Y', (0.0, PANEL_Y + 0.008, FACE_Z0 + FACE_H - PANEL_H / 2 - 0.012), M(glass), verts=14, bevel=0.0004, segs=1))

    # Group heads: body ring, face plate, portafilter basket and handle lug, one on each side.
    for gx in (-GH_X, GH_X):
        tag = 'l' if gx < 0 else 'r'
        o.append(kl.cyl('gh_%s' % tag, GH_R, 0.048, 'Y', (gx, GH_Y, GH_Z), M(alu), verts=20, bevel=0.0010, segs=1))
        o.append(kl.cyl('gh_face_%s' % tag, GH_R - 0.008, 0.012, 'Y', (gx, GH_Y + 0.030, GH_Z), M(shell), verts=18, bevel=0.0006, segs=1))
        o.append(kl.cyl('pf_%s' % tag, PF_R, 0.024, 'Z', (gx, GH_Y, GH_Z - GH_R - 0.012), M(shell), verts=18, bevel=0.0006, segs=1))
        o.append(kl.box('pf_lug_%s' % tag, 0.024, PF_Y, 0.014, (gx, GH_Y + 0.012 + PF_Y / 2, GH_Z - GH_R - 0.030), M(grip_poly), bevel=0.0006, segs=1))
        o.append(kl.box('pf_lock_%s' % tag, 0.046, 0.016, 0.012, (gx, GH_Y - 0.004, GH_Z - GH_R + 0.006), M(alu), bevel=0.0005, segs=1))
        o.append(kl.box('drip_cup_%s' % tag, 0.032, 0.032, 0.042, (gx, D - 0.062, TRAY_FLOOR + 0.026), M(panel_poly), bevel=0.0008, segs=1))
        o.append(kl.cyl('drip_handle_%s' % tag, 0.006, 0.030, 'Y', (gx + 0.020, D - 0.058, TRAY_FLOOR + 0.024), M(grip_poly), verts=10, bevel=0.0003, segs=1))

    # Drip tray: floor plate with an open front notch for the dispensing drop zone, rim walls, front lip.
    o.append(kl.box('tray_floor', (TRAY_W, TRAY_D, 0.010), (0, -(BODY_T + 0.010) / 2, TRAY_FLOOR), M(shell), bevel=0.0008, segs=1))
    o.append(kl.box('tray_front', (TRAY_W - 0.140, 0.012, TRAY_RIM), (0, D - BODY_T - 0.014, TRAY_FLOOR + TRAY_RIM / 2), M(shell), bevel=0.0006, segs=1))
    for sx in (-1, 1):
        o.append(kl.box('tray_side_%d' % sx, (0.012, TRAY_D, TRAY_RIM), (sx * (TRAY_W - 0.006) / 2, -(BODY_T + 0.010) / 2, TRAY_FLOOR + TRAY_RIM / 2), M(shell), bevel=0.0006, segs=1))
    o.append(kl.box('tray_back', (TRAY_W, 0.012, TRAY_RIM), (0, -(D - BODY_T) / 2 + 0.006, TRAY_FLOOR + TRAY_RIM / 2), M(shell), bevel=0.0006, segs=1))

    # Grate: five bars across the tray with a front frame bar, flush with the rim top.
    for i in range(5):
        gx = -TRAY_W / 2 + 0.020 + i * (TRAY_W - 0.040) / 4
        o.append(kl.box('grate_bar_%d' % i, 0.014, TRAY_D - 0.030, GRATE_T, (gx, -(BODY_T + 0.010) / 2, TRAY_FLOOR + TRAY_RIM - GRATE_T / 2), M(alu), bevel=0.0004, segs=1))
    o.append(kl.box('grate_front', (TRAY_W - 0.040, 0.014, GRATE_T), (0, D - BODY_T - 0.028, TRAY_FLOOR + TRAY_RIM - GRATE_T / 2), M(alu), bevel=0.0004, segs=1))

    # Water tank: body block, lid plate with a raised hinge spine, fill cap, and two sight windows.
    tcx = TANK_Z0 + TANK_H / 2
    o.append(kl.box('tank_body', (TANK_W, TANK_D, TANK_H), (0, -0.012, tcx), M(tank_poly), bevel=0.0012, segs=1))
    o.append(kl.box('tank_lid', (TANK_W + 0.006, TANK_D + 0.006, LID_T), (0, -0.012, TALL - LID_T / 2), M(panel_poly), bevel=0.0010, segs=1))
    o.append(kl.box('tank_hinge', (TANK_W - 0.040, 0.018, 0.012), (0, -(D / 2 + 0.006), TALL - LID_T + 0.006), M(alu), bevel=0.0005, segs=1))
    o.append(kl.cyl('tank_cap', 0.024, 0.014, 'Z', (0.0, -0.012, TALL + 0.007), M(grip_poly), verts=16, bevel=0.0005, segs=1))
    for sx in (-1, 1):
        o.append(kl.box('sight_%d' % sx, (0.008, TANK_D - 0.060, TANK_H - 0.070), (sx * (TANK_W - 0.012) / 2, -0.012, tcx - 0.010), M(glass), bevel=0.0, segs=1))
    o.append(kl.box('tank_pump', (0.048, 0.036, 0.052), (-0.110, -0.012, tcx - 0.020), M(panel_poly), bevel=0.0008, segs=1))
    o.append(kl.box('tank_baffle', (TANK_W - 0.040, TANK_D - 0.060, 0.012), (0.030, -0.012, tcx + TANK_H / 2 - 0.045), M(glass), bevel=0.0, segs=1))
    o.append(kl.box('tank_rail', (TANK_W - 0.030, 0.016, 0.018), (0, 0.030, TALL - LID_T + 0.009), M(alu), bevel=0.0005, segs=1))

    # Warmer plate and glass pot on the left side of the shelf.
    wz = DISP_Z + BODY_T / 2 + WARMER_T / 2
    o.append(kl.cyl('warmer', WARMER_R, WARMER_T, 'Z', (POT_X, D - 0.075, wz), M(panel_poly), verts=24, bevel=0.0008, segs=1))
    o.append(kl.cyl('warmer_ring', WARMER_R - 0.010, 0.006, 'Z', (POT_X, D - 0.075, wz + WARMER_T / 2 + 0.003), M(alu), verts=20, bevel=0.0004, segs=1))
    pot_z = wz + WARMER_T / 2 + POT_H / 2
    o.append(kl.cyl('pot_glass', POT_R, POT_H, 'Z', (POT_X, D - 0.075, pot_z), M(glass), verts=24, bevel=0.0010, segs=1))
    o.append(kl.box('pot_collar', (2 * POT_R + 0.010, 0.016, 0.014), (POT_X, D - 0.075, pot_z + POT_H / 2 + 0.007), M(panel_poly), bevel=0.0006, segs=1))
    o.append(kl.cyl('pot_lid', POT_R - 0.004, 0.012, 'Z', (POT_X, D - 0.075, pot_z + POT_H / 2 + 0.020), M(grip_poly), verts=20, bevel=0.0006, segs=1))
    o.append(kl.box('pot_spout', (0.014, 0.026, 0.020), (POT_X, D - 0.075 + POT_R + 0.010, pot_z + POT_H / 2 - 0.030), M(panel_poly), bevel=0.0005, segs=1))
    o.append(kl.box('pot_handle', (0.014, 0.050, 0.062), (POT_X - POT_R - 0.012, D - 0.075, pot_z + 0.010), M(grip_poly), bevel=0.0006, segs=1))

    # Power cord: two short runs off the back panel with a strain relief bushing.
    o.append(kl.cyl('cord_bushing', 0.014, 0.022, 'Y', (-0.075, -(D - BODY_T) / 2 - 0.011, LEG_H + FACE_H - 0.060), M(grip_poly), verts=14, bevel=0.0005, segs=1))
    o.append(kl.cyl('cord_run_a', 0.008, 0.110, 'Z', (-0.075, -(D - BODY_T) / 2 - 0.024, LEG_H + FACE_H - 0.115), M(grip_poly), verts=10, bevel=0.0003, segs=1))
    o.append(kl.cyl('cord_run_b', 0.008, 0.075, 'X', (-0.075 - 0.037, -(D - BODY_T) / 2 - 0.024, LEG_H + 0.040), M(grip_poly), verts=10, bevel=0.0003, segs=1))

    return o


low, high = kl.lowhigh(build)
part = kl.finalize_part(low, 'coffee_machine', KIT, 'prop_coffee', mount=None, high=high, order=0, tags=['prop'], provides={},
                        stats={'tris_budget': 3500, 'width_m': W, 'depth_m': D, 'height_m': TALL}, kind='prop')

kl.export_part(part, A.out, res=A.res, samples=A.samples, cpu=A.cpu, team=A.team, agent=A.agent,
               preview=not A.no_preview, preview_dir=A.preview_dir, bake=not A.no_bake, order_count=1, lods=(0.5, 0.15))
print('MODEL DONE coffee_machine')
