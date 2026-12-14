"""Smoke test kit: a 3 part realistic carbine (receiver, barrel, reflex optic) with sockets, masks and previews.
Run through the wrapper: run-blender.ps1 -Script <this file> -Out <dir> -Res 1024
This is the only model written by the infra setup. Real kits are written by the workers (see docs/kb/06-blender.md)."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import kinetic_lib as kl

A = kl.args()
kl.reset()
KIT = 'carbine_smoke'

alu = kl.material('anodized_aluminum', 'rcv_alu', color=(0.04, 0.043, 0.047), mask='0')
paint = kl.material('painted_metal', 'rcv_paint', color=(0.16, 0.17, 0.15), mask='R')
trim = kl.material('painted_polymer', 'rcv_trim', color=(0.09, 0.09, 0.1), mask='G')
strip = kl.material('team_strip', 'rcv_strip', team=A.team)
steel = kl.material('parkerized_steel', 'brl_steel')
poly = kl.material('polymer', 'opt_poly')
lens = kl.material('lens', 'opt_lens')


def M(m):
    return None if kl._HI else m


def build_receiver():
    o = []
    o.append(kl.box('upper', (0.034, 0.25, 0.042), (0, 0.005, 0.0495), M(alu)))
    o.append(kl.picatinny('rail', 0.25, (0, -0.12, 0.0705), M(alu)))
    o.append(kl.box('lower', (0.032, 0.14, 0.05), (0, -0.0, 0.0035), M(paint)))
    o.append(kl.box('magwell', (0.03, 0.05, 0.06), (0, 0.035, -0.04), M(paint)))
    o.append(kl.prism('guard', [(-0.002, 0.0), (0.002, 0.0), (0.002, -0.03), (-0.002, -0.03)], 0.0, (0, 0, 0), M(trim)) if False else
             kl.box('guard', (0.006, 0.05, 0.004), (0, -0.015, -0.026), M(trim)))
    o.append(kl.box('strip', (0.002, 0.07, 0.006), (0.0171, 0.02, 0.012), M(strip), bevel=0.0004, segs=1))
    o.append(kl.box('fence', (0.034, 0.012, 0.012), (0, 0.128, 0.056), M(alu)))
    return o


low, high = kl.lowhigh(build_receiver)
rcv = kl.finalize_part(low, 'receiver', KIT, 'receiver', mount=None, high=high, order=0, tags=['carbine', 'root'],
                       provides={k: None for k in ('socket_barrel', 'socket_handguard', 'socket_optic', 'socket_mag',
                                                   'socket_grip', 'socket_stock', 'socket_underbarrel')},
                       stats={'weight_kg': 1.4, 'note': 'placeholder'})

b = []
b.append(kl.cyl('tube', 0.0072, 0.30, 'Y', (0, 0.135 + 0.15, 0.04), steel))
b.append(kl.box('gasblock', (0.024, 0.03, 0.026), (0, 0.33, 0.04), steel))
b.append(kl.cyl('muzzle', 0.0098, 0.06, 'Y', (0, 0.4735, 0.04), steel))
b.append(kl.cyl('nut', 0.0125, 0.012, 'Y', (0, 0.141, 0.04), steel))
brl = kl.finalize_part(b, 'barrel', KIT, 'barrel', mount='socket_barrel', order=1, tags=['carbine'],
                       provides={'socket_muzzle': (0, 0.5035, 0.04)}, stats={'length_in': 14.5})

oz = 0.078
o = []
o.append(kl.box('base', (0.032, 0.07, 0.01), (0, 0.02, oz + 0.005), poly))
o.append(kl.box('hood', (0.034, 0.06, 0.03), (0, 0.02, oz + 0.025), poly))
o.append(kl.box('glass', (0.026, 0.002, 0.022), (0, 0.051, oz + 0.026), lens))
o.append(kl.box('optstrip', (0.036, 0.04, 0.0015), (0, 0.02, oz + 0.0412), strip, bevel=0.0003, segs=1))
opt = kl.finalize_part(o, 'optic_reflex', KIT, 'optic', mount='socket_optic', order=2, tags=['optic'], provides={},
                       stats={'zoom': 1.0})

res = A.res
for part in (rcv, brl, opt):
    kl.export_part(part, A.out, res=res, samples=A.samples, cpu=A.cpu, team=A.team, agent=A.agent,
                   preview=not A.no_preview, preview_dir=A.preview_dir, bake=not A.no_bake, order_count=3)
print('SMOKE KIT DONE')
