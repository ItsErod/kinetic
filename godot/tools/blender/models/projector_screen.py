"""MODEL JOB sm024: wall projector screen with roller case (prop).

Plain Python plus the KINETIC Blender helper library. Run through the background wrapper:
  & C:/Users/ethan/kinetic-refs/pipeline/blender/run-blender.ps1 -Script <this file> -Out <dir> -Res 1024
Units are meters, Blender Z up with +Y forward. Deployed matte white fabric screen panel hung from a
roller case: black border frame around the fabric, roller tube with end caps and wall brackets, pull bar
at the bottom with a grip loop, and two side brackets that hold the panel flat against the wall.
Team neutral, no team strip.

Envelope: 2.40 m wide (+X), 1.80 m tall (+Z), 0.12 m deep (+Y). Origin is the centre of the deployed
panel at the wall plane, so the fabric front face sits near y = +FABRIC_T/2 and the roller case sits above
the panel top edge. LOD0 stays inside 1500 triangles: single segment bevels on the big panels, low vertex
counts on the small cylinders, about 30 objects.
"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import kinetic_lib as kl

A = kl.args()
kl.reset()
KIT = 'projector_screen'

# Panel envelope
WIDE = 2.40                   # along +X
TALL = 1.80                   # up +Z, deployed drop
PANEL_T = 0.010               # fabric sheet thickness along +Y

# Border frame: flat black band around the fabric, small bevel on every edge
BORDER_W = 0.030              # band width on the face
BORDER_T = 0.024              # band depth along +Y
FABRIC_W = WIDE - 2 * BORDER_W
FABRIC_H = TALL - 2 * BORDER_W

# Roller case above the panel top edge: tube, end caps, wall standoff
CASE_R = 0.058                # roller tube radius
CASE_L = WIDE                 # tube length along X
CASE_CY = TALL / 2.0 + CASE_R + BORDER_T / 2.0
CAP_R = CASE_R + 0.010
CAP_T = 0.014
STANDOFF_Y = -(CASE_R + 0.030)

# Pull bar at the bottom edge and the grip loop in front of it
BAR_W = WIDE - 2 * BORDER_W
BAR_T = 0.022
BAR_D = 0.026
BAR_CY = -TALL / 2.0 + BORDER_W / 2.0
LOOP_R = 0.014
LOOP_W = 0.130
LOOP_Y = BAR_D / 2.0 + LOOP_R

# Side brackets: plate against the wall, arm out to the panel plane, bolt bosses
BRK_PLATE_W = 0.070
BRK_PLATE_H = 0.110
BRK_PLATE_T = 0.012
BRK_ARM_W = 0.034
BRK_ARM_T = 0.016
BRK_ARM_D = 0.095             # reach from the wall plane out to the panel face
BRK_Z = TALL / 2.0 - 0.340
BOLT_R = 0.007

# Materials: matte white fabric, black painted border and case, dark steel hardware, rubber grip
fabric_mat = kl.material('fabric', 'scr_fabric', color=(0.78, 0.79, 0.76), mask='R')
border_paint = kl.material('painted_metal', 'scr_border_paint', color=(0.055, 0.058, 0.060), mask='G')
case_paint = kl.material('painted_metal', 'scr_case_paint', color=(0.075, 0.078, 0.080), mask='G')
hardware = kl.material('parkerized_steel', 'scr_hardware')
concrete_wall = kl.material('concrete', 'scr_wall')
grip_rubber = kl.material('rubber', 'scr_grip')


def M(m):
    return None if kl._HI else m


def border_band(name, width, height):
    """Four flat bars forming the black border band around the fabric opening."""
    o = []
    fy = BORDER_T / 2.0 - PANEL_T / 2.0
    o.append(kl.box(name + '_top', (width, BORDER_T, BORDER_W), (0.0, fy, height / 2.0 + BORDER_W / 2.0), M(border_paint), bevel=0.0006, segs=1))
    o.append(kl.box(name + '_bottom', (width, BORDER_T, BORDER_W), (0.0, fy, -height / 2.0 - BORDER_W / 2.0), M(border_paint), bevel=0.0006, segs=1))
    for sx in (-1, 1):
        o.append(kl.box(name + '_side_%d' % sx, (BORDER_W, BORDER_T, height), (sx * (width / 2.0 + BORDER_W / 2.0), fy, 0.0), M(border_paint), bevel=0.0006, segs=1))
    return o


def roller_cap(name, sx):
    """One end cap: disc plate plus a small hub on the tube end."""
    x = sx * (CASE_L / 2.0 + CAP_T / 2.0)
    o = []
    o.append(kl.cyl(name + '_cap', CAP_R, CAP_T, 'X', (x, CASE_CY, 0.0), M(case_paint), verts=16, bevel=0.0005, segs=1))
    o.append(kl.cyl(name + '_hub', 0.012, 0.022, 'X', (x + sx * (CAP_T / 2.0 + 0.011), CASE_CY, 0.0), M(hardware), verts=12, bevel=0.0003, segs=1))
    return o


def side_bracket(name, sx):
    """One bracket: wall plate with two bolt bosses, arm out to the panel plane, gusset."""
    x = sx * (WIDE / 2.0 - BRK_PLATE_W / 2.0)
    o = []
    o.append(kl.box(name + '_plate', (BRK_PLATE_W, BRK_PLATE_T, BRK_PLATE_H), (x, -BRK_PLATE_T / 2.0, BRK_Z), M(hardware), bevel=0.0004, segs=1))
    o.append(kl.box(name + '_arm', (BRK_ARM_W, BRK_ARM_D, BRK_ARM_T), (x, -BRK_ARM_D / 2.0 + BRK_PLATE_T / 2.0, BRK_Z - BRK_PLATE_H / 2.0 + BRK_ARM_T / 2.0), M(hardware), bevel=0.0004, segs=1))
    o.append(kl.box(name + '_gusset', (BRK_ARM_W, 0.030, 0.040), (x, -0.030, BRK_Z - BRK_PLATE_H / 2.0 + 0.028), M(hardware), bevel=0.0003, segs=1))
    for sz in (-1, 1):
        o.append(kl.cyl(name + '_bolt_%d' % sz, BOLT_R, 0.014, 'Y', (x, -0.007, BRK_Z + sz * 0.036), M(hardware), verts=10, bevel=0.0003, segs=1))
    return o


def build():
    o = []

    # Fabric sheet: matte white panel held flat, own material so the bake keeps it soft and matte
    o.append(kl.box('fabric', (FABRIC_W, PANEL_T, FABRIC_H), (0.0, PANEL_T / 2.0, 0.0), M(fabric_mat), bevel=0.0004, segs=1))
    o.extend(border_band('border', WIDE, TALL))

    # Roller case: tube across the top, end caps, hub on the left side, wall standoff
    o.append(kl.cyl('roller_tube', CASE_R, CASE_L, 'X', (0.0, CASE_CY, 0.0), M(case_paint), verts=20, bevel=0.0006, segs=1))
    for sx in (-1, 1):
        o.extend(roller_cap('cap_%d' % sx, sx))
    o.append(kl.box('standoff_left', (BRK_ARM_W, 0.048, BRK_ARM_T), (-CASE_L / 2.0 + 0.035, CASE_CY - CASE_R - 0.024, 0.0), M(hardware), bevel=0.0004, segs=1))
    o.append(kl.box('standoff_right', (BRK_ARM_W, 0.048, BRK_ARM_T), (CASE_L / 2.0 - 0.035, CASE_CY - CASE_R - 0.024, 0.0), M(hardware), bevel=0.0004, segs=1))

    # Pull bar across the bottom edge with a grip loop in front of it
    o.append(kl.box('pull_bar', (BAR_W, BAR_D, BAR_T), (0.0, BAR_D / 2.0 - PANEL_T / 2.0, BAR_CY), M(border_paint), bevel=0.0005, segs=1))
    o.append(kl.cyl('grip_loop', LOOP_R, LOOP_W, 'X', (0.0, LOOP_Y, BAR_CY + BAR_T / 2.0 + LOOP_R - 0.004), M(grip_rubber), verts=12, bevel=0.0003, segs=1))
    for sx in (-1, 1):
        o.append(kl.cyl('loop_hanger_%d' % sx, 0.006, LOOP_R + 0.004, 'Z', (sx * (LOOP_W / 2.0 - 0.006), LOOP_Y, BAR_CY + LOOP_R / 2.0), M(hardware), verts=10, bevel=0.0003, segs=1))

    # Two side brackets against the wall
    for sx in (-1, 1):
        o.extend(side_bracket('bracket_%d' % sx, sx))

    # Small concrete mounting strip along the wall plane behind the roller case
    o.append(kl.box('wall_pad', (WIDE - 0.240, 0.010, 0.130), (0.0, -0.005, CASE_CY - CASE_R - 0.060), M(concrete_wall), bevel=0.0004, segs=1))

    return o


low, high = kl.lowhigh(build)
part = kl.finalize_part(low, 'projector_screen', KIT, 'prop_screen', mount=None, high=high, order=0, tags=['prop'],
                        provides={}, stats={'tris_budget': 1500, 'width_m': WIDE, 'depth_m': PANEL_T, 'height_m': TALL},
                        kind='prop')

kl.export_part(part, A.out, res=A.res, samples=A.samples, cpu=A.cpu, team=A.team, agent=A.agent,
               preview=not A.no_preview, preview_dir=A.preview_dir, bake=not A.no_bake, order_count=1, lods=(0.5, 0.15))
print('MODEL DONE projector_screen')
