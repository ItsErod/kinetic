# i05_soldier_on_bots: The real character model on bots, the player body and first person arms, with team lighting (rank 5)

CHARACTER UPDATE (Ethan, Dec 14 2026, 12:59 PM, via the lead), overrides anything below that says otherwise:

1. Soldiers are light tactical runners built for parkour, not heavy armor. Slim plate carrier (soft armor panels, plate thickness at most 6 cm, no pauldrons, no bulky shoulders), soft technical gear (combat shirt, fitted tactical trousers, slim knee pads), light helmet or a cap with a headset (low profile, no full face cover, no NVG tower), gloves, light boots, small flat pouches, no big backpack. Silhouette: lean, athletic, long legs, free arms; it must read as a runner at 40 m. armor_heavy.jpg is not the default and is not used for the player, bots or the demo NPCs (it can come back later as a faction variant).
2. Teams are told apart by red or blue team lighting plus SMALL team coloured armor accents (shoulder or arm band, helmet band or cap patch, carrier edge strip, forearm sleeve band; at most about 3 percent of the visible surface, emission energy at most 1.5). Everything else on the soldier stays neutral charcoal, grey or olive (palette #2C2C31, #454A56, olive #4A4F3A, dull sand #8C8470). Nothing else on the soldier is saturated. This replaces the old rule that team light is the only saturated color.
3. The game is ALWAYS first person. The player sees his full body and legs when looking down. The first person body is the real soldier mesh (soldier.glb) with the head (and helmet or cap) hidden: scale the Head bone to 0.001 on the first person instance (layer 19), keep a shadow only copy of the full body on layer 20 so the player's shadow has a head, and hide the body's own arms on layer 19 (the viewmodel arms on layer 18 carry the hands, the weapon and the wrist tablet). The camera sits 8 to 10 cm forward of the neck, near plane 0.03 m, and the torso pitches with the look pitch up to 35 degrees so the chest never fills the screen. The third person soldier is only seen on bots, NPCs and the locker mannequin.

Written Dec 14 2026, 12:50 PM ET by KINETIC Art after Ethan's 12:22 PM refocus and his 12:24 PM verdict ("everything looks like grey boxes, the lighting is flat, the guns and characters look bad, too empty"). Branch: code on godot-port (after i00a), docs on kb.
Lane: Claude for the Blender producers (pm01b, pm02b, pm03b, pm04b, pm05b, pm07b) and the shader. Duet for any scripts/game edits. PC edit lane for the one-line swap fixes.
Depends on: i00a (godot-duet merged into godot-port). Producers in this order: pm01b, pm02b, pm04b, pm03b, pm05b. k01e and anim_controller.gd untouched.

Why: bots and the player's third person body are code-built boxes and capsules (soldier_body.gd with a code armor kit). The pm06 Godot side exists on godot-duet 1c62d7f (player_model_loader.gd, skeleton_mirror.gd, fp_arms_model.gd, swap calls in soldier_body.gd and viewmodel_arms.gd) and shows res://assets/local/models/player/soldier.glb and fp_arms.glb when they exist. Neither file can exist yet, because their producers are not done. This brief closes that chain.

## Status of the producers (from git, Dec 14 12:40 PM ET)

| Job | State | What is missing |
| --- | --- | --- |
| pm01b body | script fixed in 2f84c5a on godot-port (make_player_body.py, SOURCES.md) | a run on the PC with the output base_body.glb reviewed |
| pm02b rig | 8f5455a (make_player_rig.py, bone_map_humanoid.json) | the run, a headless BoneMap check |
| pm03 gear | no script on any branch (Duet inbox M7 never started) | everything: make_player_gear.py and soldier.glb. MOVE this to Claude as pm03b, one long Blender session, and drop it from Duet's inbox |
| pm04 tablet | no script on any branch | make_tablet.py and tablet.glb (pm04b fallback is queued for Claude) |
| pm05b fp arms | 5719602 make_fp_arms.py (1481 lines) | the run and fp_arms.glb |
| pm06 Godot side | done on godot-duet | merge into godot-port, then test with real GLBs |
| pm07 gallery | queued | after the above |

## Design and budgets

- PROPOSED budgets (pending the lead, Ethan said FPS is not a limit): soldier LOD0 60k to 80k triangles (old 30k to 40k), body texture 4096 with 2048 per armor piece (old 2048 and 1024), LOD1 at 50 percent and LOD2 at 15 percent plus a 5 percent LOD3 for far bots; FP arms with the tablet cradle up to 40k (old 25k); arms plus current weapon on screen 100k to 150k (old 60k). Scripts take these from one BUDGET constant so a decision is a one line change. Until the lead answers, hit at least the old numbers.
- Look (player-model.md, locked_soldiers.jpg, helmet_closeup.jpg, armor_variants.jpg; the light runner rules above win over heavier looks in the concepts): matte technical fabric, a slim plate carrier, a light helmet or cap with a headset, gloves, slim knee pads, light boots, small flat pouches, scuffs and faded straps. Real wear: edge scuffs, dirt at knees and cuffs, faded stencils. No glossy plastic skin, no glow except a thin team accent. Red (#E3262E) and blue (#2E7DFF) light via the team_emissive material and the COLOR_0 red channel mask; the canon pair is Ethan's pick from a02.
- Team lighting (the missing piece in player_model_loader.gd, whose comment says the COLOR_0 mask "gets a next pass"): i05c below.
- Animation: Kimodo clips drive the code skeleton (AnimController) and skeleton_mirror.gd copies that pose onto the GLB every frame, so the k01 clips show on the real model without touching anim_controller.gd. Check foot sliding against the GLB's A pose rest.

## Steps

- i05a (Claude, Blender) pm02b run, pm04b tablet, pm03b gear: make_player_gear.py on base_body.blend producing the rigged soldier.glb (body plus gear, LOD0 to LOD2, sockets camera_socket, weapon_r, weapon_l, tablet_mount, material slots incl. team_emissive, tablet_screen) and modular gear GLBs under player\gear\ (light helmet and cap with headset, slim carrier, small flat pouches, gloves, boots, slim knee pads, plus kestrel, bastion and remnant variants later, c110 to c112). One session, serialized with the GPU lock.
- i05b (Claude, Blender) pm05b run: fp_arms.glb with the left wrist tablet, sleeves, gloves, LODs, hand_ik_target bones. Output to kinetic-refs\assets\models\player\ (reached as res://assets/local/models/player/).
- i05c (Claude, NEW godot/scripts/visual/team_mask_material.gd, plus one call): a spatial shader as next_pass on every material of a loaded soldier or arms model: emission = vertex COLOR.r * team_color * energy (energy 2.5, sRGB color), ADD blend, no cull, no depth write, with NO rim glow (Ethan, 12:59 PM: small accents only). Friend and foe read from the accent bands; beyond 25 m the mask is scaled 1.0 to 1.6 so a 4 cm band still reads, never more. A team value of an empty string turns the mask off (technicians and NPC staff). Call it from player_model_loader.gd's team tint function (one edit in a Duet owned file: Duet does it). Colors come from team_colors.gd so a02's pick flows through.
- i05d (PC, soldier_body.gd, one edit) only if the swap call is missing after the merge: confirm the swap call exists after the legacy base.glb load and that the code armor is hidden when the model is on; no other change.
- i05e (Duet) first person: fp_arms_model.gd already poses the GLB arms on the two bone solve; verify the left wrist tablet bone follows tablet_arm.gd's raise (tablet_mount socket) and the TabletRig positions the tablet screen on the GLB cradle. Fix only if the shots show a mismatch.
- i05f (Duet or PC edit) LOD and distance: bots further than 40 m use LOD2 or are hidden shadow-only below 2 px; log "PLAYER_MODEL lod=N tris=N".
- i05h (Duet) first person full body (Ethan, 12:59 PM): fp_body.gd shows soldier.glb on layer 19 with the Head bone scaled to 0.001, a shadow only full copy on layer 20, the body's arms hidden on layer 19, the camera offset and torso pitch described in the character update; check the legs and boots in a straight down look at standing, walking, sprinting, sliding and vaulting; footsteps and leg animation come from the same AnimController as the bots. Priority: HIGH (this is what the player sees every second).
- i05g (DEFERRED for the demo, the game is always first person) third person player: where the local player's body is visible (spectator_cam.gd, ghost_replay.gd, ready room mirror if any) it uses the same soldier.glb through fp_body.gd -> soldier_body.gd; check these three views once.

## Files

May touch: godot/tools/blender/make_player_*.py, make_fp_arms.py, make_tablet.py; new team_mask_material.gd; edits by Duet to player_model_loader.gd (one function). Must not touch: anim_controller.gd, skeleton_mirror.gd logic (only bug fixes with a reason), .tscn, project.godot.

## Acceptance (in game, built EXE, hidden, muted, 1920x1080)

1. Headless import of soldier.glb and fp_arms.glb OK; budgets logged per LOD (proposed or old, stated).
2. Bots: red and blue bot pair at 3 m, 6 m and 12 m from the fixed bot cameras of i00c, before (box soldier) and after (GLB), showing a slim runner silhouette (not a heavy armored one), small lit team accent bands, matte gear and visible wear, hands on the carbine.
3. First person: arms with the left wrist tablet, carbine in both hands, tablet raised in red and blue; and a straight down look (pitch -80 degrees) that shows chest, thighs and boots with no head, no clipping and the legs animating while walking and sprinting.
4. A run and a slide show the k01 clips on the model with no foot floating beyond 5 cm (probe frame stats).
5. Without the GLBs the game still boots and shows the code body.
6. Commit message lists the build number, the shot folder and the tri counts.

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
- Art direction: grim hazy overcast, Blade Runner 2049 meets Titanfall, battle-worn. NO neon. Red and blue team light is the main saturated color, plus small team colored armor accents on soldiers (Ethan, Dec 14 2026, 12:59 PM ET); nothing else is saturated. The neon gate (kinetic_gates.py neon, LOOK_AUDIT neon percent) is unchanged and still allows team red and blue hues (it flags only green, cyan, purple and magenta). Median luma follows the per-zone bands in specs/hub-look-v2.md section 6 (yard 0.30 to 0.40, interiors 0.12 to 0.25 with a highlight and team-light check, range 0.18 to 0.30, door shots 0.18 to 0.35; Ethan, Dec 14 2026, 1:59 PM ET) and the neon gate stays at 0 percent. Warm hot practicals (fire, floodlamps) are allowed in the yard only. FPS is no longer a constraint (Ethan, Dec 14 2026, 12:24 PM ET, DLSS 4 planned): spend the budget on quality, but keep the headless boot and the probe run under their time limits.
- Acceptance shots: built dev EXE, hidden, muted, 1920x1080, copied to /workspace/kinetic-review/<job>/ as dev<N>-<shot>.png. Every visual job shows BEFORE and AFTER from the same camera positions (the fixed shot list from i00c; the BEFORE set is the dev609 set in /workspace/kinetic-review/grim-v1/ plus the baseline Pipeline captures with i00c before any i01 to i03 step merges).
- Lane key: PC = PC edit lane (gpt-oss 20b, edits ONE existing file with SEARCH/REPLACE blocks, cannot create files or touch tests/, project.godot, .tscn; keep every step to one or two small edits; multi-edit jobs fail there). Claude = Claude Code heavy lane (multi-file, new files, long sessions, Blender through run-blender.ps1). Duet = Claude Duet inbox (owns scripts/game/*). M5 and M1 = new small files only (M5 skips files that exist on another branch). Strata = Blender models only, slow (about 3.6 tokens per second), use for long model lists that are not urgent.
