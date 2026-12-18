"""MODEL JOB sm040: arena block kit concrete wall panel (prop).

Plain Python plus the KINETIC Blender helper library. Run through the background wrapper:
  & C:/Users/ethan/kinetic-refs/pipeline/blender/run-blender.ps1 -Script <this file> -Out <dir> -Res 1024
Units are meters, Blender Z up with +Y forward. Precast concrete panel for the arena block kit. Origin is the
bottom centre, so z runs from 0 to HEIGHT and y from 0 to THICK (the front face is the +Y side). The left and
right faces sit flat at x = -WIDTH/2 and x = +WIDTH/2, exactly WIDTH apart, so panels tile edge to edge in a wall run.

Style: grounded near future military facility, worn concrete with small chamfers on every edge, two recessed
horizontal joints, eight shallow tie holes in a regular grid, darker base band. Team neutral, no team strip.
LOD0 stays inside 1500 triangles: chamfer carried by the front face profile, single segment bevels only on
the painted detail strips and tie bosses, nine sided cylinder caps. About 24 objects.
"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import kinetic_lib as kl

A = kl.args()
kl.reset()
KIT = 'concrete_wall_panel'

# Tiling envelope (meters), origin at the bottom centre
WIDTH = 4.0                 # along +X, side faces flat and exactly WIDTH apart
THICK = 0.400               # along +Y, front face plane at y = THICK
HEIGHT = 3.000              # up +Z from z = 0

# Chamfer carried by the front face profile only, so the two tiling side faces stay flat
EDGE_W = 0.050              # chamfer width on the top and bottom edges
EDGE_IN = 0.014             # setback of the chamfer line from the outer face plane

# Recessed horizontal joints
JOINT_W = 0.170
JOINT_IN = 0.026            # recess depth behind the front face
JOINT_Z = (1.050, 2.030)    # joint centrelines above ground level

# Tie holes: regular grid, shallow cylinders proud of the face with a dark bore
TIE_XS = (-1.50, -0.50, 0.50, 1.50)
TIE_ZS = (0.62, 2.42)
TIE_R = 0.032
TIE_BOSS_T = 0.012          # cast boss plate around each hole
TIE_BORE_T = 0.018          # dark bore recess inside the boss

# Darker base band on the front face
BAND_W = 0.240
BAND_IN = 0.010
BAND_Z0 = 0.070             # bottom of the band above ground level

# Materials: worn concrete body, darker painted base band, steel hardware for joints and tie bosses
concrete = kl.material('concrete', 'cwp_concrete', color=(0.265, 0.262, 0.253), mask='0')
band_paint = kl.material('painted_metal', 'cwp_band_paint', color=(0.118, 0.122, 0.120), mask='G')
joint_paint = kl.material('painted_metal', 'cwp_joint_paint', color=(0.145, 0.150, 0.147), mask='G')
hardware = kl.material('parkerized_steel', 'cwp_hardware', mask='0')


def M(m):
    return None if kl._HI else m


def build():
    o = []

    # Main slab: profile extruded across the width so the chamfer reads as a machined edge on the front
    # face. The two side faces stay flat at x = +/-WIDTH/2 for edge to edge tiling, and the bevel is held
    # to the chamfer corners only so the big faces remain single quads.
    prof = [(-THICK, 0.0), (0.0, 0.0), (0.0, EDGE_W), (-THICK + EDGE_IN, HEIGHT - EDGE_W),
            (-THICK, HEIGHT - EDGE_W), (-THICK, HEIGHT)]
    o.append(kl.prism('slab', prof, WIDTH, (-WIDTH / 2.0, THICK, 0.0), M(concrete), bevel=0.0016, segs=1))

    # Chamfer band on the front face: thin strips along the top and bottom edges, no bevel modifier
    for i, z in enumerate((EDGE_W / 2.0, HEIGHT - EDGE_W / 2.0)):
        o.append(kl.box('chamfer_band_%d' % i, (WIDTH - 2 * EDGE_IN, EDGE_IN, EDGE_W),
                        (0.0, THICK - EDGE_IN / 2.0, z), M(concrete), bevel=0.0, segs=1))

    # Recessed joint floors: dark painted strips set back behind the front face plane
    for i, z in enumerate(JOINT_Z):
        o.append(kl.box('joint_floor_%d' % i, (WIDTH - 2 * EDGE_W, JOINT_IN, JOINT_W),
                        (0.0, THICK - JOINT_IN / 2.0, z), M(joint_paint), bevel=0.0006, segs=1))

    # Coped corner blocks between the joints: thin painted strips that read as the recessed grooves
    # either side of each joint. Flat quads with no bevel modifier, so they cost 12 tris each.
    coped = [(JOINT_Z[0] - JOINT_W / 2.0 - 0.045, 0.045),
             (JOINT_Z[1] + JOINT_W / 2.0 + 0.045, 0.045)]
    for i, (z0, h) in enumerate(coped):
        o.append(kl.box('coped_%d' % i, (WIDTH - 2 * EDGE_W, 0.008, h),
                        (0.0, THICK - 0.004, z0 + h / 2.0), M(joint_paint), bevel=0.0, segs=1))

    # Darker base band along the lower front face
    band_z = BAND_Z0 + BAND_W / 2.0
    o.append(kl.box('base_band', (WIDTH - 2 * EDGE_W, BAND_IN, BAND_W),
                    (0.0, THICK - BAND_IN / 2.0, band_z), M(band_paint), bevel=0.0006, segs=1))

    # Tie hole pairs in a regular grid: dark shallow bore inside a cast boss plate. Nine sided caps
    # with no bevel on the rim, so each pair stays around 36 triangles.
    for i, x in enumerate(TIE_XS):
        for j, z in enumerate(TIE_ZS):
            tag = '%d%d' % (i, j)
            o.append(kl.cyl('tie_bore_%s' % tag, TIE_R, TIE_BORE_T, 'Y',
                            (x, THICK - TIE_BORE_T / 2.0, z), M(hardware), verts=9, bevel=0.0, segs=1))
            o.append(kl.cyl('tie_boss_%s' % tag, TIE_R + 0.018, TIE_BOSS_T, 'Y',
                            (x, THICK - TIE_BOSS_T / 2.0, z), M(hardware), verts=9, bevel=0.0005, segs=1))

    return o


low, high = kl.lowhigh(build)

part = kl.finalize_part(low, 'concrete_wall_panel', KIT, 'env_wall', mount=None, high=high, order=0, tags=['prop'],
                        provides={}, stats={'tris_budget': 1500, 'width_m': WIDTH, 'thickness_m': THICK,
                                           'height_m': HEIGHT, 'tile_faces': 'flat at x = +/-WIDTH/2'}, kind='prop')

kl.export_part(part, A.out, res=A.res, samples=A.samples, cpu=A.cpu, team=A.team, agent=A.agent,
               preview=not A.no_preview, preview_dir=A.preview_dir, bake=not A.no_bake, order_count=1,
               lods=(0.5, 0.15))
print('MODEL DONE concrete_wall_panel')
