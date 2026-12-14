"""MODEL JOB sm023: ceiling projector with a drop pole mount (prop).

Plain Python plus the KINETIC Blender helper library. Run through the background wrapper:
  & C:/Users/ethan/kinetic-refs/pipeline/blender/run-blender.ps1 -Script <this file> -Out <dir> -Res 1024
Units are meters, Blender Z up with +Y forward. Facility ceiling projector: boxy polymer body with a bevelled
lid, lens barrel on the front (+Y) face with a recessed housing ring and a flat glass element, six vent slots
punched into the right side (+X), a ceiling plate with four countersunk screws, a drop pole with a collar nut
at the ceiling end, a swivel bracket (yaw block, tilt fork, pivot pin) that clamps to the back of the body, and
a jacketed cable that leaves through a strain relief on the left side and hangs down. Team neutral: no strip
material, so Godot tints nothing on this asset.

Envelope: 0.35 m wide (+X), 0.30 m deep (+Y), 0.15 m tall (+Z) plus a 0.40 m drop pole above it. Origin is the
centre of the ceiling plate, so z runs from -POLE_H - TALL (body underside) up to 0 (ceiling plane). LOD0 stays
inside 2200 triangles: single segment bevels on the panels, low vertex counts on cylinders, about 45 objects.
"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import kinetic_lib as kl

A = kl.args()
kl.reset()
KIT = 'projector'

# Envelope: ceiling plane at z = 0, body hanging below it along the drop pole
WIDE = 0.35                   # along +X
DEPTH = 0.30                  # along +Y, lens face at +Y
TALL = 0.15                   # body height along +Z
POLE_H = 0.40                 # drop pole length above the body

# Body panels: polymer shell with a slightly proud lid
BODY_T = 0.020                # shell wall thickness
LID_T = 0.012                 # lid plate proud of the top face
BODY_Z0 = -POLE_H - TALL      # underside of the body
BODY_Z1 = -POLE_H             # top face of the body
BODY_CY = -DEPTH / 2.0 + 0.030    # body centre, offset back so the lens face sits at +Y front

# Lens barrel on the front face
BARREL_R = 0.048
BARREL_LEN = 0.062
HOOD_T = 0.014                # recessed housing ring thickness
GLASS_T = 0.004               # flat glass element
BARREL_CY = BODY_CY + DEPTH / 2.0 - HOOD_T + BARREL_LEN / 2.0

# Vent field on the right side (+X): six punched slots
VENT_N = 6
VENT_W = 0.018                # slot height along Z
VENT_GAP = 0.014
VENT_T = 0.005                # recess depth into the wall
VENT_LEN = 0.170              # slot run along Y

# Mount hardware: ceiling plate, pole, collar, swivel bracket
PLATE_T = 0.010
PLATE_W = 0.180
PLATE_D = 0.120
POLE_R = 0.022
COLLAR_R = 0.030
COLLAR_LEN = 0.030
BRACKET_T = 0.012
PIN_R = 0.009
SCREW_R = 0.005

# Cable: jacketed run from a strain relief on the left side hanging down
CABLE_R = 0.006
CABLE_DROP = 0.140
CABLE_RUN = 0.075

# Materials: worn painted metal panels, polymer shell, dark steel hardware, rubber cable jacket, lens glass
plate_paint = kl.material('painted_metal', 'pj_plate_paint', color=(0.20, 0.21, 0.20), mask='R')
shell_poly = kl.material('painted_polymer', 'pj_shell', color=(0.145, 0.152, 0.148), mask='G')
vent_paint = kl.material('painted_metal', 'pj_vent', color=(0.105, 0.112, 0.110), mask='R')
hardware = kl.material('parkerized_steel', 'pj_hardware')
barrel_alu = kl.material('anodized_aluminum', 'pj_barrel')
lens_mat = kl.material('lens', 'pj_lens')
cable_rubber = kl.material('rubber', 'pj_cable')


def M(m):
    return None if kl._HI else m


def vent_field(name, mat):
    """Recessed back plate plus six thin bars that read as punched vent slots on the +X wall."""
    o = []
    cx = WIDE / 2.0 - VENT_T / 2.0
    cz = BODY_Z0 + TALL / 2.0
    field_h = VENT_N * VENT_W + (VENT_N - 1) * VENT_GAP
    o.append(kl.box(name + '_recess', (VENT_T, VENT_LEN, field_h), (cx, BODY_CY, cz), M(mat), bevel=0.0004, segs=1))
    for i in range(VENT_N):
        z = cz - field_h / 2.0 + VENT_W / 2.0 + i * (VENT_W + VENT_GAP)
        o.append(kl.box(name + '_slot_%d' % i, (VENT_T + 0.001, VENT_LEN - 0.020, VENT_W), (cx, BODY_CY, z), M(vent_paint), bevel=0.0003, segs=1))
    return o


def build():
    o = []

    # Ceiling plate: flat plate against the concrete plane, four countersunk screws
    o.append(kl.box('ceiling_plate', (PLATE_W, PLATE_D, PLATE_T), (0, 0, -PLATE_T / 2.0), M(plate_paint), bevel=0.0008, segs=1))
    for sx in (-1, 1):
        for sz in (-1, 1):
            x = sx * (PLATE_W / 2.0 - 0.022)
            y = sz * (PLATE_D / 2.0 - 0.022)
            o.append(kl.cyl('screw_%d%d' % (sx, sz), SCREW_R, 0.006, 'Z', (x, y, -PLATE_T - 0.001), M(hardware), verts=10, bevel=0.0002, segs=1))

    # Drop pole: stub from the plate, collar nut at the ceiling end, long run down to the body
    o.append(kl.cyl('pole_stub', POLE_R, 0.050, 'Z', (0, 0, -PLATE_T - 0.025), M(hardware), verts=16, bevel=0.0004, segs=1))
    o.append(kl.cyl('collar', COLLAR_R, COLLAR_LEN, 'Z', (0, 0, -PLATE_T - COLLAR_LEN / 2.0 - 0.050), M(hardware), verts=18, bevel=0.0004, segs=1))
    pole_top = -PLATE_T - COLLAR_LEN - 0.050
    o.append(kl.cyl('pole', POLE_R, POLE_H, 'Z', (0, 0, pole_top - POLE_H / 2.0), M(plate_paint), verts=18, bevel=0.0004, segs=1))

    # Swivel bracket: yaw block under the collar, tilt fork, pivot pin into the lid
    yaw_z = pole_top - 0.036
    o.append(kl.box('yaw_block', (0.052, 0.048, BRACKET_T + 0.016), (0, 0, yaw_z), M(hardware), bevel=0.0004, segs=1))
    yaw_base = yaw_z - (BRACKET_T + 0.016) / 2.0
    fork_z = BODY_Z1 + LID_T + 0.008
    o.append(kl.box('fork_base', (0.058, 0.044, BRACKET_T), (0, 0, yaw_base - BRACKET_T / 2.0), M(hardware), bevel=0.0004, segs=1))
    for sx in (-1, 1):
        o.append(kl.box('fork_arm_%d' % sx, (BRACKET_T, 0.040, fork_z - yaw_base + BRACKET_T / 2.0), (sx * 0.023, 0, (yaw_base + fork_z) / 2.0), M(hardware), bevel=0.0003, segs=1))
    o.append(kl.cyl('pivot_pin', PIN_R, 0.062, 'X', (0, 0, fork_z - PIN_R), M(hardware), verts=12, bevel=0.0003, segs=1))

    # Body shell: lid plate proud of the top face, back wall, front wall with the lens recess, two side walls
    o.append(kl.box('lid', (WIDE - 0.010, DEPTH - 0.010, LID_T), (0, BODY_CY, BODY_Z1 + LID_T / 2.0), M(shell_poly), bevel=0.0008, segs=1))
    o.append(kl.box('back_wall', (WIDE - 0.012, BODY_T, TALL - 0.014), (0, -DEPTH / 2.0 + BODY_T / 2.0, BODY_Z0 + TALL / 2.0), M(shell_poly), bevel=0.0006, segs=1))
    o.append(kl.box('front_wall', (WIDE - 0.012, BODY_T, TALL - 0.014), (0, DEPTH / 2.0 - BODY_T / 2.0, BODY_Z0 + TALL / 2.0), M(shell_poly), bevel=0.0006, segs=1))
    for sx in (-1, 1):
        o.append(kl.box('side_wall_%d' % sx, (BODY_T, DEPTH - 0.014, TALL - 0.014), (sx * (WIDE / 2.0 - BODY_T / 2.0), BODY_CY, BODY_Z0 + TALL / 2.0), M(shell_poly), bevel=0.0006, segs=1))

    # Base frame: thin metal chassis plate under the body with two mounting lugs
    o.append(kl.box('chassis', (WIDE - 0.024, DEPTH - 0.030, 0.010), (0, BODY_CY, BODY_Z0 + 0.005), M(hardware), bevel=0.0004, segs=1))
    for sx in (-1, 1):
        o.append(kl.box('lug_%d' % sx, (0.024, 0.026, 0.012), (sx * (WIDE / 2.0 - 0.030), BODY_CY, BODY_Z0 - 0.006), M(hardware), bevel=0.0003, segs=1))

    # Vent field on the right side
    o.extend(vent_field('vent', vent_paint))

    # Lens barrel: recessed housing ring, barrel with a step, flat glass element, retaining ring
    o.append(kl.cyl('housing_ring', BARREL_R + 0.012, HOOD_T, 'Y', (0, DEPTH / 2.0 - HOOD_T / 2.0, BODY_Z0 + TALL / 2.0), M(shell_poly), verts=24, bevel=0.0004, segs=1))
    o.append(kl.cyl('barrel', BARREL_R, BARREL_LEN, 'Y', (0, BARREL_CY, BODY_Z0 + TALL / 2.0), M(barrel_alu), verts=24, bevel=0.0004, segs=1))
    o.append(kl.cyl('barrel_step', BARREL_R - 0.010, 0.016, 'Y', (0, BARREL_CY + BARREL_LEN / 2.0 + 0.008, BODY_Z0 + TALL / 2.0), M(barrel_alu), verts=20, bevel=0.0003, segs=1))
    o.append(kl.cyl('glass', BARREL_R - 0.014, GLASS_T, 'Y', (0, BARREL_CY + BARREL_LEN / 2.0 + 0.018, BODY_Z0 + TALL / 2.0), M(lens_mat), verts=20, bevel=0.0002, segs=1))
    o.append(kl.cyl('retaining_ring', BARREL_R - 0.004, 0.006, 'Y', (0, BARREL_CY + BARREL_LEN / 2.0 + 0.023, BODY_Z0 + TALL / 2.0), M(hardware), verts=20, bevel=0.0002, segs=1))

    # Cable: strain relief grommet on the left wall, then a jacketed run that hangs down
    relief_y = BODY_CY - DEPTH / 2.0 + 0.045
    relief_z = BODY_Z0 + TALL * 0.62
    o.append(kl.cyl('strain_relief', CABLE_R + 0.004, 0.018, 'X', (-WIDE / 2.0 - 0.009, relief_y, relief_z), M(cable_rubber), verts=14, bevel=0.0003, segs=1))
    o.append(kl.cyl('cable_run', CABLE_R, CABLE_RUN, 'X', (-WIDE / 2.0 - 0.009 - CABLE_RUN / 2.0, relief_y, relief_z), M(cable_rubber), verts=12, bevel=0.0002, segs=1))
    o.append(kl.cyl('cable_drop', CABLE_R, CABLE_DROP, 'Z', (-WIDE / 2.0 - 0.009 - CABLE_RUN, relief_y, relief_z - CABLE_DROP / 2.0), M(cable_rubber), verts=12, bevel=0.0002, segs=1))
    o.append(kl.cyl('cable_tail', CABLE_R, 0.050, 'Z', (-WIDE / 2.0 - 0.009 - CABLE_RUN, relief_y, relief_z - CABLE_DROP - 0.025), M(cable_rubber), verts=12, bevel=0.0002, segs=1))

    return o


low, high = kl.lowhigh(build)
part = kl.finalize_part(low, 'projector', KIT, 'prop_projector', mount=None, high=high, order=0, tags=['prop'], provides={},
                        stats={'tris_budget': 2200, 'width_m': WIDE, 'depth_m': DEPTH, 'height_m': TALL, 'pole_drop_m': POLE_H},
                        kind='prop')

kl.export_part(part, A.out, res=A.res, samples=A.samples, cpu=A.cpu, team=A.team, agent=A.agent,
               preview=not A.no_preview, preview_dir=A.preview_dir, bake=not A.no_bake, order_count=1, lods=(0.5, 0.15))
print('MODEL DONE projector')
