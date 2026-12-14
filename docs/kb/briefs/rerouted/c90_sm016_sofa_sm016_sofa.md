# Rerouted job c90_sm016_sofa_sm016_sofa

Rerouted from astra because it hit a usage limit (standing rule: limited workers hand their queue to the others). Work on branch godot-duet, same gate, same rules as the rest of your jobs. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.

---

ESCALATED JOB sm016_sofa: failed twice on the Gaming PC after failing on smaller models. Create or fix godot/tools/blender/models/sofa.py.
FILE: godot/tools/blender/models/sofa.py
MODEL JOB sm016. OVERRIDE: this is a Blender modelling script job. Ignore the GDScript, PSX and "never create .glb" lines in the instructions above. You only WRITE one Python script. Never run Blender yourself, never create .glb, .png or .blend files, never commit generated assets. A separate model builder task runs your script later through C:\Users\ethan\kinetic-refs\pipeline\blender\run-blender.ps1 (background, no window) and writes GLB, LODs, sofa.json and a preview into the git-ignored C:\Users\ethan\kinetic-refs\assets\models\sofa\.
Create ONE file godot/tools/blender/models/sofa.py (80 to 220 lines of Python, tabs not needed, 4 spaces). Asset: worn lounge sofa (three seat).
Size and orientation: 2.1 m wide, 0.9 m deep, 0.85 m tall. Units are meters, 1 unit = 1 m, Z up, forward along +Y.
What to build: Chunky fabric sofa: frame, three seat cushions, two back cushions, two arm rests, short metal legs, a visible seam line on each cushion (small bevel). Fabric material, dark.
Budget: at most 3500 triangles for the game mesh (LOD0). The builder exports LOD1 at 50 percent and LOD2 at 15 percent automatically (lods=(0.5,0.15)). Team marking: none, this asset is team neutral. Team colours later: red #E3262E, blue #2E7DFF.
Style: grounded near future military facility, photographic realism, worn painted metal and concrete, small bevels on every edge, no cartoon shapes, no text on surfaces.
How: read C:\Users\ethan\kinetic-blender\godot\tools\blender\kits\carbine_smoke.py first (a complete example), and skim kinetic_lib.py and kinetic_mats.py in the same folder tree (read only). Copy its structure exactly:
  import sys, os
  sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
  import kinetic_lib as kl
  A = kl.args(); kl.reset(); KIT = 'sofa'
  materials: kl.material(preset, name, color=(r,g,b), mask='R'|'G'|'0'); presets: anodized_aluminum, parkerized_steel, polymer, painted_metal, painted_polymer, rubber, fabric, concrete, lens, team_strip (pass team=A.team), decal_stripes
  shapes: kl.box(name, (sx,sy,sz), (x,y,z), mat, bevel=, segs=), kl.cyl(name, r, length, 'X'|'Y'|'Z', (x,y,z), mat, r2=None, verts=24), kl.prism(name, [(x,z),...], depth, (x,y,z), mat), kl.picatinny(name, length, loc, mat)
  wrap all geometry in def build(): returning the list of objects, pass materials through M = lambda m: None if kl._HI else m, then low, high = kl.lowhigh(build)
  part = kl.finalize_part(low, 'sofa', KIT, 'prop_sofa', mount=None, high=high, order=0, tags=['prop'], provides={}, stats={'tris_budget': 3500}, kind='prop')
  kl.export_part(part, A.out, res=A.res, samples=A.samples, cpu=A.cpu, team=A.team, agent=A.agent, preview=not A.no_preview, preview_dir=A.preview_dir, bake=not A.no_bake, order_count=1, lods=(0.5, 0.15))
  print('MODEL DONE sofa')
Do not write em dashes anywhere. Keep the script plain: constants for dimensions at the top, one build function, no loops over thousands of objects.
Check: run python -m py_compile godot/tools/blender/models/sofa.py (plain Python only, do not import bpy) and fix syntax errors. Do not run git, the harness commits the file. Done when the file compiles.

Previous error: gate failed twice
Only create or edit the files this job names. Use Godot 4 syntax. Never use the em dash character.
