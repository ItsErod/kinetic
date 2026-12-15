"""KINETIC K7 carbine: hand built in Blender (bpy) from scratch, no third party assets.

Near-future M4 class 5.56 carbine for Kestrel and Bastion contractors (locked_weapons concept plus Ethan's Dec 14 changes:
standard curved STANAG 30 round magazine; Dec 15: black and tan two tone, no team strip). Skeleton stock, flat top upper, octagonal M-LOK handguard with side and bottom
rail sections, slotted muzzle device, boxy holographic sight, small ammo counter screen.

Units are meters. Blender Z up, +Y forward (muzzle), +X right. Origin on the bore axis (Z 0) at the magwell centre.

Run (headless):
  blender.exe --background --factory-startup --python build_k7_carbine.py -- --out DIR [--render] [--bake] [--team red|blue]
Outputs in DIR: k7_carbine.blend, renders/*.png (with --render), k7_carbine.glb + textures + k7_carbine.json (with --bake).
"""
import bpy, bmesh, sys, os, math, json, argparse, time
from mathutils import Vector, Matrix

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import kinetic_lib as kl
import kinetic_mats as km

ap = argparse.ArgumentParser()
ap.add_argument('--out', default=os.path.join(HERE, 'out', 'k7_carbine'))
ap.add_argument('--render', action='store_true')
ap.add_argument('--bake', action='store_true')
ap.add_argument('--team', default='neutral', choices=['red', 'blue', 'neutral'], help='only tints the render rim light')
ap.add_argument('--samples', type=int, default=256)
ap.add_argument('--res', type=int, default=1920, help='render width in pixels')
ap.add_argument('--tex', type=int, default=2048, help='bake size for the big parts')
ap.add_argument('--views', default='hero,side,fp,detail,table')
ap.add_argument('--light', type=float, default=1.0)
A, _ = ap.parse_known_args(sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else [])
os.makedirs(A.out, exist_ok=True)
T0 = time.time()

kl.reset()
S3 = 3

# ---------------------------------------------------------------- materials (linear RGB)
cera = kl.material('painted_metal', 'k7_cerakote', color=(0.024, 0.025, 0.027), mask='0', wear=0.40)
# Ethan, Dec 15: black and tan two tone. Black receiver, tan (flat dark earth) handguard and stock.
cera_hg = kl.material('painted_metal', 'k7_cerakote_tan', color=(0.235, 0.178, 0.105), mask='0', wear=0.42)
poly_tan = kl.material('polymer', 'k7_polymer_tan', color=(0.205, 0.152, 0.088), wear=0.30)
poly = kl.material('polymer', 'k7_polymer', color=(0.011, 0.012, 0.011), wear=0.30)
grip_rub = kl.material('rubber', 'k7_grip_rubber', color=(0.014, 0.015, 0.014), wear=0.15)
pad_rub = kl.material('rubber', 'k7_pad_rubber', color=(0.012, 0.012, 0.012), wear=0.2)
steel = kl.material('parkerized_steel', 'k7_steel', color=(0.014, 0.015, 0.014), wear=0.28)
mag_mat = kl.material('painted_metal', 'k7_mag', color=(0.019, 0.020, 0.020), mask='0', wear=0.46)
sight_mat = kl.material('painted_metal', 'k7_sight', color=(0.020, 0.021, 0.022), mask='0', wear=0.24)
screen = kl.material('lens', 'k7_screen', color=(0.004, 0.005, 0.006))

glass = bpy.data.materials.new('k7_glass')
glass.use_nodes = True
_g = glass.node_tree.nodes['Principled BSDF']
_g.inputs['Base Color'].default_value = (0.55, 0.62, 0.60, 1)
_g.inputs['Roughness'].default_value = 0.02
_g.inputs['Transmission Weight'].default_value = 1.0
_g.inputs['IOR'].default_value = 1.52
_g.inputs['Alpha'].default_value = 0.18
try:
    glass.surface_render_method = 'BLENDED'
except Exception:
    pass

# Teams are marked on the soldiers (armbands, helmet bands), so the gun has no team colour. Counter digits pale green.
TEAM = (0.30, 1.0, 0.42)
digits = bpy.data.materials.new('k7_counter_digits')
digits.use_nodes = True
_d = digits.node_tree.nodes['Principled BSDF']
_d.inputs['Base Color'].default_value = (0.02, 0.02, 0.02, 1)
_d.inputs['Emission Color'].default_value = (TEAM[0], TEAM[1], TEAM[2], 1)
_d.inputs['Emission Strength'].default_value = 4.0


# ---------------------------------------------------------------- helpers
def bx(n, s, l, m, bevel=0.0008, segs=2, rot=(0, 0, 0)):
    return kl.box(n, s, l, m, rot, bevel, segs)


def cy(n, r, ln, axis, l, m, r2=None, verts=32, bevel=0.0005, segs=1):
    return kl.cyl(n, r, ln, axis, l, m, r2, verts, bevel, segs)


def prismx(name, pts, width, cx, mat, bevel=0.0010, segs=S3):
    """Extrude a side profile (list of (y, z), counter clockwise seen from +X) across X, centred on cx."""
    bm = bmesh.new()
    vs = [bm.verts.new((cx - width / 2.0, y, z)) for y, z in pts]
    f = bm.faces.new(vs)
    r = bmesh.ops.extrude_face_region(bm, geom=[f])
    vv = [e for e in r['geom'] if isinstance(e, bmesh.types.BMVert)]
    bmesh.ops.translate(bm, vec=(width, 0, 0), verts=vv)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return kl.finish(kl._mat(kl._link(name, bm), mat), bevel, segs)


def sweep(name, pts, hw, hd, mat, bevel=0.0012, segs=S3, cap=True, xoff=0.0, noff=0.0):
    """Rectangular section swept along a (y, z) polyline. hw half width (X), hd half depth along the path normal.
    xoff shifts the section in X, noff shifts it along the path normal."""
    n = len(pts)
    bm = bmesh.new()
    rings = []
    for i in range(n):
        a = pts[max(i - 1, 0)]; b = pts[min(i + 1, n - 1)]
        ty, tz = b[0] - a[0], b[1] - a[1]
        L = math.hypot(ty, tz) or 1.0
        ty /= L; tz /= L
        ny, nz = -tz, ty
        w = hw[i] if isinstance(hw, (list, tuple)) else hw
        d = hd[i] if isinstance(hd, (list, tuple)) else hd
        cy_ = pts[i][0] + noff * ny; cz_ = pts[i][1] + noff * nz
        ring = []
        for sx, sd in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
            ring.append(bm.verts.new((xoff + sx * w, cy_ + sd * d * ny, cz_ + sd * d * nz)))
        rings.append(ring)
    for i in range(n - 1):
        for k in range(4):
            bm.faces.new((rings[i][k], rings[i][(k + 1) % 4], rings[i + 1][(k + 1) % 4], rings[i + 1][k]))
    if cap:
        bm.faces.new(rings[0][::-1]); bm.faces.new(rings[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return kl.finish(kl._mat(kl._link(name, bm), mat), bevel, segs)


def cut(target, cutters, name='c', bevel=0.0003):
    c = kl.join(cutters, name + '_cut') if len(cutters) > 1 else cutters[0]
    m = target.modifiers.new('kbool', 'BOOLEAN')
    m.operation = 'DIFFERENCE'; m.solver = 'EXACT'; m.object = c
    m.use_self = True; m.use_hole_tolerant = True
    kl._select([target], target)
    bpy.ops.object.modifier_apply(modifier=m.name)
    bpy.data.objects.remove(c, do_unlink=True)
    if bevel:
        kl.finish(target, bevel, 1)
    return target


def cb(n, s, l, rot=(0, 0, 0)):
    return kl.box(n, s, l, None, rot, 0, 1)


def cc(n, r, ln, axis, l, verts=24):
    return kl.cyl(n, r, ln, axis, l, None, None, verts, 0, 1)


def cprismx(name, pts, width, cx=0.0):
    bm = bmesh.new()
    vs = [bm.verts.new((cx - width / 2.0, y, z)) for y, z in pts]
    f = bm.faces.new(vs)
    r = bmesh.ops.extrude_face_region(bm, geom=[f])
    vv = [e for e in r['geom'] if isinstance(e, bmesh.types.BMVert)]
    bmesh.ops.translate(bm, vec=(width, 0, 0), verts=vv)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return kl._link(name, bm)


def rot_apply(ob, rot, loc):
    ob.rotation_euler = rot
    ob.location = loc
    kl._select([ob])
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    return ob


def group(objs, name):
    return kl.join(objs, name)


parts = {}
RAIL_Z = 0.030          # top of the upper receiver, base of the top rail
RAIL_TOP = RAIL_Z + 0.0075
Y_UP0, Y_UP1 = -0.108, 0.098    # receiver length
Y_HG1 = 0.392                    # handguard front face

# ---------------------------------------------------------------- upper receiver
up = group([bx('up_main', (0.030, Y_UP1 - Y_UP0, 0.036), (0, (Y_UP0 + Y_UP1) / 2, 0.012), cera, 0.0012, S3),
            bx('up_ext', (0.034, 0.012, 0.040), (0, Y_UP1 - 0.004, 0.010), cera, 0.0012, S3),   # barrel nut collar
            bx('up_rear', (0.026, 0.010, 0.030), (0, Y_UP0 - 0.003, 0.014), cera, 0.0010, 2)], 'k7_upper')
cut(up, [cb('rec_l1', (0.003, 0.060, 0.012), (-0.015, -0.050, 0.014)),       # shallow side recesses (concept)
         cb('rec_l2', (0.003, 0.040, 0.012), (-0.015, 0.040, 0.014)),
         cb('rec_r1', (0.003, 0.034, 0.010), (0.015, -0.075, 0.018)),
         cb('port', (0.004, 0.052, 0.016), (0.0155, 0.030, 0.004)),          # ejection port recess for the dust cover
         cb('ch_slot', (0.010, 0.030, 0.008), (0, Y_UP0 + 0.008, 0.028))], 'up')
# brass deflector and forward assist on the right
defl = prismx('deflector', [(-0.006, -0.004), (0.006, -0.004), (0.006, 0.024), (-0.010, 0.024)], 0.008, 0.017, cera, 0.0015, S3)
fa = group([cy('fa_body', 0.0058, 0.026, 'Y', (0.0175, -0.024, 0.018), cera, None, 24, 0.0008, 2),
            cy('fa_cap', 0.0072, 0.008, 'Y', (0.0175, -0.040, 0.018), steel, None, 24, 0.0008, 2)], 'fa')
rot_apply(fa, (0, 0, math.radians(-8)), (0, 0, 0))
dust = group([bx('dust_cover', (0.0016, 0.050, 0.015), (0.0160, 0.030, 0.004), steel, 0.0004, 1),
              bx('dust_rib', (0.0012, 0.044, 0.0016), (0.0172, 0.030, 0.009), steel, 0.0003, 1),
              cy('dust_hinge', 0.0016, 0.054, 'Y', (0.0160, 0.030, -0.004), steel, None, 12, 0.0002, 1)], 'dust')
parts['upper'] = group([up, defl, fa, dust], 'k7_upper')

# ---------------------------------------------------------------- lower receiver
lw = group([bx('lw_main', (0.028, Y_UP1 - Y_UP0 - 0.006, 0.040), (0, (Y_UP0 + Y_UP1) / 2 - 0.003, -0.026), cera, 0.0012, S3),
            bx('lw_magwell', (0.031, 0.074, 0.034), (0, 0.040, -0.058), cera, 0.0012, S3),
            bx('lw_flare', (0.036, 0.082, 0.009), (0, 0.040, -0.0715), cera, 0.0016, S3),
            bx('lw_rear', (0.026, 0.030, 0.024), (0, Y_UP0 + 0.012, -0.020), cera, 0.0010, 2)], 'k7_lower')
cut(lw, [cb('wellcut', (0.0235, 0.064, 0.060), (0, 0.0415, -0.086)),
         cb('mw_front', (0.05, 0.03, 0.06), (0, 0.090, -0.080), (math.radians(28), 0, 0)),   # angled magwell front
         cb('trig_cut', (0.012, 0.034, 0.030), (0, -0.030, -0.048)),
         cb('seam', (0.040, 0.230, 0.0008), (0, -0.005, -0.0062))], 'lw')
# receiver seam line read: small groove where the upper sits on the lower
pins = []
for sx in (-1, 1):
    for (py, pz) in ((-0.094, -0.018), (0.088, -0.014)):
        pins.append(cy('pin%d_%d' % (sx, int(py * 1000)), 0.0034, 0.0016, 'X', (sx * 0.0145, py, pz), steel, None, 20, 0.0003, 1))
    pins.append(cy('trig_pin%d' % sx, 0.0022, 0.0012, 'X', (sx * 0.0143, -0.030, -0.032), steel, None, 16, 0.0002, 1))
    pins.append(cy('ham_pin%d' % sx, 0.0022, 0.0012, 'X', (sx * 0.0143, -0.048, -0.030), steel, None, 16, 0.0002, 1))
sel = [cy('sel_pivot', 0.0050, 0.003, 'X', (-0.0150, -0.072, -0.024), steel, None, 24, 0.0004, 1),
       bx('sel_lever', (0.0025, 0.020, 0.006), (-0.0168, -0.064, -0.024), steel, 0.0006, 1, (math.radians(-12), 0, 0)),
       cy('sel_end', 0.0040, 0.002, 'X', (0.0150, -0.072, -0.024), steel, None, 20, 0.0003, 1)]
magrel = [cy('magrel', 0.0058, 0.005, 'X', (0.0160, 0.004, -0.040), steel, None, 24, 0.0006, 1),
          cy('magrel_fence', 0.0090, 0.003, 'X', (0.0150, 0.004, -0.040), cera, None, 24, 0.0005, 1)]
bcatch = [bx('bolt_catch', (0.0026, 0.012, 0.016), (-0.0158, 0.010, -0.026), steel, 0.0006, 1, (math.radians(10), 0, 0))]
parts['lower'] = group([lw] + pins + sel + magrel + bcatch, 'k7_lower')

# trigger guard (enlarged) and trigger
guard = sweep('guard', [(-0.006, -0.046), (-0.004, -0.062), (-0.012, -0.072), (-0.030, -0.074), (-0.050, -0.070), (-0.056, -0.060)],
              0.0060, 0.0028, poly, 0.0012, 2)
trig = sweep('trigger', [(-0.026, -0.044), (-0.028, -0.054), (-0.034, -0.064)], 0.0034, 0.0022, steel, 0.0008, 2)

# ---------------------------------------------------------------- pistol grip, raked 20 degrees
grip_pts = [(-0.096, -0.044), (-0.050, -0.044), (-0.054, -0.060), (-0.060, -0.068), (-0.058, -0.078), (-0.064, -0.092),
            (-0.070, -0.102), (-0.068, -0.112), (-0.076, -0.128), (-0.082, -0.146), (-0.088, -0.153), (-0.122, -0.153),
            (-0.121, -0.140), (-0.110, -0.110), (-0.101, -0.080), (-0.098, -0.062), (-0.108, -0.052), (-0.106, -0.044)]
grip_core = prismx('grip_core', grip_pts, 0.030, 0.0, poly, 0.0035, S3)
gpan = [prismx('grip_pan%d' % sx, [(-0.096, -0.066), (-0.066, -0.070), (-0.072, -0.100), (-0.080, -0.130), (-0.086, -0.144),
                                     (-0.114, -0.144), (-0.104, -0.110), (-0.096, -0.082)], 0.0020, sx * 0.0150, grip_rub, 0.0007, 2)
        for sx in (-1, 1)]
grip_cap = bx('grip_cap', (0.031, 0.040, 0.006), (0, -0.104, -0.152), poly, 0.0022, S3)
parts['grip'] = group([grip_core, grip_cap, guard, trig] + gpan, 'k7_grip')

# ---------------------------------------------------------------- buffer tube, castle nut, skeleton stock
TZ = -0.004
tube = group([cy('tube', 0.0145, 0.120, 'Y', (0, -0.168, TZ), cera, None, 40, 0.0008, 2),
              cy('castle', 0.0168, 0.008, 'Y', (0, -0.112, TZ), steel, None, 40, 0.0006, 1),
              cy('endplate', 0.0175, 0.003, 'Y', (0, -0.1065, TZ), steel, None, 40, 0.0005, 1),
              cy('qd_cup', 0.0050, 0.008, 'X', (-0.018, -0.110, TZ - 0.006), steel, None, 20, 0.0005, 1)], 'tube')
cut(tube, [cb('notch%d' % i, (0.006, 0.010, 0.006), (math.cos(i * math.pi / 4) * 0.0168, -0.112, TZ + math.sin(i * math.pi / 4) * 0.0168),
              (0, -i * math.pi / 4 + math.pi / 2, 0)) for i in range(8)], 'castle')
# skeleton stock as a frame of members so the two triangular openings always read
housing = prismx('stk_housing', [(-0.172, 0.018), (-0.300, 0.023), (-0.334, 0.030), (-0.338, 0.020), (-0.334, -0.022),
                                 (-0.172, -0.024)], 0.038, 0.0, poly_tan, 0.0030, S3)
cut(housing, [cprismx('slot1', [(-0.196, 0.004), (-0.292, 0.008), (-0.292, -0.010), (-0.196, -0.014)], 0.006, 0.0195),
              cprismx('slot2', [(-0.196, 0.004), (-0.292, 0.008), (-0.292, -0.010), (-0.196, -0.014)], 0.006, -0.0195),
              cprismx('cheek', [(-0.212, 0.021), (-0.300, 0.026), (-0.300, 0.022), (-0.212, 0.017)], 0.050)], 'stk', 0.0008)
butt = prismx('stk_butt', [(-0.322, 0.000), (-0.338, 0.000), (-0.338, -0.084), (-0.330, -0.092), (-0.318, -0.090), (-0.320, -0.040)],
              0.036, 0.0, poly_tan, 0.0030, S3)
diag = sweep('stk_diag', [(-0.182, -0.022), (-0.240, -0.052), (-0.300, -0.084), (-0.322, -0.090)], 0.0165, 0.0055, poly_tan, 0.0025, S3)
mid = sweep('stk_mid', [(-0.262, -0.020), (-0.266, -0.040), (-0.270, -0.066)], 0.0150, 0.0050, poly_tan, 0.0025, S3)
lever = bx('stk_lever', (0.012, 0.026, 0.006), (0, -0.196, -0.029), poly_tan, 0.0015, 2)
stk = group([housing, butt, diag, mid], 'stk_body')
pad = prismx('stk_pad', [(-0.338, 0.026), (-0.338, -0.084), (-0.350, -0.086), (-0.352, -0.050), (-0.352, 0.000), (-0.350, 0.028)],
             0.044, 0.0, pad_rub, 0.0030, S3)
parts['stock'] = group([tube, stk, lever, pad], 'k7_stock')

# ---------------------------------------------------------------- handguard, octagonal, M-LOK slots, rails
hg_len = Y_HG1 - Y_UP1
oct_ = [(-0.013, RAIL_Z), (0.013, RAIL_Z), (0.0205, 0.022), (0.0205, -0.020), (0.013, -0.029), (-0.013, -0.029),
        (-0.0205, -0.020), (-0.0205, 0.022)]
hg = kl.prism('hg_main', oct_, hg_len, (0, Y_UP1, 0), cera_hg, 0.0012, S3)
hc = []
for i in range(6):
    y = Y_UP1 + 0.040 + i * 0.040
    for sx in (-1, 1):
        if True:
            hc.append(cb('ml_s%d_%d' % (i, sx), (0.010, 0.030, 0.0075), (sx * 0.0205, y, -0.002)))
    hc.append(cb('ml_b%d' % i, (0.0075, 0.030, 0.010), (0, y, -0.029)))
    for sx in (-1, 1):
        hc.append(cb('ml_d%d_%d' % (i, sx), (0.008, 0.018, 0.008), (sx * 0.0175, y, 0.027), (0, sx * math.radians(45), 0)))
cut(hg, hc, 'hg', 0.0004)
cap = cy('hg_cap', 0.0185, 0.006, 'Y', (0, Y_HG1 + 0.002, 0.0), cera_hg, None, 8, 0.0010, 2)
rot_apply(cap, (0, math.radians(22.5), 0), (0, 0, 0))
screws = []
for sx in (-1, 1):
    for k in range(2):
        screws.append(cy('hg_screw%d%d' % (sx, k), 0.0026, 0.002, 'X', (sx * 0.0212, Y_UP1 + 0.012, 0.008 - k * 0.020), steel, None, 6, 0.0002, 1))
side_rails = []
for sx, nm in ((1, 'r'), (-1, 'l')):
    r = kl.picatinny('rail_side_' + nm, 0.071, (0, 0, 0), steel)
    rot_apply(r, (0, sx * math.pi / 2, 0), (sx * 0.0205, 0.300, -0.003))
    side_rails.append(r)
rb = kl.picatinny('rail_bottom', 0.112, (0, 0, 0), steel)
rot_apply(rb, (0, math.pi, 0), (0, 0.270, -0.029))
qd = [bx('hg_qd', (0.006, 0.014, 0.008), (-0.019, 0.370, -0.020), steel, 0.0006, 1),
      cy('hg_qd_cup', 0.0045, 0.006, 'X', (-0.0225, 0.370, -0.020), steel, None, 16, 0.0004, 1)]
parts['handguard'] = group([hg, cap] + screws + side_rails + [rb] + qd, 'k7_handguard')

# ---------------------------------------------------------------- top rail: one piece over the upper and handguard
rail = kl.picatinny('top_rail', Y_HG1 - Y_UP0 - 0.004, (0, Y_UP0 + 0.002, RAIL_Z), steel)
buis = [bx('buis_r_base', (0.022, 0.018, 0.006), (0, -0.092, RAIL_TOP + 0.003), steel, 0.0006, 1),
        bx('buis_r_leaf', (0.018, 0.024, 0.004), (0, -0.090, RAIL_TOP + 0.008), steel, 0.0006, 1, (math.radians(-6), 0, 0)),
        cy('buis_r_knob', 0.0040, 0.005, 'X', (0.0130, -0.092, RAIL_TOP + 0.004), steel, None, 16, 0.0003, 1),
        bx('buis_f_base', (0.022, 0.016, 0.006), (0, 0.372, RAIL_TOP + 0.003), steel, 0.0006, 1),
        bx('buis_f_leaf', (0.014, 0.022, 0.004), (0, 0.374, RAIL_TOP + 0.008), steel, 0.0006, 1, (math.radians(6), 0, 0))]
parts['rail'] = group([rail] + buis, 'k7_rail')

# charging handle T at the rear top
parts['charging'] = group([bx('ch_bar', (0.014, 0.024, 0.006), (0, Y_UP0 - 0.006, 0.026), steel, 0.0008, 1),
                           bx('ch_t', (0.044, 0.008, 0.008), (0, Y_UP0 - 0.016, 0.026), steel, 0.0012, 2),
                           bx('ch_latch', (0.010, 0.010, 0.006), (-0.017, Y_UP0 - 0.012, 0.027), steel, 0.0010, 1)], 'k7_charging')

# ---------------------------------------------------------------- barrel and slotted muzzle device
MZ0 = Y_HG1 + 0.004
mz_len = 0.064
bar = cy('barrel', 0.0092, 0.050, 'Y', (0, Y_HG1 + 0.022, 0), steel, None, 32, 0.0006, 1)
gas = cy('barrel_shoulder', 0.0110, 0.006, 'Y', (0, MZ0 + 0.040, 0), steel, None, 32, 0.0006, 1)
mz = group([cy('mz_collar', 0.0118, 0.010, 'Y', (0, MZ0 + 0.048, 0), steel, None, 32, 0.0008, 2),
            cy('mz_body', 0.0132, mz_len - 0.016, 'Y', (0, MZ0 + 0.053 + (mz_len - 0.016) / 2, 0), steel, None, 32, 0.0008, 2),
            cy('mz_crown', 0.0132, 0.006, 'Y', (0, MZ0 + 0.053 + mz_len - 0.016 + 0.003, 0), steel, 0.0110, 32, 0.0008, 2)], 'mz')
mcut = [cc('mz_bore', 0.0050, 0.040, 'Y', (0, MZ0 + 0.053 + mz_len - 0.016, 0), 24)]
for k in range(6):
    a = k * math.pi / 3 + math.pi / 6
    mcut.append(cb('mz_slot%d' % k, (0.0040, 0.032, 0.030), (math.cos(a) * 0.0135, MZ0 + 0.080, math.sin(a) * 0.0135), (0, -a, 0)))
for k in range(2):
    mcut.append(cb('mz_flat%d' % k, (0.004, 0.010, 0.030), ((1 - 2 * k) * 0.0135, MZ0 + 0.048, 0)))
cut(mz, mcut, 'mz', 0.0003)
parts['muzzle'] = group([bar, gas, mz], 'k7_barrel')
MUZZLE_TIP = (0.0, MZ0 + 0.053 + mz_len - 0.016 + 0.006, 0.0)

# ---------------------------------------------------------------- STANAG 30 round magazine, curved forward
R_MAG = 0.58; L_MAG = 0.170; MY0 = 0.0415; MZT = -0.050


def mag_path(s):
    a = s / R_MAG
    return MY0 + R_MAG * (1 - math.cos(a)), MZT - R_MAG * math.sin(a), a


N = 14
pts = [mag_path(L_MAG * i / N)[:2] for i in range(N + 1)]
mag = sweep('mag_body', pts, 0.0113, 0.0300, mag_mat, 0.0018, S3)
ribs = []
for sx in (-1, 1):
    for off in (-0.012, 0.010):
        rp = [mag_path(0.040 + 0.110 * i / 8)[:2] for i in range(9)]
        ribs.append(sweep('mrib_%d_%d' % (sx, int(off * 1000)), rp, 0.0009, 0.0024, mag_mat, 0.0006, 1, xoff=sx * 0.0115, noff=off))
base = sweep('mag_base', [mag_path(L_MAG + 0.012 * i / 4)[:2] for i in range(5)], 0.0132, 0.0335, poly, 0.0020, S3)
cy_, cz_, a = mag_path(L_MAG + 0.006)
tab = bx('mag_tab', (0.020, 0.006, 0.008), (0, cy_ + 0.034 * math.cos(a), cz_ + 0.034 * math.sin(a) - 0.002), poly, 0.0015, 2, (a, 0, 0))
catch = bx('mag_catch', (0.004, 0.010, 0.004), (0.0118, 0.044, -0.058), mag_mat, 0.0005, 1)
parts['mag'] = group([mag, base, tab, catch] + ribs, 'k7_magazine')

# ---------------------------------------------------------------- holographic sight (boxy hood, armored, original design)
SZ = RAIL_TOP
SY = 0.018
hood_cz = SZ + 0.031
sight = [bx('hs_base', (0.034, 0.090, 0.012), (0, SY, SZ + 0.006), sight_mat, 0.0015, S3),
         bx('hs_clamp', (0.005, 0.040, 0.012), (0.0190, SY - 0.010, SZ + 0.002), steel, 0.0006, 1),
         cy('hs_lever', 0.0045, 0.006, 'X', (0.0235, SY - 0.010, SZ + 0.004), steel, None, 20, 0.0004, 1),
         bx('hs_batt', (0.030, 0.034, 0.010), (0, SY - 0.030, SZ + 0.017), sight_mat, 0.0018, S3)]
hood = bx('hs_hood', (0.044, 0.056, 0.042), (0, SY + 0.010, hood_cz), sight_mat, 0.0030, S3)
cut(hood, [cb('hs_window', (0.032, 0.10, 0.027), (0, SY + 0.010, hood_cz + 0.002)),
           cb('hs_chamf_l', (0.02, 0.10, 0.02), (-0.0285, SY + 0.010, hood_cz + 0.0265), (0, math.radians(45), 0)),
           cb('hs_chamf_r', (0.02, 0.10, 0.02), (0.0285, SY + 0.010, hood_cz + 0.0265), (0, math.radians(-45), 0))], 'hood', 0.0008)
cut(hood, [cb('hs_side_l', (0.002, 0.040, 0.016), (-0.0222, SY + 0.010, hood_cz - 0.006)),     # side panel recesses
           cb('hs_side_r', (0.002, 0.040, 0.016), (0.0222, SY + 0.010, hood_cz - 0.006)),
           cb('hs_top_rib', (0.010, 0.060, 0.002), (0, SY + 0.010, hood_cz + 0.021))], 'hood2', 0.0004)
for sx in (-1, 1):
    sight.append(cy('hs_btn%d' % sx, 0.0042, 0.004, 'Y', (sx * 0.009, SY - 0.048, SZ + 0.016), poly, None, 20, 0.0005, 1))
    sight.append(bx('hs_ear%d' % sx, (0.004, 0.030, 0.010), (sx * 0.0238, SY + 0.018, hood_cz + 0.012), sight_mat, 0.0010, 2))
sight.append(cy('hs_knob', 0.0060, 0.006, 'X', (-0.0245, SY + 0.012, hood_cz - 0.010), poly, None, 24, 0.0008, 2))
sight.append(cy('hs_knob2', 0.0048, 0.005, 'X', (-0.0242, SY + 0.028, hood_cz - 0.010), poly, None, 24, 0.0008, 2))
sight.append(bx('hs_lip', (0.044, 0.006, 0.006), (0, SY + 0.040, hood_cz + 0.020), sight_mat, 0.0015, 2))
parts['sight'] = group(sight + [hood], 'k7_sight')
parts['glass'] = group([bx('hs_glass_f', (0.031, 0.0016, 0.026), (0, SY + 0.034, hood_cz + 0.002), glass, 0, 1),
                        bx('hs_glass_r', (0.031, 0.0016, 0.026), (0, SY - 0.012, hood_cz + 0.002), glass, 0, 1)], 'k7_glass')
# reticle: thin emissive ring and dot inside the front pane
bpy.ops.mesh.primitive_torus_add(major_radius=0.0060, minor_radius=0.00028, major_segments=48, minor_segments=6,
                                 location=(0, SY + 0.0335, hood_cz + 0.002), rotation=(math.pi / 2, 0, 0))
reticle_mat = bpy.data.materials.new('k7_reticle'); reticle_mat.use_nodes = True
_r = reticle_mat.node_tree.nodes['Principled BSDF']
_r.inputs['Base Color'].default_value = (0.02, 0.0, 0.0, 1); _r.inputs['Emission Color'].default_value = (1.0, 0.05, 0.03, 1); _r.inputs['Emission Strength'].default_value = 6.0
ret = bpy.context.object; ret.name = 'hs_reticle_ring'; ret.data.materials.append(reticle_mat)
dot = cy('hs_reticle_dot', 0.0006, 0.0004, 'Y', (0, SY + 0.0335, hood_cz + 0.002), reticle_mat, None, 12, 0, 1)
parts['reticle'] = group([ret, dot], 'k7_reticle')
EYE = (0.0, SY - 0.010, hood_cz + 0.002)

# ---------------------------------------------------------------- ammo counter screen on the left of the upper
scr = [bx('ac_frame', (0.004, 0.030, 0.016), (-0.0165, -0.052, 0.014), sight_mat, 0.0008, 2),
       bx('ac_glass', (0.0012, 0.024, 0.011), (-0.0186, -0.052, 0.014), screen, 0.0002, 1)]
parts['counter'] = group(scr, 'k7_counter')
try:
    bpy.ops.object.text_add(location=(-0.0194, -0.044, 0.0105), rotation=(math.pi / 2, 0, -math.pi / 2))
    t = bpy.context.object; t.data.body = '30'; t.data.size = 0.0095; t.data.extrude = 0.0001
    t.data.align_x = 'LEFT'
    bpy.ops.object.convert(target='MESH')
    t.data.materials.append(digits)
    parts['digits'] = group([t], 'k7_counter_digits')
except Exception as e:
    print('TEXT SKIP', e)
# engraving on the lower, cut into the magwell side
try:
    bpy.ops.object.text_add(location=(0.0158, 0.012, -0.066), rotation=(math.pi / 2, 0, math.pi / 2))
    t = bpy.context.object; t.data.body = 'K7  5.56'; t.data.size = 0.0052; t.data.extrude = 0.0006
    bpy.ops.object.convert(target='MESH'); cut(parts['lower'], [t], 'eng', 0)
except Exception as e:
    print('ENGRAVE SKIP', e)

# ---------------------------------------------------------------- shading pass: sharp edges by angle + weighted normals
# Boolean cuts leave long n-gons that smear smooth shading; marking edges over 32 degrees sharp keeps flats flat.
import bmesh as _bm
for o in [o for o in bpy.context.scene.objects if o.type == 'MESH']:
    b = _bm.new(); b.from_mesh(o.data)
    for e in b.edges:
        if len(e.link_faces) == 2 and e.calc_face_angle(0.0) > math.radians(32):
            e.smooth = False
    b.to_mesh(o.data); b.free()
    o.data.shade_smooth()
    for e in o.data.edges:
        pass
    m = o.modifiers.new('kwn2', 'WEIGHTED_NORMAL'); m.keep_sharp = True; m.weight = 50
    kl._select([o]); bpy.ops.object.modifier_apply(modifier=m.name)

# ---------------------------------------------------------------- info
objs = [o for o in bpy.context.scene.objects if o.type == 'MESH']
dg = bpy.context.evaluated_depsgraph_get()
tris = {}
for o in objs:
    me = o.evaluated_get(dg).to_mesh(); me.calc_loop_triangles(); tris[o.name] = len(me.loop_triangles); o.evaluated_get(dg).to_mesh_clear()
P = [o.matrix_world @ Vector(c) for o in objs for c in o.bound_box]
mn = Vector((min(p[i] for p in P) for i in range(3))); mx = Vector((max(p[i] for p in P) for i in range(3)))
info = dict(name='K7 carbine', tris_total=sum(tris.values()), tris=tris, bbox_min=[round(v, 4) for v in mn], bbox_max=[round(v, 4) for v in mx],
            length_cm=round((mx.y - mn.y) * 100, 1), height_cm=round((mx.z - mn.z) * 100, 1), width_cm=round((mx.x - mn.x) * 100, 1),
            sockets={'muzzle_tip': MUZZLE_TIP, 'sight_eye': EYE, 'hand_r': (0.0, -0.090, -0.075), 'hand_l': (0.0, 0.290, -0.032),
                     'mag': (0.0, MY0, MZT), 'eject': (0.017, 0.030, 0.004)},
            units='meters, Blender Z up, +Y forward (muzzle), +X right, origin on the bore at the magwell')
print('K7_INFO', json.dumps(info))
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(A.out, 'k7_carbine.blend'))
gun_objs = list(objs)
center = (mn + mx) / 2


# ---------------------------------------------------------------- Cycles setup
def setup_gpu(samples):
    sc = bpy.context.scene
    sc.render.engine = 'CYCLES'
    sc.cycles.device = 'GPU'
    pr = bpy.context.preferences.addons['cycles'].preferences
    for typ in ('OPTIX', 'CUDA'):
        try:
            pr.compute_device_type = typ; pr.get_devices()
            ok = False
            for d in pr.devices:
                d.use = (d.type == typ); ok = ok or d.use
            if ok:
                print('GPU backend', typ); break
        except Exception as e:
            print('backend fail', typ, e)
    sc.cycles.samples = samples
    sc.cycles.use_denoising = True
    try:
        sc.cycles.denoiser = 'OPTIX'
    except Exception:
        pass


# ---------------------------------------------------------------- renders: concrete slab, moody key, team rim
def area(name, loc, energy, size, color=(1, 1, 1), tgt=None, shape='RECTANGLE', sy=None):
    sc = bpy.context.scene
    d = bpy.data.lights.new(name, 'AREA'); d.energy = energy; d.size = size; d.color = color
    if sy:
        d.shape = shape; d.size_y = sy
    o = bpy.data.objects.new(name, d); sc.collection.objects.link(o); o.location = loc
    o.rotation_euler = ((tgt or center) - Vector(loc)).to_track_quat('-Z', 'Y').to_euler()
    return o


if A.render:
    setup_gpu(A.samples)
    sc = bpy.context.scene
    sc.view_settings.view_transform = 'AgX'
    try:
        sc.view_settings.look = 'AgX - Medium High Contrast'
    except Exception:
        pass
    sc.render.film_transparent = False
    sc.render.image_settings.file_format = 'PNG'
    w = bpy.data.worlds.new('dark'); sc.world = w; w.use_nodes = True
    bg = w.node_tree.nodes['Background']; bg.inputs['Color'].default_value = (0.012, 0.014, 0.018, 1); bg.inputs['Strength'].default_value = 1.0
    floor_z = mn.z - 0.0005
    # concrete slab with a worn edge, like the concept table
    slab = kl.box('slab', (1.6, 1.0, 0.08), (0, 0.10, floor_z - 0.04), kl.material('concrete', 'slab_concrete', color=(0.030, 0.031, 0.033)), (0, 0, 0), 0.006, 3)
    LG = A.light
    rim_col = {'red': (1.0, 0.18, 0.15), 'blue': (0.25, 0.45, 1.0)}.get(A.team, (1.0, 0.86, 0.70))
    area('key', center + Vector((0.45, -0.55, 1.00)), 26 * LG, 1.0, (1.0, 0.97, 0.93))
    area('kick', center + Vector((1.10, 0.20, 0.25)), 6 * LG, 1.4, (0.95, 0.97, 1.0))
    area('fill', center + Vector((-0.9, -0.2, 0.45)), 3 * LG, 1.6, (0.70, 0.80, 1.0))
    area('rim_team', center + Vector((-0.25, 1.15, 0.30)), 14 * LG, 0.35, rim_col, tgt=center + Vector((0, 0.25, 0)))
    area('rim_top', center + Vector((-0.20, 0.60, 0.90)), 8 * LG, 0.8, (0.9, 0.95, 1.0))
    # lay the gun on the slab: rotate the whole rifle onto its left side slightly, like resting on the mag and stock
    root = bpy.data.objects.new('gun_root', None); sc.collection.objects.link(root)
    for o in gun_objs:
        o.parent = root
    cam_d = bpy.data.cameras.new('cam'); cam = bpy.data.objects.new('cam', cam_d); sc.collection.objects.link(cam); sc.camera = cam
    cam_d.sensor_width = 36.0
    cam_d.dof.use_dof = True
    rdir = os.path.join(A.out, 'renders'); os.makedirs(rdir, exist_ok=True)

    def shoot(name, direction, lens, tgt, fill, w_px, h_px, fstop=4.0, show_slab=True, focus=None, pts=None):
        slab.hide_render = not show_slab
        sc.render.resolution_x = w_px; sc.render.resolution_y = h_px; sc.render.resolution_percentage = 100
        d = Vector(direction).normalized()
        cam_d.lens = lens
        fwd = -d
        q = fwd.to_track_quat('-Z', 'Y'); rot = q.to_matrix()
        right, upv = rot @ Vector((1, 0, 0)), rot @ Vector((0, 1, 0))
        tx = 18.0 / lens; ty = tx * h_px / w_px
        dist = 0.0
        for p in (pts or P):
            v = p - tgt
            x, y, z = v.dot(right), v.dot(upv), v.dot(-fwd)
            dist = max(dist, abs(x) / (fill * tx) + z, abs(y) / (fill * ty) + z)
        cam.location = tgt + d * dist
        cam.rotation_euler = q.to_euler()
        cam_d.clip_start = 0.01; cam_d.clip_end = 30
        cam_d.dof.focus_distance = (Vector(focus or tgt) - cam.location).length
        cam_d.dof.aperture_fstop = fstop
        path = os.path.join(rdir, 'k7_%s_%s.png' % (name, A.team))
        sc.render.filepath = path
        t1 = time.time()
        bpy.ops.render.render(write_still=True)
        print('RENDERED', path, round(time.time() - t1, 1), 's')

    V = A.views.split(',')
    R = A.res
    if 'hero' in V:
        shoot('hero', (0.92, 0.55, 0.48), 70, center, 0.88, R, R * 9 // 16, 5.6)
    if 'side' in V:
        shoot('side', (1.0, 0.0, 0.06), 100, center, 0.92, R, R * 9 // 16, 11.0)
    if 'detail' in V:
        shoot('detail', (0.85, 0.25, 0.30), 100, Vector((0.0, -0.01, 0.0)), 0.95, R, R * 9 // 16, 2.8, focus=(0.016, 0.03, 0.004), pts=[p for p in P if -0.13 < p.y < 0.12 and p.z > -0.09])
    if 'fp' in V:
        # roughly the player's view: behind and above the stock, slightly right
        shoot('fp', (0.10, -1.0, 0.16), 28, Vector((0.0, 0.10, 0.03)), 0.95, R, R * 9 // 16, 8.0, show_slab=False)
    if 'table' in V:
        # concept angle: right side, elevated, muzzle to the right, rifle lying on the slab
        root.rotation_euler = (0, math.radians(-90), 0)
        root.location = (0, 0, floor_z + 0.0175 - (mn.z - floor_z) * 0 - 0.0)
        bpy.context.view_layer.update()
        Q = [o.matrix_world @ Vector(c) for o in gun_objs for c in o.bound_box]
        lowx = min(p.z for p in Q)
        root.location.z += floor_z - lowx + 0.0002
        bpy.context.view_layer.update()
        Q = [o.matrix_world @ Vector(c) for o in gun_objs for c in o.bound_box]
        c2 = Vector((sum(p.x for p in Q) / len(Q), sum(p.y for p in Q) / len(Q), sum(p.z for p in Q) / len(Q)))
        P[:] = Q
        shoot('table', (0.62, 0.18, 1.0), 50, c2, 0.86, R, R * 9 // 16, 4.0, focus=c2)
        root.rotation_euler = (0, 0, 0); root.location = (0, 0, 0)
        bpy.context.view_layer.update()
        P[:] = [o.matrix_world @ Vector(c) for o in gun_objs for c in o.bound_box]
    for o in gun_objs:
        mw = o.matrix_world.copy(); o.parent = None; o.matrix_world = mw
    print('RENDERS DONE', round(time.time() - T0, 1), 's')

# ---------------------------------------------------------------- bake textures and export a GLB for Unreal
if A.bake:
    for n in [o.name for o in bpy.context.scene.objects if o.name in ('slab',) or o.type in ('LIGHT', 'CAMERA', 'EMPTY')]:
        bpy.data.objects.remove(bpy.data.objects[n], do_unlink=True)
    kl.setup_cycles(samples=32, cpu=False, res=A.tex)
    tdir = os.path.join(A.out, 'tex'); os.makedirs(tdir, exist_ok=True)
    big = {'k7_upper', 'k7_lower', 'k7_handguard', 'k7_stock', 'k7_rail'}
    no_bake = {'k7_glass', 'k7_reticle', 'k7_counter_digits'}
    fallback = bpy.data.materials['k7_cerakote']
    baked = {}
    for o in list(gun_objs):
        if o.name in no_bake or o.name not in bpy.context.scene.objects:
            continue
        res = A.tex if o.name in big else A.tex // 2
        for sl in o.material_slots:
            if sl.material is None:
                sl.material = fallback
        kl.uv_unwrap(o, 'smart', res)
        t1 = time.time()
        paths = kl.bake_maps(o, None, res, tdir, o.name, team=A.team)
        kl.build_export_material(o, o.name, paths)
        baked[o.name] = {'res': res, 'maps': {k: os.path.basename(v) for k, v in paths.items()}}
        print('BAKED', o.name, res, round(time.time() - t1, 1), 's')
    # team strip ships neutral white emissive so the engine tints it per team
    s = bpy.data.objects.get('k7_strip')
    if s:
        m = bpy.data.materials.new('k7_team_strip_export'); m.use_nodes = True
        b = m.node_tree.nodes['Principled BSDF']
        b.inputs['Base Color'].default_value = (0.8, 0.8, 0.8, 1); b.inputs['Roughness'].default_value = 0.3
        b.inputs['Emission Color'].default_value = (1, 1, 1, 1); b.inputs['Emission Strength'].default_value = 1.0
        s.data.materials.clear(); s.data.materials.append(m)
    for nm in ('k7_reticle', 'k7_counter_digits'):
        o = bpy.data.objects.get(nm)
        if o:
            m = o.data.materials[0]
            b = m.node_tree.nodes['Principled BSDF']
            b.inputs['Emission Color'].default_value = (1, 1, 1, 1); b.inputs['Emission Strength'].default_value = 1.0
    exp = [o for o in bpy.context.scene.objects if o.type == 'MESH']
    kl._select(exp)
    glb = os.path.join(A.out, 'k7_carbine.glb')
    bpy.ops.export_scene.gltf(filepath=glb, export_format='GLB', use_selection=True, export_apply=True, export_yup=True,
                              export_texcoords=True, export_normals=True, export_tangents=True, export_materials='EXPORT',
                              export_image_format='AUTO', export_cameras=False, export_lights=False, export_extras=True,
                              export_animations=False, export_vertex_color='NONE')
    info['glb'] = os.path.basename(glb)
    info['baked'] = baked
    info['export_axes'] = 'glTF: +Y up, muzzle along -Z, meters'
    json.dump(info, open(os.path.join(A.out, 'k7_carbine.json'), 'w'), indent=1)
    print('EXPORTED', glb, round(time.time() - T0, 1), 's')
print('K7 DONE', round(time.time() - T0, 1), 's')
