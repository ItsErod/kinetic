import sys, os
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import kinetic_lib as kl

# Dimensions (in meters)
WIDTH = 3.0
DEPTH = 2.0
HEIGHT = 1.8
LIP_HEIGHT = 0.15
LIP_BEVEL = 0.02  # small bevel

def build():
	# Materials
	M = lambda m: None if kl._HI else m
	steel_mat = M(kl.material('painted_metal', 'steel', color=(0.5,0.5,0.5), mask='0'))
	lip_mat = M(kl.material('painted_metal', 'lip', color=(0.4,0.4,0.4), mask='0'))

	objects = []

	# Main block
	block = kl.box('block', (WIDTH, DEPTH, HEIGHT), (0, 0, HEIGHT/2), steel_mat)
	objects.append(block)

	# Lip on top
	lip = kl.box('lip', (WIDTH, DEPTH, LIP_HEIGHT), (0, 0, HEIGHT + LIP_HEIGHT/2), lip_mat, bevel=LIP_BEVEL)
	objects.append(lip)

	return objects

A = kl.args(); kl.reset(); KIT = 'mantle_ledge_block'
low, high = kl.lowhigh(build)
part = kl.finalize_part(low, 'mantle_ledge_block', KIT, 'env_kit', mount=None, high=high, order=0, tags=['prop'], provides={}, stats={'tris_budget': 1500}, kind='prop')
kl.export_part(part, A.out, res=A.res, samples=A.samples, cpu=A.cpu, team=A.team, agent=A.agent, preview=not A.no_preview, preview_dir=A.preview_dir, bake=not A.no_bake, order_count=1, lods=(0.5, 0.15))
print('MODEL DONE mantle_ledge_block')
