import sys, os
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import kinetic_lib as kl

# Dimensions in meters
WIDTH = 1.6
HEIGHT = 0.9
BEZEL_THICK = 0.05
VENT_SIZE = 0.02
CABLE_THICK = 0.02
STRIPE_THICK = 0.01

BUDGET = 1800

A = kl.args(); kl.reset(); KIT = 'facility_screen_wall'

# Materials
mat_screen = kl.material('painted_metal', 'facility_screen', color=(0.1,0.1,0.1), mask='0')
mat_bezel = kl.material('painted_metal', 'bezel', color=(0.15,0.15,0.15), mask='0')
mat_vent = kl.material('painted_metal', 'vent', color=(0.2,0.2,0.2), mask='0')
mat_cable = kl.material('painted_metal', 'cable', color=(0.05,0.05,0.05), mask='0')
mat_stripe = kl.material('team_strip', 'team_strip', mask='R')

def build():
    objs = []

    # Screen quad
    screen = kl.box('screen', (WIDTH, HEIGHT, 0.01), (0,0,0), mat_screen)
    objs.append(screen)

    # Bezel
    bezel = kl.box('bezel', (WIDTH+2*BEZEL_THICK, HEIGHT+2*BEZEL_THICK, 0.05), (0,0,0), mat_bezel)
    objs.append(bezel)

    # Vent
    vent = kl.box('vent', (VENT_SIZE, VENT_SIZE, 0.02), (0,0,0.01), mat_vent)
    objs.append(vent)

    # Cable
    cable = kl.cyl('cable', CABLE_THICK, 0.1, 'Z', (0,0,-0.05), mat_cable)
    objs.append(cable)

    # Strip stripe
    stripe = kl.box('stripe', (STRIPE_THICK, 0.1, 0.05), (0,0,0.01), mat_stripe)
    objs.append(stripe)

    return objs

M = lambda m: None if kl._HI else m
low, high = kl.lowhigh(build)
part = kl.finalize_part(low, 'facility_screen_wall', KIT, 'env_kit', mount=None, high=high, order=0, tags=['prop'], provides={}, stats={'tris_budget': BUDGET}, kind='prop')
kl.export_part(part, A.out, res=A.res, samples=A.samples, cpu=A.cpu, team=A.team, agent=A.agent, preview=not A.no_preview, preview_dir=A.preview_dir, bake=not A.no_bake, order_count=1, lods=(0.5, 0.15))
print('MODEL DONE facility_screen_wall')
