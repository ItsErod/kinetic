"""MODEL JOB sm013: heavy workbench with vise and pegboard (prop).

Plain Python plus the KINETIC Blender helper library. Run through the background wrapper:
  & C:/Users/ethan/kinetic-refs/pipeline/blender/run-blender.ps1 -Script <this file> -Out <dir> -Res 1024
Units are meters, Blender Z up with +Y forward. Steel framed bench with a thick painted top, a lower
shelf, a bench vise bolted to the front left corner, a pegboard back panel with six hanging tool
silhouettes, and a three drawer unit on the right side. Team neutral: no team strip material.

Envelope: 2.0 m wide (+X), 0.8 m deep (+Y), 1.9 m tall (+Z) including the pegboard. Origin is the centre
of the footprint at ground level, so the bench runs from z = 0 to z = TALL and y from -DEPTH/2 to +DEPTH/2.
LOD0 stays inside 5000 triangles: single segment bevels on large members, small vertex counts on cylinders,
and no more than about 140 objects.
"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import kinetic_lib as kl

A = kl.args()
kl.reset()
KIT = 'workbench'

# Envelope
WIDE = 2.0                    # along +X
DEPTH = 0.8                   # along +Y, front face at +Y
TALL = 1.9                    # up +Z including the pegboard

# Bench frame and top
LEG = 0.060                   # square tube leg edge
TOP_T = 0.045                 # thick wooden top
TOP_Z = 0.90                  # underside of the top, working height
STRETCH = 0.045               # horizontal frame tube edge
SHELF_T = 0.018               # lower shelf board
SHELF_Z = 0.26                # shelf board centre height
APRON_H = 0.075               # shallow apron panel under the front edge

# Pegboard
PB_T = 0.012                  # pegboard panel thickness
PB_Y = -DEPTH / 2 + SHELF_T + PB_T / 2      # panel centre, just above the back shelf
PB_Z0 = 1.05                  # panel bottom edge
PB_TOP = TALL                 # panel top edge, so overall height matches TALL
PB_H = PB_TOP - PB_Z0
PB_X0 = -WIDE / 2 + LEG       # panel left edge, inside the left post
PB_X1 = WIDE / 2 - LEG        # panel right edge, inside the right post

# Vise on the front left corner
VISE_X = -WIDE / 2 + 0.20
VISE_Y = DEPTH / 2 - 0.06
VISE_BASE_T = 0.018
JAW_H = 0.075
JAW_T = 0.024
HANDLE_R = 0.010

# Drawer unit on the right side
DR_W = 0.42                   # along +X
DR_D = 0.62                   # along +Y, set back from the front face
DR_H = 0.68                   # up +Z
DR_T = 0.014                  # carcass panel thickness
FACE_T = 0.010                # drawer front plate
DR_BOT = 0.24                 # bottom of the carcass
PULL_R = 0.008

# Materials: worn painted steel frame, painted polymer top, dark steel hardware, rubber feet
frame_paint = kl.material('painted_metal', 'wb_frame_paint', color=(0.155, 0.17, 0.16), mask='R')
top_paint = kl.material('painted_polymer', 'wb_top_paint', color=(0.21, 0.205, 0.185), mask='G')
concrete_pad = kl.material('concrete', 'wb_shelf_pad', color=(0.26, 0.26, 0.25))
hardware = kl.material('parkerized_steel', 'wb_hardware')
pegboard_mat = kl.material('painted_metal', 'wb_pegboard', color=(0.19, 0.20, 0.19), mask='G')
rubber_foot = kl.material('rubber', 'wb_foot')


def M(m):
    return None if kl._HI else m


def build():
    o = []

    # Legs: four square tube posts from the floor to the top underside, front pair reaching the shelf.
    leg_top = TOP_Z
    for sx in (-1, 1):
        for sy in (-1, 1):
            x = sx * (WIDE / 2 - LEG / 2)
            y = sy * (DEPTH / 2 - LEG / 2)
            o.append(kl.box('leg_%d%d' % (sx, sy), (LEG, LEG, leg_top), (x, y, leg_top / 2), M(frame_paint), bevel=0.0012, segs=1))
            o.append(kl.cyl('foot_%d%d' % (sx, sy), 0.028, 0.014, 'Z', (x, y, 0.007), M(rubber_foot), verts=12, bevel=0.0006, segs=1))

    # Horizontal frame stretchers: one plane under the top, one at shelf height.
    for sy in (-1, 1):
        y = sy * (DEPTH / 2 - LEG / 2)
        o.append(kl.box('stretch_top_%d' % sy, (WIDE - LEG, STRETCH, STRETCH), (0, y, TOP_Z - STRETCH / 2), M(frame_paint), bevel=0.0010, segs=1))
        o.append(kl.box('stretch_shelf_%d' % sy, (WIDE - LEG, STRETCH, STRETCH), (0, y, SHELF_Z), M(frame_paint), bevel=0.0010, segs=1))
    for sx in (-1, 1):
        x = sx * (WIDE / 2 - LEG / 2)
        o.append(kl.box('stretch_mid_%d' % sx, (STRETCH, DEPTH - LEG, STRETCH), (x, 0, SHELF_Z), M(frame_paint), bevel=0.0010, segs=1))

    # Top: thick board with a small chamfered front edge lip.
    o.append(kl.box('top', (WIDE, DEPTH, TOP_T), (0, 0, TOP_Z + TOP_T / 2), M(top_paint), bevel=0.0018, segs=2))
    o.append(kl.box('top_lip', (WIDE - 0.02, 0.010, 0.006), (0, DEPTH / 2 - 0.005, TOP_Z + TOP_T + 0.003), M(top_paint), bevel=0.0005, segs=1))

    # Lower shelf: board resting on the stretchers with a concrete wear pad on top.
    o.append(kl.box('shelf', (WIDE - LEG, DEPTH - LEG, SHELF_T), (0, 0, SHELF_Z + STRETCH / 2 + SHELF_T / 2), M(frame_paint), bevel=0.0010, segs=1))
    o.append(kl.box('shelf_pad', (WIDE * 0.42, DEPTH * 0.5, 0.006), (-WIDE * 0.18, -DEPTH * 0.06, SHELF_Z + STRETCH / 2 + SHELF_T + 0.003), M(concrete_pad), bevel=0.0004, segs=1))

    # Front apron panel below the top edge, thin so the frame stays open.
    o.append(kl.box('apron', (WIDE - 2 * LEG, 0.010, APRON_H), (0, DEPTH / 2 - LEG / 2 - 0.005, TOP_Z - APRON_H / 2 + STRETCH), M(frame_paint), bevel=0.0006, segs=1))

    # Pegboard panel: flat board with a raised frame lip around the edge and four mounting screws.
    o.append(kl.box('pegboard', (PB_X1 - PB_X0, PB_T, PB_H), ((PB_X0 + PB_X1) / 2, PB_Y, PB_Z0 + PB_H / 2), M(pegboard_mat), bevel=0.0008, segs=1))
    lip_c = (PB_X0 + PB_X1) / 2
    o.append(kl.box('pb_lip_top', (PB_X1 - PB_X0 + 0.012, 0.014, 0.016), (lip_c, PB_Y + 0.007, PB_TOP - 0.008), M(frame_paint), bevel=0.0005, segs=1))
    o.append(kl.box('pb_lip_bottom', (PB_X1 - PB_X0 + 0.012, 0.014, 0.016), (lip_c, PB_Y + 0.007, PB_Z0 + 0.008), M(frame_paint), bevel=0.0005, segs=1))
    for x in (PB_X0 + 0.008, PB_X1 - 0.008):
        o.append(kl.box('pb_lip_side', (0.016, 0.014, PB_H), (x, PB_Y + 0.007, PB_Z0 + PB_H / 2), M(frame_paint), bevel=0.0005, segs=1))
    for x in (PB_X0 + 0.12, PB_X1 - 0.12):
        o.append(kl.cyl('pb_screw', 0.006, 0.010, 'Y', (x, PB_Y + PB_T / 2 + 0.005, PB_Z0 + 0.10), M(hardware), verts=10, bevel=0.0003, segs=1))

    # Six hanging tool silhouettes: plain boxes and cylinders, no text, all read as flat plates.
    hang_z = PB_Y + PB_T / 2 + 0.020
    # Hook plate plus body for each silhouette.
    o.append(kl.box('tool_wrench_plate', (0.030, 0.010, 0.165), (-0.78, hang_z, PB_Z0 + 0.42), M(hardware), bevel=0.0005, segs=1))
    o.append(kl.cyl('tool_wrench_head', 0.022, 0.010, 'Y', (-0.78, hang_z, PB_Z0 + 0.505), M(hardware), verts=12, bevel=0.0004, segs=1))
    o.append(kl.box('tool_hammer_handle', (0.016, 0.010, 0.230), (-0.58, hang_z, PB_Z0 + 0.36), M(hardware), bevel=0.0004, segs=1))
    o.append(kl.box('tool_hammer_head', (0.078, 0.014, 0.032), (-0.58, hang_z, PB_Z0 + 0.486), M(hardware), bevel=0.0006, segs=1))
    o.append(kl.box('tool_screwdriver_plate', (0.014, 0.009, 0.150), (-0.36, hang_z, PB_Z0 + 0.34), M(hardware), bevel=0.0004, segs=1))
    o.append(kl.cyl('tool_screwdriver_grip', 0.017, 0.050, 'Z', (-0.36, hang_z, PB_Z0 + 0.245), M(rubber_foot), verts=12, bevel=0.0005, segs=1))
    o.append(kl.box('tool_pliers_plate', (0.026, 0.011, 0.130), (-0.14, hang_z, PB_Z0 + 0.40), M(hardware), bevel=0.0005, segs=1))
    o.append(kl.box('tool_pliers_handle', (0.022, 0.011, 0.070), (-0.14, hang_z, PB_Z0 + 0.300), M(hardware), bevel=0.0004, segs=1))
    o.append(kl.cyl('tool_caliper_bar', 0.012, 0.175, 'X', (0.28, hang_z, PB_Z0 + 0.43), M(hardware), verts=12, bevel=0.0004, segs=1))
    o.append(kl.box('tool_caliper_jaw', (0.030, 0.012, 0.048), (0.35, hang_z, PB_Z0 + 0.405), M(hardware), bevel=0.0004, segs=1))
    o.append(kl.box('tool_hook_plate', (0.024, 0.010, 0.120), (0.62, hang_z, PB_Z0 + 0.38), M(hardware), bevel=0.0004, segs=1))
    o.append(kl.cyl('tool_hook_ring', 0.020, 0.010, 'Y', (0.62, hang_z, PB_Z0 + 0.455), M(hardware), verts=12, bevel=0.0004, segs=1))

    # Drawer unit: carcass shell sitting on the right side, three drawer fronts with bar pulls.
    cx = WIDE / 2 - DR_W / 2 - LEG * 0.5
    cy = -DEPTH / 2 + DR_D / 2 + LEG * 0.5
    o.append(kl.box('drawer_bottom', (DR_W, DR_D, DR_T), (cx, cy, DR_BOT + DR_T / 2), M(frame_paint), bevel=0.0008, segs=1))
    o.append(kl.box('drawer_top', (DR_W, DR_D, DR_T), (cx, cy, DR_BOT + DR_H - DR_T / 2), M(frame_paint), bevel=0.0008, segs=1))
    for sx in (-1, 1):
        o.append(kl.box('drawer_side_%d' % sx, (DR_T, DR_D, DR_H - 2 * DR_T), (cx + sx * (DR_W / 2 - DR_T / 2), cy, DR_BOT + DR_H / 2), M(frame_paint), bevel=0.0008, segs=1))
    o.append(kl.box('drawer_back', (DR_W - 2 * DR_T, DR_T, DR_H - 2 * DR_T), (cx, cy - DR_D / 2 + DR_T / 2, DR_BOT + DR_H / 2), M(frame_paint), bevel=0.0008, segs=1))
    for i in range(3):
        fz = DR_BOT + DR_T + (DR_H - 2 * DR_T) * (i + 0.5) / 3.0
        o.append(kl.box('drawer_face_%d' % i, (DR_W - 2 * DR_T - 0.012, FACE_T, (DR_H - 2 * DR_T) / 3.0 - 0.014), (cx, cy + DR_D / 2 + FACE_T / 2, fz), M(top_paint), bevel=0.0006, segs=1))
        o.append(kl.cyl('drawer_pull_%d' % i, PULL_R, DR_W * 0.34, 'X', (cx, cy + DR_D / 2 + FACE_T + PULL_R, fz), M(hardware), verts=10, bevel=0.0004, segs=1))
        for sx in (-1, 1):
            o.append(kl.box('pull_post_%d_%d' % (i, sx), (0.008, 0.012, 0.014), (cx + sx * DR_W * 0.17, cy + DR_D / 2 + FACE_T + PULL_R, fz - 0.011), M(hardware), bevel=0.0003, segs=1))

    # Vise: base plate on the top, fixed jaw, movable jaw, spindle and T handle bar.
    base_z = TOP_Z + TOP_T + VISE_BASE_T / 2
    o.append(kl.box('vise_base', (0.150, 0.130, VISE_BASE_T), (VISE_X, VISE_Y, base_z), M(hardware), bevel=0.0008, segs=1))
    for x in (-0.055, 0.055):
        o.append(kl.cyl('vise_bolt_%d' % x, 0.007, 0.012, 'Z', (VISE_X + x, VISE_Y, base_z + VISE_BASE_T / 2 + 0.006), M(hardware), verts=10, bevel=0.0003, segs=1))
    jaw_z = base_z + VISE_BASE_T + JAW_H / 2
    o.append(kl.box('vise_fixed_jaw', (JAW_T, 0.110, JAW_H), (VISE_X - 0.058, VISE_Y, jaw_z), M(hardware), bevel=0.0006, segs=1))
    o.append(kl.box('vise_move_jaw', (JAW_T, 0.110, JAW_H), (VISE_X + 0.058, VISE_Y, jaw_z), M(hardware), bevel=0.0006, segs=1))
    o.append(kl.box('vise_cheek', (0.094, 0.020, 0.030), (VISE_X, VISE_Y - 0.058, jaw_z - JAW_H / 2 + 0.015), M(hardware), bevel=0.0005, segs=1))
    spindle_z = base_z + VISE_BASE_T * 0.4
    o.append(kl.cyl('vise_spindle', 0.011, 0.120, 'Y', (VISE_X + 0.058, VISE_Y + 0.070, spindle_z), M(hardware), verts=12, bevel=0.0004, segs=1))
    handle_z = spindle_z
    o.append(kl.cyl('vise_handle_bar', HANDLE_R, 0.150, 'X', (VISE_X + 0.058, VISE_Y + 0.130, handle_z), M(hardware), verts=12, bevel=0.0004, segs=1))
    for sx in (-1, 1):
        o.append(kl.cyl('vise_handle_ball_%d' % sx, 0.016, 0.022, 'X', (VISE_X + 0.058 + sx * 0.075, VISE_Y + 0.130, handle_z), M(rubber_foot), verts=12, bevel=0.0005, segs=1))

    return o


low, high = kl.lowhigh(build)
part = kl.finalize_part(low, 'workbench', KIT, 'prop_bench', mount=None, high=high, order=0, tags=['prop'], provides={},
                        stats={'tris_budget': 5000, 'width_m': WIDE, 'depth_m': DEPTH, 'height_m': TALL}, kind='prop')

kl.export_part(part, A.out, res=A.res, samples=A.samples, cpu=A.cpu, team=A.team, agent=A.agent,
               preview=not A.no_preview, preview_dir=A.preview_dir, bake=not A.no_bake, order_count=1, lods=(0.5, 0.15))
print('MODEL DONE workbench')
