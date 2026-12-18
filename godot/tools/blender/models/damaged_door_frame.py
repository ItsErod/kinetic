import sys, os
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import kinetic_lib as kl

# Dimensions
FRAME_W = 2.2
FRAME_D = 0.4
FRAME_H = 3.0
OPEN_W = 1.6
OPEN_H = 2.4

# Materials
mat_frame   = kl.material('parkerized_steel', 'frame', color=(0.6, 0.6, 0.6))
mat_concrete = kl.material('concrete', 'concrete', color=(0.4, 0.4, 0.4))
mat_hazard  = kl.material('decal_stripes', 'hazard', color=(1.0, 0.0, 0.0), mask='R')
mat_rebar   = kl.material('parkerized_steel', 'rebar', color=(0.5, 0.5, 0.5))
mat_hinge   = kl.material('parkerized_steel', 'hinge', color=(0.6, 0.6, 0.6))

A = kl.args()
kl.reset()
KIT = 'damaged_door_frame'
BUDGET = 1600

def build():
    objs = []

    # Main frame box with small bevel
    frame = kl.box('frame', (FRAME_W, FRAME_D, FRAME_H), (0, 0, FRAME_H / 2), mat_frame, bevel=0.01, segs=8)
    objs.append(frame)

    # Concrete lip around frame
    lip_thickness = 0.05
    lip = kl.box('lip', (FRAME_W + lip_thickness*2, FRAME_D + lip_thickness*2, lip_thickness), (0, 0, FRAME_H / 2), mat_concrete, bevel=0.005, segs=6)
    objs.append(lip)

    # Hazard stripe band near top
    stripe_height = 0.08
    stripe = kl.box('stripe', (FRAME_W, FRAME_D, stripe_height), (0, 0, FRAME_H - stripe_height / 2), mat_hazard, bevel=0.002, segs=4)
    objs.append(stripe)

    # Rebar protruding from top
    rebar = kl.cyl('rebar', 0.02, FRAME_H / 2, 'X', (0, 0, FRAME_H / 4), mat_rebar, verts=24)
    objs.append(rebar)

    # Hinge blocks at bottom left and right
    hinge_size = 0.1
    hinge_left = kl.box('hinge_left', (hinge_size, FRAME_D, hinge_size), (-FRAME_W/2 + hinge_size/2, 0, hinge_size/2), mat_hinge, bevel=0.003, segs=4)
    hinge_right = kl.box('hinge_right', (hinge_size, FRAME_D, hinge_size), (FRAME_W/2 - hinge_size/2, 0, hinge_size/2), mat_hinge, bevel=0.003, segs=4)
    objs.extend([hinge_left, hinge_right])

    # Dent effect by beveling frame edge slightly (handled by frame bevel)
    return objs

low, high = kl.lowhigh(build)

part = kl.finalize_part(low, 'damaged_door_frame', KIT, 'env_kit', mount=None, high=high, order=0, tags=['prop'], provides={}, stats={'tris_budget': BUDGET}, kind='prop')

kl.export_part(part, A.out, res=A.res, samples=A.samples, cpu=A.cpu, team=A.team, agent=A.agent, preview=not A.no_preview, preview_dir=A.preview_dir, bake=not A.no_bake, order_count=1, lods=(0.5, 0.15))

print('MODEL DONE damaged_door_frame')
