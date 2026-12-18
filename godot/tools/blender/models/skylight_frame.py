import sys, os
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import kinetic_lib as kl

A = kl.args(); kl.reset(); KIT = 'skylight_frame'

# Dimensions
OPEN_WIDTH = 6.0
OPEN_HEIGHT = 3.0
FRAME_DEPTH = 0.4

# Derived dimensions
PANE_W = OPEN_WIDTH / 3.0
PANE_H = OPEN_HEIGHT / 2.0
PANE_THICK = 0.01
FRAME_THICK = FRAME_DEPTH

# Materials
M = lambda m: None if kl._HI else m
mat_frame = M(kl.material('painted_metal', 'frame', color=(0.5,0.5,0.5), mask='0'))
mat_glass = M(kl.material('lens', 'glass_dirty', color=(0.0,0.8,0.0), mask='0'))
mat_bolt = M(kl.material('anodized_aluminum', 'bolt', color=(0.6,0.6,0.6), mask='0'))

def build():
    objs = []
    outer = kl.box('frame_outer', (OPEN_WIDTH, OPEN_HEIGHT, FRAME_THICK), (0,0,-FRAME_THICK/2), mat_frame, bevel=0.01, segs=4)
    objs.append(outer)
    inner = kl.box('frame_inner', (OPEN_WIDTH-0.1, OPEN_HEIGHT-0.1, FRAME_THICK-0.02), (0,0,-FRAME_THICK/2), mat_frame, bevel=0.01, segs=4)
    objs.append(inner)
    for i in range(3):
        x = -OPEN_WIDTH/2 + (i+0.5)*PANE_W
        for j in range(2):
            y = -OPEN_HEIGHT/2 + (j+0.5)*PANE_H
            name = f'pane_{i}_{j}'
            if i==1 and j==0:
                name = 'pane_cracked'
            pane = kl.box(name, (PANE_W, PANE_H, PANE_THICK), (x,y,-FRAME_THICK/2 - PANE_THICK/2), mat_glass, bevel=0.002, segs=4)
            objs.append(pane)
    corners = [(-OPEN_WIDTH/2+0.025, -OPEN_HEIGHT/2+0.025, -FRAME_THICK/2 - 0.025),
               (OPEN_WIDTH/2-0.025, -OPEN_HEIGHT/2+0.025, -FRAME_THICK/2 - 0.025),
               (-OPEN_WIDTH/2+0.025, OPEN_HEIGHT/2-0.025, -FRAME_THICK/2 - 0.025),
               (OPEN_WIDTH/2-0.025, OPEN_HEIGHT/2-0.025, -FRAME_THICK/2 - 0.025)]
    for idx, pos in enumerate(corners):
        bolt = kl.box(f'bolt_{idx}', (0.05,0.05,0.05), pos, mat_bolt, bevel=0.002, segs=3)
        objs.append(bolt)
    return objs

low, high = kl.lowhigh(build)

part = kl.finalize_part(low, 'skylight_frame', KIT, 'env_kit', mount=None, high=high, order=0, tags=['prop'], provides={}, stats={'tris_budget': 2000}, kind='prop')
kl.export_part(part, A.out, res=A.res, samples=A.samples, cpu=A.cpu, team=A.team, agent=A.agent, preview=not A.no_preview, preview_dir=A.preview_dir, bake=not A.no_bake, order_count=1, lods=(0.5, 0.15))
print('MODEL DONE skylight_frame')
