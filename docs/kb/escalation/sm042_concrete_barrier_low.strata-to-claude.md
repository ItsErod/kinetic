# Escalation sm042_concrete_barrier_low: sm042_concrete_barrier_low

- job: sm042_concrete_barrier_low
- title: sm042_concrete_barrier_low
- file: godot/tools/blender/models/concrete_barrier_low.py
- from: strata
- to: claude
- at: 2026-12-14 07:01 Toronto time
- attempts_on_strata: 2
- last_error: gate failed twice
- chain: m1 > m5 > strata > claude

## Spec

FILE: godot/tools/blender/models/concrete_barrier_low.py
MODEL JOB sm042. OVERRIDE: this is a Blender modelling script job. Ignore the GDScript, PSX and "never create .glb" lines in the instructions above. You only WRITE one Python script. Never run Blender yourself, never create .glb, .png or .blend files, never commit generated assets. A separate model builder task runs your script later through C:\Users\ethan\kinetic-refs\pipeline\blender\run-blender.ps1 (background, no window) and writes GLB, LODs, concrete_barrier_low.json and a preview into the git-ignored C:\Users\ethan\kinetic-refs\assets\models\concrete_barrier_low\.
Create ONE file godot/tools/blender/models/concrete_barrier_low.py (80 to 220 lines of Python, tabs not needed, 4 spaces). Asset: arena block kit: low concrete barrier (cover piece).
Size and orientation: 2.0 m long, 0.6 m wide, 1.0 m tall, origin at bottom centre. Units are meters, 1 unit = 1 m, Z up, forward along +Y.
What to build: Jersey style barrier: wide base tapering to a narrow top, a chamfered top edge, two forklift slots at the bottom, hazard stripe band at the top (decal_stripes). Concrete material.
Budget: at most 1200 triangles for the game mesh (LOD0). The builder exports LOD1 at 50 percent and LOD2 at 15 percent automatically (lods=(0.5,0.15)). Team marking: none, this asset is team neutral. Team colours later: red #E3262E, blue #2E7DFF.
Style: grounded near future military facility, photographic realism, worn painted metal and concrete, small bevels on every edge, no cartoon shapes, no text on surfaces.
How: read C:\Users\ethan\kinetic-blender\godot\tools\blender\kits\carbine_smoke.py first (a complete example), and skim kinetic_lib.py and kinetic_mats.py in the same folder tree (read only). Copy its structure exactly:
  import sys, os
  sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
  import kinetic_lib as kl
  A = kl.args(); kl.reset(); KIT = 'concrete_barrier_low'
  materials: kl.material(preset, name, color=(r,g,b), mask='R'|'G'|'0'); presets: anodized_aluminum, parkerized_steel, polymer, painted_metal, painted_polymer, rubber, fabric, concrete, lens, team_strip (pass team=A.team), decal_stripes
  shapes: kl.box(name, (sx,sy,sz), (x,y,z), mat, bevel=, segs=), kl.cyl(name, r, length, 'X'|'Y'|'Z', (x,y,z), mat, r2=None, verts=24), kl.prism(name, [(x,z),...], depth, (x,y,z), mat), kl.picatinny(name, length, loc, mat)
  wrap all geometry in def build(): returning the list of objects, pass materials through M = lambda m: None if kl._HI else m, then low, high = kl.lowhigh(build)
  part = kl.finalize_part(low, 'concrete_barrier_low', KIT, 'env_barrier', mount=None, high=high, order=0, tags=['prop'], provides={}, stats={'tris_budget': 1200}, kind='prop')
  kl.export_part(part, A.out, res=A.res, samples=A.samples, cpu=A.cpu, team=A.team, agent=A.agent, preview=not A.no_preview, preview_dir=A.preview_dir, bake=not A.no_bake, order_count=1, lods=(0.5, 0.15))
  print('MODEL DONE concrete_barrier_low')
Do not write em dashes anywhere. Keep the script plain: constants for dimensions at the top, one build function, no loops over thousands of objects.
Check: run python -m py_compile godot/tools/blender/models/concrete_barrier_low.py (plain Python only, do not import bpy) and fix syntax errors. Do not run git, the harness commits the file. Done when the file compiles.
