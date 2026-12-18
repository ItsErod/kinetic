import sys, os
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import kinetic_lib as kl

A = kl.args(); kl.reset(); KIT = 'vent_grate'

# Dimensions
WIDTH = 1.2
DEPTH = 0.15
HEIGHT = 0.8

# Budget constants
BUDGET = {
    'soldier_body': 80000,
    'fp_arms': 40000,
    'fp_arms_weapon': 150000,
    'carbine': 60000,
    'sidearm': 35000,
    'knife': 20000,
    'standard_props': 15000,
    'hero_props': 40000
}

# Materials
M = lambda m: None if kl._HI else m

painted = kl.material('painted_metal', 'painted', color=(0.6,0.6,0.6), mask='R')

def build():
    objs = []

    # Frame: a beveled box
    frame = kl.box('frame', (WIDTH, DEPTH, HEIGHT), (0,0,HEIGHT/2), painted, bevel=0.02, segs=2)
    objs.append(frame)

    # Horizontal fins: 12 fin segments along Y
    fin_height = 0.02
    fin_depth = DEPTH + 0.01
    for i in range(12):
        y = -HEIGHT/2 + (i+1)*HEIGHT/13
        fin = kl.box(f'fin{i}', (WIDTH, fin_depth, fin_height), (0, y, fin_height/2), painted, bevel=0.005, segs=1)
        objs.append(fin)

    # Four bolts at corners of frame
    bolt_radius = 0.01
    bolt_len = 0.05
    corners = [(-WIDTH/2, -HEIGHT/2), (-WIDTH/2, HEIGHT/2), (WIDTH/2, -HEIGHT/2), (WIDTH/2, HEIGHT/2)]
    for idx,(cx,cy) in enumerate(corners):
        bolt = kl.cyl(f'bolt{idx}', bolt_radius, bolt_len, 'X', (cx, cy, 0), painted)
        objs.append(bolt)

    # Bent fin: a bent shape using kl.prism
    bent_points = [(-WIDTH/4, 0), (0, -DEPTH), (WIDTH/4, 0)]
    bent = kl.prism('bent_fin', bent_points, fin_depth, (0, 0, fin_height/2), painted)
    objs.append(bent)

    return objs

low, high = kl.lowhigh(build)
part = kl.finalize_part(low, 'vent_grate', KIT, 'env_kit', mount=None, high=high, order=0, tags=['prop'], provides={}, stats={'tris_budget': 900}, kind='prop')
kl.export_part(part, A.out, res=A.res, samples=A.samples, cpu=A.cpu, team=A.team, agent=A.agent, preview=not A.no_preview, preview_dir=A.preview_dir, bake=not A.no_bake, order_count=1, lods=(0.5, 0.15))
print('MODEL DONE vent_grate')
