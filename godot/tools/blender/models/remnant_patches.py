import sys, os
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import kinetic_lib as kl

A = kl.args()
kl.reset()
KIT = 'remnant_patches'

# Tri budget for this asset
BUDGET = 1800

# Materials
patch_star_mat = kl.material('fabric', 'PatchStar', color=(1.0, 1.0, 1.0), mask='0')
patch_rank_mat = kl.material('fabric', 'PatchRank', color=(1.0, 1.0, 1.0), mask='0')
patch_unit_mat = kl.material('fabric', 'PatchUnit', color=(1.0, 1.0, 1.0), mask='0')

# Helper for high impact
M = lambda m: None if kl._HI else m

def build():
	objs = []
	# Patch Star: 4cm wide, 6cm tall, 2mm thick
	objs.append(kl.box('PatchStar', (0.04, 0.06, 0.002), (0, 0, 0), M(patch_star_mat)))
	# Patch Rank: same size, offset in Z
	objs.append(kl.box('PatchRank', (0.04, 0.06, 0.002), (0, 0, 0.003), M(patch_rank_mat)))
	# Patch Unit: same size, further offset
	objs.append(kl.box('PatchUnit', (0.04, 0.06, 0.002), (0, 0, 0.006), M(patch_unit_mat)))
	return objs

low, high = kl.lowhigh(build)

part = kl.finalize_part(low, 'remnant_patches', KIT, 'env_kit', mount=None, high=high, order=0, tags=['prop'], provides={}, stats={'tris_budget': BUDGET}, kind='prop')

kl.export_part(part, A.out, res=A.res, samples=A.samples, cpu=A.cpu, team=A.team, agent=A.agent,
	preview=not A.no_preview, preview_dir=A.preview_dir, bake=not A.no_bake,
	order_count=1, lods=(0.5, 0.15))

print('MODEL DONE remnant_patches')
import sys, os
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import kinetic_lib as kl

A = kl.args()
kl.reset()
KIT = 'remnant_patches'

# Tri budget for this asset
BUDGET = 1800

# Materials
patch_star_mat = kl.material('fabric', 'PatchStar', color=(1.0, 1.0, 1.0), mask='0')
patch_rank_mat = kl.material('fabric', 'PatchRank', color=(1.0, 1.0, 1.0), mask='0')
patch_unit_mat = kl.material('fabric', 'PatchUnit', color=(1.0, 1.0, 1.0), mask='0')

# Helper for high impact
M = lambda m: None if kl._HI else m

def build():
	objs = []
	# Patch Star: 4cm wide, 6cm tall, 2mm thick
	objs.append(kl.box('PatchStar', (0.04, 0.06, 0.002), (0, 0, 0), M(patch_star_mat)))
	# Patch Rank: same size, offset in Z
	objs.append(kl.box('PatchRank', (0.04, 0.06, 0.002), (0, 0, 0.003), M(patch_rank_mat)))
	# Patch Unit: same size, further offset
	objs.append(kl.box('PatchUnit', (0.04, 0.06, 0.002), (0, 0, 0.006), M(patch_unit_mat)))
	return objs

low, high = kl.lowhigh(build)

part = kl.finalize_part(low, 'remnant_patches', KIT, 'env_kit', mount=None, high=high, order=0, tags=['prop'], provides={}, stats={'tris_budget': BUDGET}, kind='prop')

kl.export_part(part, A.out, res=A.res, samples=A.samples, cpu=A.cpu, team=A.team, agent=A.agent,
	preview=not A.no_preview, preview_dir=A.preview_dir, bake=not A.no_bake,
	order_count=1, lods=(0.5, 0.15))

print('MODEL DONE remnant_patches')
