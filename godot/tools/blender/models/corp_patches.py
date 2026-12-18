import sys, os
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import kinetic_lib as kl

A = kl.args()
kl.reset()
KIT = 'corp_patches'

# Constants
PATCH_SIZE = (0.08, 0.08, 0.01)
PATCH_HEIGHT = 0.01

# Materials
mat_kestrel = kl.material('rubber', 'KestrelMat', color=(1, 0, 0), mask='R')
mat_bastion = kl.material('rubber', 'BastionMat', color=(0, 0, 1), mask='R')

M = lambda m: None if kl._HI else m

def build():
	patch_kestrel = kl.box('PatchKestrel', PATCH_SIZE, (0, 0, 0), M(mat_kestrel))
	patch_bastion = kl.box('PatchBastion', PATCH_SIZE, (0, 0, 0), M(mat_bastion))
	return [patch_kestrel, patch_bastion]

low, high = kl.lowhigh(build)
part = kl.finalize_part(low, 'corp_patches', KIT, 'env_kit', mount=None, high=high, order=0, tags=['prop'], provides={}, stats={'tris_budget': 500}, kind='prop')
kl.export_part(part, A.out, res=A.res, samples=A.samples, cpu=A.cpu, team=A.team, agent=A.agent, preview=not A.no_preview, preview_dir=A.preview_dir, bake=not A.no_bake, order_count=1, lods=(0.5, 0.15))
print('MODEL DONE corp_patches')
import sys, os
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import kinetic_lib as kl

A = kl.args()
kl.reset()
KIT = 'corp_patches'

# Constants
PATCH_SIZE = (0.08, 0.08, 0.01)
PATCH_HEIGHT = 0.01

# Materials
mat_kestrel = kl.material('rubber', 'KestrelMat', color=(1, 0, 0), mask='R')
mat_bastion = kl.material('rubber', 'BastionMat', color=(0, 0, 1), mask='R')

M = lambda m: None if kl._HI else m

def build():
	patch_kestrel = kl.box('PatchKestrel', PATCH_SIZE, (0, 0, 0), M(mat_kestrel))
	patch_bastion = kl.box('PatchBastion', PATCH_SIZE, (0, 0, 0), M(mat_bastion))
	return [patch_kestrel, patch_bastion]

low, high = kl.lowhigh(build)
part = kl.finalize_part(low, 'corp_patches', KIT, 'env_kit', mount=None, high=high, order=0, tags=['prop'], provides={}, stats={'tris_budget': 500}, kind='prop')
kl.export_part(part, A.out, res=A.res, samples=A.samples, cpu=A.cpu, team=A.team, agent=A.agent, preview=not A.no_preview, preview_dir=A.preview_dir, bake=not A.no_bake, order_count=1, lods=(0.5, 0.15))
print('MODEL DONE corp_patches')
import sys, os
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import kinetic_lib as kl

A = kl.args()
kl.reset()
KIT = 'corp_patches'

# Constants
PATCH_SIZE = (0.08, 0.08, 0.01)
PATCH_HEIGHT = 0.01

# Materials
mat_kestrel = kl.material('rubber', 'KestrelMat', color=(1, 0, 0), mask='R')
mat_bastion = kl.material('rubber', 'BastionMat', color=(0, 0, 1), mask='R')

M = lambda m: None if kl._HI else m

def build():
	patch_kestrel = kl.box('PatchKestrel', PATCH_SIZE, (0, 0, 0), M(mat_kestrel))
	patch_bastion = kl.box('PatchBastion', PATCH_SIZE, (0, 0, 0), M(mat_bastion))
	return [patch_kestrel, patch_bastion]

low, high = kl.lowhigh(build)
part = kl.finalize_part(low, 'corp_patches', KIT, 'env_kit', mount=None, high=high, order=0, tags=['prop'], provides={}, stats={'tris_budget': 500}, kind='prop')
kl.export_part(part, A.out, res=A.res, samples=A.samples, cpu=A.cpu, team=A.team, agent=A.agent, preview=not A.no_preview, preview_dir=A.preview_dir, bake=not A.no_bake, order_count=1, lods=(0.5, 0.15))
print('MODEL DONE corp_patches')
