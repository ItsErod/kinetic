"""MODEL JOB sm017: regulation ping pong table (prop).

Plain Python plus the KINETIC Blender helper library. Run through the background wrapper:
  & C:/Users/ethan/kinetic-refs/pipeline/blender/run-blender.ps1 -Script <this file> -Out <dir> -Res 1024
Units are meters, Blender Z up with +Y forward. Regulation table: painted polymer top with a white centre
line and four edge lines, net with two posts and clamp tabs clamped to the end edges, square tube steel
frame with folding legs (hinge knuckle, brace bar, latch plate) and a lower cross brace, rubber foot pads
under each leg. Team neutral: no team strip material.

Envelope: 2.74 m long (+Y), 1.525 m wide (+X), 0.76 m tall (+Z). Origin is the centre of the footprint at
ground level, so the top runs from z = TOP_Z to z = TALL and y from -LEN/2 to +LEN/2. LOD0 stays inside
3500 triangles: single segment bevels on large members, painted lines as thin flat plates with no bevel,
the net as a plain quad, and small vertex counts on cylinders.
"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import kinetic_lib as kl

A = kl.args()
kl.reset()
KIT = 'ping_pong_table'

# Envelope
LEN = 2.74                    # along +Y
WIDE = 1.525                  # along +X
TALL = 0.76                   # top surface height, ground level at z = 0

# Top and frame
TOP_T = 0.036                 # top board thickness
TOP_Z = TALL - TOP_T          # underside of the top
FRAME = 0.040                 # square tube frame member edge length
LEG = 0.036                   # folding leg tube edge length
HINGE_Y = 0.28                # hinge line offset inboard from each end edge
BRACE_Z = 0.155               # lower cross brace height
LINE_T = 0.0014               # painted line plate thickness
LINE_W = 0.030                # edge line width

# Net
NET_H = 0.1525                # net height above the top surface
NET_Y0 = -LEN / 2 + 0.048     # net plane, inboard from the near end edge
POST_T = 0.016                # net post plate thickness
POST_BASE_T = 0.010           # clamp base plate under each post
CLAMP_W = 0.052               # clamp tab width over the end edge
CLAMP_L = 0.048               # clamp tab reach past the end edge

# Materials: worn painted top, dark steel frame, white painted lines, net fabric, rubber feet
top_paint = kl.material('painted_polymer', 'ppt_top_paint', color=(0.135, 0.175, 0.155), mask='R')
line_paint = kl.material('painted_polymer', 'ppt_line_paint', color=(0.62, 0.63, 0.60), mask='G')
frame_paint = kl.material('painted_metal', 'ppt_frame_paint', color=(0.15, 0.16, 0.155), mask='R')
hardware = kl.material('parkerized_steel', 'ppt_hardware')
net_fabric = kl.material('fabric', 'ppt_net', color=(0.13, 0.14, 0.12))
rubber_foot = kl.material('rubber', 'ppt_foot')


def M(m):
    return None if kl._HI else m


def build():
    o = []

    # Top board with a shallow chamfered edge lip so the painted face reads as a real panel.
    o.append(kl.box('top', (WIDE, LEN, TOP_T), (0, 0, TOP_Z + TOP_T / 2), M(top_paint), bevel=0.0016, segs=2))
    for sy in (-1, 1):
        o.append(kl.box('top_lip_%d' % sy, (WIDE - 0.04, 0.012, 0.008), (0, sy * (LEN / 2 - 0.006), TALL + 0.004), M(top_paint), bevel=0.0005, segs=1))

    # Painted lines: centre line along the length plus four edge lines, thin flat plates on the top face.
    o.append(kl.box('line_centre', (LINE_T, LEN - 2 * LINE_W, LINE_W), (0, 0, TALL + LINE_T / 2), M(line_paint), bevel=0.0, segs=1))
    for sx in (-1, 1):
        x = sx * (WIDE / 2 - LINE_W / 2)
        o.append(kl.box('line_side_%d' % sx, (LINE_W, LEN - 2 * LINE_W, LINE_T), (x, 0, TALL + LINE_T / 2), M(line_paint), bevel=0.0, segs=1))
    for sy in (-1, 1):
        y = sy * (LEN / 2 - LINE_W / 2)
        o.append(kl.box('line_end_%d' % sy, (WIDE - 2 * LINE_W, LINE_W, LINE_T), (0, y, TALL + LINE_T / 2), M(line_paint), bevel=0.0, segs=1))

    # Frame: two long side rails and two cross members at the ends, all under the top.
    for sx in (-1, 1):
        x = sx * (WIDE / 2 - FRAME / 2)
        o.append(kl.box('rail_%d' % sx, (FRAME, LEN - FRAME, FRAME), (x, 0, TOP_Z - FRAME / 2), M(frame_paint), bevel=0.0010, segs=1))
    for sy in (-1, 1):
        y = sy * (LEN / 2 - FRAME / 2)
        o.append(kl.box('cross_end_%d' % sy, (WIDE - 2 * FRAME, FRAME, FRAME), (0, y, TOP_Z - FRAME / 2), M(frame_paint), bevel=0.0010, segs=1))

    # Lower cross brace: one tube across the width at brace height, with two short drop stubs to the rails.
    o.append(kl.box('cross_brace', (WIDE - 2 * FRAME, FRAME, FRAME), (0, 0, BRACE_Z), M(frame_paint), bevel=0.0010, segs=1))
    for sx in (-1, 1):
        x = sx * (WIDE / 2 - FRAME / 2)
        o.append(kl.box('brace_stub_%d' % sx, (FRAME, FRAME, BRACE_Z - TOP_Z + FRAME), (x, 0, (BRACE_Z + TOP_Z - FRAME) / 2), M(frame_paint), bevel=0.0006, segs=1))

    # Folding legs: hinge knuckle on the rail, vertical tube, diagonal brace bar and latch plate.
    for sx in (-1, 1):
        for sy in (-1, 1):
            x = sx * (WIDE / 2 - FRAME / 2)
            y = sy * (LEN / 2 - HINGE_Y)
            o.append(kl.cyl('knuckle_%d%d' % (sx, sy), 0.024, 0.070, 'Y', (x, y, TOP_Z - FRAME / 2), M(hardware), verts=12, bevel=0.0005, segs=1))
            leg_top = TOP_Z - FRAME - 0.02
            o.append(kl.box('leg_%d%d' % (sx, sy), (LEG, LEG, leg_top), (x, y + sy * 0.048, leg_top / 2), M(frame_paint), bevel=0.0010, segs=1))
            foot_z = 0.010
            o.append(kl.cyl('foot_%d%d' % (sx, sy), 0.026, 0.020, 'Z', (x, y + sy * 0.048, foot_z), M(rubber_foot), verts=12, bevel=0.0006, segs=1))
            bar_top = leg_top - 0.05
            o.append(kl.box('brace_bar_%d%d' % (sx, sy), (LEG * 0.7, LEG * 0.7, bar_top - BRACE_Z + FRAME),
                            (x, y + sy * 0.048, (bar_top + BRACE_Z) / 2), M(frame_paint), bevel=0.0006, segs=1))
            latch_z = TOP_Z - FRAME - 0.10
            o.append(kl.box('latch_%d%d' % (sx, sy), (LEG * 1.4, 0.012, 0.050), (x, y + sy * 0.078, latch_z), M(hardware), bevel=0.0004, segs=1))
            o.append(kl.cyl('latch_pin_%d%d' % (sx, sy), 0.009, 0.026, 'Y', (x, y + sy * 0.086, latch_z), M(hardware), verts=10, bevel=0.0003, segs=1))

    # Net: plain quad sheet with a top binding cord and two clamped posts on the near end edge.
    net_top = TALL + NET_H
    o.append(kl.box('net', (WIDE - 0.024, 0.003, NET_H), (0, NET_Y0, TALL + NET_H / 2), M(net_fabric), bevel=0.0, segs=1))
    o.append(kl.cyl('net_cord', 0.005, WIDE - 0.024, 'X', (0, NET_Y0, net_top - 0.004), M(net_fabric), verts=10, bevel=0.0003, segs=1))
    for sx in (-1, 1):
        x = sx * (WIDE / 2 - POST_T / 2 - 0.012)
        o.append(kl.box('post_%d' % sx, (POST_T, 0.026, NET_H), (x, NET_Y0, TALL + NET_H / 2), M(hardware), bevel=0.0005, segs=1))
        o.append(kl.box('clamp_base_%d' % sx, (POST_T + 0.014, CLAMP_W, POST_BASE_T), (x, NET_Y0 + CLAMP_W / 2 - 0.012, TALL + POST_BASE_T / 2), M(hardware), bevel=0.0004, segs=1))
        o.append(kl.box('clamp_tab_%d' % sx, (POST_T + 0.014, CLAMP_L, 0.006), (x, NET_Y0 - CLAMP_L / 2 + 0.004, TALL - TOP_T / 2 - 0.003), M(hardware), bevel=0.0003, segs=1))

    return o


low, high = kl.lowhigh(build)
part = kl.finalize_part(low, 'ping_pong_table', KIT, 'prop_table', mount=None, high=high, order=0, tags=['prop'], provides={},
                        stats={'tris_budget': 3500, 'length_m': LEN, 'width_m': WIDE, 'height_m': TALL}, kind='prop')

kl.export_part(part, A.out, res=A.res, samples=A.samples, cpu=A.cpu, team=A.team, agent=A.agent,
               preview=not A.no_preview, preview_dir=A.preview_dir, bake=not A.no_bake, order_count=1, lods=(0.5, 0.15))
print('MODEL DONE ping_pong_table')
