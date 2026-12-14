"""MODEL JOB sm021: wall mounted TV with bracket (prop).

Plain Python plus the KINETIC Blender helper library. Run through the background wrapper:
  & C:/Users/ethan/kinetic-refs/pipeline/blender/run-blender.ps1 -Script <this file> -Out <dir> -Res 1024
Units are meters, Blender Z up with +Y forward. Facility display panel: thin painted metal frame with a
small bevel on every edge, black glass screen quad named screen that is emissive ready, back box with a
service lip and inspection panel, tilt bracket (wall plate, two arms, pivot pins, gussets) and a bundled
cable loom coming out of the bottom of the back box. Team neutral, no team strip.

Envelope: 1.45 m wide (+X), 0.85 m tall (+Z), 0.06 m deep (+Y). Origin is the centre of the panel at the
wall plane, so the panel front face sits at y = +PANEL_T/2 and the bracket wall plate sits near y = 0.
LOD0 stays inside 2000 triangles: single segment bevels on the big panels, low vertex counts on the cable
cylinders, about 35 objects.
"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import kinetic_lib as kl

A = kl.args()
kl.reset()
KIT = 'wall_tv'

# Panel envelope
WIDE = 1.45                   # along +X
TALL = 0.85                   # up +Z
PANEL_T = 0.060               # total depth along +Y, front face at +Y

# Bezel and glass
BEZEL_W = 0.034               # flat frame band around the screen
BEZEL_T = 0.012               # bezel thickness, bezel sits proud of the glass plane
SCREEN_W = WIDE - 2 * BEZEL_W
SCREEN_H = TALL - 2 * BEZEL_W
GLASS_T = 0.004

# Back box: shallow painted shell behind the panel
BOX_W = WIDE - 0.120
BOX_H = TALL - 0.110
BOX_T = 0.034
BOX_CY = -(PANEL_T / 2.0 + BOX_T / 2.0)

# Bracket: wall plate, two arms, pivot pins, gussets, anchor bosses
PLATE_W = 0.220
PLATE_H = 0.160
PLATE_T = 0.014
ARM_W = 0.034
ARM_T = 0.018
ARM_L = 0.105                 # reach from the wall plate to the back box face
PIVOT_R = 0.016
BRACKET_Z = -(TALL / 2.0) + 0.310

# Cable bundle: three conductors tied into one loom with a band and a strain relief boss
CABLE_R = 0.010               # combined bundle radius
RUN_R = 0.0042                # individual conductor radius
DROP = 0.170                  # visible length hanging below the box
BOSS_R = 0.016

# Materials: worn painted metal frame and bracket, dark steel hardware, black glass, rubber cable
frame_paint = kl.material('painted_metal', 'tv_frame_paint', color=(0.155, 0.168, 0.163), mask='R')
box_paint = kl.material('painted_metal', 'tv_box_paint', color=(0.135, 0.145, 0.142), mask='G')
glass = kl.material('lens', 'tv_screen_glass')
hardware = kl.material('parkerized_steel', 'tv_hardware')
trim_poly = kl.material('painted_polymer', 'tv_trim', color=(0.085, 0.09, 0.092), mask='G')
cable_rubber = kl.material('rubber', 'tv_cable')


def M(m):
    return None if kl._HI else m


def bezel_band(name, width, height):
    """Four flat bars forming the frame band around the front opening."""
    o = []
    fy = PANEL_T / 2.0 - BEZEL_T / 2.0
    o.append(kl.box(name + '_top', (width, BEZEL_T, BEZEL_W), (0.0, fy, height / 2.0 + BEZEL_W / 2.0), M(frame_paint), bevel=0.0006, segs=1))
    o.append(kl.box(name + '_bottom', (width, BEZEL_T, BEZEL_W), (0.0, fy, -height / 2.0 - BEZEL_W / 2.0), M(frame_paint), bevel=0.0006, segs=1))
    for sx in (-1, 1):
        o.append(kl.box(name + '_side_%d' % sx, (BEZEL_W, BEZEL_T, height), (sx * (width / 2.0 + BEZEL_W / 2.0), fy, 0.0), M(frame_paint), bevel=0.0006, segs=1))
    return o


def bracket_arm(name, sx):
    """One tilting arm: bar from the wall plate to the box face, pivot pin, gusset, mounting pad."""
    o = []
    x = sx * (PLATE_W / 2.0 - ARM_W / 2.0)
    y = -(PANEL_T / 2.0) - ARM_T / 2.0
    o.append(kl.box(name + '_bar', (ARM_W, ARM_L, ARM_T), (x, y - ARM_L / 2.0 + ARM_T / 2.0, BRACKET_Z), M(hardware), bevel=0.0005, segs=1))
    o.append(kl.cyl(name + '_pin', PIVOT_R, 0.034, 'X', (x, y - ARM_L + 0.022, BRACKET_Z), M(hardware), verts=12, bevel=0.0004, segs=1))
    o.append(kl.box(name + '_gusset', (ARM_W, 0.030, 0.046), (x, y - ARM_L / 2.0 + 0.015, BRACKET_Z + 0.030), M(hardware), bevel=0.0004, segs=1))
    o.append(kl.box(name + '_pad', (ARM_W + 0.016, PLATE_T, ARM_T + 0.018), (x, -PLATE_T / 2.0, BRACKET_Z), M(hardware), bevel=0.0004, segs=1))
    return o


def cable_run(name, sx, length):
    """One conductor in the bundle: short run out of the box plus a hanging drop."""
    x = sx * 0.0125
    z0 = BOX_CY - BOX_T / 2.0
    o = []
    o.append(kl.cyl(name + '_top', RUN_R, 0.048, 'Z', (x, BOX_CY, z0 - 0.024), M(cable_rubber), verts=10, bevel=0.0003, segs=1))
    o.append(kl.cyl(name + '_drop', RUN_R, length, 'Z', (x, BOX_CY - sx * 0.018, z0 - 0.048 - length / 2.0), M(cable_rubber), verts=10, bevel=0.0003, segs=1))
    return o


def build():
    o = []

    # Panel carcass: flat back plate with the bezel band around the front opening
    plate_t = PANEL_T - BEZEL_T
    o.append(kl.box('back_plate', (WIDE, plate_t, TALL), (0.0, PANEL_T / 2.0 - plate_t / 2.0 - 0.0005, 0.0), M(frame_paint), bevel=0.0008, segs=1))
    o.extend(bezel_band('bezel', WIDE, TALL))

    # Black glass screen quad named screen, own material so the bake keeps it emissive ready
    o.append(kl.box('screen', (SCREEN_W, GLASS_T, SCREEN_H), (0.0, PANEL_T / 2.0 - BEZEL_T + GLASS_T / 2.0, 0.0), M(glass), bevel=0.0003, segs=1))

    # Back box: shallow shell with a service lip along the bottom edge and an inspection panel
    o.append(kl.box('back_box', (BOX_W, BOX_T, BOX_H), (0.0, BOX_CY, 0.0), M(box_paint), bevel=0.0007, segs=1))
    o.append(kl.box('box_lip', (BOX_W + 0.020, 0.014, 0.020), (0.0, BOX_CY - BOX_T / 2.0 + 0.007, -BOX_H / 2.0 + 0.010), M(box_paint), bevel=0.0005, segs=1))
    o.append(kl.box('inspection_panel', (0.160, 0.008, 0.110), (BOX_W * 0.24, BOX_CY - BOX_T / 2.0 - 0.004, 0.055), M(trim_poly), bevel=0.0004, segs=1))

    # Wall plate against the wall with four anchor bosses
    o.append(kl.box('wall_plate', (PLATE_W, PLATE_T, PLATE_H), (0.0, -PLATE_T / 2.0, BRACKET_Z), M(hardware), bevel=0.0005, segs=1))
    for sx in (-1, 1):
        for sz in (-1, 1):
            o.append(kl.cyl('anchor_%d%d' % (sx, sz), 0.006, 0.012, 'Y',
                            (sx * (PLATE_W / 2.0 - 0.024), -0.006, BRACKET_Z + sz * 0.052), M(hardware), verts=10, bevel=0.0003, segs=1))

    # Two tilting arms
    for sx in (-1, 1):
        o.extend(bracket_arm('arm_%d' % sx, sx))

    # Cable bundle: three conductors, tie wrap band, strain relief boss at the box
    for sx in (-1, 0, 1):
        o.extend(cable_run('cond_%d' % sx, sx, DROP - 0.048))
    band_z = BOX_CY - BOX_T / 2.0 - 0.105
    o.append(kl.cyl('tie_band', CABLE_R + 0.003, 0.014, 'Z', (-0.018, BOX_CY - 0.018, band_z), M(trim_poly), verts=12, bevel=0.0003, segs=1))
    o.append(kl.cyl('strain_boss', BOSS_R, 0.024, 'Z', (0.0, BOX_CY, BOX_CY - BOX_T / 2.0 - 0.012), M(trim_poly), verts=12, bevel=0.0004, segs=1))

    return o


low, high = kl.lowhigh(build)
part = kl.finalize_part(low, 'wall_tv', KIT, 'prop_tv', mount=None, high=high, order=0, tags=['prop'], provides={},
                        stats={'tris_budget': 2000, 'width_m': WIDE, 'depth_m': PANEL_T, 'height_m': TALL}, kind='prop')

kl.export_part(part, A.out, res=A.res, samples=A.samples, cpu=A.cpu, team=A.team, agent=A.agent,
               preview=not A.no_preview, preview_dir=A.preview_dir, bake=not A.no_bake, order_count=1, lods=(0.5, 0.15))
print('MODEL DONE wall_tv')
