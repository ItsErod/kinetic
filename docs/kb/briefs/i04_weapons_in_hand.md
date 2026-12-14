# i04_weapons_in_hand: Weapons w01 to w10 held in first person, with real textures (rank 4)

SCOPE UPDATE (Ethan, Dec 14 2026, 12:57 PM, via the lead): the first arsenal is FOUR weapons: carbine (w01 to w07), pistol (w08 and the spare magazine w09), knife (w10) and the SMG (new job w11, see i08 section 5). The shotgun and marksman rifle are dropped (no art job, no first person model). Only a few sights and skins: 3 sights (iron, holo, reflex red dot) and 3 skins (black, olive, sand) on the carbine and SMG; the pistol keeps its RMR red dot and has the 3 skins; the knife has 3 handle skins (proposal, to confirm). Gun feel: weighty like Battlefield, light arcade recoil, full ADS (gun.gd and recoil_tuning.gd, owned by Pipeline's guns slice, not touched here). Weapon switching is owned by Pipeline's guns slice (see i04e).

Written Dec 14 2026, 12:50 PM ET by KINETIC Art after Ethan's 12:22 PM refocus and his 12:24 PM verdict ("everything looks like grey boxes, the lighting is flat, the guns and characters look bad, too empty"). Branch: code on godot-port (after i00a), docs on kb.
Lane: Duet and PC edit lane for the consumer steps (viewmodel_arms.gd and weapon_models.gd live in scripts/game). Claude for the Blender sessions (w01 to w10, already queued after pm01b to pm07b) and the assembly gate.
Depends on: i00a (godot-duet merged, because Duet already touched viewmodel_arms.gd), producers w01 to w10 (none of the w scripts exists on any branch yet), i02e for matching light. anim_controller.gd stays frozen.

Why: the first person weapon is a code-built box carbine in viewmodel_arms.gd (_build_rig) and the shot at dev.609 shows it. The w01 to w10 jobs (weapons-fp.md) are render-and-compare Blender jobs: their output sits in kinetic-refs\assets\models\weapons\<part>\ and nothing in the game loads it. This brief is the consumer side, and it carries Ethan's overrides: the carbine uses a curved M4 STANAG 30 round magazine (w03), and the pistol has an RMR-style red dot at the rear of the slide with a low co-witness front sight (w08). Match concept/locked_weapons.jpg and concept/sidearm.jpg.

## Gaps found

1. No FP swap point: viewmodel_arms.gd builds rig, mag and markers (grip, handguard, magwell, sight, muzzle) in code and gun.gd shows a second procedural carbine; neither loads a GLB.
2. weapon_models.gd (third person, bots and ready room rack) loads res://assets/models/weapons/<id>.glb, a folder the pipeline never writes (everything is under res://assets/local/models/).
3. The w jobs make PART files (receiver, handguard, magazine, sights, counter) and w07 assembles only the carbine; nothing says what node names the assembled GLB has. Fix: w07 and w08 and w10 must write ONE assembled GLB per weapon to kinetic-refs\assets\models\weapons\assembled\<id>.glb (ids: carbine, sidearm, knife; also the spare mag as sidearm_mag), reached in game as res://assets/local/models/weapons/assembled/<id>.glb. Required node names inside it: Model (all meshes), Magazine (the separate magazine mesh so reload can animate it), Muzzle, EjectPort, GripRight, GripLeft, Sight (the ADS eye point), Counter (carbine ammo counter surface, material slot ammo_counter), TeamStrip (the red status strip material named team_emissive). Scale 1 unit = 1 m, barrel along -Z, top +Y, origin at the grip (same convention as weapon_models.gd). Embedded textures only.
4. Only the carbine exists in first person; there is no equip or switch for the sidearm or knife although the tablet loadout page lists them. The SMG gets an art job (w11, i08 section 5); the shotgun and marksman are dropped (Ethan, 12:57 PM).
5. The overlay camera lights the viewmodel apart from the world (see i02e).

## Steps

- i04a (Claude, Blender, already queued as w01 to w10) add to each of w07, w08, w10 the assembled GLB output and node names from gap 3, and Ethan's overrides in w03 and w08. LOD0 budget constants are single BUDGET numbers per script (raised budgets confirmed in render-photoreal-4k.md 11b: carbine 60k, SMG 60k, sidearm 35k, knife 20k). Textures 4096 body, 2048 attachments (PBR: albedo, normal, ORM embedded; worn cerakote, scuffed edges, rubber grip, brass, no gloss).
- i04b (PC, weapon_models.gd, one edit) in _swap_in_glb check res://assets/local/models/weapons/assembled/<id>.glb first, then the old MODEL_DIR path (keep the old one).
- i04c (Duet or Claude, NEW godot/scripts/game/fp_weapon_model.gd, like fp_arms_model.gd): static attach_to(viewmodel_arms_node, id) loads the assembled GLB (through player_model_loader.gd's helper), adds it under rig, hides the code built meshes (all children of rig except arms), copies the marker positions (GripRight to markers["grip"], GripLeft to markers["handguard"], Sight to markers["sight"], Muzzle to markers["muzzle"], Magazine origin to markers["magwell"]) so the two bone arm solve still lands on the real handguard, reparents Magazine into the existing mag node so _place_mag animates it, applies the team color to the TeamStrip material, and prints "FP_WEAPON id=carbine tris=N source=glb". Without the GLB nothing changes.
- i04d (PC, viewmodel_arms.gd, one edit) at the end of _build_rig() add one guarded call to load("res://scripts/game/fp_weapon_model.gd").attach_to(self, "carbine") (guarded by ResourceLoader.exists). One edit only.
- i04e (Duet, thin) weapon switching is owned by Pipeline's guns slice (it owns weapon_switcher.gd, the keys 1 to 4 and the mouse wheel, and the equip and holster sequence). This step only gives it the model swap point: NEW ViewmodelArms.set_weapon_model(id) in viewmodel_arms.gd, which calls fp_weapon_model.attach_to(self, id) for id in carbine, pistol, smg, knife (id aliases: the profile id pistol maps to the assembled id sidearm), clears the old model, and keeps the marker solve. The guns slice calls it at the swap point of its equip sequence. If the guns slice does not exist when this step runs, do nothing here and tell KINETIC Art.
- i04f (PC, gun.gd, one edit, only if i04e does not cover it) hide the second procedural carbine when fp_weapon_model reports a GLB (gun.set_procedural_visible(false) is already called by viewmodel_arms, so this is usually not needed; verify in the shots).
- i04g third person: weapon_models.gd already puts a weapon in the soldier's hand; with i04b bots carry the assembled GLB LOD1 automatically. Verify with a bot close-up shot.

## Demo additions (see i08)

- The armory racks show carbine, SMG, pistol and knife with the sight and skin variants through weapon_models.gd build_weapon(id) (code built until the GLBs land); i08n adds the variants as data in a new weapon_display.gd (sight and skin tables, no edit to gun stats).
- w11 SMG (new Blender job, brief in i08 section 5): about 60k triangles LOD0, one assembled GLB with the same node names as gap 3 (smg.glb), a 25 round magazine, folding or collapsing stock, the same sight rail as the carbine so the 3 sights fit.

## Files

May touch: new fp_weapon_model.gd, weapon_switcher.gd; edits to weapon_models.gd (one), viewmodel_arms.gd (one guarded call), the w scripts in godot/tools/blender/weapons/. Must not touch: anim_controller.gd, gun.gd recoil or stats, soldier_body.gd.

## Acceptance (in game, built EXE, --probe-fp from i00c)

1. FP_WEAPON line prints source=glb for carbine, smg, sidearm, knife; with the GLBs removed the game boots and shows the old code gun.
2. Shots at 1920x1080 from the player camera: carbine hip, ADS (through the real holo sight), reload mid magazine swap with the STANAG curved magazine visible, sprint, pistol with the RMR red dot at the rear of the slide and low front sight, SMG, knife, the sight variants (iron, holo, reflex) and skins (black, olive, sand) on the carbine; each paired with the dev609 style before shot from the same pose (box carbine).
3. Compared side by side with concept/locked_weapons.jpg and sidearm.jpg (compare_render.py output attached for the Blender side; in game shots for the build side), each of the 7 checklist items graded.
4. Hands stay on the grip and handguard during ADS, reload and sprint (no floating hands).
5. Triangle counts logged against the (proposed) budgets; arms plus gun total printed.

## Standing rules for this job (all i-briefs)

- Follow docs/kb/01-rules.md. Never use the em dash character anywhere (code, comments, strings, docs, commit messages). Plain ASCII.
- Everything on Ethan's PC runs hidden at background (below normal) priority: no visible window, no focus steal, no mouse grab or confine. RAM floor: 3.5 GB free while Ethan is away, 10 GB while he is present.
- Never open the Godot editor. Headless Godot only for import, --check-only and the export build. Looking at the game means the built dev EXE launched hidden and muted (-- --quiet --probe --probe-out=<dir>), nothing else.
- GPU work (EXE probe runs, Blender, texture bakes) takes the GPU lock first: C:\Users\ethan\kinetic-refs\pipeline\gpu-lock.ps1 (it writes C:\Users\ethan\kinetic-refs\gpu-busy.flag). Release it when done, also on failure.
- Blender only through C:\Users\ethan\kinetic-refs\pipeline\blender\run-blender.ps1 (background). Never blender.exe directly.
- No third-party asset files in the repo (no PNG, JPG, EXR, GLB, GLTF, FBX, BLEND). Only our own Blender output and CC0 sets, kept in the git-ignored local path: C:\Users\ethan\kinetic-refs\assets\... reached in game as res://assets/local/... (textures/<set>/, models/<group>/, anims/). Every code path that reads a local asset checks ResourceLoader.exists and falls back to a procedural look, so a fresh clone still runs and still looks better than flat grey.
- dummies.glb stays git-ignored and out of every shot used for art review. No SM-237 or DissonantVoid assets anywhere near AI tools.
- Never touch godot/scripts/game/anim_controller.gd (or the copy in scripts/anim/) until PC044 to PC047 and k01e have landed. Do not edit .tscn files, project.godot or autoloads unless the step says so. main.gd PARTS may be edited only by the steps that name it.
- No secrets in files or logs. No force-push. Commit message starts with the job id (for example "i01c: ...").
- Art direction: grim hazy overcast, Blade Runner 2049 meets Titanfall, battle-worn. NO neon. Red and blue team light is the main saturated color, plus small team colored armor accents on soldiers (Ethan, Dec 14 2026, 12:59 PM ET); nothing else is saturated. The neon gate (kinetic_gates.py neon, LOOK_AUDIT neon percent) is unchanged and still allows team red and blue hues (it flags only green, cyan, purple and magenta). Median luma stays 0.30 to 0.40 and the neon gate stays at 0 percent. FPS is no longer a constraint (Ethan, Dec 14 2026, 12:24 PM ET, DLSS 4 planned): spend the budget on quality, but keep the headless boot and the probe run under their time limits.
- Acceptance shots: built dev EXE, hidden, muted, 1920x1080, copied to /workspace/kinetic-review/<job>/ as dev<N>-<shot>.png. Every visual job shows BEFORE and AFTER from the same camera positions (the fixed shot list from i00c; the BEFORE set is the dev609 set in /workspace/kinetic-review/grim-v1/ plus the baseline Pipeline captures with i00c before any i01 to i03 step merges).
- Lane key: PC = PC edit lane (gpt-oss 20b, edits ONE existing file with SEARCH/REPLACE blocks, cannot create files or touch tests/, project.godot, .tscn; keep every step to one or two small edits; multi-edit jobs fail there). Claude = Claude Code heavy lane (multi-file, new files, long sessions, Blender through run-blender.ps1). Duet = Claude Duet inbox (owns scripts/game/*). M5 and M1 = new small files only (M5 skips files that exist on another branch). Strata = Blender models only, slow (about 3.6 tokens per second), use for long model lists that are not urgent.
