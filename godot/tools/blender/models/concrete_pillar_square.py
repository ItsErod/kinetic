"""MODEL JOB sm041: arena block kit square concrete pillar (prop).

Plain Python plus the KINETIC Blender helper library. Run through the background wrapper:
  & C:/Users/ethan/kinetic-refs/pipeline/blender/run-blender.ps1 -Script <this file> -Out <dir> -Res 1024
Units are meters, Blender Z up with +Y forward. Square cast concrete pillar for the arena block kit. Origin is
the bottom centre of the base plinth, so z runs from 0 to HEIGHT and the shaft cross section is centred on x = 0,
y = 0. Forward along +Y means the four faces are square to the axes, which keeps the pillar aligning with the
panel runs it stands against.

Style: grounded near future military facility, worn concrete with chamfered vertical edges, formwork seam lines
every 1.0 m, a painted team band at 1.2 m on all four faces. LOD0 stays inside 1200 triangles by keeping the big
faces as single quads and carrying chamfers in the plan profile plus thin no bevel strips. About 30 objects.
"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import math
import kinetic_lib as kl

A = kl.args()
kl.reset()
KIT = 'concrete_pillar_square'

# Envelope (meters), origin at the bottom centre
SIDE = 0.800                # shaft width across flats, centred on x = 0 and y = 0
HEIGHT = 3.000              # total height from ground level
PLINTH_SIDE = 0.900         # wider base block
PLINTH_H = 0.250            # base block height above ground level
CAP_THICK = 0.045           # capital ring thickness
CAP_OVERHANG = 0.070        # capital projection past the shaft face
CAP_Z = HEIGHT - CAP_THICK  # capital underside height

# Chamfered vertical edges: carried by the plan profile so each face stays one quad
EDGE_IN = 0.035             # setback of the chamfer line from the face plane
CHAM_W = 0.048              # width of the chamfer facet in plan

# Formwork seams: shallow proud ribs every 1.0 m on the shaft faces
SEAM_PITCH = 1.000
SEAM_IN = 0.006             # rib projection past the face plane
SEAM_W = 0.024              # rib height

# Team strip painted band at 1.2 m on all four faces
BAND_H = 0.085
BAND_Z = 1.200              # centreline of the band above ground level
BAND_T = 0.003              # paint layer proud of the face, so mask R reads cleanly

# Materials: worn concrete body (mask R paint), trim paint (mask G), team band (team_strip)
concrete = kl.material('concrete', 'cps_concrete', color=(0.262, 0.258, 0.249), mask='R')
trim = kl.material('painted_metal', 'cps_trim', color=(0.30, 0.30, 0.29), mask='G')
strip = kl.material('team_strip', 'cps_strip', team=A.team)

# Face planes measured from the pillar axis. Index order: -X, +X, -Y, +Y.
FACE_X = SIDE / 2.0
FACE_Y = SIDE / 2.0


def M(m):
    return None if kl._HI else m


def build():
    o = []

    # Base plinth: chamfered on its top edges only, so the footprint stays flat on the ground plane
    prof = [(-PLINTH_SIDE / 2.0, 0.0), (PLINTH_SIDE / 2.0, 0.0), (PLINTH_SIDE / 2.0, PLINTH_H - 0.030),
            (PLINTH_SIDE / 2.0 - 0.028, PLINTH_H), (-PLINTH_SIDE / 2.0 + 0.028, PLINTH_H),
            (-PLINTH_SIDE / 2.0, PLINTH_H - 0.030)]
    o.append(kl.prism('plinth', prof, PLINTH_SIDE, (0.0, 0.0, 0.0), M(concrete), bevel=0.0016, segs=1))

    # Shaft: chamfered square in plan, extruded up from the plinth top to just under the capital
    half = SIDE / 2.0
    prof_s = [(-half, 0.0), (half - CHAM_W, 0.0), (half, CHAM_W), (half, half - CHAM_W),
              (half - CHAM_W, half), (-half + CHAM_W, half), (-half, half - CHAM_W),
              (-half, -CHAM_W), (-half + CHAM_W, -CHAM_W), (-half, -half + CHAM_W)]
    o.append(kl.prism('shaft', prof_s, HEIGHT - PLINTH_H - CAP_THICK, (0.0, 0.0, PLINTH_H),
                      M(concrete), bevel=0.0016, segs=1))

    # Capital ring: shallow proud frame at the top, single quads on the big faces
    cap_w = SIDE + 2 * CAP_OVERHANG
    for i, (w, d, loc) in enumerate((
            (cap_w, CAP_THICK, (0.0, -half - CAP_OVERHANG / 2.0, CAP_Z + CAP_THICK / 2.0)),
            (cap_w, CAP_THICK, (0.0, half + CAP_OVERHANG / 2.0, CAP_Z + CAP_THICK / 2.0)),
            (CAP_OVERHANG, CAP_THICK, (-half - CAP_OVERHANG / 2.0, 0.0, CAP_Z + CAP_THICK / 2.0)),
            (CAP_OVERHANG, CAP_THICK, (half + CAP_OVERHANG / 2.0, 0.0, CAP_Z + CAP_THICK / 2.0)))):
        o.append(kl.box('capital_%d' % i, (w, d, CAP_THICK), loc, M(trim), bevel=0.0012, segs=1))

    # Formwork seam ribs every 1.0 m on the four shaft faces, flat strips with no bevel modifier
    z = SEAM_PITCH
    while z < HEIGHT - CAP_THICK - 0.02:
        for j, (sx, sy, loc) in enumerate((
                (SEAM_IN, SIDE - 2 * CHAM_W, (-FACE_X - SEAM_IN / 2.0, 0.0, z)),
                (SEAM_IN, SIDE - 2 * CHAM_W, (FACE_X + SEAM_IN / 2.0, 0.0, z)),
                (SIDE - 2 * CHAM_W, SEAM_IN, (0.0, -FACE_Y - SEAM_IN / 2.0, z)),
                (SIDE - 2 * CHAM_W, SEAM_IN, (0.0, FACE_Y + SEAM_IN / 2.0, z)))):
            o.append(kl.box('seam_%d_%d' % (int(z), j), (sx, sy, SEAM_W), loc, M(trim), bevel=0.0, segs=1))
        z += SEAM_PITCH

    # Team strip band at 1.2 m: painted band on all four faces, team_strip material so the bake tints it per team
    span = SIDE - 2 * CHAM_W
    for k, (sx, sy, loc) in enumerate((
            (BAND_T, span, (-FACE_X - BAND_T / 2.0, 0.0, BAND_Z)),
            (BAND_T, span, (FACE_X + BAND_T / 2.0, 0.0, BAND_Z)),
            (span, BAND_T, (0.0, -FACE_Y - BAND_T / 2.0, BAND_Z)),
            (span, BAND_T, (0.0, FACE_Y + BAND_T / 2.0, BAND_Z)))):
        o.append(kl.box('team_band_%d' % k, (sx, sy, BAND_H), loc, M(strip), bevel=0.0004, segs=1))

    # Chamfer facets on the four vertical corners of the shaft, thin plates so the corner reads as machined
    for c, (x, y) in enumerate(((-half + CHAM_W / 2.0, -half + CHAM_W / 2.0),
                                (half - CHAM_W / 2.0, -half + CHAM_W / 2.0),
                                (half - CHAM_W / 2.0, half - CHAM_W / 2.0),
                                (-half + CHAM_W / 2.0, half - CHAM_W / 2.0))):
        o.append(kl.box('corner_%d' % c, (CHAM_W, CHAM_W, HEIGHT - PLINTH_H - CAP_THICK),
                        (x, y, PLINTH_H + (HEIGHT - PLINTH_H - CAP_THICK) / 2.0), M(concrete), bevel=0.0, segs=1))

    return o


low, high = kl.lowhigh(build)

part = kl.finalize_part(low, 'concrete_pillar_square', KIT, 'env_pillar', mount=None, high=high, order=0, tags=['prop'],
                        provides={}, stats={'tris_budget': 1200, 'side_m': SIDE, 'height_m': HEIGHT,
                                           'plinth_side_m': PLINTH_SIDE, 'plinth_h_m': PLINTH_H,
                                           'team_band_z_m': BAND_Z}, kind='prop')

kl.export_part(part, A.out, res=A.res, samples=A.samples, cpu=A.cpu, team=A.team, agent=A.agent,
               preview=not A.no_preview, preview_dir=A.preview_dir, bake=not A.no_bake, order_count=1,
               lods=(0.5, 0.15))
print('MODEL DONE concrete_pillar_square')
