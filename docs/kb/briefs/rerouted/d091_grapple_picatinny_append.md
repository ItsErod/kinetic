# Job d091_grapple_picatinny_append

Queued by KINETIC (model script fixes from the Dec 14 render review). Work on branch godot-duet, same gate and rules as your other jobs. Python edits only, no Blender.

---

MODEL SCRIPT FIX d091 (edit existing file). File: godot/tools/blender/models/grapple_gadget.py (on origin/godot-port; bring godot-duet up to date with origin/godot-port first if it is missing).
Bug 1: line 10 uses __file instead of __file__ (NameError before anything builds). Change it to __file__.
Bug 2: line 214 in team_marking() does o.extend(kl.picatinny('rail', ...)). kl.picatinny() returns a single Blender object, not a list, so this crashes with "TypeError: 'Object' object is not iterable". Change it to o.append(...). Check every other o.extend(...) in the file and use append wherever the helper returns a single object (box, cyl, prism, picatinny all return one object).
Done when: the file parses, contains no "(__file)", and no extend is called on a single object helper.

Standing rules for this job (Ethan, Dec 14 2026):
- Read docs/kb/01-rules.md and docs/kb/05-decisions.md with git show origin/kb:docs/kb/<file>. No em dashes anywhere (code, comments, commit messages).
- Never open the Godot editor or the Blender UI. Never run Blender yourself. KINETIC reruns the script afterwards through C:\Users\ethan\kinetic-refs\pipeline\blender\run-blender.ps1 (background, no window) to rebuild the GLB and preview.
- Only edit the Python files named below. Never create or commit .glb, .gltf, .blend, .png or .fbx files. Do not touch kinetic_lib.py or kinetic_mats.py (they live on blender-pipeline).
- No SM-237 or DissonantVoid assets. dummies.glb stays git-ignored. No force-push.
- Check your edit with: python -c "import ast,sys;[ast.parse(open(f).read()) for f in sys.argv[1:]]" <files>  (a plain Python parse; bpy is not needed for this check).
- Found by KINETIC's box render review on Dec 14 2026 (Blender 4.5.5 LTS, godot-strata c4c16b9).