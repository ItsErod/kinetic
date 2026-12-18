import sys, os
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import kinetic_lib as kl

A = kl.args()
kl.reset()
KIT = 'ceiling_pipe_bundle'

# Materials
steel = kl.material('parkerized_steel', 'steel')
paint = kl.material('painted_metal', 'paint', color=(0.15, 0.15, 0.15))
rust = kl.material('painted_metal', 'rust', color=(0.5, 0.2, 0.1))

def M(m):
    return None if kl._HI else m

# Constants
LENGTH = 4.0
PIPE_RADII = [0.15, 0.125, 0.1]
PIPE_POS_X = [-0.3, 0.0, 0.3]
COUPLE_POS = [1.0, 2.0, 3.0]
BRACKET_SIZE = (0.05, 0.05, 0.1)
FLANGE_SIZE = (0.1, 0.1, 0.02)
TRAY_SIZE = (0.3, LENGTH, 0.02)

def build():
    objs = []
    # Pipes
    for i, r in enumerate(PIPE_RADII):
        pos = (PIPE_POS_X[i], 0, 0)
        objs.append(kl.cyl(f'pipe{i}', r, LENGTH, 'Y', pos, M(steel)))
    # Couplings
    for i in range(3):
        for j, y in enumerate(COUPLE_POS):
            pos = (PIPE_POS_X[i], y, 0)
            objs.append(kl.box(f'flange_{i}_{j}', FLANGE_SIZE, pos, M(steel)))
    # Cable tray
    tray_pos = (0, 0, 0.3)
    objs.append(kl.box('cable_tray', TRAY_SIZE, tray_pos, M(paint)))
    # Brackets
    for i in range(3):
        for j, y in enumerate(COUPLE_POS):
            pos = (PIPE_POS_X[i], y, 0)
            objs.append(kl.box(f'bracket_{i}_{j}', BRACKET_SIZE, pos, M(paint)))
    # Dented section
    dent_pos = (PIPE_POS_X[1], 1.5, 0)
    objs.append(kl.cyl('dent', 0.05, 0.2, 'Y', dent_pos, M(rust)))
    # Rust streak band
    rust_pos = (PIPE_POS_X[2], 0, 0.05)
    objs.append(kl.box('rust_band', (0.01, LENGTH, 0.05), rust_pos, M(rust)))
    return objs

low, high = kl.lowhigh(build)
part = kl.finalize_part(low, 'ceiling_pipe_bundle', KIT, 'env_kit', mount=None, high=high, order=0, tags=['prop'], provides={}, stats={'tris_budget': 2200}, kind='prop')
kl.export_part(part, A.out, res=A.res, samples=A.samples, cpu=A.cpu, team=A.team, agent=A.agent, preview=not A.no_preview, preview_dir=A.preview_dir, bake=not A.no_bake, order_count=1, lods=(0.5, 0.15))
print('MODEL DONE ceiling_pipe_bundle')
import sys, os
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import kinetic_lib as kl

A = kl.args()
kl.reset()
KIT = 'ceiling_pipe_bundle'

# Materials
steel = kl.material('parkerized_steel', 'steel')
paint = kl.material('painted_metal', 'paint', color=(0.15, 0.15, 0.15))
rust = kl.material('painted_metal', 'rust', color=(0.5, 0.2, 0.1))

def M(m):
    return None if kl._HI else m

# Constants
LENGTH = 4.0
PIPE_RADII = [0.15, 0.125, 0.1]
PIPE_POS_X = [-0.3, 0.0, 0.3]
COUPLE_POS = [1.0, 2.0, 3.0]
BRACKET_SIZE = (0.05, 0.05, 0.1)
FLANGE_SIZE = (0.1, 0.1, 0.02)
TRAY_SIZE = (0.3, LENGTH, 0.02)

def build():
    objs = []
    # Pipes
    for i, r in enumerate(PIPE_RADII):
        pos = (PIPE_POS_X[i], 0, 0)
        objs.append(kl.cyl(f'pipe{i}', r, LENGTH, 'Y', pos, M(steel)))
    # Couplings
    for i in range(3):
        for j, y in enumerate(COUPLE_POS):
            pos = (PIPE_POS_X[i], y, 0)
            objs.append(kl.box(f'flange_{i}_{j}', FLANGE_SIZE, pos, M(steel)))
    # Cable tray
    tray_pos = (0, 0, 0.3)
    objs.append(kl.box('cable_tray', TRAY_SIZE, tray_pos, M(paint)))
    # Brackets
    for i in range(3):
        for j, y in enumerate(COUPLE_POS):
            pos = (PIPE_POS_X[i], y, 0)
            objs.append(kl.box(f'bracket_{i}_{j}', BRACKET_SIZE, pos, M(paint)))
    # Dented section
    dent_pos = (PIPE_POS_X[1], 1.5, 0)
    objs.append(kl.cyl('dent', 0.05, 0.2, 'Y', dent_pos, M(rust)))
    # Rust streak band
    rust_pos = (PIPE_POS_X[2], 0, 0.05)
    objs.append(kl.box('rust_band', (0.01, LENGTH, 0.05), rust_pos, M(rust)))
    return objs

low, high = kl.lowhigh(build)
part = kl.finalize_part(low, 'ceiling_pipe_bundle', KIT, 'env_kit', mount=None, high=high, order=0, tags=['prop'], provides={}, stats={'tris_budget': 2200}, kind='prop')
kl.export_part(part, A.out, res=A.res, samples=A.samples, cpu=A.cpu, team=A.team, agent=A.agent, preview=not A.no_preview, preview_dir=A.preview_dir, bake=not A.no_bake, order_count=1, lods=(0.5, 0.15))
print('MODEL DONE ceiling_pipe_bundle')
