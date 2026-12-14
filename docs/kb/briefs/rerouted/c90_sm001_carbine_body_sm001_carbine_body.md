# Rerouted job c90_sm001_carbine_body_sm001_carbine_body

Rerouted from astra because it hit a usage limit (standing rule: limited workers hand their queue to the others). Work on branch godot-duet, same gate, same rules as the rest of your jobs. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.

---

ESCALATED JOB sm001_carbine_body: failed twice on the Gaming PC after failing on smaller models. Create or fix godot/tools/blender/models/carbine_body.py.
FILE: godot/tools/blender/models/carbine_body.py
MODEL JOB sm001. OVERRIDE: this is a Blender modelling script job. Ignore the GDScript, PSX and "never create .glb" lines in the instructions above. You only WRITE one Python script. Never run Blender yourself, never create .glb, .png or .blend files, never commit generated assets. A separate model builder task runs your script later through C:\Users\ethan\kinetic-refs\pipeline\blender\run-blender.ps1 (background, no window) and writes GLB, LODs, carbine_body.json and a preview into the git-ignored C:\Users\ethan\kinetic-refs\assets\models\carbine_body\.
Create ONE file godot/tools/blender/models/carbine_body.py (80 to 220 lines of Python, tabs not needed, 4 spaces). Asset: carbine receiver, handguard, barrel, stock and grip (the main weapon body, one part).
Size and orientation: about 0.80 m long, 0.07 m wide, 0.25 m tall including magazine and grip; muzzle points along +Y, up is +Z. Units are meters, 1 unit = 1 m, Z up, forward along +Y.
What to build: Grounded near future carbine: aluminium upper with a long picatinny rail on top, free float handguard with side rail sections, parkerized steel barrel with a flash hider, polymer pistol grip and an adjustable stock, magazine well with a 30 round curved magazine. Provide sockets socket_optic (top rail), socket_side (left of the receiver for the ammo counter), socket_underbarrel, socket_muzzle. Team accent: one thin team_strip band on the handguard and one on the stock (mask G on trim parts, R on painted parts).
Budget: at most 12000 triangles for the game mesh (LOD0). The builder exports LOD1 at 50 percent and LOD2 at 15 percent automatically (lods=(0.5,0.15)). Team marking: strip on handguard and stock (material mask channels: R paint, G trim, 0 none; team_strip material; the builder bakes the mask, never colour the team by albedo alone). Team colours later: red #E3262E, blue #2E7DFF.
Style: grounded near future military facility, photographic realism, worn painted metal and concrete, small bevels on every edge, no cartoon shapes, no text on surfaces.
How: read C:\Users\ethan\kinetic-blender\godot\tools\blender\kits\carbine_smoke.py first (a complete example), and skim kinetic_lib.py and kinetic_mats.py in the same folder tree (read only). Copy its structure exactly:
  import sys, os
  sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
  import kinetic_lib as kl
  A = kl.args(); kl.reset(); KIT = 'carbine_body'
  materials: kl.material(preset, name, color=(r,g,b), mask='R'|'G'|'0'); presets: anodized_aluminum, parkerized_steel, polymer, painted_metal, painted_polymer, rubber, fabric, concrete, lens, team_strip (pass team=A.team), decal_stripes
  shapes: kl.box(name, (sx,sy,sz), (x,y,z), mat, bevel=, segs=), kl.cyl(name, r, length, 'X'|'Y'|'Z', (x,y,z), mat, r2=None, verts=24), kl.prism(name, [(x,z),...], depth, (x,y,z), mat), kl.picatinny(name, length, loc, mat)
  wrap all geometry in def build(): returning the list of objects, pass materials through M = lambda m: None if kl._HI else m, then low, high = kl.lowhigh(build)
  part = kl.finalize_part(low, 'carbine_body', KIT, 'receiver', mount=None, high=high, order=0, tags=['weapon'], provides={}, stats={'tris_budget': 12000}, kind='weapon')
  kl.export_part(part, A.out, res=A.res, samples=A.samples, cpu=A.cpu, team=A.team, agent=A.agent, preview=not A.no_preview, preview_dir=A.preview_dir, bake=not A.no_bake, order_count=1, lods=(0.5, 0.15))
  print('MODEL DONE carbine_body')
Do not write em dashes anywhere. Keep the script plain: constants for dimensions at the top, one build function, no loops over thousands of objects.
Check: run python -m py_compile godot/tools/blender/models/carbine_body.py (plain Python only, do not import bpy) and fix syntax errors. Do not run git, the harness commits the file. Done when the file compiles.

Previous error: gate failed twice
Only create or edit the files this job names. Use Godot 4 syntax. Never use the em dash character.
