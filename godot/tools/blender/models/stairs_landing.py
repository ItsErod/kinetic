import sys, os
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import kinetic_lib as kl

A = kl.args()
kl.reset()
KIT = 'stairs_landing'

# Constants
DECK_SIZE = 1.5
DECK_DEPTH = 0.15
GRATING_THICKNESS = 0.02
STRINGER_THICKNESS = 0.02
LEGS_HEIGHT = 0.5
BASE_PLATE_THICKNESS = 0.05
RAILING_HEIGHT = 0.8
RAILING_RADIUS = 0.02
RAILING_POST_HEIGHT = 0.6
RAILING_POST_RADIUS = 0.015
BEVEL = 0.01
SEGS = 2

# Materials
mat_base = kl.material('anodized_aluminum', 'base', color=(0.8,0.8,0.8), mask='0')
mat_str = kl.material('anodized_aluminum', 'stringer', color=(0.75,0.75,0.75), mask='0')
mat_leg = kl.material('anodized_aluminum', 'leg', color=(0.7,0.7,0.7), mask='0')
mat_railing = kl.material('anodized_aluminum', 'railing', color=(0.65,0.65,0.65), mask='0')

def build():
    objs = []

    # Deck as a beveled box
    deck = kl.box('deck',
        (DECK_SIZE, DECK_SIZE, GRATING_THICKNESS),
        (0, 0, GRATING_THICKNESS/2),
        mat_base, bevel=BEVEL, segs=SEGS)
    objs.append(deck)

    # Stringers on all sides as small boxes
    s_pos = [
        (-DECK_SIZE/2 + STRINGER_THICKNESS/2, 0, GRATING_THICKNESS/2),
        (DECK_SIZE/2 - STRINGER_THICKNESS/2, 0, GRATING_THICKNESS/2),
        (0, -DECK_SIZE/2 + STRINGER_THICKNESS/2, GRATING_THICKNESS/2),
        (0, DECK_SIZE/2 - STRINGER_THICKNESS/2, GRATING_THICKNESS/2),
    ]
    for (x, y, z) in s_pos:
        s = kl.box(f'stringer_{x}_{y}',
            (STRINGER_THICKNESS, DECK_SIZE, STRINGER_THICKNESS),
            (x, y, z),
            mat_str, bevel=BEVEL, segs=SEGS)
        objs.append(s)

    # Support legs with base plates
    leg_positions = [
        (-DECK_SIZE/2 + 0.2, -DECK_SIZE/2 + 0.2),
        (DECK_SIZE/2 - 0.2, DECK_SIZE/2 - 0.2)
    ]
    for (x, y) in leg_positions:
        leg = kl.cyl(f'leg_{x}_{y}', 0.05, LEGS_HEIGHT, 'Z', (x, y, LEGS_HEIGHT/2), mat_leg)
        objs.append(leg)
        base = kl.box(f'base_{x}_{y}',
            (0.15, 0.15, BASE_PLATE_THICKNESS),
            (x, y, BASE_PLATE_THICKNESS/2),
            mat_leg, bevel=BEVEL, segs=SEGS)
        objs.append(base)

    # Railing on open sides (assuming front is +Y)
    railing_sections = [
        ((-DECK_SIZE/2, 0), (DECK_SIZE/2, 0)),
        ((0, -DECK_SIZE/2), (0, DECK_SIZE/2))
    ]
    for (start, end) in railing_sections:
        rail = kl.box(f'rail_{start}_{end}',
            (abs(end[0]-start[0]), abs(end[1]-start[1]), RAILING_RADIUS*2),
            ((start[0]+end[0])/2, (start[1]+end[1])/2, GRATING_THICKNESS + RAILING_HEIGHT),
            mat_railing, bevel=BEVEL, segs=SEGS)
        objs.append(rail)
        for p in [start, end]:
            post = kl.cyl(f'post_{p[0]}_{p[1]}',
                RAILING_POST_RADIUS, RAILING_POST_HEIGHT, 'Z',
                (p[0], p[1], RAILING_POST_HEIGHT/2 + GRATING_THICKNESS),
                mat_railing)
            objs.append(post)

    return objs

M = lambda m: None if kl._HI else m
low, high = kl.lowhigh(build)
part = kl.finalize_part(low, 'stairs_landing', KIT, 'env_landing',
    mount=None, high=high, order=0, tags=['prop'],
    provides={}, stats={'tris_budget': 3000}, kind='prop')
kl.export_part(part, A.out, res=A.res, samples=A.samples,
    cpu=A.cpu, team=A.team, agent=A.agent,
    preview=not A.no_preview, preview_dir=A.preview_dir,
    bake=not A.no_bake, order_count=1, lods=(0.5, 0.15))
print('MODEL DONE stairs_landing')
