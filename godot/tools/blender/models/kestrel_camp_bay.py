import sys, os
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import kinetic_lib as kl

A = kl.args(); kl.reset(); KIT = 'kestrel_camp_bay'

# Budget constant
BUDGET = 7000

# Dimensions (real world scale, 1 unit = 1 m)
FLOOR_SIZE = 6.0
ROOF_HEIGHT = 4.5

# Materials
M = lambda m: None if kl._HI else m
floor_mat = kl.material('concrete', 'floor_mat', color=(0.5,0.5,0.5))
floor_patch_mat = kl.material('decal_stripes', 'floor_patch_mat', color=(0.4,0.3,0.2))
roof_mat = kl.material('parkerized_steel', 'roof_mat', color=(0.3,0.3,0.3))
lift_mat = kl.material('painted_metal', 'lift_mat', color=(0.5,0.5,0.5))
post_mat = kl.material('anodized_aluminum', 'post_mat', color=(0.4,0.4,0.4))
stripe_mat = kl.material('team_strip', 'stripe_mat', color=(1,0,0), mask=A.team)
tire_rack_mat = kl.material('painted_metal', 'tire_rack_mat', color=(0.5,0.5,0.5))
tire_mat = kl.material('painted_metal', 'tire_mat', color=(0.4,0.4,0.4))

def build():
	objects = []

	# Floor base
	objects.append(kl.box('floor_base', (FLOOR_SIZE, 0.1, FLOOR_SIZE), (0,0,0), M(floor_mat), bevel=0.05, segs=6))

	# Oil stained floor patch decal
	objects.append(kl.box('floor_patch', (FLOOR_SIZE, 0.01, FLOOR_SIZE), (0,0.055,0), M(floor_patch_mat), bevel=0, segs=6))

	# Roof frame
	objects.append(kl.box('roof_frame', (FLOOR_SIZE, ROOF_HEIGHT, FLOOR_SIZE), (0, ROOF_HEIGHT/2, 0), M(roof_mat), bevel=0.1, segs=6))

	# Vehicle lift
	objects.append(kl.box('vehicle_lift', (2, 1, 2), (-1.5, 0.5, 1.5), M(lift_mat), bevel=0.05, segs=6))

	# Lift posts and tape stripes
	post_positions = [(-1.4,0.75,1.4),(1.4,0.75,1.4),(-1.4,0.75,-1.4),(1.4,0.75,-1.4)]
	for i,pos in enumerate(post_positions):
		objects.append(kl.box(f'post{i+1}', (0.2,1.5,0.2), pos, M(post_mat), bevel=0.02, segs=6))
		objects.append(kl.box(f'post_stripe{i+1}', (0.05,1.5,0.2), pos, M(stripe_mat), bevel=0.01, segs=6))

	# Tire rack
	objects.append(kl.box('tire_rack', (1,0.3,3), (0,0.15,-2), M(tire_rack_mat), bevel=0.02, segs=6))

	# Tires on the rack
	tire_positions = [(-0.3,0.2,-2),(0.3,0.2,-2),(-0.3,0.2,-1.5),(0.3,0.2,-1.5)]
	for i,pos in enumerate(tire_positions):
		objects.append(kl.cyl(f'tire{i+1}', 0.3, 0.1, 'Z', pos, M(tire_mat), verts=24))

	return objects

low, high = kl.lowhigh(build)
part = kl.finalize_part(low, 'kestrel_camp_bay', KIT, 'env_kit', mount=None, high=high, order=0, tags=['prop'], provides={}, stats={'tris_budget': BUDGET}, kind='prop')
kl.export_part(part, A.out, res=A.res, samples=A.samples, cpu=A.cpu, team=A.team, agent=A.agent, preview=not A.no_preview, preview_dir=A.preview_dir, bake=not A.no_bake, order_count=1, lods=(0.5, 0.15))
print('MODEL DONE kestrel_camp_bay')
