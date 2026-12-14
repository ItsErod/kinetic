"""MODEL JOB sm042: arena block kit low concrete barrier (cover piece, prop).

Plain Python plus the KINETIC Blender helper library. Run through the background wrapper:
  & C:/Users/ethan/kinetic-refs/pipeline/blender/run-blender.ps1 -Script <this file> -Out <dir> -Res 1024
Units are meters, Blender Z up with +Y forward. Jersey style barrier: LENGTH runs along X, WIDTH along Y,
origin at the bottom centre so z runs from 0 to HEIGHT.

Style: grounded near future military facility, worn precast concrete, small bevels on every edge, wide base
tapering to a narrow chamfered top, two forklift slots through the base, painted hazard stripe band near the top.
Team neutral. LOD0 stays well inside 1200 triangles: the cross section is one extruded profile per band.
"""
import sys, os, math
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import kinetic_lib as kl

A = kl.args()
kl.reset()
KIT = 'concrete_barrier_low'

# Envelope (meters), origin at the bottom centre
LENGTH = 2.0                # along X
WIDTH = 0.6                 # along Y, base footprint
HEIGHT = 1.0                # up Z

# Base feet and forklift slots (slots run through the base along Y)
FOOT_H = 0.09               # slot height, also the height of the feet
SLOT_W = 0.30               # slot width along X
SLOT_X = (-0.50, 0.50)      # slot centres along X
LINER_T = 0.008             # steel liner plate on the slot ceiling

# Jersey cross section, right half (y, z) from the foot top to the chamfered top edge
HALF = [(0.300, FOOT_H), (0.300, 0.140), (0.200, 0.360), (0.100, 0.970), (0.070, HEIGHT)]

# Hazard stripe band painted on the upper faces
BAND_Z0 = 0.780
BAND_Z1 = 0.930

# Hardware: lifting anchors on top, connector plates on the ends
ANCHOR_X = (-0.55, 0.55)
ANCHOR_R = 0.028
ANCHOR_T = 0.006
CONN_SIZE = (0.016, 0.130, 0.160)
CONN_Z = 0.520
PIN_R = 0.016

EDGE_BEVEL = 0.004          # small bevel on the concrete edges

# Materials: worn concrete body, hazard stripe decal band, steel hardware
concrete = kl.material('concrete', 'cbl_concrete', color=(0.30, 0.295, 0.285), mask='0')
stripes = kl.material('decal_stripes', 'cbl_stripes')
steel = kl.material('parkerized_steel', 'cbl_steel', mask='0')


def M(m):
    return None if kl._HI else m


def half_w(z):
    """Half width of the Jersey profile at height z (linear between profile points)."""
    for (y0, z0), (y1, z1) in zip(HALF[:-1], HALF[1:]):
        if z0 <= z <= z1:
            t = 0.0 if z1 == z0 else (z - z0) / (z1 - z0)
            return y0 + (y1 - y0) * t
    return HALF[-1][0]


def section(z0, z1):
    """Closed (y, z) profile of the barrier between heights z0 and z1."""
    right = [(half_w(z0), z0)]
    right += [(y, z) for y, z in HALF if z0 < z < z1]
    right.append((half_w(z1), z1))
    left = [(-y, z) for y, z in reversed(right)]
    return right + left


def run(name, z0, z1, mat):
    """Extrude a section along the barrier length. kl.prism extrudes along +Y, so turn it onto the X axis.
    The rotation is applied when the part is joined."""
    ob = kl.prism(name, section(z0, z1), LENGTH, (LENGTH / 2.0, 0.0, 0.0), mat, bevel=EDGE_BEVEL, segs=1)
    ob.rotation_euler = (0.0, 0.0, math.pi / 2.0)
    return ob


def build():
    o = []

    # Main body in three stacked bands: concrete lower body, painted stripe band, concrete chamfered cap
    o.append(run('body', FOOT_H, BAND_Z0, M(concrete)))
    o.append(run('stripe_band', BAND_Z0, BAND_Z1, M(stripes)))
    o.append(run('cap', BAND_Z1, HEIGHT, M(concrete)))

    # Feet between and outside the forklift slots
    edges = [-LENGTH / 2.0]
    for x in SLOT_X:
        edges += [x - SLOT_W / 2.0, x + SLOT_W / 2.0]
    edges.append(LENGTH / 2.0)
    for i in range(0, len(edges), 2):
        x0, x1 = edges[i], edges[i + 1]
        o.append(kl.box('foot_%d' % (i // 2), (x1 - x0, WIDTH, FOOT_H), ((x0 + x1) / 2.0, 0.0, FOOT_H / 2.0),
                        M(concrete), bevel=EDGE_BEVEL, segs=1))

    # Steel liner plates on the slot ceilings
    for i, x in enumerate(SLOT_X):
        o.append(kl.box('slot_liner_%d' % i, (SLOT_W, WIDTH - 0.01, LINER_T),
                        (x, 0.0, FOOT_H - LINER_T / 2.0), M(steel), bevel=0.001, segs=1))

    # Recessed lifting anchors on the top face
    for i, x in enumerate(ANCHOR_X):
        o.append(kl.cyl('anchor_%d' % i, ANCHOR_R, ANCHOR_T, 'Z', (x, 0.0, HEIGHT + ANCHOR_T / 2.0 - 0.002),
                        M(steel), verts=10, bevel=0.0008, segs=1))

    # End connector plates with a vertical pin tube, half set into each end face
    for i, s in enumerate((-1.0, 1.0)):
        x = s * LENGTH / 2.0
        o.append(kl.box('conn_plate_%d' % i, CONN_SIZE, (x, 0.0, CONN_Z), M(steel), bevel=0.0015, segs=1))
        o.append(kl.cyl('conn_pin_%d' % i, PIN_R, CONN_SIZE[2] * 0.8, 'Z',
                        (x + s * (CONN_SIZE[0] / 2.0 + PIN_R * 0.6), 0.0, CONN_Z), M(steel),
                        verts=10, bevel=0.001, segs=1))

    return o


low, high = kl.lowhigh(build)

part = kl.finalize_part(low, 'concrete_barrier_low', KIT, 'env_barrier', mount=None, high=high, order=0,
                        tags=['prop'], provides={},
                        stats={'tris_budget': 1200, 'length_m': LENGTH, 'width_m': WIDTH, 'height_m': HEIGHT},
                        kind='prop')

kl.export_part(part, A.out, res=A.res, samples=A.samples, cpu=A.cpu, team=A.team, agent=A.agent,
               preview=not A.no_preview, preview_dir=A.preview_dir, bake=not A.no_bake, order_count=1,
               lods=(0.5, 0.15))
print('MODEL DONE concrete_barrier_low')
