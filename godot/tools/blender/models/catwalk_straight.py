"""MODEL JOB sm043: arena block kit straight catwalk section (prop).

Plain Python plus the KINETIC Blender helper library. Run through the background wrapper:
  & C:/Users/ethan/kinetic-refs/pipeline/blender/run-blender.ps1 -Script <this file> -Out <dir> -Res 1024
Units are meters, Blender Z up with +Y forward. Straight grating catwalk section for the arena block kit. Origin is at
one end centre, so y runs from 0 to LENGTH and z from 0 to DECK_T; x is centred on the walkway. Both end faces sit flat
at y = 0 and y = LENGTH so sections bolt end to end in a run.

Style: grounded near future military facility, worn painted steel, small bevels on every edge, no cartoon shapes, no
text on surfaces. Team neutral, no team strip.
LOD0 stays inside 3500 triangles: single segment bevels on the deck and stringers, flat quad faces wherever possible,
nine sided caps where a round is needed. About 62 objects.
"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import kinetic_lib as kl

A = kl.args()
kl.reset()
KIT = 'catwalk_straight'

# Tiling envelope (meters), origin at one end centre
LENGTH = 4.0                # along +Y, end faces flat at y = 0 and y = LENGTH
WIDTH = 1.500               # across X, centred on x = 0
DECK_T = 0.032              # grating plate thickness, top face plane at z = DECK_T

# Grating bars: regular grid of flat bars laid on the deck plate, at most 60 bars
BAR_COUNT = 48              # 12 runs across X by 4 runs along Y
BAR_XS = (-0.630, -0.520, -0.410, -0.300, -0.190, -0.080,
          0.080, 0.190, 0.300, 0.410, 0.520, 0.630)
BAR_YS = (0.250, 1.250, 2.250, 3.250)
BAR_W = 0.050               # bar width across X
BAR_T = 0.008               # bar crown proud of the plate top face

# Side stringers: C channel profile extruded along Y, one on each side
CH_FLANGE = 0.110           # channel depth, carried by the web below the deck
CH_WEB_T = 0.012            # web thickness
CH_FLANGE_T = 0.010         # lip thickness at the outer edge
CH_OUT_X = WIDTH / 2.0      # outer face line of each stringer
CH_IN_X = WIDTH / 2.0 - CH_WEB_T

# Cross beams every 1.0 m underneath, I profile centred on x = 0
BEAM_HALF = 0.055           # half depth of the beam section
BEAM_T = 0.014              # flange and web thickness
BEAM_Z = DECK_T - CH_FLANGE - BEAM_T / 2.0      # beam centreline height below the deck
BEAM_SPAN = WIDTH - 2 * CH_WEB_T                # clear span between the two stringer webs

# Toe plates on both sides
TOE_T = 0.016               # plate thickness, standing proud of the inner stringer face
TOE_H = 0.105               # plate height above the deck top face

# Materials: worn painted steel body, bare machined steel for the bearing faces
paint = kl.material('painted_metal', 'cws_paint', color=(0.148, 0.152, 0.146), mask='R')
bar_paint = kl.material('painted_metal', 'cws_bar_paint', color=(0.132, 0.136, 0.131), mask='R')
steel = kl.material('parkerized_steel', 'cws_steel', mask='0')


def M(m):
    return None if kl._HI else m


def channel_profile():
    """C channel section in the XZ plane, open side facing inboard toward the walkway."""
    z_top = DECK_T
    z_bot = DECK_T - CH_FLANGE
    return [(CH_IN_X, z_top), (CH_OUT_X, z_top), (CH_OUT_X, z_bot),
            (CH_OUT_X - CH_FLANGE_T, z_bot), (CH_OUT_X - CH_FLANGE_T, z_top - CH_FLANGE_T),
            (CH_IN_X, z_top - CH_FLANGE_T)]


def beam_profile():
    """I beam section in the XZ plane, centred on x = 0 with flanges above and below."""
    return [(-BEAM_SPAN / 2.0, BEAM_T / 2.0), (BEAM_SPAN / 2.0, BEAM_T / 2.0),
            (BEAM_T / 2.0, -BEAM_HALF + BEAM_T), (-BEAM_T / 2.0, -BEAM_HALF + BEAM_T)]


def build():
    o = []

    # Grating deck plate: profile extruded across the width so the chamfer reads on the end faces and
    # the two big faces stay single quads. End faces stay flat at y = 0 and y = LENGTH for tiling.
    prof = [(0.0, DECK_T), (WIDTH / 2.0, DECK_T), (WIDTH / 2.0 - 0.012, DECK_T - 0.018),
            (-WIDTH / 2.0 + 0.012, DECK_T - 0.018), (-WIDTH / 2.0, DECK_T - 0.018), (-WIDTH / 2.0, 0.0)]
    o.append(kl.prism('deck_plate', prof, LENGTH, (0.0, 0.0, 0.0), M(paint), bevel=0.0016, segs=1))

    # Grating bars: flat bars laid on the plate in a regular grid, flat quads with no bevel modifier
    for i, x in enumerate(BAR_XS):
        for j, y in enumerate(BAR_YS):
            tag = '%d%d' % (i, j)
            o.append(kl.box('bar_%s' % tag, (BAR_W, 0.240, BAR_T), (x, y, DECK_T + BAR_T / 2.0),
                            M(bar_paint), bevel=0.0, segs=1))

    # Side stringers: channel profile extruded the full length, one on each side, mirrored across X
    chan = channel_profile()
    for i, mirror in enumerate((-1.0, 1.0)):
        o.append(kl.prism('stringer_%d' % i, [(x * mirror, z) for x, z in chan], LENGTH, (0.0, 0.0, 0.0),
                          M(paint), bevel=0.0014, segs=1))

    # Cross beams every 1.0 m underneath: I profile spanning between the two stringers
    beam_prof = beam_profile()
    for i in range(4):
        y = 0.50 + i * 1.0
        o.append(kl.prism('beam_%d' % i, beam_prof, 0.320, (0.0, y - 0.160, BEAM_Z), M(steel),
                          bevel=0.0010, segs=1))

    # Bearing pads at each end of every cross beam, machined steel against the stringer webs
    for i in range(4):
        y = 0.50 + i * 1.0
        for j, x in enumerate((-CH_IN_X + BEAM_T / 2.0, CH_IN_X - BEAM_T / 2.0)):
            o.append(kl.box('pad_%d_%d' % (i, j), (BEAM_T, 0.060, BEAM_T + 0.012),
                            (x, y, BEAM_Z), M(steel), bevel=0.0006, segs=1))

    # Toe plates on both sides: thin painted plates standing above the deck along the full length
    for i, x in enumerate((-CH_IN_X + TOE_T / 2.0, CH_IN_X - TOE_T / 2.0)):
        o.append(kl.box('toe_%d' % i, (TOE_T, LENGTH - 0.030, TOE_H), (x, LENGTH / 2.0, DECK_T + TOE_H / 2.0),
                        M(paint), bevel=0.0010, segs=1))

    # End connection plates: bolt fish plates at both ends, proud of the end faces so sections can bolt
    # together without the tiling planes moving
    for i, y in enumerate((0.026, LENGTH - 0.026)):
        o.append(kl.box('fish_plate_%d' % i, (WIDTH - 0.120, 0.026, 0.050), (0.0, y, DECK_T + 0.025),
                        M(steel), bevel=0.0008, segs=1))

    return o


low, high = kl.lowhigh(build)

part = kl.finalize_part(low, 'catwalk_straight', KIT, 'env_catwalk', mount=None, high=high, order=0, tags=['prop'],
                        provides={}, stats={'tris_budget': 3500, 'length_m': LENGTH, 'width_m': WIDTH,
                                           'deck_depth_m': DECK_T, 'grating_bars': BAR_COUNT,
                                           'tile_faces': 'flat at y = 0 and y = LENGTH'}, kind='prop')

kl.export_part(part, A.out, res=A.res, samples=A.samples, cpu=A.cpu, team=A.team, agent=A.agent,
               preview=not A.no_preview, preview_dir=A.preview_dir, bake=not A.no_bake, order_count=1,
               lods=(0.5, 0.15))
print('MODEL DONE catwalk_straight')
