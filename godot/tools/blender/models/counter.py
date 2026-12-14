"""MODEL JOB sm020: briefing room counter, straight section with a return (prop).

Plain Python plus the KINETIC Blender helper library. Run through the background wrapper:
  & C:/Users/ethan/kinetic-refs/pipeline/blender/run-blender.ps1 -Script <this file> -Out <dir> -Res 1024
Units are meters, Blender Z up with +Y forward. Heavy facility counter: thick composite top slab with a
rounded front edge, recessed kick plate, panelled front with two recessed panels, cable grommet rings in the
top, power strip box on the right side, modesty panel at the back, and a team strip along the top front edge.
The builder bakes the mask so Godot tints the strip per team.

Envelope: 2.4 m wide (+X), 0.7 m deep (+Y), 1.05 m tall (+Z). Origin is the centre of the footprint at ground
level, so z runs from 0 to TALL and y from -DEPTH/2 to +DEPTH/2. The return wing extends along +X from the
right end, overlapping in Y, so the overall footprint stays inside the stated depth. LOD0 stays inside 3000
triangles: single segment bevels on the big panels, low vertex counts on cylinders, about 45 objects.
"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import kinetic_lib as kl

A = kl.args()
kl.reset()
KIT = 'counter'

# Envelope
W = 2.4                       # width along +X
DEPTH = 0.7                   # depth along +Y, front face at +Y
TALL = 1.05                   # overall height, ground level at z = 0

# Counter body
TOP_T = 0.045                 # top slab thickness
BODY_T = 0.020                # carcass panel thickness
KICK_H = 0.130                # recessed kick plate height
KICK_IN = 0.035               # kick plate setback from the front face
PANEL_T = 0.014               # recessed front panel plate
PANEL_IN = 0.012              # panel inset behind the front face
MODY = -DEPTH / 2 + BODY_T    # modesty panel centre plane
FRAME_Z0 = KICK_H             # front frame starts above the kick plate

# Return wing on the right end
RET_X0 = W / 2 - 0.30         # overlap with the main run
RET_X1 = W / 2 + 0.45         # outer end of the return
RET_YC = 0.060                # return centreline, slightly toward the front

# Top details
GROMMET_R = 0.035             # grommet ring outer radius
GROMMET_T = 0.012             # grommet ring thickness
STRIP_T = 0.008               # team strip plate on the top front edge
STRIP_W = 0.045               # strip width across X

# Power strip box on the right side
PS_W = 0.36                   # along X
PS_D = 0.12                   # along Y, set back from the front face
PS_H = 0.075                  # up Z
PS_T = 0.010                  # box shell thickness
CABLE_R = 0.008               # cable stub exits

# Materials: concrete top, painted polymer panels, steel frame and hardware, rubber feet
top_concrete = kl.material('concrete', 'cn_top_concrete', color=(0.27, 0.265, 0.25))
panel_paint = kl.material('painted_polymer', 'cn_panel_paint', color=(0.19, 0.195, 0.185), mask='R')
frame_paint = kl.material('painted_metal', 'cn_frame_paint', color=(0.16, 0.165, 0.16), mask='G')
hardware = kl.material('parkerized_steel', 'cn_hardware')
rubber_foot = kl.material('rubber', 'cn_foot')
strip = kl.material('team_strip', 'cn_strip', team=A.team)


def M(m):
    return None if kl._HI else m


def build():
    o = []

    # Feet: six rubber pads under the main run and two under the return wing.
    for x in (-1.05, -0.60, -0.15, 0.30, 0.75, 1.05):
        for sy in (-1, 1):
            y = sy * (DEPTH / 2 - BODY_T - 0.045)
            o.append(kl.box('foot_%02d%d' % (int(x * 100), sy), (0.070, 0.090, 0.018),
                            (x, y, 0.009), M(rubber_foot), bevel=0.0004, segs=1))
    for x in (RET_X0 + 0.12, RET_X1 - 0.10):
        o.append(kl.box('foot_ret_%02d' % int(x * 100), (0.070, 0.090, 0.018),
                        (x, RET_YC, 0.009), M(rubber_foot), bevel=0.0004, segs=1))

    # Kick plate: recessed band along the front face, set back from the frame above it.
    kick_z = KICK_H / 2.0 + 0.018
    o.append(kl.box('kick', (W - 2 * BODY_T, 0.014, KICK_H), (0, DEPTH / 2 - KICK_IN, kick_z),
                    M(frame_paint), bevel=0.0005, segs=1))

    # Front frame above the kick plate: top rail plus three vertical dividers, so two panels sit recessed.
    front_z0 = FRAME_Z0 + 0.018
    front_h = TALL - TOP_T - front_z0
    o.append(kl.box('frame_top', (W, BODY_T, 0.030), (0, DEPTH / 2 - BODY_T / 2, TALL - TOP_T - 0.015),
                    M(frame_paint), bevel=0.0006, segs=1))
    dividers = (-W / 2 + BODY_T, -W / 6, W / 6, W / 2 - BODY_T)
    for i, x in enumerate(dividers):
        o.append(kl.box('div_%d' % i, (0.024, BODY_T, front_h), (x, DEPTH / 2 - BODY_T / 2, front_z0 + front_h / 2),
                        M(frame_paint), bevel=0.0005, segs=1))

    # Two recessed panels between the dividers, proud of the kick plate inset but behind the frame.
    panel_z = front_z0 + front_h / 2.0
    for i, cx in enumerate((-W / 3.0, W / 3.0)):
        o.append(kl.box('panel_%d' % i, (W / 3.0 - 0.050, PANEL_T, front_h - 0.048),
                        (cx, DEPTH / 2 - PANEL_IN, panel_z), M(panel_paint), bevel=0.0006, segs=1))

    # Modesty panel at the back with a lower rail, so the carcass reads as a real facility counter.
    o.append(kl.box('modesty', (W - 2 * BODY_T, BODY_T, front_h), (0, MODY, front_z0 + front_h / 2),
                    M(panel_paint), bevel=0.0006, segs=1))
    o.append(kl.box('modesty_rail', (W - 2 * BODY_T, 0.024, 0.024), (0, MODY + BODY_T / 2 + 0.012, front_z0 + 0.012),
                    M(frame_paint), bevel=0.0005, segs=1))

    # Top slab: main run plus the return wing, both with a rounded front edge lip.
    top_z = TALL - TOP_T / 2.0
    o.append(kl.box('top_main', (W, DEPTH, TOP_T), (0, 0, top_z), M(top_concrete), bevel=0.0018, segs=2))
    ret_len = RET_X1 - RET_X0
    o.append(kl.box('top_return', (ret_len, DEPTH * 0.62, TOP_T), (RET_X0 + ret_len / 2.0, RET_YC, top_z),
                    M(top_concrete), bevel=0.0018, segs=2))
    o.append(kl.box('top_corner', (0.050, DEPTH * 0.62, TOP_T), (RET_X0 + 0.025, RET_YC, top_z),
                    M(top_concrete), bevel=0.0014, segs=2))

    # Rounded front edge: half round nose strip along the main front edge, matching the slab thickness.
    nose_y = DEPTH / 2 - 0.010
    o.append(kl.cyl('edge_nose', TOP_T / 2.0, W - 0.060, 'X', (0, nose_y, TALL - TOP_T / 2.0), M(top_concrete),
                    verts=14, bevel=0.0008, segs=1))

    # Cable grommets: three rings in the top with short cable stubs dropping behind the modesty panel.
    for i, gx in enumerate((-0.72, -0.16, 0.52)):
        o.append(kl.cyl('grommet_%d' % i, GROMMET_R, GROMMET_T, 'Z', (gx, -0.14, TALL - TOP_T + GROMMET_T / 2.0),
                        M(hardware), verts=16, bevel=0.0004, segs=1))
        o.append(kl.cyl('grommet_hole_%d' % i, GROMMET_R - 0.012, TOP_T + 0.004, 'Z',
                        (gx, -0.14, TALL - TOP_T / 2.0), M(hardware), verts=12, bevel=0.0003, segs=1))
        o.append(kl.cyl('cable_%d' % i, CABLE_R, 0.150, 'Y', (gx, MODY - 0.075, TALL - TOP_T - 0.045),
                        M(rubber_foot), verts=10, bevel=0.0003, segs=1))

    # Power strip box on the right side: shell, lid plate, two socket plates and a short lead.
    ps_x = W / 2 - PS_W / 2.0 - BODY_T
    ps_y = DEPTH / 2 - PS_D - 0.060
    ps_z = front_z0 + 0.120
    o.append(kl.box('ps_body', (PS_W, PS_D, PS_H), (ps_x, ps_y, ps_z), M(frame_paint), bevel=0.0006, segs=1))
    o.append(kl.box('ps_lid', (PS_W - 0.030, PS_D - 0.020, 0.008), (ps_x, ps_y, ps_z + PS_H / 2.0 + 0.004),
                    M(hardware), bevel=0.0004, segs=1))
    for i in (-1, 1):
        o.append(kl.box('ps_socket_%d' % i, (0.060, 0.020, 0.030), (ps_x + i * PS_W * 0.28, ps_y, ps_z + PS_H / 2.0 - 0.010),
                        M(panel_paint), bevel=0.0004, segs=1))
    o.append(kl.cyl('ps_lead', 0.009, 0.180, 'Y', (ps_x - PS_W * 0.35, ps_y - 0.090, ps_z), M(rubber_foot),
                    verts=10, bevel=0.0003, segs=1))

    # Team marking: strip plate along the top front edge, mask channel comes from the team_strip material.
    o.append(kl.box('strip', (W - 0.070, STRIP_W, STRIP_T), (0, DEPTH / 2 - STRIP_W / 2.0 - 0.006, TALL - TOP_T + STRIP_T / 2.0),
                    M(strip), bevel=0.0004, segs=1))

    return o


low, high = kl.lowhigh(build)
part = kl.finalize_part(low, 'counter', KIT, 'prop_counter', mount=None, high=high, order=0, tags=['prop'], provides={},
                        stats={'tris_budget': 3000, 'width_m': W, 'depth_m': DEPTH, 'height_m': TALL}, kind='prop')

kl.export_part(part, A.out, res=A.res, samples=A.samples, cpu=A.cpu, team=A.team, agent=A.agent,
               preview=not A.no_preview, preview_dir=A.preview_dir, bake=not A.no_bake, order_count=1, lods=(0.5, 0.15))
print('MODEL DONE counter')
