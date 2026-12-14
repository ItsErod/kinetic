# Job d090_fix_box_size_args

Queued by KINETIC (model script fixes from the Dec 14 render review). Work on branch godot-duet, same gate and rules as your other jobs. Python edits only, no Blender.

---

MODEL SCRIPT FIX d090 (edit existing files). Files: godot/tools/blender/models/coffee_machine.py and godot/tools/blender/models/briefing_chair.py (on origin/godot-port; bring godot-duet up to date with origin/godot-port first if they are missing).
Bug: both scripts crash with "TypeError: box() got multiple values for argument 'bevel'". The helper signature is
  def box(name, size, loc=(0, 0, 0), mat=None, rot=(0, 0, 0), bevel=None, segs=None)
but many calls pass the size as three separate numbers, for example
  kl.box('switch_%d' % bx, 0.016, 0.010, 0.024, (bx, ...), M(grip_poly), bevel=0.0005, segs=1)
so the numbers shift into size, loc, mat and rot, and bevel ends up given twice.
Fix: in every kl.box call in both files, wrap the three dimensions in one tuple: kl.box(name, (sx, sy, sz), loc, mat, ...). Check every kl.box, kl.cyl and kl.prism call against the signatures in kinetic_lib.py (git show origin/blender-pipeline:godot/tools/blender/kinetic_lib.py) and fix any other positional mismatch. Change nothing else.
Done when: both files parse and no kl.box call has more than two positional arguments before loc.

Standing rules for this job (Ethan, Dec 14 2026):
- Read docs/kb/01-rules.md and docs/kb/05-decisions.md with git show origin/kb:docs/kb/<file>. No em dashes anywhere (code, comments, commit messages).
- Never open the Godot editor or the Blender UI. Never run Blender yourself. KINETIC reruns the script afterwards through C:\Users\ethan\kinetic-refs\pipeline\blender\run-blender.ps1 (background, no window) to rebuild the GLB and preview.
- Only edit the Python files named below. Never create or commit .glb, .gltf, .blend, .png or .fbx files. Do not touch kinetic_lib.py or kinetic_mats.py (they live on blender-pipeline).
- No SM-237 or DissonantVoid assets. dummies.glb stays git-ignored. No force-push.
- Check your edit with: python -c "import ast,sys;[ast.parse(open(f).read()) for f in sys.argv[1:]]" <files>  (a plain Python parse; bpy is not needed for this check).
- Found by KINETIC's box render review on Dec 14 2026 (Blender 4.5.5 LTS, godot-strata c4c16b9).