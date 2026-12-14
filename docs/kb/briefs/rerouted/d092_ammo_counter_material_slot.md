# Job d092_ammo_counter_material_slot

Queued by KINETIC (model script fixes from the Dec 14 render review). Work on branch godot-duet, same gate and rules as your other jobs. Python edits only, no Blender.

---

MODEL SCRIPT FIX d092 (edit existing file). File: godot/tools/blender/models/carbine_ammo_counter.py (on origin/godot-port; bring godot-duet up to date with origin/godot-port first if it is missing).
Bug 1: line 10 uses __file instead of __file__. Change it to __file__.
Bug 2: after that, export crashes in kinetic_lib with "AttributeError: 'NoneType' object has no attribute 'get'" at "if slot.material.get('kin_mask') == 'B'". Some part of the mesh ends up with an empty material slot: an object is created with no mat (or with M(x) for a material that is None in the low poly pass), then joined, leaving a slot with no material.
Fix: make sure every kl.box, kl.cyl, kl.prism and kl.picatinny call in the file passes a real material wrapped in M(...) exactly like the other model scripts (for example sidearm.py), and that every material variable is defined with kl.material(...). The steel and rubber materials are defined without a mask argument; give them the same explicit mask style as sidearm.py (mask='R' for steel, mask='0' for rubber) so nothing differs from the working scripts.
Done when: the file parses, contains no "(__file)", and every geometry call in it has a material argument.

Standing rules for this job (Ethan, Dec 14 2026):
- Read docs/kb/01-rules.md and docs/kb/05-decisions.md with git show origin/kb:docs/kb/<file>. No em dashes anywhere (code, comments, commit messages).
- Never open the Godot editor or the Blender UI. Never run Blender yourself. KINETIC reruns the script afterwards through C:\Users\ethan\kinetic-refs\pipeline\blender\run-blender.ps1 (background, no window) to rebuild the GLB and preview.
- Only edit the Python files named below. Never create or commit .glb, .gltf, .blend, .png or .fbx files. Do not touch kinetic_lib.py or kinetic_mats.py (they live on blender-pipeline).
- No SM-237 or DissonantVoid assets. dummies.glb stays git-ignored. No force-push.
- Check your edit with: python -c "import ast,sys;[ast.parse(open(f).read()) for f in sys.argv[1:]]" <files>  (a plain Python parse; bpy is not needed for this check).
- Found by KINETIC's box render review on Dec 14 2026 (Blender 4.5.5 LTS, godot-strata c4c16b9).