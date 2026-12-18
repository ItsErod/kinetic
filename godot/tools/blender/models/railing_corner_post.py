import sys, os
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import kinetic_lib as kl

# Budget constants for LOD generation
BUDGET = 12000

A = kl.args(); kl.reset(); KIT = 'railing_corner_post'

# Dimensions (meters)
POST_WIDTH = 0.1
POST_HEIGHT = 1.05
BASE_PLATE_HEIGHT = 0.05
CAP_HEIGHT = 0.05
POST_BODY_HEIGHT = POST_HEIGHT - BASE_PLATE_HEIGHT - CAP_HEIGHT
STUB_LENGTH = 0.1
STUB_RADIUS = 0.02
BOAT_RADIUS = 0.015
BOAT_LENGTH = 0.1

# Materials
m_base = kl.material('concrete', 'base', color=(0.3,0.3,0.3), mask='0')
m_main = kl.material('painted_metal', 'post', color=(1.0,0.75,0.0), mask='0')
m_bolt = kl.material('parkerized_steel', 'bolt', color=(0.5,0.5,0.5), mask='0')
m_cap = kl.material('painted_metal', 'cap', color=(1.0,0.75,0.0), mask='0')
m_stub = kl.material('painted_metal', 'stub', color=(1.0,0.75,0.0), mask='0')

M = lambda m: None if kl._HI else m

def build():
    objs = []
    # Base plate
    objs.append(kl.box('base', (POST_WIDTH, POST_WIDTH, BASE_PLATE_HEIGHT), (0, 0, BASE_PLATE_HEIGHT / 2), M(m_base)))
    # Main body
    objs.append(kl.box('body', (POST_WIDTH, POST_WIDTH, POST_BODY_HEIGHT), (0, 0, BASE_PLATE_HEIGHT + POST_BODY_HEIGHT / 2), M(m_main)))
    # Cap
    objs.append(kl.box('cap', (POST_WIDTH, POST_WIDTH, CAP_HEIGHT), (0, 0, BASE_PLATE_HEIGHT + POST_BODY_HEIGHT + CAP_HEIGHT / 2), M(m_cap)))
    # Bolts at base plate corners
    bolt_offsets = [(-POST_WIDTH/2 + BOAT_RADIUS, -POST_WIDTH/2 + BOAT_RADIUS),
                    (POST_WIDTH/2 - BOAT_RADIUS, -POST_WIDTH/2 + BOAT_RADIUS),
                    (-POST_WIDTH/2 + BOAT_RADIUS, POST_WIDTH/2 - BOAT_RADIUS),
                    (POST_WIDTH/2 - BOAT_RADIUS, POST_WIDTH/2 - BOAT_RADIUS)]
    for i, (bx, by) in enumerate(bolt_offsets):
        objs.append(kl.cyl(f'bolt{i}', BOAT_RADIUS, BOAT_LENGTH, 'Z', (bx, by, BOAT_LENGTH/2), M(m_bolt)))
    # Mid-height stub along X
    objs.append(kl.cyl('mid_stub', STUB_RADIUS, STUB_LENGTH, 'X', (POST_WIDTH/2, 0, BASE_PLATE_HEIGHT + POST_BODY_HEIGHT / 2), M(m_stub)))
    # Top stub along Y
    objs.append(kl.cyl('top_stub', STUB_RADIUS, STUB_LENGTH, 'Y', (0, POST_WIDTH/2, BASE_PLATE_HEIGHT + POST_BODY_HEIGHT + CAP_HEIGHT / 2), M(m_stub)))
    return objs

low, high = kl.lowhigh(build)
part = kl.finalize_part(low, 'railing_corner_post', KIT, 'env_railing_corner', mount=None, high=high, order=0, tags=['prop'], provides={}, stats={'tris_budget': 600}, kind='prop')
kl.export_part(part, A.out, res=A.res, samples=A.samples, cpu=A.cpu, team=A.team, agent=A.agent, preview=not A.no_preview, preview_dir=A.preview_dir, bake=not A.no_bake, order_count=1, lods=(0.5, 0.15))
print('MODEL DONE railing_corner_post')
