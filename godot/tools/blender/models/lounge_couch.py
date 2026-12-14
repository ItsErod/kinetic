"""MODEL JOB sm018: corner couch section (prop).

Plain Python plus the KINETIC Blender helper library. Run through the background wrapper:
  & C:/Users/ethan/kinetic-refs/pipeline/blender/run-blender.ps1 -Script <this file> -Out <dir> -Res 1024
Units are meters, Blender Z up with +Y forward. Facility lounge couch section: a welded steel frame on four
feet, two seat runs that meet at the corner, one back cushion along each run, and one arm rest at each open
end. Seat faces sit proud of the frame deck so the cushions read as padded foam over a hard structure, with
seam bands on the front edges and piping beads along the back cushion tops. Arm rests close each open end.
Team neutral: no team strip material, so later team colours come from the mask in Godot.

Envelope: 2.40 m along +X, 2.40 m along +Y, 0.85 m tall (+Z). Origin is the centre of the footprint at ground
level, so the frame runs from z = FOOT_H to z = TALL. The corner sits in the +X +Y quadrant and the two open
ends face -X and -Y. LOD0 stays inside 4000 triangles: single segment bevels on the big cushions, small
vertex counts on cylinders, about 30 objects and a rough LOD0 count near 1000 triangles.
"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import kinetic_lib as kl

A = kl.args()
kl.reset()
KIT = 'lounge_couch'

# Envelope
SIDE = 2.40                   # run length along each arm: +X run and +Y run
TALL = 0.85                   # overall height, ground level at z = 0
FOOT_H = 0.075                # plinth height, feet blocks under the deck

# Frame
DECK_T = 0.045                # seat deck plate thickness
SEAT_Y0 = FOOT_H + DECK_T     # bottom of the seat cushions
SEAT_T = 0.135                # seat cushion thickness, so the seat top is about 0.45 m
BACK_H = 0.270                # back cushion height above the seat top
ARM_TOP = 0.620               # arm rest top height

# Sections: the corner block is shared by both runs
CORNER = 0.80                 # square corner seat and back block
RUN_X = SIDE - CORNER         # straight seat run along +X, from x = CORNER to x = SIDE
RUN_Y = SIDE - CORNER         # straight seat run along +Y, from y = CORNER to y = SIDE

# Cushion insets: seat face proud of the deck edge, back cushion inset from the outer edges
BACK_T = 0.155                # back cushion depth
SEAT_INSET = 0.035            # cushion overhang past the deck edge
ARM_W = 0.175                 # arm rest width
ARM_D = 0.240                 # arm rest depth

# Legs and trim hardware
LEG_T = 0.060                 # leg plate thickness
LEG_INSET = 0.085             # leg plate inset from each outer edge
SEAM_T = 0.012                # seam band thickness on the front edges
SEAM_W = 0.030                # seam band width
PIPE_R = 0.010                # piping bead radius along the back cushion top

# Materials: worn painted steel frame, dark fabric upholstery, rubber feet
frame_paint = kl.material('painted_metal', 'lc_frame_paint', color=(0.155, 0.165, 0.16), mask='R')
seat_fabric = kl.material('fabric', 'lc_seat_fabric', color=(0.115, 0.125, 0.115), mask='R')
back_fabric = kl.material('fabric', 'lc_back_fabric', color=(0.10, 0.108, 0.10), mask='G')
arm_fabric = kl.material('fabric', 'lc_arm_fabric', color=(0.125, 0.13, 0.12), mask='G')
hardware = kl.material('parkerized_steel', 'lc_hardware')
rubber_foot = kl.material('rubber', 'lc_foot')


def M(m):
    return None if kl._HI else m


def build():
    o = []

    # Seat deck plates: corner block plus the two straight runs, all at plinth height.
    o.append(kl.box('deck_corner', (CORNER, CORNER, DECK_T), (CORNER / 2, CORNER / 2, FOOT_H + DECK_T / 2), M(frame_paint), bevel=0.0010, segs=1))
    o.append(kl.box('deck_run_x', (RUN_X, SEAT_INSET + ARM_D, DECK_T), (CORNER + RUN_X / 2, ARM_D + SEAT_INSET / 2, FOOT_H + DECK_T / 2), M(frame_paint), bevel=0.0010, segs=1))
    o.append(kl.box('deck_run_y', (SEAT_INSET + ARM_D, RUN_Y, DECK_T), (ARM_D + SEAT_INSET / 2, CORNER + RUN_Y / 2, FOOT_H + DECK_T / 2), M(frame_paint), bevel=0.0010, segs=1))

    # Legs: flat plates under each deck, one at each open end and one at the outer corner.
    for name, lx, ly in (('leg_corner', SIDE - LEG_INSET, SIDE - LEG_INSET),
                         ('leg_x', SIDE - LEG_INSET, ARM_D - LEG_INSET + LEG_T / 2),
                         ('leg_y', ARM_D - LEG_INSET + LEG_T / 2, SIDE - LEG_INSET)):
        o.append(kl.box(name, (LEG_T, LEG_T, FOOT_H), (lx, ly, FOOT_H / 2), M(hardware), bevel=0.0006, segs=1))
    for name, lx, ly in (('foot_corner', SIDE - LEG_INSET, SIDE - LEG_INSET),
                         ('foot_x', SIDE - LEG_INSET, ARM_D - LEG_INSET + LEG_T / 2),
                         ('foot_y', ARM_D - LEG_INSET + LEG_T / 2, SIDE - LEG_INSET)):
        o.append(kl.cyl(name, 0.034, 0.016, 'Z', (lx, ly, 0.008), M(rubber_foot), verts=12, bevel=0.0005, segs=1))

    # Seat cushions: corner block and one cushion per run, proud of the deck edge at the front.
    seat_z = SEAT_Y0 + SEAT_T / 2
    o.append(kl.box('seat_corner', (CORNER - ARM_W, CORNER - ARM_W, SEAT_T),
                    ((CORNER - ARM_W) / 2 + ARM_W, (CORNER - ARM_W) / 2 + ARM_W, seat_z), M(seat_fabric), bevel=0.0018, segs=1))
    o.append(kl.box('seat_run_x', (RUN_X, SEAT_INSET + ARM_D, SEAT_T),
                    (CORNER + RUN_X / 2, ARM_D + SEAT_INSET / 2, seat_z), M(seat_fabric), bevel=0.0018, segs=1))
    o.append(kl.box('seat_run_y', (SEAT_INSET + ARM_D, RUN_Y, SEAT_T),
                    (ARM_D + SEAT_INSET / 2, CORNER + RUN_Y / 2, seat_z), M(seat_fabric), bevel=0.0018, segs=1))

    # Front seam bands on each seat front edge, flat and unbevelled so they read as stitched piping.
    for name, sx, sy, sz, sdx, sdy in (('seam_front_x', CORNER + RUN_X / 2, SEAT_INSET / 2, SEAT_T, RUN_X, SEAM_W),
                                       ('seam_front_y', SEAT_INSET / 2, CORNER + RUN_Y / 2, SEAT_T, SEAM_W, RUN_Y)):
        o.append(kl.box(name, (sdx, sdy, SEAM_T), (sx, sy, sz - SEAM_T / 2), M(back_fabric), bevel=0.0, segs=1))

    # Back panels: hard backing plate against the wall side, cushion in front of it.
    back_z = SEAT_Y0 + SEAT_T + BACK_H / 2
    o.append(kl.box('back_plate_corner', (CORNER - ARM_W, CORNER - ARM_W, DECK_T),
                    ((CORNER - ARM_W) / 2 + ARM_W, (CORNER - ARM_W) / 2 + ARM_W, TALL - DECK_T / 2), M(frame_paint), bevel=0.0008, segs=1))
    o.append(kl.box('back_plate_run_x', (RUN_X, DECK_T, DECK_T), (CORNER + RUN_X / 2, SIDE - DECK_T / 2, TALL - DECK_T / 2), M(frame_paint), bevel=0.0008, segs=1))
    o.append(kl.box('back_plate_run_y', (DECK_T, RUN_Y, DECK_T), (SIDE - DECK_T / 2, CORNER + RUN_Y / 2, TALL - DECK_T / 2), M(frame_paint), bevel=0.0008, segs=1))

    for name, bx, by, bz, bdx, bdy in (('back_run_x', CORNER + RUN_X / 2, SIDE - BACK_T / 2, back_z, RUN_X, BACK_T),
                                       ('back_run_y', SIDE - BACK_T / 2, CORNER + RUN_Y / 2, back_z, BACK_T, RUN_Y)):
        o.append(kl.box(name, (bdx, bdy, BACK_H), (bx, by, bz), M(back_fabric), bevel=0.0018, segs=1))

    # Corner back cushion: one block that wraps the corner, square on both faces.
    o.append(kl.box('back_corner', (CORNER - ARM_W, CORNER - ARM_W, BACK_H),
                    ((CORNER - ARM_W) / 2 + ARM_W, (CORNER - ARM_W) / 2 + ARM_W, back_z), M(back_fabric), bevel=0.0018, segs=1))

    # Piping beads along the top edge of each back cushion.
    for name, px, py in (('pipe_corner', CORNER - ARM_W / 2, CORNER - ARM_W / 2),
                         ('pipe_run_x', CORNER + RUN_X / 2, SIDE - BACK_T / 2),
                         ('pipe_run_y', SIDE - BACK_T / 2, CORNER + RUN_Y / 2)):
        o.append(kl.cyl(name, PIPE_R, 0.16, 'Z', (px, py, back_z + BACK_H / 2 - PIPE_R / 2), M(back_fabric), verts=10, bevel=0.0003, segs=1))

    # Arm rests at the two open ends: padded block, top cap overhang, outer face pad, and front nose bead.
    arm_z = (FOOT_H + ARM_TOP) / 2
    for name, ax, ay, adx, ady in (('arm_x', SIDE - ARM_W / 2, ARM_D / 2, ARM_W, ARM_D),
                                   ('arm_y', ARM_D / 2, SIDE - ARM_W / 2, ARM_D, ARM_W)):
        o.append(kl.box(name, (adx, ady, ARM_TOP - FOOT_H), (ax, ay, arm_z), M(arm_fabric), bevel=0.0016, segs=1))
    for name, ax, ay in (('arm_cap_x', SIDE - ARM_W / 2, ARM_D / 2), ('arm_cap_y', ARM_D / 2, SIDE - ARM_W / 2)):
        o.append(kl.box(name, (ARM_W, ARM_D, 0.018), (ax, ay, ARM_TOP + 0.009), M(arm_fabric), bevel=0.0006, segs=1))
    for name, ax, ay in (('arm_pad_x', SIDE - SEAM_T / 2, ARM_D / 2), ('arm_pad_y', ARM_D / 2, SIDE - SEAM_T / 2)):
        o.append(kl.box(name, (SEAM_T, ARM_D, ARM_TOP - FOOT_H - 0.03), (ax, ay, arm_z - 0.015), M(arm_fabric), bevel=0.0, segs=1))
    for name, nx, ny in (('arm_nose_x', SIDE - ARM_W / 2, SEAM_W / 2), ('arm_nose_y', ARM_D / 2, SIDE - ARM_W / 2)):
        o.append(kl.box(name, (ARM_W, SEAM_W, SEAM_T), (nx, ny, ARM_TOP - SEAM_T / 2), M(arm_fabric), bevel=0.0, segs=1))

    return o


low, high = kl.lowhigh(build)
part = kl.finalize_part(low, 'lounge_couch', KIT, 'prop_couch', mount=None, high=high, order=0, tags=['prop'], provides={},
                        stats={'tris_budget': 4000, 'side_m': SIDE, 'height_m': TALL}, kind='prop')

kl.export_part(part, A.out, res=A.res, samples=A.samples, cpu=A.cpu, team=A.team, agent=A.agent,
               preview=not A.no_preview, preview_dir=A.preview_dir, bake=not A.no_bake, order_count=1, lods=(0.5, 0.15))
print('MODEL DONE lounge_couch')
