"""KINETIC render-and-compare gate (Dec 14 2026). Runs inside Blender in the background, never with a window.

Renders one or more GLBs from a concept's camera angle under the box studio light (neutral key and fill, team rim light)
and saves a side by side PNG: concept crop on the left, the model render on the right, same height.

Standalone (through the wrapper only):
  powershell -NoProfile -ExecutionPolicy Bypass -File C:/Users/ethan/kinetic-refs/pipeline/blender/run-blender.ps1 -Script <stage>/compare_render.py -ScriptArgs '--preset','carbine_side','--glb','<a.glb>','--glb','<b.glb>','--out','<dir>/<name>_compare.png'
From a model script, at the end of the same Blender session (one session per job):
  import compare_render as cr; cr.run(glbs=[path_a, path_b], preset='carbine_side', out=path_png)

Weapon space: meters, Blender Z up, +Y forward (muzzle), +X right. --dir is the camera direction from the model centre in that space.
Presets hold the concept image, its crop (left, top, right, bottom as fractions of the image, or pixels when above 1) and a matching camera. You may nudge --dir or
--lens to line the view up better; write the values you used into the compare json.
"""
import bpy, sys, os, math, json, argparse
from mathutils import Vector
import numpy as np

CONCEPT_DIR = os.environ.get('KINETIC_CONCEPT_DIR', r'C:\Users\ethan\kinetic-refs\concept')
PRESETS = {
    # locked_weapons.jpg: carbine lying on the bench, seen from its right side and above, muzzle to the right
    'carbine_side':  dict(concept='locked_weapons.jpg', crop=(0.02, 0.05, 0.99, 0.67), dir=(1.0, -0.05, 0.62), lens=85),
    # locked_weapons.jpg: knife lying flat, tip to the right, spine teeth up
    'knife_side':    dict(concept='locked_weapons.jpg', crop=(0.24, 0.61, 0.74, 0.90), dir=(1.0, 0.0, 0.55), lens=85),
    # sidearm.jpg: pistol seen from its left side, slightly from the front and above, muzzle to the left
    'sidearm_side':  dict(concept='sidearm.jpg', crop=(0.33, 0.30, 0.64, 0.69), dir=(-1.0, -0.22, 0.32), lens=85),
    # sidearm.jpg: spare magazine on the bench
    'sidearm_mag':   dict(concept='sidearm.jpg', crop=(0.49, 0.64, 0.69, 0.87), dir=(-0.7, -0.6, 0.75), lens=85),
    # hud_final.jpg: first person, carbine lower right, seen from behind, above and left; side ammo counter reads 27
    'carbine_fp':    dict(concept='hud_final.jpg', crop=(0.50, 0.42, 1.0, 1.0), dir=(-0.38, -1.0, 0.42), lens=40),
    # no concept panel: plain three quarter studio render (magazine, optics on their own)
    'part_3q':       dict(concept='', crop=None, dir=(1.0, 0.8, 0.55), lens=70),
}


def _parse(argv):
    p = argparse.ArgumentParser()
    p.add_argument('--glb', action='append', default=[])
    p.add_argument('--preset', default='part_3q')
    p.add_argument('--concept', default=None)
    p.add_argument('--crop', default=None, help='l,t,r,b as fractions 0..1 of the concept image (or pixels)')
    p.add_argument('--dir', default=None, help='x,y,z camera direction in weapon space')
    p.add_argument('--lens', type=float, default=None)
    p.add_argument('--rim', default='red')
    p.add_argument('--res', type=int, default=900)
    p.add_argument('--samples', type=int, default=64)
    p.add_argument('--out', required=True)
    p.add_argument('--gpu', action='store_true')
    a, _ = p.parse_known_args(argv)
    return a


def _bounds(meshes):
    mn = Vector((1e9,) * 3); mx = Vector((-1e9,) * 3)
    for o in meshes:
        for c in o.bound_box:
            w = o.matrix_world @ Vector(c)
            mn = Vector(map(min, mn, w)); mx = Vector(map(max, mx, w))
    return mn, mx


def _light(sc, center, name, typ, energy, loc, color=(1, 1, 1), size=1.0):
    d = bpy.data.lights.new(name, typ); d.energy = energy; d.color = color
    if typ == 'AREA':
        d.size = size
    o = bpy.data.objects.new(name, d); sc.collection.objects.link(o); o.location = loc
    o.rotation_euler = (center - Vector(loc)).to_track_quat('-Z', 'Y').to_euler()
    return o


def _load_px(path):
    img = bpy.data.images.load(path, check_existing=False)
    w, h = img.size
    a = np.empty(w * h * 4, dtype=np.float32); img.pixels.foreach_get(a)
    a = a.reshape(h, w, 4)[::-1]  # top row first
    return a, img


def _resize(a, H):
    h, w = a.shape[:2]; W = max(1, int(round(w * H / h)))
    ys = np.clip((np.arange(H) + 0.5) * h / H, 0, h - 1).astype(int)
    xs = np.clip((np.arange(W) + 0.5) * w / W, 0, w - 1).astype(int)
    return a[ys][:, xs]


def _save_px(a, path):
    h, w = a.shape[:2]
    img = bpy.data.images.new('kin_compare', w, h, alpha=True)
    img.pixels.foreach_set(np.ascontiguousarray(a[::-1]).ravel())
    img.filepath_raw = path; img.file_format = 'PNG'; img.save()


def run(glbs, preset='part_3q', out='compare.png', concept=None, crop=None, dir=None, lens=None, rim='red', res=900, samples=64, gpu=False):
    P = dict(PRESETS.get(preset, PRESETS['part_3q']))
    concept = concept if concept is not None else P['concept']
    crop = crop if crop is not None else P['crop']
    dirv = Vector(dir if dir is not None else P['dir']).normalized()
    lens = lens or P['lens']
    bpy.ops.wm.read_factory_settings(use_empty=True)
    for g in glbs:
        bpy.ops.import_scene.gltf(filepath=g)
    meshes = [o for o in bpy.context.scene.objects if o.type == 'MESH' and not o.name.lower().startswith(('lod1', 'lod2', 'lod3')) and '_lod' not in o.name.lower()]
    for o in bpy.context.scene.objects:
        if o.type == 'MESH' and o not in meshes:
            o.hide_render = True
    mn, mx = _bounds(meshes); center = (mn + mx) / 2; size = mx - mn; R = max(size.length / 2, 0.01)
    sc = bpy.context.scene
    bpy.ops.mesh.primitive_plane_add(size=R * 40, location=(center.x, center.y, mn.z - 0.0005))
    fm = bpy.data.materials.new('floor'); fm.use_nodes = True
    b = fm.node_tree.nodes['Principled BSDF']; b.inputs['Base Color'].default_value = (0.022, 0.022, 0.024, 1); b.inputs['Roughness'].default_value = 0.75
    bpy.context.object.data.materials.append(fm)
    w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True
    w.node_tree.nodes['Background'].inputs['Color'].default_value = (0.03, 0.03, 0.032, 1)
    k = R * R
    side = 1.0 if dirv.x >= 0 else -1.0
    _light(sc, center, 'key', 'AREA', 240 * k, center + R * Vector((side * 2.4, 1.6, 2.6)), (1, 0.97, 0.93), 2.5 * R)
    _light(sc, center, 'fill', 'AREA', 90 * k, center + R * Vector((side * 2.2, -2.4, 1.0)), (0.92, 0.95, 1), 3 * R)
    _light(sc, center, 'top', 'AREA', 120 * k, center + R * Vector((0, 0, 3.5)), (1, 1, 1), 3 * R)
    rc = (1.0, 0.12, 0.08) if rim == 'red' else (0.12, 0.35, 1.0)
    _light(sc, center, 'rim', 'AREA', 160 * k, center + R * Vector((-side * 2.6, 1.2, 1.4)), rc, 1.2 * R)
    _light(sc, center, 'rim2', 'AREA', 50 * k, center + R * Vector((-side * 2.4, -2.0, 0.6)), rc, 1.2 * R)
    cam_d = bpy.data.cameras.new('cam'); cam_d.lens = lens
    cam = bpy.data.objects.new('cam', cam_d); sc.collection.objects.link(cam); sc.camera = cam
    sc.render.engine = 'CYCLES'; sc.cycles.samples = samples; sc.cycles.use_denoising = True
    sc.cycles.device = 'GPU' if gpu else 'CPU'
    aspect = 1.0
    ca = None
    if concept:
        cpath = concept if os.path.isabs(concept) else os.path.join(CONCEPT_DIR, concept)
        ca, _ = _load_px(cpath)
        if crop:
            H0, W0 = ca.shape[:2]
            l, t, r_, bb = [float(v) for v in crop]
            if max(l, t, r_, bb) <= 1.0:
                l, r_, t, bb = l * W0, r_ * W0, t * H0, bb * H0
            ca = ca[int(t):int(bb), int(l):int(r_)]
        aspect = ca.shape[1] / float(ca.shape[0])
    cam_d.sensor_fit = 'HORIZONTAL'; cam_d.sensor_width = 36.0
    hfov = 2 * math.atan(18 / lens); vfov = 2 * math.atan(18 / aspect / lens)
    dist = R / math.sin(min(hfov, vfov) / 2) * 1.02
    cam.location = center + dirv * dist
    cam.rotation_euler = (center - cam.location).to_track_quat('-Z', 'Y').to_euler()
    cam_d.clip_start = dist * 0.01; cam_d.clip_end = dist * 100
    sc.render.resolution_y = res; sc.render.resolution_x = int(round(res * aspect)); sc.render.resolution_percentage = 100
    sc.render.film_transparent = False
    try:
        sc.view_settings.view_transform = 'AgX'; sc.view_settings.look = 'AgX - Medium High Contrast'
    except Exception:
        pass
    sc.render.image_settings.file_format = 'PNG'
    base = os.path.splitext(out)[0]
    rpath = base + '_render.png'; sc.render.filepath = rpath
    tris = 0
    dg = bpy.context.evaluated_depsgraph_get()
    for o in meshes:
        me = o.evaluated_get(dg).to_mesh(); me.calc_loop_triangles(); tris += len(me.loop_triangles); o.evaluated_get(dg).to_mesh_clear()
    bpy.ops.render.render(write_still=True)
    ra, _ = _load_px(rpath)
    panels = []
    if ca is not None:
        panels.append(_resize(ca, res))
    panels.append(ra)
    gut = np.zeros((res, 16, 4), dtype=np.float32); gut[..., 3] = 1
    comp = panels[0]
    for p in panels[1:]:
        comp = np.concatenate([comp, gut, p], axis=1)
    _save_px(comp, out)
    info = dict(out=out, render=rpath, preset=preset, concept=concept, crop=list(crop) if crop else None, dir=list(dirv), lens=lens,
                glbs=glbs, lod0_tris=tris, size_m=[round(x, 4) for x in size])
    with open(base + '_view.json', 'w') as f:
        json.dump(info, f, indent=2)
    print('COMPARE', json.dumps(info))
    return info


if __name__ == '__main__':
    argv = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
    a = _parse(argv)
    run(a.glb, a.preset, a.out, a.concept, tuple(float(v) for v in a.crop.split(',')) if a.crop else None,
        tuple(float(v) for v in a.dir.split(',')) if a.dir else None, a.lens, a.rim, a.res, a.samples, a.gpu)
