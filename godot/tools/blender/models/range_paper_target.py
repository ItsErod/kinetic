"""MODEL JOB sm026: range paper target on a steel stand.
Run through the wrapper: run-blender.ps1 -Script <this file> -Out <dir> -Res 1024
Written by the model worker. The builder runs it, bakes and exports GLB + LODs.
Units: meters, Z up, forward along +Y. Target faces +Y (the shooter stands at -Y).

Triangle budget for LOD0 is about 940 tris: base pad 32, post 96, gusset 32, board 32,
two ribs 64, plate 32, clip bar 32, two hooks 64, screw block 32, plus bevel loops.
LOD1 at 50 percent and LOD2 at 15 percent land well inside the 1500 tri cap.
"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import kinetic_lib as kl

A = kl.args()
kl.reset()
KIT = 'range_paper_target'

# Overall envelope: 0.60 m wide, 0.04 m deep, 1.70 m tall total.
BOARD_W = 0.60          # x
BOARD_H = 0.90          # z
BOARD_T = 0.012         # y, paper board thickness
BOARD_BOT = 0.78        # z of board lower edge
PLATE_W = 0.14          # x, numbered plate
PLATE_H = 0.16          # z
PLATE_T = 0.004         # y
PLATE_BOT = 0.34        # z of plate lower edge
TUBE_R = 0.019          # steel tube radius
TUBE_TOP = 1.58         # z where the tube ends
CLIP_W = 0.20           # x, clip bar across the top
CLIP_T = 0.034          # y
CLIP_TH = 0.012         # z
BASE_X = 0.26
BASE_Y = 0.30
BASE_T = 0.012          # concrete pad thickness
STAND_OFF_Y = -0.09     # stand tube sits behind the board face

board_face = kl.material('painted_metal', 'rpt_board', color=(0.78, 0.76, 0.70), mask='R')
plate_face = kl.material('painted_polymer', 'rpt_plate', color=(0.13, 0.14, 0.13), mask='R')
steel = kl.material('parkerized_steel', 'rpt_steel', wear=0.26)
concrete = kl.material('concrete', 'rpt_base', color=(0.30, 0.30, 0.29), wear=0.08)


def M(m):
    return None if kl._HI else m


def build():
    o = []

    # Concrete pad on the ground, bevelled edge, slight offset toward the shooter.
    o.append(kl.box('base_pad', (BASE_X, BASE_Y, BASE_T), (0.0, -0.02, BASE_T / 2.0), M(concrete),
                    bevel=0.003, segs=2))

    # Steel tube up the back of the target.
    o.append(kl.cyl('post', TUBE_R, TUBE_TOP - BASE_T, 'Z', (0.0, STAND_OFF_Y, BASE_T + (TUBE_TOP - BASE_T) / 2.0),
                    M(steel), verts=16))

    # Gusset plate where the pad meets the tube.
    o.append(kl.box('gusset', (0.070, 0.070, 0.018), (0.0, STAND_OFF_Y, BASE_T + 0.020), M(steel),
                    bevel=0.002, segs=2))

    # Board: thin flat panel, single face material so a texture can be assigned later.
    board_z = BOARD_BOT + BOARD_H / 2.0
    o.append(kl.box('board', (BOARD_W, BOARD_T, BOARD_H), (0.0, STAND_OFF_Y + TUBE_R + BOARD_T / 2.0, board_z),
                    M(board_face), bevel=0.002, segs=1))

    # Stiffener ribs behind the board so it does not read as a flat card.
    for i in (0, 1):
        z = BOARD_BOT + 0.06 + i * (BOARD_H - 0.12)
        o.append(kl.box('rib' + str(i), (BOARD_W - 0.06, 0.014, 0.022),
                        (0.0, STAND_OFF_Y + TUBE_R - 0.007, z), M(steel), bevel=0.0015, segs=1))

    # Numbered plate: flat panel on the lower board face, no text on the mesh.
    plate_y = STAND_OFF_Y + TUBE_R + BOARD_T + PLATE_T / 2.0
    o.append(kl.box('plate', (PLATE_W, PLATE_T, PLATE_H), (0.0, plate_y, PLATE_BOT + PLATE_H / 2.0),
                    M(plate_face), bevel=0.0015, segs=1))

    # Clip bar at the top: crossbar plus two short hooks that grab the board edge.
    clip_y = STAND_OFF_Y + TUBE_R + BOARD_T / 2.0
    o.append(kl.box('clip_bar', (CLIP_W, CLIP_T, CLIP_TH), (0.0, clip_y, TUBE_TOP + CLIP_TH / 2.0),
                    M(steel), bevel=0.002, segs=2))
    for i in (-1, 1):
        o.append(kl.box('hook' + str(i), (0.016, CLIP_T, 0.030),
                        (i * (CLIP_W / 2.0 - 0.008), clip_y, TUBE_TOP + CLIP_TH + 0.015), M(steel),
                        bevel=0.0015, segs=1))

    # Set screw block on the front of the crossbar.
    o.append(kl.box('screw_block', (0.030, 0.022, 0.018), (0.0, clip_y + CLIP_T / 2.0 + 0.009,
                        TUBE_TOP + CLIP_TH / 2.0), M(steel), bevel=0.0015, segs=1))

    return o


low, high = kl.lowhigh(build)
part = kl.finalize_part(low, 'range_paper_target', KIT, 'prop_target', mount=None, high=high, order=0,
                        tags=['prop'], provides={}, stats={'tris_budget': 1500}, kind='prop')

kl.export_part(part, A.out, res=A.res, samples=A.samples, cpu=A.cpu, team=A.team, agent=A.agent,
               preview=not A.no_preview, preview_dir=A.preview_dir, bake=not A.no_bake, order_count=1,
               lods=(0.5, 0.15))
print('MODEL DONE range_paper_target')
