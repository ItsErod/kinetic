import sys, os
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import kinetic_lib as kl
# Budget constants
BUDGET = {
    'soldier_body_gear': (60000, 80000),
    'fp_arms_tablet': 40000,
    'fp_arms_weapon': (100000, 150000),
    'carbine': 60000,
    'sidearm': 35000,
    'knife': 20000,
    'standard_prop': (5000, 15000),
    'hero_prop': (20000, 40000),
    'textures_body': 4096,
    'textures_attachments': 2048
}

A = kl.args(); kl.reset(); KIT = 'catwalk_corner'

# Materials
mat_deck = kl.material('concrete', 'deck_mat', color=(0.6,0.6,0.6))
mat_stringer = kl.material('painted_metal', 'stringer_mat', color=(0.5,0.5,0.5))
mat_toe = kl.material('concrete', 'toe_mat', color=(0.6,0.6,0.6))
mat_leg = kl.material('painted_metal', 'leg_mat', color=(0.5,0.5,0.5))

def build():
    objs = []
    deck_center = (0.75, 0.75, 0.075)
    deck = kl.box('deck', (1.5, 1.5, 0.15), deck_center, mat_deck, bevel=0.01, segs=8)
    objs.append(deck)
    stringer_length = 1.5
    stringer_width = 0.15
    stringer_depth = 0.15
    pos_x_edge = (1.5 - stringer_width/2, 0.75, 0.075)
    stringer_x = kl.box('stringer_x', (stringer_width, stringer_length, stringer_depth), pos_x_edge, mat_stringer, bevel=0.01, segs=8)
    objs.append(stringer_x)
    pos_y_edge = (0.75, 1.5 - stringer_width/2, 0.075)
    stringer_y = kl.box('stringer_y', (stringer_length, stringer_width, stringer_depth), pos_y_edge, mat_stringer, bevel=0.01, segs=8)
    objs.append(stringer_y)
    toe_plate_width = 0.1
    toe_plate_depth = 0.05
    pos_toe_front = (1.5 - stringer_width/2, 0.05, 0.1)
    toe_front = kl.box('toe_front', (toe_plate_width, stringer_width, toe_plate_depth), pos_toe_front, mat_toe, bevel=0.01, segs=8)
    objs.append(toe_front)
    pos_toe_back = (1.5 - stringer_width/2, 1.45, 0.1)
    toe_back = kl.box('toe_back', (toe_plate_width, stringer_width, toe_plate_depth), pos_toe_back, mat_toe, bevel=0.01, segs=8)
    objs.append(toe_back)
    leg_radius = 0.1
    leg_height = 1.5
    leg_pos = (0.05, 0.05, leg_height/2)
    leg = kl.cyl('corner_leg', leg_radius, leg_height, 'Z', leg_pos, mat_leg)
    objs.append(leg)
    return objs

M = lambda m: None if kl._HI else m
low, high = kl.lowhigh(build)

part = kl.finalize_part(low, 'catwalk_corner', KIT, 'env_catwalk_corner',
    mount=None, high=high, order=0, tags=['prop'], provides={}, stats={'tris_budget': 2200}, kind='prop')
kl.export_part(part, A.out, res=A.res, samples=A.samples, cpu=A.cpu, team=A.team, agent=A.agent,
    preview=not A.no_preview, preview_dir=A.preview_dir, bake=not A.no_bake, order_count=1, lods=(0.5, 0.15))
print('MODEL DONE catwalk_corner')
