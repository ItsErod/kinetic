import sys, os
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import kinetic_lib as kl
import math

A = kl.args(); kl.reset(); KIT = 'sealed_foundry_hatch'

# Dimensions
HATCH_DIAMETER = 2.6
FRAME_SIZE_X = 3.2
FRAME_SIZE_Y = 0.2
FRAME_SIZE_Z = 3.2
LOCK_WHEEL_RADIUS = 0.3
LOCK_WHEEL_HEIGHT = 0.15
LUG_COUNT = 6
LUG_RADIUS = 0.02
LUG_HEIGHT = 0.05
STATUS_LIGHT_RADIUS = 0.08
STATUS_LIGHT_HEIGHT = 0.12

# Materials
hatch_mat = kl.material('painted_metal', 'hatch', color=(0.4,0.4,0.4), mask='R')
frame_mat = kl.material('painted_metal', 'frame', color=(0.35,0.35,0.35), mask='R')
lock_wheel_mat = kl.material('painted_metal', 'lock_wheel', color=(0.4,0.4,0.4), mask='R')
lug_mat = kl.material('painted_metal', 'lug', color=(0.45,0.45,0.45), mask='R')
status_light_off_mat = kl.material('lamp_emissive', 'status_light_off', color=(0.1,0.1,0.1), mask='R')
status_light_on_mat = kl.material('lamp_emissive', 'status_light_on', color=(0.6,0.5,0.0), mask='R')

def build():
	objs = []
	# Frame
	frame = kl.box('frame', (FRAME_SIZE_X, FRAME_SIZE_Y, FRAME_SIZE_Z), (0,0,0), frame_mat)
	objs.append(frame)
	# Hatch
	hatch = kl.cyl('hatch', HATCH_DIAMETER/2, FRAME_SIZE_Y, 'Z', (0,0,0), hatch_mat, r2=None, verts=24)
	objs.append(hatch)
	# Lock wheel
	lock_wheel = kl.cyl('lock_wheel', LOCK_WHEEL_RADIUS, LOCK_WHEEL_HEIGHT, 'Y', (0,0,0), lock_wheel_mat)
	objs.append(lock_wheel)
	# Lugs
	angle_step = 2*math.pi / LUG_COUNT
	for i in range(LUG_COUNT):
		angle = i*angle_step
		x = LOCK_WHEEL_RADIUS * math.cos(angle)
		z = LOCK_WHEEL_RADIUS * math.sin(angle)
		lug = kl.cyl(f'lug{i}', LUG_RADIUS, LUG_HEIGHT, 'Z', (x,0,z), lug_mat)
		objs.append(lug)
	# Status light
	status_light = kl.cyl('status_light', STATUS_LIGHT_RADIUS, STATUS_LIGHT_HEIGHT, 'Z', (0,0,0), status_light_off_mat)
	objs.append(status_light)
	return objs

low, high = kl.lowhigh(build)
part = kl.finalize_part(low, 'sealed_foundry_hatch', KIT, 'env_kit', mount=None, high=high, order=0, tags=['prop'], provides={}, stats={'tris_budget': 5000}, kind='prop')
kl.export_part(part, A.out, res=A.res, samples=A.samples, cpu=A.cpu, team=A.team, agent=A.agent, preview=not A.no_preview, preview_dir=A.preview_dir, bake=not A.no_bake, order_count=1, lods=(0.5,0.15))
print('MODEL DONE sealed_foundry_hatch')
import sys, os
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import kinetic_lib as kl
import math

A = kl.args(); kl.reset(); KIT = 'sealed_foundry_hatch'

# Dimensions
HATCH_DIAMETER = 2.6
FRAME_SIZE_X = 3.2
FRAME_SIZE_Y = 0.2
FRAME_SIZE_Z = 3.2
LOCK_WHEEL_RADIUS = 0.3
LOCK_WHEEL_HEIGHT = 0.15
LUG_COUNT = 6
LUG_RADIUS = 0.02
LUG_HEIGHT = 0.05
STATUS_LIGHT_RADIUS = 0.08
STATUS_LIGHT_HEIGHT = 0.12

# Materials
hatch_mat = kl.material('painted_metal', 'hatch', color=(0.4,0.4,0.4), mask='R')
frame_mat = kl.material('painted_metal', 'frame', color=(0.35,0.35,0.35), mask='R')
lock_wheel_mat = kl.material('painted_metal', 'lock_wheel', color=(0.4,0.4,0.4), mask='R')
lug_mat = kl.material('painted_metal', 'lug', color=(0.45,0.45,0.45), mask='R')
status_light_off_mat = kl.material('lamp_emissive', 'status_light_off', color=(0.1,0.1,0.1), mask='R')
status_light_on_mat = kl.material('lamp_emissive', 'status_light_on', color=(0.6,0.5,0.0), mask='R')

def build():
	objs = []
	# Frame
	frame = kl.box('frame', (FRAME_SIZE_X, FRAME_SIZE_Y, FRAME_SIZE_Z), (0,0,0), frame_mat)
	objs.append(frame)
	# Hatch
	hatch = kl.cyl('hatch', HATCH_DIAMETER/2, FRAME_SIZE_Y, 'Z', (0,0,0), hatch_mat, r2=None, verts=24)
	objs.append(hatch)
	# Lock wheel
	lock_wheel = kl.cyl('lock_wheel', LOCK_WHEEL_RADIUS, LOCK_WHEEL_HEIGHT, 'Y', (0,0,0), lock_wheel_mat)
	objs.append(lock_wheel)
	# Lugs
	angle_step = 2*math.pi / LUG_COUNT
	for i in range(LUG_COUNT):
		angle = i*angle_step
		x = LOCK_WHEEL_RADIUS * math.cos(angle)
		z = LOCK_WHEEL_RADIUS * math.sin(angle)
		lug = kl.cyl(f'lug{i}', LUG_RADIUS, LUG_HEIGHT, 'Z', (x,0,z), lug_mat)
		objs.append(lug)
	# Status light
	status_light = kl.cyl('status_light', STATUS_LIGHT_RADIUS, STATUS_LIGHT_HEIGHT, 'Z', (0,0,0), status_light_off_mat)
	objs.append(status_light)
	return objs

low, high = kl.lowhigh(build)
part = kl.finalize_part(low, 'sealed_foundry_hatch', KIT, 'env_kit', mount=None, high=high, order=0, tags=['prop'], provides={}, stats={'tris_budget': 5000}, kind='prop')
kl.export_part(part, A.out, res=A.res, samples=A.samples, cpu=A.cpu, team=A.team, agent=A.agent, preview=not A.no_preview, preview_dir=A.preview_dir, bake=not A.no_bake, order_count=1, lods=(0.5,0.15))
print('MODEL DONE sealed_foundry_hatch')
