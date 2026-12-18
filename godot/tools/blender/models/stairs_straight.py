import sys, os
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import kinetic_lib as kl

A = kl.args(); kl.reset(); KIT = 'stairs_straight'

# Dimensions (in meters)
WIDTH = 1.5
LENGTH = 4.0
RISE = 2.8
STEPS = 16
TREAD_RISE = RISE / STEPS  # 0.175
TREAD_RUN = LENGTH / STEPS  # 0.25
TREAD_HEIGHT = 0.02  # tread thickness
STRINGER_WIDTH = 0.05
STRINGER_HEIGHT = 0.08
STRINGER_DEPTH = 0.02
HANDRAIL_RADIUS = 0.04
HANDRAIL_LENGTH = LENGTH
HANDRAIL_POST_SPACING = 1.0
HANDRAIL_POST_HEIGHT = 0.6
BEVEL = 0.005

# Materials
mat_steel = kl.material('anodized_aluminum', 'steel', color=(0.4,0.4,0.4), mask='R')
mat_wood = kl.material('parkerized_steel', 'wood', color=(0.3,0.2,0.1), mask='R')
mat_handrail = kl.material('painted_metal', 'handrail', color=(0.3,0.3,0.3), mask='R')
mat_tread = kl.material('painted_metal', 'tread', color=(0.5,0.5,0.5), mask='R')

# Helper to create stringer
def create_stringer(offset_x, offset_y):
    return kl.cyl(
        name=f'stringer_{offset_x}_{offset_y}',
        r=STRINGER_WIDTH/2,
        length=RISE,
        axis='Z',
        pos=(offset_x, offset_y, 0),
        mat=mat_steel,
        r2=None,
        verts=24
    )

# Helper to create tread
def create_tread(step_index):
    y = step_index * TREAD_RUN
    z = step_index * TREAD_RISE
return kl.box(f'tread_{step_index}', (WIDTH, TREAD_RUN, TREAD_HEIGHT), (0, y + TREAD_RUN/2, z + TREAD_HEIGHT/2), mat=mat_tread, bevel=BEVEL, segs=1)

# Helper to create handrail post
def create_post(step_index):
    y = step_index * HANDRAIL_POST_SPACING
    return kl.cyl(
        name=f'post_{step_index}',
        r=HANDRAIL_RADIUS,
        length=HANDRAIL_POST_HEIGHT,
        axis='Z',
        pos=(WIDTH/2 + HANDRAIL_RADIUS, y, HANDRAIL_POST_HEIGHT/2),
        mat=mat_handrail,
        r2=None,
        verts=24
    )

def build():
    objs = []
    # left stringer
    objs.append(create_stringer(-WIDTH/2 + STRINGER_DEPTH/2, LENGTH/2))
    # right stringer
    objs.append(create_stringer(WIDTH/2 - STRINGER_DEPTH/2, LENGTH/2))
    # treads
    for i in range(STEPS):
        objs.append(create_tread(i))
    # handrail posts
    post_count = int(LENGTH // HANDRAIL_POST_SPACING) + 1
    for i in range(post_count):
        objs.append(create_post(i))
    # handrail tube (top of stairs)
    handrail_top = kl.cyl(
        name='handrail',
        r=HANDRAIL_RADIUS,
        length=HANDRAIL_LENGTH,
        axis='Z',
        pos=(0, LENGTH/2, HANDRAIL_POST_HEIGHT + HANDRAIL_RADIUS),
        mat=mat_handrail,
        r2=None,
        verts=24
    )
    objs.append(handrail_top)
    return objs

M = lambda m: None if kl._HI else m
low, high = kl.lowhigh(build)
part = kl.finalize_part(low, 'stairs_straight', KIT, 'env_stairs', mount=None, high=high, order=0, tags=['prop'], provides={}, stats={'tris_budget': 4500}, kind='prop')
kl.export_part(part, A.out, res=A.res, samples=A.samples, cpu=A.cpu, team=A.team, agent=A.agent, preview=not A.no_preview, preview_dir=A.preview_dir, bake=not A.no_bake, order_count=1, lods=(0.5, 0.15))
print('MODEL DONE stairs_straight')
