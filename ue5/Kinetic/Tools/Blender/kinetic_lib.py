"""KINETIC Blender helper library. Realistic, clean, modular, socketed. Runs inside Blender (bpy).

    import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    import kinetic_lib as kl
    A = kl.args()      # --out DIR --res 512|1024|2048 --cpu --team red|blue|neutral --agent NAME --no-preview
    kl.reset()
    ... build with kl.box / kl.cyl / kl.prism / kl.picatinny and kl.material(...), kl.finalize_part(...), kl.export_part(...)

Units are meters. Blender is Z up with +Y forward for guns and characters. The glTF exporter converts to +Y up, so in Godot
forward is -Z. Look: realistic proportions, clean Mirror's Edge style forms, PBR maps, subtle wear.
"""
import bpy, bmesh, sys, os, json, math, time, argparse, subprocess, shutil
from mathutils import Vector, Matrix
import numpy as np
import kinetic_mats as km

# Weapon space: origin at the middle of the receiver by the trigger, +Y forward (muzzle), +Z up, +X right. Meters.
STANDARD_SOCKETS = {
    'socket_barrel':      (0.0, 0.135, 0.040),
    'socket_handguard':   (0.0, 0.135, 0.040),
    'socket_optic':       (0.0, 0.020, 0.078),
    'socket_mag':         (0.0, 0.035, 0.000),
    'socket_grip':        (0.0, -0.060, -0.010),
    'socket_stock':       (0.0, -0.115, 0.030),
    'socket_underbarrel': (0.0, 0.320, 0.010),
    'socket_muzzle':      (0.0, 0.503, 0.040),
}
SLOT_MOUNT = {'barrel': 'socket_barrel', 'handguard': 'socket_handguard', 'optic': 'socket_optic', 'mag': 'socket_mag',
              'grip': 'socket_grip', 'stock': 'socket_stock', 'underbarrel': 'socket_underbarrel', 'muzzle': 'socket_muzzle'}
# Duet's 19 bone skeleton (godot/scripts/character/soldier_body.gd): [bone, parent, rest offset in GODOT coords]
HUMANOID_BONES = [
    ('Hips', '', (0, 0.95, 0)), ('Spine', 'Hips', (0, 0.12, 0)), ('Chest', 'Spine', (0, 0.2, 0)),
    ('Neck', 'Chest', (0, 0.25, 0)), ('Head', 'Neck', (0, 0.1, 0)),
    ('LeftShoulder', 'Chest', (-0.06, 0.2, 0)), ('LeftUpperArm', 'LeftShoulder', (-0.14, 0, 0)),
    ('LeftLowerArm', 'LeftUpperArm', (0, -0.28, 0)), ('LeftHand', 'LeftLowerArm', (0, -0.26, 0)),
    ('RightShoulder', 'Chest', (0.06, 0.2, 0)), ('RightUpperArm', 'RightShoulder', (0.14, 0, 0)),
    ('RightLowerArm', 'RightUpperArm', (0, -0.28, 0)), ('RightHand', 'RightLowerArm', (0, -0.26, 0)),
    ('LeftUpperLeg', 'Hips', (-0.1, -0.05, 0)), ('LeftLowerLeg', 'LeftUpperLeg', (0, -0.42, 0)),
    ('LeftFoot', 'LeftLowerLeg', (0, -0.42, 0)), ('RightUpperLeg', 'Hips', (0.1, -0.05, 0)),
    ('RightLowerLeg', 'RightUpperLeg', (0, -0.42, 0)), ('RightFoot', 'RightLowerLeg', (0, -0.42, 0)),
]
PREVIEW_DIR_DEFAULT = r'C:\Users\ethan\kinetic-refs\hub-logs\blender\previews'
_HI = False
LO_SEGS, HI_SEGS = 2, 6
BEVEL_W = 0.0012
ARGS = None


def args(extra=None):
    global ARGS
    argv = sys.argv
    a = argv[argv.index('--') + 1:] if '--' in argv else []
    p = argparse.ArgumentParser()
    p.add_argument('--out', default=os.path.join(os.path.expanduser('~'), 'kinetic-blender-out'))
    p.add_argument('--res', type=int, default=1024, choices=[256, 512, 1024, 2048])
    p.add_argument('--samples', type=int, default=24)
    p.add_argument('--cpu', action='store_true')
    p.add_argument('--no-bake', action='store_true')
    p.add_argument('--no-preview', action='store_true')
    p.add_argument('--team', default='neutral', choices=['neutral', 'red', 'blue'])
    p.add_argument('--agent', default=os.environ.get('KINETIC_AGENT', 'script'))
    p.add_argument('--preview-dir', default=os.environ.get('KINETIC_PREVIEW_DIR', PREVIEW_DIR_DEFAULT))
    if extra:
        extra(p)
    ARGS, _ = p.parse_known_args(a)
    return ARGS


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    sc.unit_settings.system = 'METRIC'
    sc.unit_settings.scale_length = 1.0


# ---- primitives -----------------------------------------------------------------------------------
def _link(name, bm, loc=(0, 0, 0), rot=(0, 0, 0)):
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    ob.location = loc
    ob.rotation_euler = rot
    return ob


def _mat(ob, mat):
    if mat is not None:
        ob.data.materials.append(mat)
    return ob


def box(name, size, loc=(0, 0, 0), mat=None, rot=(0, 0, 0), bevel=None, segs=None):
    """Box with full dimensions size=(x,y,z) in meters, centered at loc."""
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.scale(bm, vec=Vector(size), verts=bm.verts)
    return finish(_mat(_link(name, bm, loc, rot), mat), bevel, segs)


def cyl(name, r, length, axis='Y', loc=(0, 0, 0), mat=None, r2=None, verts=32, bevel=None, segs=None):
    """Cylinder or cone frustum along axis X, Y or Z. r2 is the radius at the +axis end."""
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=verts, radius1=r, radius2=(r if r2 is None else r2), depth=length)
    rot = {'Z': (0, 0, 0), 'Y': (-math.pi / 2, 0, 0), 'X': (0, math.pi / 2, 0)}[axis]
    return finish(_mat(_link(name, bm, loc, rot), mat), bevel, segs)


def prism(name, profile_xz, depth, loc=(0, 0, 0), mat=None, bevel=None, segs=None):
    """Extrude a 2D profile (list of (x, z) points) along +Y by depth."""
    bm = bmesh.new()
    vs = [bm.verts.new((x, 0.0, z)) for x, z in profile_xz]
    f = bm.faces.new(vs)
    r = bmesh.ops.extrude_face_region(bm, geom=[f])
    verts = [e for e in r['geom'] if isinstance(e, bmesh.types.BMVert)]
    bmesh.ops.translate(bm, vec=(0, depth, 0), verts=verts)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return finish(_mat(_link(name, bm, loc), mat), bevel, segs)


def picatinny(name, length, loc=(0, 0, 0), mat=None, width=0.0212, height=0.0075, pitch=0.01016, slot=0.0053):
    """MIL-STD-1913 style rail with real slot pitch. loc is the start of the rail at the base."""
    objs = [box(name + '_base', (width * 0.62, length, height * 0.45), (loc[0], loc[1] + length / 2, loc[2] + height * 0.225), mat)]
    for i in range(int(length / pitch)):
        objs.append(box('%s_t%d' % (name, i), (width, pitch - slot, height * 0.55), (loc[0], loc[1] + pitch * (i + 0.5), loc[2] + height * 0.72), mat, bevel=0.0005, segs=1))
    return join(objs, name)


def _select(objs, active=None):
    bpy.ops.object.select_all(action='DESELECT')
    for o in objs:
        o.select_set(True)
    if active is not None:
        bpy.context.view_layer.objects.active = active
    elif objs:
        bpy.context.view_layer.objects.active = objs[0]


def join(objs, name):
    if len(objs) > 1:
        _select(objs)
        bpy.ops.object.join()
    ob = bpy.context.view_layer.objects.active if len(objs) > 1 else objs[0]
    _select([ob])
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    ob.name = name
    ob.data.name = name
    return ob


def apply_transforms(ob):
    _select([ob])
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)


def _apply_mod(ob, m):
    _select([ob])
    bpy.ops.object.modifier_apply(modifier=m.name)


def finish(ob, bevel=None, segs=None, smooth=True):
    """Bevel (machined edges) plus weighted normals. In high poly mode the bevel is rounder and denser."""
    apply_transforms(ob)
    w = BEVEL_W if bevel is None else bevel
    s = (HI_SEGS if _HI else LO_SEGS) if segs is None else segs
    if w > 0:
        m = ob.modifiers.new('kbev', 'BEVEL')
        m.width = w
        m.segments = s
        m.limit_method = 'ANGLE'
        m.angle_limit = math.radians(30)
        _apply_mod(ob, m)
    if smooth:
        ob.data.shade_smooth()
        m = ob.modifiers.new('kwn', 'WEIGHTED_NORMAL')
        m.keep_sharp = True
        m.weight = 50
        _apply_mod(ob, m)
    return ob


def lowhigh(build_fn):
    """Run build_fn() twice: game mesh and a rounder high poly twin used only for baking. Returns (low_objs, high_objs)."""
    global _HI
    _HI = False
    low = list(build_fn())
    _HI = True
    high = list(build_fn())
    _HI = False
    return low, high


# ---- parts, sockets, characters -------------------------------------------------------------------
def _to_godot(v):
    return [round(v[0], 5), round(v[2], 5), round(-v[1], 5)]


def finalize_part(objs, part_id, kit, slot, mount=None, provides=None, order=0, stats=None, high=None, kind='weapon', tags=None):
    """Join objs into one mesh named part_id, move its pivot to the mount point and add socket empties.
    mount: socket name from STANDARD_SOCKETS this part plugs into (None for the root part). provides: {socket: weapon space
    position, or None for the standard position}. high: list of high poly twin objects for the bake."""
    ob = join(objs, part_id)
    mpos = Vector(STANDARD_SOCKETS[mount]) if mount else Vector((0, 0, 0))
    ob.data.transform(Matrix.Translation(-mpos))
    ob.location = (0, 0, 0)
    high = list(high or [])
    if len(high) > 1:
        high = [join(high, part_id + '_high')]
    for h in high:
        h.data.transform(Matrix.Translation(-mpos))
        h.location = (0, 0, 0)
    sockets = {}
    for sname, pos in (provides or {}).items():
        wp = Vector(pos) if pos is not None else Vector(STANDARD_SOCKETS[sname])
        local = wp - mpos
        e = bpy.data.objects.new(sname, None)
        e.empty_display_type = 'ARROWS'
        e.empty_display_size = 0.015
        bpy.context.scene.collection.objects.link(e)
        e.parent = ob
        e.location = local
        e['kin_socket'] = sname
        sockets[sname] = {'pos': _to_godot(local), 'rot_deg': [0, 0, 0]}
    return {'id': part_id, 'kit': kit, 'kind': kind, 'slot': slot, 'mount': mount, 'obj': ob, 'sockets': sockets,
            'order': order, 'stats': stats or {}, 'high': high, 'tags': tags or []}


def make_humanoid_armature(name='Skeleton3D', scale=1.0):
    """Duet's 19 bone skeleton. Bones point along +Y with roll 0 so the exported rest rotations are identity."""
    arm = bpy.data.armatures.new(name)
    ob = bpy.data.objects.new(name, arm)
    bpy.context.scene.collection.objects.link(ob)
    _select([ob])
    bpy.ops.object.mode_set(mode='EDIT')
    world = {}
    for b, parent, rest in HUMANOID_BONES:
        g = Vector((rest[0], -rest[2], rest[1])) * scale
        world[b] = (world[parent] + g) if parent else g
        eb = arm.edit_bones.new(b)
        eb.head = world[b]
        eb.tail = world[b] + Vector((0, 0.04 * scale, 0))
        eb.roll = 0.0
        if parent:
            eb.parent = arm.edit_bones[parent]
    bpy.ops.object.mode_set(mode='OBJECT')
    ob['kin_bone_world'] = json.dumps({k: [v[0], v[1], v[2]] for k, v in world.items()})
    return ob


def bone_world(arm_ob, bone):
    return Vector(json.loads(arm_ob['kin_bone_world'])[bone])


def skin_rigid(mesh_ob, arm_ob, bone):
    vg = mesh_ob.vertex_groups.new(name=bone)
    vg.add(list(range(len(mesh_ob.data.vertices))), 1.0, 'REPLACE')
    m = mesh_ob.modifiers.new('Armature', 'ARMATURE')
    m.object = arm_ob
    mesh_ob.parent = arm_ob


def skin_auto(mesh_ob, arm_ob):
    _select([mesh_ob, arm_ob], active=arm_ob)
    bpy.ops.object.parent_set(type='ARMATURE_AUTO')


def attach_piece(objs, bone, arm_ob, name):
    """Rigid gear piece for one bone: pivot at the bone joint, exported as node attach_<Bone>."""
    ob = join(objs, name)
    ob.data.transform(Matrix.Translation(-bone_world(arm_ob, bone)))
    ob.location = (0, 0, 0)
    ob['kin_bone'] = bone
    return ob


def decimate(ob, ratio, name):
    cp = ob.copy()
    cp.data = ob.data.copy()
    cp.name = name
    bpy.context.scene.collection.objects.link(cp)
    m = cp.modifiers.new('kdec', 'DECIMATE')
    m.ratio = ratio
    _apply_mod(cp, m)
    return cp


def tri_count(ob):
    ob.data.calc_loop_triangles()
    return len(ob.data.loop_triangles)


# ---- UV -------------------------------------------------------------------------------------------
def uv_unwrap(ob, method='smart', res=1024, margin_px=6):
    _select([ob])
    me = ob.data
    if not me.uv_layers:
        me.uv_layers.new(name='UVMap')
    me.uv_layers.active_index = 0
    bpy.ops.object.mode_set(mode='EDIT')
    bpy.ops.mesh.select_all(action='SELECT')
    if method == 'cube':
        bpy.ops.uv.cube_project(cube_size=1.0)
    else:
        bpy.ops.uv.smart_project(angle_limit=math.radians(66), island_margin=margin_px / float(res), scale_to_bounds=True)
    bpy.ops.object.mode_set(mode='OBJECT')


def assembly_uv2(ob, order=0, count=1, axis=None, jitter=0.08):
    """Nanobot assembly gradient in UV2: u (0..1) is when a fragment builds in along the part's longest axis, v is the part's
    assembly order. A dissolve shader shows fragments where u < progress."""
    me = ob.data
    uv2 = me.uv_layers.get('UV2') or me.uv_layers.new(name='UV2')
    nv = len(me.vertices)
    co = np.empty(nv * 3, dtype=np.float32)
    me.vertices.foreach_get('co', co)
    co = co.reshape(nv, 3)
    ext = co.max(axis=0) - co.min(axis=0)
    ax = int(np.argmax(ext)) if axis is None else {'X': 0, 'Y': 1, 'Z': 2}[axis]
    t = (co[:, ax] - co[:, ax].min()) / max(float(ext[ax]), 1e-6)
    rng = np.random.default_rng(7)
    t = np.clip(t * (1.0 - jitter) + rng.random(nv) * jitter, 0.0, 1.0)
    nl = len(me.loops)
    vi = np.empty(nl, dtype=np.int32)
    me.loops.foreach_get('vertex_index', vi)
    uv = np.zeros((nl, 2), dtype=np.float32)
    uv[:, 0] = t[vi]
    uv[:, 1] = (order + 0.5) / float(max(count, 1))
    uv2.data.foreach_set('uv', uv.ravel())
    me.uv_layers.active_index = 0


# ---- baking ---------------------------------------------------------------------------------------
def setup_cycles(samples=24, cpu=False, res=1024):
    sc = bpy.context.scene
    sc.render.engine = 'CYCLES'
    dev = 'CPU'
    if not cpu:
        prefs = bpy.context.preferences.addons['cycles'].preferences
        for t in ('OPTIX', 'CUDA'):
            try:
                prefs.compute_device_type = t
                prefs.get_devices()
                gpus = [d for d in prefs.devices if d.type == t]
                if gpus:
                    for d in prefs.devices:
                        d.use = (d.type == t)
                    sc.cycles.device = 'GPU'
                    dev = t
                    break
            except Exception:
                pass
    if dev == 'CPU':
        sc.cycles.device = 'CPU'
    sc.cycles.samples = samples
    sc.cycles.use_denoising = False
    b = sc.render.bake
    b.margin = max(8, res // 128)
    b.margin_type = 'EXTEND'
    b.use_clear = True
    return dev


def _new_image(name, res, srgb=False):
    img = bpy.data.images.get(name)
    if img:
        bpy.data.images.remove(img)
    img = bpy.data.images.new(name, res, res, alpha=True, float_buffer=False)
    img.colorspace_settings.name = 'sRGB' if srgb else 'Non-Color'
    return img


def _target(mat, img):
    nt = mat.node_tree
    n = nt.nodes.get('KIN_bake')
    if n is None:
        n = nt.nodes.new('ShaderNodeTexImage')
        n.name = 'KIN_bake'
    n.image = img
    for x in nt.nodes:
        x.select = False
    n.select = True
    nt.nodes.active = n


def _bake(ob, kind, img, high=None, **kw):
    for slot in ob.material_slots:
        _target(slot.material, img)
    ob.data.uv_layers.active_index = 0
    if high:
        _select(list(high) + [ob], active=ob)
        bpy.ops.object.bake(type=kind, use_selected_to_active=True, cage_extrusion=0.02, max_ray_distance=0.0, **kw)
    else:
        _select([ob])
        bpy.ops.object.bake(type=kind, use_selected_to_active=False, **kw)


def _px(img):
    a = np.empty(img.size[0] * img.size[1] * 4, dtype=np.float32)
    img.pixels.foreach_get(a)
    return a.reshape(img.size[1], img.size[0], 4)


def _set_px(img, arr):
    img.pixels.foreach_set(arr.astype(np.float32).ravel())


def _swap_on(mat, which):
    nt = mat.node_tree
    em = nt.nodes.new('ShaderNodeEmission')
    em.name = 'KIN_swap'
    if which == 'mask':
        ch = mat.get('kin_mask', '0')
        em.inputs['Color'].default_value = {'R': (1, 0, 0, 1), 'G': (0, 1, 0, 1), 'B': (0, 0, 1, 1)}.get(ch, (0, 0, 0, 1))
    elif which == 'wear':
        nt.links.new(nt.nodes['KIN_wear'].outputs[0], em.inputs['Color'])
    else:
        inp = nt.nodes['KIN_bsdf'].inputs[which]
        if inp.is_linked:
            nt.links.new(inp.links[0].from_socket, em.inputs['Color'])
        else:
            v = inp.default_value
            em.inputs['Color'].default_value = (v, v, v, 1.0)
    nt.links.new(em.outputs['Emission'], nt.nodes['KIN_out'].inputs['Surface'])


def _swap_off(mat):
    nt = mat.node_tree
    sw = nt.nodes.get('KIN_swap')
    if sw:
        nt.nodes.remove(sw)
    nt.links.new(nt.nodes['KIN_bsdf'].outputs['BSDF'], nt.nodes['KIN_out'].inputs['Surface'])


def _bake_swapped(ob, which, img):
    for slot in ob.material_slots:
        _swap_on(slot.material, which)
    try:
        _bake(ob, 'EMIT', img)
    finally:
        for slot in ob.material_slots:
            _swap_off(slot.material)


def _edge_from_normal(nrm):
    n = nrm[..., :2] * 2.0 - 1.0
    div = np.abs(np.gradient(n[..., 0], axis=1) + np.gradient(n[..., 1], axis=0))
    e = np.clip(div * 6.0, 0.0, 1.0)
    k = (e + np.roll(e, 1, 0) + np.roll(e, -1, 0) + np.roll(e, 1, 1) + np.roll(e, -1, 1)) / 5.0
    return np.clip(k * 1.5, 0.0, 1.0)


def material(preset, name, **kwargs):
    """Create a preset material from kinetic_mats and remember how, so the bake can rebuild it with the edge map."""
    mat = getattr(km, preset)(name, **kwargs)
    mat['kin_factory'] = preset + '|' + json.dumps({k: (list(v) if isinstance(v, tuple) else v) for k, v in kwargs.items()})
    return mat


def rebuild_materials(ob):
    for slot in ob.material_slots:
        mat = slot.material
        spec = mat.get('kin_factory')
        if not spec:
            continue
        preset, kw = spec.split('|', 1)
        kw = {k: (tuple(v) if isinstance(v, list) else v) for k, v in json.loads(kw).items()}
        new = getattr(km, preset)(mat.name + '_r', **kw)
        new['kin_factory'] = spec
        slot.material = new


def bake_maps(ob, high, res, outdir, pid, team='neutral'):
    """AO, tangent normal (high twin when given), edge, albedo, roughness, metallic, emission, mask, wear. Returns PNG paths."""
    os.makedirs(outdir, exist_ok=True)
    paths = {}
    for slot in ob.material_slots:
        if slot.material.get('kin_mask') == 'B':
            em = {'red': km.TEAM_RED, 'blue': km.TEAM_BLUE}.get(team, km.NEUTRAL_STRIP)
            slot.material.node_tree.nodes['KIN_bsdf'].inputs['Emission Color'].default_value = (em[0], em[1], em[2], 1.0)
    hi = list(high or [])
    ao = _new_image('KIN_ao', res)
    _bake(ob, 'AO', ao, hi or None)
    nrm = _new_image('KIN_normal', res)
    _bake(ob, 'NORMAL', nrm, hi or None, normal_space='TANGENT')
    if hi:
        edge = _new_image('KIN_edge', res)
        a = np.ones((res, res, 4), dtype=np.float32)
        e = _edge_from_normal(_px(nrm))
        a[..., 0] = a[..., 1] = a[..., 2] = e
        _set_px(edge, a)
        rebuild_materials(ob)
    alb = _new_image('KIN_albedo', res, srgb=True)
    _bake(ob, 'DIFFUSE', alb, None, pass_filter={'COLOR'})
    rgh = _new_image('KIN_rough', res)
    _bake(ob, 'ROUGHNESS', rgh)
    met = _new_image('KIN_metal', res)
    _bake_swapped(ob, 'Metallic', met)
    emi = _new_image('KIN_emit', res, srgb=True)
    _bake(ob, 'EMIT', emi)
    msk = _new_image('KIN_maskrgb', res)
    _bake_swapped(ob, 'mask', msk)
    wr = _new_image('KIN_wearimg', res)
    _bake_swapped(ob, 'wear', wr)
    orm = _new_image('KIN_orm', res)
    a = np.ones((res, res, 4), dtype=np.float32)
    a[..., 0] = _px(ao)[..., 0]
    a[..., 1] = _px(rgh)[..., 0]
    a[..., 2] = _px(met)[..., 0]
    _set_px(orm, a)
    mask = _new_image('KIN_mask', res)
    m = np.zeros((res, res, 4), dtype=np.float32)
    mm = _px(msk)
    m[..., :3] = mm[..., :3]
    m[..., 3] = 0.25 + 0.75 * np.clip(_px(wr)[..., 0], 0.0, 1.0)     # wear remapped to 0.25..1 (fix alpha border safe)
    _set_px(mask, m)
    mask.alpha_mode = 'CHANNEL_PACKED'
    for img, key in ((alb, 'albedo'), (nrm, 'normal'), (orm, 'orm'), (emi, 'emissive'), (mask, 'mask'), (ao, 'ao')):
        p = os.path.join(outdir, '%s_%s.png' % (pid, key))
        img.filepath_raw = p
        img.file_format = 'PNG'
        img.save()
        paths[key] = p
    return paths


def build_export_material(ob, pid, paths):
    mat = bpy.data.materials.new('KIN_' + pid)
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    out = nt.nodes.new('ShaderNodeOutputMaterial')
    bsdf = nt.nodes.new('ShaderNodeBsdfPrincipled')
    nt.links.new(bsdf.outputs['BSDF'], out.inputs['Surface'])

    def tex(path, srgb):
        n = nt.nodes.new('ShaderNodeTexImage')
        img = bpy.data.images.load(path, check_existing=False)
        img.colorspace_settings.name = 'sRGB' if srgb else 'Non-Color'
        n.image = img
        return n, img
    a, _ = tex(paths['albedo'], True)
    nt.links.new(a.outputs['Color'], bsdf.inputs['Base Color'])
    o, _ = tex(paths['orm'], False)
    sep = nt.nodes.new('ShaderNodeSeparateColor')
    nt.links.new(o.outputs['Color'], sep.inputs['Color'])
    nt.links.new(sep.outputs['Green'], bsdf.inputs['Roughness'])
    nt.links.new(sep.outputs['Blue'], bsdf.inputs['Metallic'])
    g = bpy.data.node_groups.get('glTF Material Output')
    if g is None:
        g = bpy.data.node_groups.new('glTF Material Output', 'ShaderNodeTree')
        g.interface.new_socket('Occlusion', in_out='INPUT', socket_type='NodeSocketFloat')
    gn = nt.nodes.new('ShaderNodeGroup')
    gn.node_tree = g
    nt.links.new(sep.outputs['Red'], gn.inputs['Occlusion'])
    n, _ = tex(paths['normal'], False)
    nm = nt.nodes.new('ShaderNodeNormalMap')
    nt.links.new(n.outputs['Color'], nm.inputs['Color'])
    nt.links.new(nm.outputs['Normal'], bsdf.inputs['Normal'])
    e, eimg = tex(paths['emissive'], True)
    if float(np.max(_px(eimg)[..., :3])) > 0.02:
        nt.links.new(e.outputs['Color'], bsdf.inputs['Emission Color'])
        bsdf.inputs['Emission Strength'].default_value = 1.0
    else:
        nt.nodes.remove(e)
    ob.data.materials.clear()
    ob.data.materials.append(mat)
    for p in ob.data.polygons:
        p.material_index = 0
    return mat


# ---- export ---------------------------------------------------------------------------------------
def _gltf(path, objs, skins=False):
    _select(objs)
    bpy.ops.export_scene.gltf(filepath=path, export_format='GLB', use_selection=True, export_apply=True, export_yup=True,
                              export_texcoords=True, export_normals=True, export_tangents=False, export_materials='EXPORT',
                              export_image_format='AUTO', export_cameras=False, export_lights=False, export_extras=True,
                              export_animations=False, export_skins=skins, export_vertex_color='NONE')


def _tree(ob):
    return [ob] + list(ob.children_recursive)


def _git_info():
    here = os.path.dirname(os.path.abspath(__file__))

    def g(*a):
        try:
            return subprocess.check_output(['git'] + list(a), cwd=here, stderr=subprocess.DEVNULL, timeout=15).decode().strip()
        except Exception:
            return ''
    return {'branch': g('rev-parse', '--abbrev-ref', 'HEAD'), 'commit': g('rev-parse', '--short', 'HEAD')}


def update_manifest(outdir, kit, entry, subdir=None):
    kdir = os.path.join(outdir, subdir or kit)
    p = os.path.join(kdir, 'manifest.json')
    data = {'kit': kit, 'version': 1, 'units': 'meters',
            'axes': 'Godot: +Y up, forward is -Z (Blender +Y forward). Socket positions are in the part local space.',
            'sockets_standard': {k: _to_godot(Vector(v)) for k, v in STANDARD_SOCKETS.items()}, 'parts': []}
    if os.path.exists(p):
        try:
            data = json.load(open(p))
        except Exception:
            pass
    data['parts'] = [x for x in data['parts'] if x['id'] != entry['id']] + [entry]
    data['parts'].sort(key=lambda x: (x.get('assembly_order', 0), x['id']))
    with open(p, 'w') as f:
        json.dump(data, f, indent=2)
    return p


def export_part(part, outdir, res=1024, samples=24, cpu=False, team='neutral', agent='script', preview=True,
                preview_dir=PREVIEW_DIR_DEFAULT, bake=True, order_count=1, lods=(), subdir=None):
    """Bake, build the export material, export <kit>/<id>.glb (+ LODs), copy the mask PNG next to it, render the preview,
    update the kit manifest.json. Returns the manifest entry."""
    t0 = time.time()
    ob = part['obj']
    pid, kit = part['id'], part['kit']
    kdir = os.path.join(outdir, subdir or kit)
    bdir = os.path.join(kdir, '_bake')
    os.makedirs(kdir, exist_ok=True)
    dev = setup_cycles(samples, cpu, res)
    keep = set(_tree(ob)) | set(part['high'])
    for o in bpy.context.scene.objects:
        o.hide_render = o not in keep
    uv_unwrap(ob, 'smart', res)
    paths = {}
    if bake:
        paths = bake_maps(ob, part['high'], res, bdir, pid, team)
        build_export_material(ob, pid, paths)
    assembly_uv2(ob, part['order'], order_count)
    for h in part['high']:
        h.hide_render = True
        h.hide_set(True)
    glb = os.path.join(kdir, pid + '.glb')
    _gltf(glb, _tree(ob))
    files = {'glb': os.path.relpath(glb, outdir).replace('\\', '/')}
    tris = tri_count(ob)
    if bake:
        mp = os.path.join(kdir, pid + '_mask.png')
        shutil.copyfile(paths['mask'], mp)
        files['mask'] = os.path.relpath(mp, outdir).replace('\\', '/')
    lod_info = {}
    for i, ratio in enumerate(lods, start=1):
        lo = decimate(ob, ratio, '%s_lod%d' % (pid, i))
        lg = os.path.join(kdir, '%s_lod%d.glb' % (pid, i))
        _gltf(lg, [lo])
        files['lod%d' % i] = os.path.relpath(lg, outdir).replace('\\', '/')
        lod_info['lod%d' % i] = tri_count(lo)
        bpy.data.objects.remove(lo)
    entry = {'id': pid, 'kit': kit, 'kind': part['kind'], 'slot': part['slot'], 'mount': part['mount'], 'files': files,
             'provides': part['sockets'], 'assembly_order': part['order'], 'tris': tris, 'lod_tris': lod_info,
             'texture_res': res if bake else 0, 'texture_maps': ['albedo', 'normal', 'orm', 'emissive'] if bake else [],
             'mask_channels': {'R': 'primary paint or camo', 'G': 'secondary', 'B': 'team strip', 'A': 'wear, stored as 0.25 + 0.75 * wear'},
             'stats': part['stats'], 'tags': part['tags'], 'device': dev}
    update_manifest(outdir, kit, entry, subdir)
    if preview:
        try:
            entry['preview'] = render_preview(_tree(ob), pid, kit, preview_dir, entry, agent)
        except Exception as ex:
            print('PREVIEW FAIL', ex)
    entry['seconds'] = round(time.time() - t0, 1)
    print('EXPORTED', pid, 'tris', tris, 'res', res, 'dev', dev, 'seconds', entry['seconds'])
    return entry


# ---- previews -------------------------------------------------------------------------------------
def _studio(center, d):
    sc = bpy.context.scene
    w = sc.world or bpy.data.worlds.new('KINWorld')
    sc.world = w
    w.use_nodes = True
    bg = w.node_tree.nodes.get('Background')
    # neutral mid grey studio: world and floor share the same grey so the horizon disappears
    bg.inputs['Color'].default_value = (0.18, 0.18, 0.18, 1)
    bg.inputs['Strength'].default_value = 1.0
    made = []
    bm = bmesh.new()
    bmesh.ops.create_grid(bm, x_segments=1, y_segments=1, size=d * 60)
    fl = _link('KIN_prev_floor', bm, (center[0], center[1], center[2] - d * 0.5))
    fm = bpy.data.materials.new('KIN_prev_floor_m')
    fm.use_nodes = True
    pb = fm.node_tree.nodes['Principled BSDF']
    pb.inputs['Base Color'].default_value = (0.18, 0.18, 0.18, 1)
    pb.inputs['Roughness'].default_value = 0.9
    fl.data.materials.append(fm)
    made.append(fl)

    def area(name, loc, energy, sz):
        ld = bpy.data.lights.new(name, 'AREA')
        ld.energy = energy
        ld.size = sz
        lo = bpy.data.objects.new(name, ld)
        bpy.context.scene.collection.objects.link(lo)
        lo.location = loc
        lo.rotation_euler = (Vector(center) - Vector(loc)).to_track_quat('-Z', 'Y').to_euler()
        made.append(lo)
    cx, cy, cz = center
    area('key', (cx + d * 1.6, cy - d * 1.8, cz + d * 1.6), 300 * d * d + 20, d * 1.5)
    area('fill', (cx - d * 2.0, cy - d * 1.2, cz + d * 0.6), 100 * d * d + 8, d * 2.0)
    area('rim', (cx - d * 0.4, cy + d * 2.2, cz + d * 1.4), 250 * d * d + 15, d * 1.2)
    return made


def render_preview(objs, pid, kit, preview_dir, entry, agent, size=1024, thumb=256):
    """3/4 hero angle, neutral grey studio, soft three point light, Cycles (OptiX when available). Writes
    <preview_dir>/<kit>/<pid>.png (1024), <pid>_thumb.png (256) and <pid>.json (metadata for the status page)."""
    sc = bpy.context.scene
    objset = set(objs)
    for o in sc.objects:
        o.hide_render = o not in objset
    pts = [o.matrix_world @ Vector(c) for o in objs if o.type == 'MESH' for c in o.bound_box]
    mn = Vector((min(p[i] for p in pts) for i in range(3)))
    mx = Vector((max(p[i] for p in pts) for i in range(3)))
    center = (mn + mx) / 2
    diag = max((mx - mn).length, 0.05)
    made = _studio(center, diag)
    cd = bpy.data.cameras.new('KIN_prev_cam')
    cd.lens = 70
    cam = bpy.data.objects.new('KIN_prev_cam', cd)
    sc.collection.objects.link(cam)
    # 3/4 hero view; solve the distance so the part fills about 70% of the frame (fill=0.7)
    fill = 0.7
    fwd = Vector((-0.75, 0.9, -0.45)).normalized()
    cam.rotation_euler = fwd.to_track_quat('-Z', 'Y').to_euler()
    rot = cam.rotation_euler.to_matrix()
    right, up = rot @ Vector((1, 0, 0)), rot @ Vector((0, 1, 0))
    t = (cd.sensor_width / 2) / cd.lens
    dist = 0.0
    for p in pts:
        v = p - center
        x, y, z = v.dot(right), v.dot(up), v.dot(-fwd)
        dist = max(dist, abs(x) / (fill * t) + z, abs(y) / (fill * t) + z)
    dist = max(dist, diag * 0.6)
    cam.location = center - fwd * dist
    sc.camera = cam
    sc.render.engine = 'CYCLES'
    sc.cycles.samples = 48
    sc.cycles.use_denoising = True
    sc.render.resolution_x = sc.render.resolution_y = size
    sc.render.resolution_percentage = 100
    sc.render.image_settings.file_format = 'PNG'
    try:
        sc.view_settings.view_transform = 'AgX'
    except Exception:
        sc.view_settings.view_transform = 'Filmic'
    pdir = os.path.join(preview_dir, kit)
    os.makedirs(pdir, exist_ok=True)
    full = os.path.join(pdir, pid + '.png')
    sc.render.filepath = full
    bpy.ops.render.render(write_still=True)
    thumbp = os.path.join(pdir, pid + '_thumb.png')
    img = bpy.data.images.load(full)
    img.scale(thumb, thumb)
    img.filepath_raw = thumbp
    img.file_format = 'PNG'
    img.save()
    bpy.data.images.remove(img)
    for o in made + [cam]:
        try:
            bpy.data.objects.remove(o)
        except Exception:
            pass
    for o in sc.objects:
        o.hide_render = False
    gi = _git_info()
    meta = {'name': pid, 'kit': kit, 'type': entry.get('kind', 'weapon'), 'slot': entry.get('slot', ''), 'agent': agent,
            'branch': gi['branch'], 'commit': gi['commit'], 'tris': entry.get('tris', 0),
            'texture_res': entry.get('texture_res', 0), 'time': time.strftime('%Y-%m-%dT%H:%M:%S%z'),
            'image': full, 'thumb': thumbp}
    with open(os.path.join(pdir, pid + '.json'), 'w') as f:
        json.dump(meta, f, indent=2)
    return meta
