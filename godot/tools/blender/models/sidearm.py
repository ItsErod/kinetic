"""MODEL JOB sm005: compact sidearm pistol (kit part, weapon).

Plain Python plus the KINETIC Blender helper library. Run through the background wrapper:
  & C:/Users/ethan/kinetic-refs/pipeline/blender/run-blender.ps1 -Script <this file> -Out <dir> -Res 1024
Units are meters, Blender Z up with +Y forward, muzzle along +Y. Polymer frame with a parkerized
slide, machined serrations, trigger guard with trigger, textured grip panel carrying the team strip,
accessory rail under the barrel, magazine baseplate at the bottom. LOD0 stays under 6000 triangles.
"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import kinetic_lib as kl

A = kl.args()
kl.reset()
KIT = 'sidearm'

# Overall envelope: 0.20 m along Y, 0.03 m across X, 0.15 m tall. Origin is the trigger pin,
# which is also the socket_mag point so the magazine plugs straight into the frame.
SLIDE_Y0 = -0.068          # rear face of the slide
SLIDE_Y1 = 0.132           # muzzle face
SLIDE_Z0 = 0.0345          # underside of the slide (top of the frame rails)
SLIDE_Z1 = 0.0625          # top flat of the slide
SLIDE_W = 0.030            # slide width across X
BEVEL_S = 0.0012           # machined edge bevel

# Frame: rail section, trigger guard, grip, magazine well.
FRAME_Y0 = -0.070
FRAME_Y1 = 0.118
FRAME_Z0 = 0.0235          # underside of the frame rails
FRAME_Z1 = 0.0610
FRAME_W = 0.028

BACK_STRAP_T = 0.014       # rear strap of the trigger guard
BOTTOM_T = 0.007            # bottom bar of the trigger guard
GUARD_Y0 = -0.030
GUARD_Z_MIN = -0.006         # lowest point of the guard loop

GRIP_TOP = 0.024
GRIP_BOT = -0.088
GRIP_W = 0.026
GRIP_PANEL_T = 0.0035        # textured panel thickness on each side
GRIP_ANG = 18.0              # grip rake from vertical, degrees

RAIL_LEN = 0.044
RAIL_Z = FRAME_Z0            # rail base sits on the underside of the frame
TRIG_Y = -0.020              # trigger blade position inside the guard

SIGHT_H = 0.0055             # sight height above the slide top flat
SIGHT_W = 0.0045
NOTCH_W = 0.0060             # rear notch opening width
NOTCH_DEPTH = 0.0035         # notch depth below the slide top flat

MAG_BASE_T = 0.012           # baseplate thickness below the grip
EXTEND_R = 0.008             # magazine extension under the baseplate

alu = kl.material('anodized_aluminum', 'sa_alu', color=(0.042, 0.046, 0.05), mask='0')
steel = kl.material('parkerized_steel', 'sa_steel', color=(0.035, 0.038, 0.036), mask='R')
poly = kl.material('polymer', 'sa_poly', color=(0.055, 0.058, 0.054), mask='G')
paint = kl.material('painted_metal', 'sa_paint', color=(0.14, 0.15, 0.14), mask='R')
strip = kl.material('team_strip', 'sa_strip', team=A.team)


def M(m):
    return None if kl._HI else m


def build():
    o = []

    # Slide: machined slab with a chamfered front end and a low sight shelf.
    o.append(kl.box('slide', (SLIDE_W, SLIDE_Y1 - SLIDE_Y0, SLIDE_Z1 - SLIDE_Z0),
                    (0.0, (SLIDE_Y0 + SLIDE_Y1) / 2.0, (SLIDE_Z0 + SLIDE_Z1) / 2.0), M(steel),
                    bevel=BEVEL_S, segs=2))

    # Front and rear serrations: shallow slots read as cut grooves once the mask bake runs.
    for i in range(4):
        yf = SLIDE_Y1 - 0.012 - i * 0.0075
        yr = SLIDE_Y0 + 0.012 + i * 0.0075
        o.append(kl.box('serr_f%d' % i, (SLIDE_W + 0.001, 0.0032, 0.0135), (0.0, yf, SLIDE_Z0 + 0.0145),
                        M(steel), bevel=0.0004, segs=1))
        o.append(kl.box('serr_r%d' % i, (SLIDE_W + 0.001, 0.0032, 0.0135), (0.0, yr, SLIDE_Z0 + 0.0145),
                        M(steel), bevel=0.0004, segs=1))

    # Ejector window on the right side of the slide.
    o.append(kl.box('eject', (SLIDE_W * 0.34, 0.026, 0.010), (SLIDE_W * 0.33, -0.018, SLIDE_Z0 + 0.011),
                    M(steel), bevel=0.0005, segs=1))

    # Rear sight: posts with an open notch between them.
    zt = SLIDE_Z1 + SIGHT_H
    for i in range(2):
        x = -SLIDE_W / 2.0 + SIGHT_W / 2.0 if i == 0 else SLIDE_W / 2.0 - SIGHT_W / 2.0
        o.append(kl.box('sight_post%d' % i, (SIGHT_W, 0.010, SIGHT_H), (x, SLIDE_Y0 + 0.022, SLIDE_Z1 + SIGHT_H / 2.0),
                        M(steel), bevel=0.0004, segs=1))
    o.append(kl.box('sight_base', (SLIDE_W, 0.012, NOTCH_DEPTH), (0.0, SLIDE_Y0 + 0.022, zt - NOTCH_DEPTH / 2.0),
                    M(steel), bevel=0.0004, segs=1))

    # Front sight blade on the left side of the muzzle end.
    o.append(kl.box('front_sight', (SLIDE_W * 0.5, 0.008, SIGHT_H * 0.9), (-SLIDE_W * 0.25, SLIDE_Y1 - 0.024,
                    SLIDE_Z1 + SIGHT_H * 0.45), M(steel), bevel=0.0004, segs=1))

    # Bore at the muzzle face.
    o.append(kl.cyl('bore', 0.0056, 0.012, 'Y', (0.0, SLIDE_Y1 - 0.006, (SLIDE_Z0 + SLIDE_Z1) / 2.0 - 0.004),
                    M(steel), verts=16))

    # Frame rails under the slide.
    o.append(kl.box('frame', (FRAME_W, FRAME_Y1 - FRAME_Y0, FRAME_Z1 - FRAME_Z0),
                    (0.0, (FRAME_Y0 + FRAME_Y1) / 2.0, (FRAME_Z0 + FRAME_Z1) / 2.0), M(poly),
                    bevel=BEVEL_S, segs=2))

    # Trigger guard: back strap, bottom bar and front strap as three thin runs.
    o.append(kl.box('guard_back', (FRAME_W, BACK_STRAP_T, GRIP_TOP - GUARD_Z_MIN), (0.0, GUARD_Y0 + BACK_STRAP_T / 2.0,
                    (GRIP_TOP + GUARD_Z_MIN) / 2.0), M(poly), bevel=0.0010, segs=2))
    o.append(kl.box('guard_bottom', (FRAME_W, 0.034, BOTTOM_T), (0.0, GUARD_Y0 + BACK_STRAP_T + 0.017,
                    GUARD_Z_MIN + BOTTOM_T / 2.0), M(poly), bevel=0.0010, segs=2))
    o.append(kl.box('guard_front', (FRAME_W, 0.008, 0.030), (0.0, GUARD_Y0 + BACK_STRAP_T + 0.034 + 0.004,
                    GUARD_Z_MIN + 0.015), M(poly), bevel=0.0010, segs=2))

    # Trigger blade inside the guard, angled forward.
    o.append(kl.box('trigger', (0.006, 0.014, 0.006), (0.0, TRIG_Y, 0.008), M(steel), bevel=0.0005, segs=1))

    # Grip: raked slab with the magazine well at the top and a baseplate at the bottom.
    g_center = (GRIP_TOP + GRIP_BOT) / 2.0
    o.append(kl.box('grip', (GRIP_W, 0.024, GRIP_TOP - GRIP_BOT), (0.0, -0.036, g_center), M(poly),
                    bevel=BEVEL_S, segs=2))
    o.append(kl.box('magwell', (FRAME_W, 0.028, 0.014), (0.0, -0.040, GRIP_TOP + 0.007), M(poly),
                    bevel=0.0008, segs=2))
    o.append(kl.box('baseplate', (GRIP_W + 0.004, 0.026, MAG_BASE_T), (0.0, -0.036, GRIP_BOT - MAG_BASE_T / 2.0),
                    M(poly), bevel=0.0008, segs=2))
    o.append(kl.cyl('mag_extend', EXTEND_R, 0.010, 'Z', (0.0, -0.036, GRIP_BOT - MAG_BASE_T - 0.005), M(poly), verts=16))

    # Grip panels: textured inserts on both sides, the team strip sits on the left panel.
    for i in range(2):
        x = -GRIP_W / 2.0 - GRIP_PANEL_T / 2.0 if i == 0 else GRIP_W / 2.0 + GRIP_PANEL_T / 2.0
        o.append(kl.box('panel%d' % i, (GRIP_PANEL_T, 0.070, 0.062), (x, -0.048, -0.032), M(poly),
                        bevel=0.0008, segs=2))

    # Diamond style checkering: shallow raised pads in a grid on the left panel.
    for row in range(4):
        for col in range(5):
            y = -0.076 + row * 0.0165
            z = -0.058 + col * 0.0135
            o.append(kl.box('chev_%d%d' % (row, col), (0.0012, 0.014, 0.011),
                            (-GRIP_W / 2.0 - GRIP_PANEL_T - 0.0006, y, z), M(poly), bevel=0.0004, segs=1))

    # Team strip on the left grip panel, flush with the checkering field.
    o.append(kl.box('strip', (0.0014, 0.052, 0.010), (-GRIP_W / 2.0 - GRIP_PANEL_T - 0.0013, -0.056, 0.004),
                    M(strip), bevel=0.0004, segs=1))

    # Accessory rail under the barrel with real slot pitch.
    o.append(kl.picatinny('rail', RAIL_LEN, (0.0, FRAME_Y1 - RAIL_LEN, RAIL_Z), M(alu)))

    return o


low, high = kl.lowhigh(build)
part = kl.finalize_part(low, 'sidearm', KIT, 'sidearm', mount=None, high=high, order=0, tags=['weapon'],
                        provides={'socket_mag': (0.0, -0.040, 0.0)},
                        stats={'tris_budget': 6000, 'length_m': 0.20, 'weight_kg': 1.05})

kl.export_part(part, A.out, res=A.res, samples=A.samples, cpu=A.cpu, team=A.team, agent=A.agent,
               preview=not A.no_preview, preview_dir=A.preview_dir, bake=not A.no_bake, order_count=1,
               lods=(0.5, 0.15))
print('MODEL DONE sidearm')
