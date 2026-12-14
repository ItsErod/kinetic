"""MODEL JOB sm014: industrial hanging lamp (prop).

Plain Python plus the KINETIC Blender helper library. Run through the background wrapper:
  & C:/Users/ethan/kinetic-refs/pipeline/blender/run-blender.ps1 -Script <this file> -Out <dir> -Res 1024
Units are meters, Blender Z up with +Y forward. A conical painted steel shade with a rolled rim, a wire bulb
cage under the opening, a black cable to a ceiling plate and a small C hook. Team neutral: no team strip.

Envelope: 0.45 m shade diameter, 0.35 m shade height (cone plus rim), 1.2 m total from the ceiling plate to
the bottom of the cage. Origin is the top face of the ceiling plate (the ceiling mount point), so the lamp
hangs down from z = 0 to z = -TOTAL. The emissive ready diffuser disc is a separate child object named bulb
with its own material 'bulb', parented to the baked lamp mesh so it keeps its material in the GLB.
LOD0 stays inside 1800 triangles: single segment bevels, 16 to 24 sided cylinders, 22 objects.
"""
import sys, os, math
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import kinetic_lib as kl

A = kl.args()
kl.reset()
KIT = 'hanging_lamp'

# Envelope
TOTAL = 1.2                   # ceiling plate top to cage bottom
SHADE_R = 0.225               # outer radius of the rolled rim (0.45 m diameter)
SHADE_H = 0.35                # cone plus rim

# Ceiling plate and hook
PLATE_R = 0.06
PLATE_T = 0.02
SHANK_R = 0.004
SHANK_L = 0.015
HOOK_RO = 0.016               # C hook outer radius
HOOK_RI = 0.010               # C hook inner radius
HOOK_T = 0.008                # hook stock thickness along Y
HOOK_Z = -PLATE_T - SHANK_L - HOOK_RO + 0.002

# Shade stack (top down)
RIM_H = 0.02
CONE_H = SHADE_H - RIM_H
RIM_BOT = -1.10               # underside of the rolled rim, shade opening
RIM_TOP = RIM_BOT + RIM_H
CONE_TOP = RIM_TOP + CONE_H   # -0.75
CONE_R_BOT = 0.21
CONE_R_TOP = 0.06
HOUSE_H = 0.09                # socket housing and cable gland on top of the cone
HOUSE_R = 0.045
GLAND_R = 0.02
HOUSE_TOP = CONE_TOP + HOUSE_H

# Cable
CABLE_R = 0.004
CABLE_TOP = HOOK_Z - HOOK_RI + 0.001
CABLE_BOT = HOUSE_TOP - 0.004

# Bulb disc and cage
BULB_R = 0.195
BULB_T = 0.006
BULB_Z = RIM_BOT - BULB_T / 2 + 0.0005
CAGE_BAR = 0.006
CAGE_R_TOP, CAGE_Z_TOP = 0.205, RIM_BOT + 0.002
CAGE_R_BOT, CAGE_Z_BOT = 0.06, -TOTAL + 0.01
CAGE_LEGS = 4
HOOP_Z = -1.14
HOOP_SEGS = 6

# Materials: worn painted steel shade, lighter painted ceiling plate, dark steel hardware, black rubber cable
shade_paint = kl.material('painted_metal', 'lamp_shade_paint', color=(0.12, 0.14, 0.125), mask='R')
plate_paint = kl.material('painted_metal', 'lamp_plate_paint', color=(0.30, 0.30, 0.29), mask='G')
steel = kl.material('parkerized_steel', 'lamp_steel')
cable_mat = kl.material('rubber', 'lamp_cable', color=(0.015, 0.015, 0.015))
bulb_mat = kl.material('core', 'bulb', base=(0.86, 0.83, 0.76), rough=0.35, metal=0.0, wear=0.0, mask='0',
                       emission=(1.0, 0.86, 0.62))


def M(m):
    return None if kl._HI else m


def hook_profile():
    """C shaped hook in the XZ plane with the gap on the +X side, centred on (0, HOOK_Z)."""
    pts = []
    n = 9
    a0, a1 = math.radians(35), math.radians(325)
    for i in range(n):
        a = a0 + (a1 - a0) * i / (n - 1)
        pts.append((HOOK_RO * math.cos(a), HOOK_Z + HOOK_RO * math.sin(a)))
    for i in range(n):
        a = a1 - (a1 - a0) * i / (n - 1)
        pts.append((HOOK_RI * math.cos(a), HOOK_Z + HOOK_RI * math.sin(a)))
    return pts


def build():
    o = []

    # Ceiling plate with a turned edge, threaded shank and the C hook the cable hangs from.
    o.append(kl.cyl('ceiling_plate', PLATE_R, PLATE_T, 'Z', (0, 0, -PLATE_T / 2), M(plate_paint), verts=16, bevel=0.003, segs=1))
    o.append(kl.cyl('hook_shank', SHANK_R, SHANK_L + 0.004, 'Z', (0, 0, -PLATE_T - SHANK_L / 2 + 0.002), M(steel), verts=8, bevel=0.0006, segs=1))
    o.append(kl.prism('hook', hook_profile(), HOOK_T, (0, -HOOK_T / 2, 0), M(steel), bevel=0.0008, segs=1))

    # Black cable from the hook to the cable gland, smooth round section.
    cab_len = CABLE_TOP - CABLE_BOT
    o.append(kl.cyl('cable', CABLE_R, cab_len, 'Z', (0, 0, CABLE_BOT + cab_len / 2), M(cable_mat), verts=8, bevel=0.0))

    # Socket housing tapering into the cable gland on top of the cone.
    o.append(kl.cyl('housing', HOUSE_R, HOUSE_H, 'Z', (0, 0, CONE_TOP + HOUSE_H / 2), M(steel), r2=GLAND_R, verts=16, bevel=0.0015, segs=1))

    # Conical shade and the rolled rim at the opening.
    o.append(kl.cyl('shade', CONE_R_BOT, CONE_H, 'Z', (0, 0, RIM_TOP + CONE_H / 2), M(shade_paint), r2=CONE_R_TOP, verts=24, bevel=0.002, segs=1))
    o.append(kl.cyl('rim', SHADE_R, RIM_H, 'Z', (0, 0, RIM_BOT + RIM_H / 2), M(shade_paint), verts=24, bevel=0.007, segs=2))

    # Bulb cage: angled legs from the rim to a bottom cap, joined by a mid hoop of short tangent bars.
    dr = CAGE_R_TOP - CAGE_R_BOT
    dz = CAGE_Z_TOP - CAGE_Z_BOT
    leg_len = math.hypot(dr, dz)
    tilt = -math.atan2(dz, dr)
    rm = (CAGE_R_TOP + CAGE_R_BOT) / 2
    zm = (CAGE_Z_TOP + CAGE_Z_BOT) / 2
    for i in range(CAGE_LEGS):
        a = 2 * math.pi * (i + 0.5) / CAGE_LEGS
        o.append(kl.box('cage_leg_%d' % i, (leg_len, CAGE_BAR, CAGE_BAR), (rm * math.cos(a), rm * math.sin(a), zm), M(steel),
                        rot=(0, tilt, a), bevel=0.0008, segs=1))
    t = (CAGE_Z_TOP - HOOP_Z) / dz
    hoop_r = CAGE_R_TOP - dr * t
    seg_len = 2 * hoop_r * math.tan(math.pi / HOOP_SEGS) + CAGE_BAR * 0.5
    for i in range(HOOP_SEGS):
        a = 2 * math.pi * i / HOOP_SEGS
        o.append(kl.box('cage_hoop_%d' % i, (CAGE_BAR, seg_len, CAGE_BAR), (hoop_r * math.cos(a), hoop_r * math.sin(a), HOOP_Z), M(steel),
                        rot=(0, 0, a), bevel=0.0008, segs=1))
    o.append(kl.cyl('cage_cap', CAGE_R_BOT + 0.005, 0.01, 'Z', (0, 0, -TOTAL + 0.005), M(steel), verts=16, bevel=0.0015, segs=1))

    return o


low, high = kl.lowhigh(build)
part = kl.finalize_part(low, 'hanging_lamp', KIT, 'prop_lamp', mount=None, high=high, order=0, tags=['prop'], provides={},
                        stats={'tris_budget': 1800, 'shade_diameter_m': 2 * SHADE_R, 'shade_height_m': SHADE_H,
                               'height_m': TOTAL, 'emissive': 'bulb'}, kind='prop')

# Emissive ready diffuser disc at the shade opening. Kept as its own child object so the bake does not merge
# its material into the shade atlas; the GLB exports it as node 'bulb' with material 'bulb'.
bulb = kl.cyl('bulb', BULB_R, BULB_T, 'Z', (0, 0, BULB_Z), bulb_mat, verts=24, bevel=0.0015, segs=1)
bulb.parent = part['obj']

kl.export_part(part, A.out, res=A.res, samples=A.samples, cpu=A.cpu, team=A.team, agent=A.agent,
               preview=not A.no_preview, preview_dir=A.preview_dir, bake=not A.no_bake, order_count=1, lods=(0.5, 0.15))
print('MODEL DONE hanging_lamp')
