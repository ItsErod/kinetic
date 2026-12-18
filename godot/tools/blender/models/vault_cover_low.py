import sys, os
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import kinetic_lib as kl

A = kl.args()
kl.reset()
KIT = 'vault_cover_low'

# Materials
variant = getattr(A, 'variant', 'concrete')
if variant == 'crates':
	base_mat = kl.material('concrete', 'base_crates', color=(0.55,0.55,0.55), mask='0')
else:
	base_mat = kl.material('concrete', 'base_concrete', color=(0.5,0.5,0.5), mask='0')
plate_mat = kl.material('painted_metal', 'plate', color=(0.3,0.3,0.3), mask='0')

def M(m):
	return None if kl._HI else m

# Constants
LENGTH = 2.4
DEPTH = 0.8
HEIGHT = 1.0
PLATE_HEIGHT = 0.1
BEVEL = 0.04

def build():
	o = []
	# Base concrete block
	o.append(kl.box('base', (LENGTH, DEPTH, HEIGHT), (0,0,0), M(base_mat)))
	# Steel plate on top
	plate_z = HEIGHT/2 - PLATE_HEIGHT/2
	o.append(kl.box('plate', (LENGTH, DEPTH, PLATE_HEIGHT), (0,0,plate_z), M(plate_mat), bevel=BEVEL, segs=1))
	return o

low, high = kl.lowhigh(build)
part = kl.finalize_part(low, 'vault_cover_low', KIT, 'env_kit', mount=None, high=high, order=0,
                        tags=['prop'], provides={}, stats={'tris_budget':1200}, kind='prop')

kl.export_part(part, A.out, res=A.res, samples=A.samples, cpu=A.cpu,
                team=A.team, agent=A.agent, preview=not A.no_preview,
                preview_dir=A.preview_dir, bake=not A.no_bake,
                order_count=1, lods=(0.5,0.15))

print('MODEL DONE vault_cover_low')
