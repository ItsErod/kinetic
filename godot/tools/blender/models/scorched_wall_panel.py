import sys, os
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import kinetic_lib as kl

# Asset dimensions in meters
WIDTH = 4.0
DEPTH = 0.25
HEIGHT = 4.5

# Materials
M = lambda m: None if kl._HI else m
panel_mat = kl.material('painted_metal', 'panel_mat', color=(0.55,0.55,0.55))
scorch_mat = kl.material('painted_metal', 'scorch_mat', color=(0.15,0.15,0.15))
dent_mat = kl.material('painted_metal', 'dent_mat', color=(0.48,0.48,0.48))
seam_mat = kl.material('painted_metal', 'seam_mat', color=(0.42,0.42,0.42))
concrete_mat = kl.material('concrete', 'concrete_mat', color=(0.32,0.32,0.32))

# Build geometry

def build():
    objs = []
    # Main panel box
    objs.append(kl.box('panel', (WIDTH, DEPTH, HEIGHT), (0,0,HEIGHT/2), panel_mat, bevel=0.02, segs=1))
    # Lower concrete section (first 1.2m)
    objs.append(kl.box('concrete', (WIDTH, DEPTH, 1.2), (0,0,0.6), concrete_mat, bevel=0.02, segs=1))
    # Upper painted metal section (remaining 3.3m)
    objs.append(kl.box('metal_upper', (WIDTH, DEPTH, 3.3), (0,0,HEIGHT/2+0.6), panel_mat, bevel=0.02, segs=1))
    # Scorch fan patch on upper left corner
    scorch = kl.prism('scorch', [(-0.5,-0.5),(-0.5,0.0),(0.0,0.0),(0.0,-0.5)], 0.2, (-WIDTH/2+0.1,0,HEIGHT-0.2), scorch_mat)
    objs.append(scorch)
    # Buckled seams: two small boxes offset along seams
    seam1 = kl.box('seam1', (0.02, DEPTH, 0.8), (-WIDTH/4,0,HEIGHT/2), seam_mat, bevel=0.01, segs=1)
    seam2 = kl.box('seam2', (0.02, DEPTH, 0.8), (WIDTH/4,0,HEIGHT/2), seam_mat, bevel=0.01, segs=1)
    objs.extend([seam1, seam2])
    # Bullet dent clusters: three small dents
    dent1 = kl.box('dent1', (0.1, DEPTH, 0.05), (-0.5,0,HEIGHT-0.3), dent_mat, bevel=0.005, segs=1)
    dent2 = kl.box('dent2', (0.1, DEPTH, 0.05), (0.4,0,HEIGHT-0.5), dent_mat, bevel=0.005, segs=1)
    dent3 = kl.box('dent3', (0.1, DEPTH, 0.05), (0.8,0,HEIGHT-0.2), dent_mat, bevel=0.005, segs=1)
    objs.extend([dent1,dent2,dent3])
    return objs

A = kl.args(); kl.reset(); KIT = 'scorched_wall_panel'
M = lambda m: None if kl._HI else m
low, high = kl.lowhigh(build)
part = kl.finalize_part(low, 'scorched_wall_panel', KIT, 'env_kit', mount=None, high=high, order=0, tags=['prop'], provides={}, stats={'tris_budget': 2500}, kind='prop')
kl.export_part(part, A.out, res=A.res, samples=A.samples, cpu=A.cpu, team=A.team, agent=A.agent, preview=not A.no_preview, preview_dir=A.preview_dir, bake=not A.no_bake, order_count=1, lods=(0.5, 0.15))
print('MODEL DONE scorched_wall_panel')
