"""Print a short summary of a .glb: nodes, meshes, accessor bounds, materials, textures, extra UV sets. Usage: python glb_info.py file.glb"""
import json, struct, sys


def load(path):
    with open(path, 'rb') as f:
        data = f.read()
    magic, ver, length = struct.unpack('<4sII', data[:12])
    off = 12
    js = None
    while off < len(data):
        cl, ct = struct.unpack('<II', data[off:off + 8])
        if ct == 0x4E4F534A:
            js = json.loads(data[off + 8:off + 8 + cl])
        off += 8 + cl
    return js


def main(path):
    j = load(path)
    print('FILE', path)
    print('NODES', [(n.get('name'), n.get('translation'), n.get('mesh')) for n in j.get('nodes', [])])
    for m in j.get('meshes', []):
        for p in m['primitives']:
            attrs = p['attributes']
            acc = j['accessors'][attrs['POSITION']]
            print('MESH', m.get('name'), 'verts', acc['count'], 'min', acc.get('min'), 'max', acc.get('max'),
                  'attrs', sorted(attrs.keys()), 'tris', j['accessors'][p['indices']]['count'] // 3)
    for mat in j.get('materials', []):
        print('MAT', mat.get('name'), sorted(k for k in mat.keys() if k != 'name'),
              'pbr', sorted(mat.get('pbrMetallicRoughness', {}).keys()))
    print('IMAGES', len(j.get('images', [])), 'TEXTURES', len(j.get('textures', [])))
    print('SKINS', len(j.get('skins', [])))


if __name__ == '__main__':
    main(sys.argv[1])
