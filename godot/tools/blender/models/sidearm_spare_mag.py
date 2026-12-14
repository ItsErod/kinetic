"""MODEL JOB sm006: sidearm spare magazine.

Run through the wrapper:
    run-blender.ps1 -Script godot/tools/blender/models/sidearm_spare_mag.py -Out <dir> -Res 1024

Units are meters, Z up, forward along +Y. The asset is a worn double stack polymer sidearm magazine
with ribbing, a visible steel follower plate, and a small team strip on the baseplate.
"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import kinetic_lib as kl

A = kl.args()
kl.reset()
KIT = 'sidearm_spare_mag'

# Overall package dimensions.
LENGTH = 0.035          # X, left to right
WIDTH = 0.022           # Y, front to back
HEIGHT = 0.120          # Z, baseplate to follower

# Wall and detail thicknesses.
WALL = 0.004
RIB_W = 0.0035
RIB_D = 0.0016
FOLLOWER_T = 0.0022
BASE_T = 0.005
STRIP_T = 0.0008

# Materials.
poly = kl.material('painted_polymer', 'mag_poly', color=(0.075, 0.08, 0.078), mask='R')
steel = kl.material('parkerized_steel', 'follower_steel')
trim = kl.material('painted_polymer', 'base_trim', color=(0.12, 0.125, 0.12), mask='G')
strip = kl.material('team_strip', 'team_strip', team=A.team)


def M(m):
    return None if kl._HI else m


def build():
    o = []

    # Main polymer body as four thin sides, leaving a believable hollow double stack magazine shape.
    o.append(kl.box('front_wall', (LENGTH, WALL, HEIGHT - BASE_T), (0, WIDTH / 2 - WALL / 2, HEIGHT / 2 + BASE_T / 2), M(poly), bevel=0.0008, segs=1))
    o.append(kl.box('back_wall', (LENGTH, WALL, HEIGHT - BASE_T), (0, -WIDTH / 2 + WALL / 2, HEIGHT / 2 + BASE_T / 2), M(poly), bevel=0.0008, segs=1))
    o.append(kl.box('left_wall', (WALL, WIDTH - 2 * WALL, HEIGHT - BASE_T), (-LENGTH / 2 + WALL / 2, 0, HEIGHT / 2 + BASE_T / 2), M(poly), bevel=0.0008, segs=1))
    o.append(kl.box('right_wall', (WALL, WIDTH - 2 * WALL, HEIGHT - BASE_T), (LENGTH / 2 - WALL / 2, 0, HEIGHT / 2 + BASE_T / 2), M(poly), bevel=0.0008, segs=1))

    # Center divider for the double stack column.
    o.append(kl.box('divider', (WALL * 0.55, WIDTH - 2 * WALL, HEIGHT - BASE_T - FOLLOWER_T), (0, 0, HEIGHT / 2 + BASE_T / 2 - FOLLOWER_T / 2), M(poly), bevel=0.0006, segs=1))

    # Grip ribbing on both broad faces. Keep it sparse enough for the LOD0 budget.
    for z in (0.028, 0.048, 0.068, 0.088):
        o.append(kl.box('rib_front', (RIB_W, RIB_D, 0.018), (0, WIDTH / 2 + RIB_D / 2 - WALL, z), M(poly), bevel=0.0004, segs=1))
        o.append(kl.box('rib_back', (RIB_W, RIB_D, 0.018), (0, -WIDTH / 2 - RIB_D / 2 + WALL, z), M(poly), bevel=0.0004, segs=1))

    # Side latch flats near the front edge, subtle but not cartoonish.
    o.append(kl.box('latch_left', (0.006, 0.012, 0.028), (-LENGTH / 2 - 0.0014, WIDTH / 2 - 0.012, 0.073), M(poly), bevel=0.0005, segs=1))
    o.append(kl.box('latch_right', (0.006, 0.012, 0.028), (LENGTH / 2 + 0.0014, WIDTH / 2 - 0.012, 0.073), M(poly), bevel=0.0005, segs=1))

    # Baseplate with a slightly proud lip and a small team strip on the front face.
    o.append(kl.box('baseplate', (LENGTH + 0.002, WIDTH + 0.002, BASE_T), (0, 0, BASE_T / 2), M(trim), bevel=0.0008, segs=1))
    o.append(kl.box('base_lip_front', (LENGTH + 0.004, 0.0025, BASE_T + 0.001), (0, WIDTH / 2 + 0.0012, BASE_T / 2 + 0.0005), M(trim), bevel=0.0004, segs=1))
    o.append(kl.box('base_lip_back', (LENGTH + 0.004, 0.0025, BASE_T + 0.001), (0, -WIDTH / 2 - 0.0012, BASE_T / 2 + 0.0005), M(trim), bevel=0.0004, segs=1))
    o.append(kl.box('team_strip', (LENGTH * 0.76, STRIP_T, 0.0038), (0, WIDTH / 2 + RIB_D - STRIP_T / 2, 0.0105), M(strip), bevel=0.0002, segs=1))

    # Steel follower plate visible at the top.
    o.append(kl.box('follower', (LENGTH - 2 * WALL + 0.001, WIDTH - 2 * WALL + 0.001, FOLLOWER_T), (0, 0, HEIGHT - FOLLOWER_T / 2), M(steel), bevel=0.0004, segs=1))
    o.append(kl.cyl('follow_pin', 0.0018, 0.004, 'Z', (0, 0, HEIGHT + 0.001), M(steel), verts=12, bevel=0.0003, segs=1))

    return o


low, high = kl.lowhigh(build)
part = kl.finalize_part(low, 'sidearm_spare_mag', KIT, 'sidearm_mag', mount=None, high=high, order=0, tags=['weapon'],
                        provides={}, stats={'tris_budget': 1200, 'length_m': LENGTH, 'width_m': WIDTH, 'height_m': HEIGHT},
                        kind='weapon')

kl.export_part(part, A.out, res=A.res, samples=A.samples, cpu=A.cpu, team=A.team, agent=A.agent,
               preview=not A.no_preview, preview_dir=A.preview_dir, bake=not A.no_bake, order_count=1, lods=(0.5, 0.15))
print('MODEL DONE sidearm_spare_mag')
