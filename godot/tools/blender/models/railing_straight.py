import sys, os
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import kinetic_lib as kl

# Geometry dimensions (meters)
POST_RADIUS = 0.05
POST_HEIGHT = 1.05
POST_LENGTH = 2.0
BASE_PLATE_HEIGHT = 0.05
BASE_PLATE_SIZE = 0.3

# Triangles budget for LOD0
BUDGET = 8000

# Argument parsing and setup
A = kl.args(); kl.reset(); KIT = 'railing_straight'

# Material: painted safety yellow
M = lambda m: None if kl._HI else m
painted_yellow = M(kl.material('painted_metal', 'painted_yellow', color=(1.0, 0.8, 0.0), mask='0'))

# Build geometry

def build():
    objs = []
    # Posts, base plates, toe plates
    for y in (0.0, POST_LENGTH):
        # Post
        post = kl.cyl(f'post_{int(y)}', POST_RADIUS, POST_HEIGHT, 'Z', (0, y, 0), painted_yellow, verts=12)
        objs.append(post)
        # Base plate
        base = kl.box(f'base_{int(y)}', (BASE_PLATE_SIZE, BASE_PLATE_SIZE, BASE_PLATE_HEIGHT), (0, y, -BASE_PLATE_HEIGHT/2), painted_yellow, bevel=0.005, segs=6)
        objs.append(base)
        # Toe plate
        toe = kl.box(f'toe_{int(y)}', (BASE_PLATE_SIZE, 0.02, BASE_PLATE_HEIGHT), (0, y, BASE_PLATE_HEIGHT/2), painted_yellow, bevel=0.003, segs=6)
        objs.append(toe)
    # Top rail
    top_rail = kl.cyl('top_rail', POST_RADIUS, POST_LENGTH, 'Y', (0, POST_LENGTH/2, POST_HEIGHT), painted_yellow, verts=12)
    objs.append(top_rail)
    # Mid rail
    mid_rail = kl.cyl('mid_rail', POST_RADIUS, POST_LENGTH, 'Y', (0, POST_LENGTH/2, POST_HEIGHT/2), painted_yellow, verts=12)
    objs.append(mid_rail)
    return objs

low, high = kl.lowhigh(build)
part = kl.finalize_part(low, 'railing_straight', KIT, 'env_railing', mount=None, high=high, order=0, tags=['prop'], provides={}, stats={'tris_budget': 1200}, kind='prop')
kl.export_part(part, A.out, res=A.res, samples=A.samples, cpu=A.cpu, team=A.team, agent=A.agent, preview=not A.no_preview, preview_dir=A.preview_dir, bake=not A.no_bake, order_count=1, lods=(0.5, 0.15))
print('MODEL DONE railing_straight')
import sys, os
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import kinetic_lib as kl

# Geometry dimensions (meters)
POST_RADIUS = 0.05
POST_HEIGHT = 1.05
POST_LENGTH = 2.0
BASE_PLATE_HEIGHT = 0.05
BASE_PLATE_SIZE = 0.3

# Triangles budget for LOD0
BUDGET = 8000

# Argument parsing and setup
A = kl.args(); kl.reset(); KIT = 'railing_straight'

# Material: painted safety yellow
M = lambda m: None if kl._HI else m
painted_yellow = M(kl.material('painted_metal', 'painted_yellow', color=(1.0, 0.8, 0.0), mask='0'))

# Build geometry

def build():
    objs = []
    # Posts, base plates, toe plates
    for y in (0.0, POST_LENGTH):
        # Post
        post = kl.cyl(f'post_{int(y)}', POST_RADIUS, POST_HEIGHT, 'Z', (0, y, 0), painted_yellow, verts=12)
        objs.append(post)
        # Base plate
        base = kl.box(f'base_{int(y)}', (BASE_PLATE_SIZE, BASE_PLATE_SIZE, BASE_PLATE_HEIGHT), (0, y, -BASE_PLATE_HEIGHT/2), painted_yellow, bevel=0.005, segs=6)
        objs.append(base)
        # Toe plate
        toe = kl.box(f'toe_{int(y)}', (BASE_PLATE_SIZE, 0.02, BASE_PLATE_HEIGHT), (0, y, BASE_PLATE_HEIGHT/2), painted_yellow, bevel=0.003, segs=6)
        objs.append(toe)
    # Top rail
    top_rail = kl.cyl('top_rail', POST_RADIUS, POST_LENGTH, 'Y', (0, POST_LENGTH/2, POST_HEIGHT), painted_yellow, verts=12)
    objs.append(top_rail)
    # Mid rail
    mid_rail = kl.cyl('mid_rail', POST_RADIUS, POST_LENGTH, 'Y', (0, POST_LENGTH/2, POST_HEIGHT/2), painted_yellow, verts=12)
    objs.append(mid_rail)
    return objs

low, high = kl.lowhigh(build)
part = kl.finalize_part(low, 'railing_straight', KIT, 'env_railing', mount=None, high=high, order=0, tags=['prop'], provides={}, stats={'tris_budget': 1200}, kind='prop')
kl.export_part(part, A.out, res=A.res, samples=A.samples, cpu=A.cpu, team=A.team, agent=A.agent, preview=not A.no_preview, preview_dir=A.preview_dir, bake=not A.no_bake, order_count=1, lods=(0.5, 0.15))
print('MODEL DONE railing_straight')
