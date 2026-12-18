import sys, os
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import kinetic_lib as kl
A = kl.args(); kl.reset(); KIT = 'ceiling_light_strip'

# Constants
LENGTH = 1.5
WIDTH = 0.25
HEIGHT = 0.12

# Materials
mat_steel = kl.material('parkerized_steel', 'steel_housing', color=(0.2,0.2,0.2))
mat_diffuser = kl.material('lens', 'diffuser_lens', color=(1.0,1.0,1.0), mask='G')
mat_clip = kl.material('anodized_aluminum', 'clip', color=(0.15,0.15,0.15))
mat_light = kl.material('team_strip', 'socket_light', color=(1.0,1.0,1.0), mask='G')

def build():
    objs = []

    # housing box
    box = kl.box('housing', (LENGTH, WIDTH, HEIGHT), (0,0,0), mat_steel, bevel=0.01, segs=3)
    objs.append(box)

    # diffuser lens as long thin box with bevel
    lens = kl.box('lens', (LENGTH-0.02, WIDTH-0.02, HEIGHT/4), (0,0,HEIGHT/2), mat_diffuser, bevel=0.005, segs=3)
    objs.append(lens)

    # end caps
    cap_front = kl.box('cap_front', (0.02, WIDTH, HEIGHT), (-LENGTH/2,0,0), mat_clip, bevel=0.01, segs=3)
    objs.append(cap_front)
    cap_back = kl.box('cap_back', (0.02, WIDTH, HEIGHT), (LENGTH/2,0,0), mat_clip, bevel=0.01, segs=3)
    objs.append(cap_back)

    # mounting clips: two small boxes at ends
    clip_front = kl.box('clip_front', (0.02, 0.02, HEIGHT/2), (-LENGTH/2+0.01,0,HEIGHT/4), mat_clip, bevel=0.005, segs=3)
    objs.append(clip_front)
    clip_back = kl.box('clip_back', (0.02, 0.02, HEIGHT/2), (LENGTH/2-0.01,0,HEIGHT/4), mat_clip, bevel=0.005, segs=3)
    objs.append(clip_back)

    # socket light at centre
    socket = kl.cyl('socket_light', 0.02, HEIGHT/4, 'Z', (0,0,HEIGHT/2), mat_light, verts=12)
    objs.append(socket)

    return objs

low, high = kl.lowhigh(build)
part = kl.finalize_part(low, 'ceiling_light_strip', KIT, 'env_kit', mount=None, high=high, order=0, tags=['prop'], provides={}, stats={'tris_budget': 700}, kind='prop')
kl.export_part(part, A.out, res=A.res, samples=A.samples, cpu=A.cpu, team=A.team, agent=A.agent, preview=not A.no_preview, preview_dir=A.preview_dir, bake=not A.no_bake, order_count=1, lods=(0.5, 0.15))
print('MODEL DONE ceiling_light_strip')
