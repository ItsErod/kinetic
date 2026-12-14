# i00: art-in-build audit, prerequisites and the recommended queue

LOOK V2 (Ethan, Dec 14 2026, 1:59 PM, via the lead): wet foggy overcast yard plus team-lit low key interiors; spec specs/hub-look-v2.md, new steps in the 'Look v2 queue' section at the end of this file.

DEMO FIRST (Ethan, Dec 14 2026, 12:57 PM): the hub demo is wanted this week. The queue to follow is section 5 of [i08_hub_demo.md](i08_hub_demo.md) (demo first order). The 'Recommended queue order' further down this file is the earlier order and is kept for the step lists only; where the two differ, i08 wins. i07 (Rooftop Yard) is DEFERRED. Arsenal for the demo: carbine, pistol, SMG and knife only.

Written Dec 14 2026, 12:50 PM ET by KINETIC Art. Scope rule (Ethan, 12:22 PM): only player-visible work. Tool and tuner jobs are cut. Ethan's verdict at 12:24 PM: grey boxes, flat lighting, bad guns, bad characters, too empty. FPS is not a limit any more, so quality comes first.

## What the audit found (code read at godot-port ac95c99 and godot-duet 1c62d7f)

1. The hub is literally boxes. godot/scripts/hub/hub_builder.gd is 166 lines: its _box() makes a StandardMaterial3D with one flat color per BoxMesh (floor, perimeter walls, lanes, range). There is no texture anywhere in the world. godot/assets/ holds only a README, no textures folder exists, triplanar_material.gd is unused and broken (Godot 3 hint_color, unshaded).
2. About 25 finished look and dressing scripts are never instanced. main.gd PARTS loads only hub_builder, lighting_pass, hub_dressing and the parkour toys. Not in PARTS (and not referenced by any part): hub/hub_columns, hub_catwalks, hub_pipes_trays, hub_doorways, hub_cover_props, poster_wall, stencil_decal, visual/decal_grime, puddle_decals, facility_stencils, volumetric_fog_zones, light_shafts, ambient_dust, reflection_rig, overcast_sun_rig, area_lights, panel_light, grade_lut, camera_look, wet_surface_material, floor_wetness_patch, world/megastructure_skyline. This is the cheapest big win: wiring them (i00b) puts columns, catwalks, pipes, doorways, cover, decals, shafts and reflections into the next build. (Found by grep of godot-port and godot-duet; i00b's first batch must confirm with a probe run that each part loads.)
3. hub_columns.gd and hub_cover_props.gd call res://scripts/visual/material_lib.gd (get_material(name)), which does not exist, so they would fall back to flat grey anyway. i01a creates it.
4. hub_dressing.gd places 13 props but only 6 scripts exist. Missing: props/door.gd, pickup.gd, health_pickup.gd, crate.gd. So 7 of 13 placements silently vanish. i03e creates them.
5. Lighting is flat because: no SDFGI (only the preset table and the viewmodel overlay mention it), lighting_pass.gd forces a flat AMBIENT_SOURCE_COLOR at 0.75 energy, SSIL is off, the only lights are one sun plus team omnis. i02 fixes it.
6. The first person weapon is a code-built box carbine inside viewmodel_arms.gd (_build_rig, markers grip, handguard, magwell, sight, muzzle). It never calls weapon_models.gd. weapon_models.gd looks for res://assets/models/weapons/<id>.glb (wrong folder, no junction, one GLB per weapon) while the w01 to w10 jobs write part GLBs to kinetic-refs\assets\models\weapons\<part>\. There is also no weapon switching (only the carbine exists in first person), so the pistol and knife have nowhere to show. gun.gd's viewmodel is drawn by the overlay camera in viewmodel_camera.gd whose Environment copy turns off fog, SSAO, SSIL and SDFGI, so the gun is lit apart from the world.
7. The character model has consumers and no producers. godot-duet 1c62d7f (pm06 Godot side) adds player_model_loader.gd, skeleton_mirror.gd and fp_arms_model.gd, which show assets/local/models/player/soldier.glb and fp_arms.glb. Those commits are on godot-duet only (69 commits ahead of godot-port, 1 behind; git merge-tree shows a clean merge). The producers: pm01b body fix (repo script 2f84c5a), pm02b rig (8f5455a, script and bone map), pm05b fp arms (5719602, script only), pm03 gear (no make_player_gear.py on any branch, Duet inbox M7 never started), pm04 tablet (no make_tablet.py anywhere). So soldier.glb cannot exist yet.
8. a01 tablet tint is NOT done. Only PC031 (accent()) and PC034 (tablet_ingame adds a TabletTeamTint child) reached git. PC032 (tablet_ui), PC033 (fills tablet_team_tint.gd, still the empty stub 'extends Node'), PC035 (ready_room) and PC036 (probe_mode) have no commits on any branch I can see. TabletTheme.set_team has zero callers. They need re-queuing (see below).
9. k01: PC037 (CLIP_SPEED), PC039 (loco_weights, loco_rate), PC040 (walk blend) are on godot-pcedit and not yet in godot-port. PC038 (has_clip and get_clip, the 11 extra clips) has no commit; the PC044 to PC047 jobs in flight cover it. Nothing else found missing, except the follow-up test and kimodo_validate job (cut as tool work unless it gates a build).
10. Rooftop Yard has no code: no scripts/maps/ folder, no rooftop_yard_layout.gd (M5416), c133 is HOLD, D58 has nothing to wire into. megastructure_skyline.gd (M5822) exists but is not instanced. Map 01 (c132) also has no builder yet.

## Status per target

| Target | Status | Brief | Blockers |
| --- | --- | --- | --- |
| A PBR material library on all hub and arena surfaces | not started in code | i01 (i01a to i01i) | Ethan's CC0 texture library in res://assets/local/textures/<set>/ (being assembled in parallel, fallback ships first); material_lib.gd missing |
| B lighting overhaul | not started | i02 (i02a to i02f) | i00a merge, i00b wiring of the orphan fog, shaft and reflection parts |
| C set dressing density | not started | i03 (i03a to i03h) | missing prop scripts, no prop GLBs, no placement pass |
| 1 weapons w01 to w10 in hand | producers queued (Claude, after pm jobs), consumers missing | i04 | no w01 to w10 script exists yet; FP swap point missing; no weapon switching; overlay camera lighting |
| 2 real character model on bots, player, FP arms | consumers done on godot-duet, producers missing | i05 | pm03 gear not started, pm04 tablet not started, pm05b not run, godot-duet not merged |
| 3 k01 clips in game | covered by PC044 to PC047 then k01e | none new | k01e on Claude, then a build; anim_controller.gd frozen for everyone else |
| 4 hub concept rooms | not started | i06 | needs i01 materials and i03 prop kit for the look; prop GLBs optional (code fallbacks) |
| 4b Rooftop Yard and megastructures | not started | i07 | M5416 layout data, c133 builder (map 02), then D58 wiring |
| 5 tablet team tint a01 | partly landed (PC031, PC034), set_team not called | a01 re-queue (below) | PC033 tablet_team_tint.gd body is still a stub |

## a01 re-queue (player visible, keep)

Re-queue PC033 (the tablet_team_tint.gd body) as a Claude job in one step, because the 20b model cannot create or heavily edit a file; PC032 and PC035 are small single edits and can go back to the PC lane, one edit each. PC036 (probe_mode --probe-tablet) is folded into the i00c shot harness, so a01f is cut as a separate job. a01's unit test file is cut (tool work).

## Cut or folded old briefs

- a01f probe option and test_tablet_team_tint.gd: cut, folded into i00c shots.
- a02 team color side by side: KEEP (player visible pick for Ethan). Its debug wall still ships in the next build; do not cut.
- a03 battle wear and edge paint: KEEP, now part of A (material and decal pass) and C (debris near breaches). i01e and i03 reuse its numbers.
- a04 team light fixtures and sign: KEEP, now part of B (i02d uses it).
- k01 follow-up test and kimodo_validate run: cut unless it blocks the k01e build.
- Any Strata or M-lane tuner, test-only, debug-viewer or report job is cut by the 12:22 PM rule.

## Prerequisite steps (small, do first)

- i00a DONE (Pipeline confirmed Dec 14 1:12 PM: the duet merge landed at 12:31 PM as f632ef9d, godot-duet fast forwarded to it). Was: (Pipeline, not an edit job): merge origin/godot-duet into godot-port. git merge-tree reports no conflicts (checked 12:35 PM). It brings pm06 swap points, Duet's fixes and 69 commits. Do this before any edit to scripts/game/*.gd so the PC edit lane does not edit stale files.
- i00b (PC, main.gd, three single edits, each followed by a headless boot and one probe shot; if one part errors, remove only its line and file a fix job): PARTS gets, in this order, batch 1 (lighting): visual/overcast_sun_rig.gd, visual/area_lights.gd, visual/volumetric_fog_zones.gd, visual/light_shafts.gd, visual/ambient_dust.gd, visual/reflection_rig.gd. Batch 2 (structure): hub/hub_columns.gd, hub/hub_catwalks.gd, hub/hub_pipes_trays.gd, hub/hub_doorways.gd, hub/hub_cover_props.gd. Batch 3 (surface): visual/decal_grime.gd, visual/puddle_decals.gd, visual/facility_stencils.gd, hub/poster_wall.gd, hub/stencil_decal.gd. All go right after "res://scripts/hub/lighting_pass.gd". Do NOT wire neon_signs.gd, skyline_backdrop.gd, storm_lightning.gd, searchlight_sweep.gd, neon_flicker_manager.gd (retired, neon) or megastructure_skyline.gd (Rooftop Yard only, i07). main.gd is named on purpose here.
- i00c (PC, probe_mode.gd, two single edits): (1) add a const FIXED_SHOTS array of 8 camera [position, look target] pairs: the 4 HUB_ROUTE points, plus 4 new ones: a wide central hall shot (0, 3.5, 22) looking at (0, 1.5, 0), a lane edge shot at the parkour lane start (-6, 1.7, -8) looking at (0, 1.5, -40), a wall-and-floor corner shot (-30, 2.0, 12) looking at (-45, 1.2, 4), a range lane shot (0, 1.7, 30) looking at (0, 1.2, 58); shots are saved as hub_fixed_<n>.png at 1920x1080. (2) add option --probe-fp: after the fixed shots, use the player camera (group player_camera, the one the viewmodel is attached to) to take FP pose shots: hip idle, ADS, reload mid, sprint, and (once i04 weapon switching exists) pistol and knife; plus a bot close-up using the nearest node in group "bot" at 3 m, 6 m and 12 m, and the tablet raised for red and blue (folds in a01f). Pipeline captures the BASELINE with this harness on the current build before i00b merges and copies it to /workspace/kinetic-review/baseline-dec14/.

## Recommended queue order for Pipeline (A, B and C first) (EARLIER ORDER, superseded by i08 section 5 for this week)

LANDED on godot-port (Pipeline report, Dec 14 2026 1:12 PM ET, Astra API lane): i00a (f632ef9d), i02a gi_rig (3188823), i01a material_lib with material_defs folded in (96b84c2), i01b material_pass (9fa26e7), i01e decal_scatter (3655bc4), i02d practical_fixtures (4420b0e), i03e crate (f95cd19), door (dc8887f), pickup (a09c7e0) and health pickup (84ae497), i08e room_range (31069a0) and room_armory (4b1588d; built at the old i06 spot on course B, moved by the new i08a2). Weapon switching is rf_g01 (weapon switch plus pistol) on the Astra queue with the i04e hook folded in. New steps from 1:11 PM: i08a2 (armory move), i08o and i08o2 (ridge silhouette). The live order is i08 section 5.

Lead order (Dec 14 2026 12:35 PM ET): the cheapest big wins go first. i00b (wire the unloaded look scripts) and i02a (gi_rig.gd, SDFGI on) jump to the front of Wave 0, right after the i00a merge.

Wave 0, now, in parallel (small, unblock everything):
1. i00a merge godot-duet into godot-port (DONE per the Pipeline refocus briefs, godot-port eb43caa contains it; skip).
2. i00c shot harness (two PC edits), then capture the BASELINE shots on the current build.
3. i00b wire the orphan parts into main.gd PARTS in three batches (PC, one edit each, a probe check between batches).
4. a01 re-queue: PC032 and PC035 (PC lane), PC033 (Claude).

Wave 1, visual quality (Ethan's A, B, C), Claude heavy lane back to back with the PC lane in parallel:
5. A: i01a material_defs.gd and material_lib.gd (Claude), i01b material_pass.gd (Claude), i01c main.gd line (PC), i01d hub_builder.gd surface tags (PC, four single edits), i01e decal_scatter.gd (Claude), i01f wet patch wiring (PC), i01g flat-color census (PC).
6. B: i02a gi_rig.gd (Claude), i02b main.gd line (PC), i02c lighting_pass.gd edits (PC, four single edits), i02d practical_fixtures.gd (Claude), i02e viewmodel_camera.gd lighting (Duet), i02f look check (PC).
7. C: i03a to i03e (new data, scatter and kit files on Claude; missing prop scripts on M5 and M1), i03f prop GLBs on Strata (not urgent, code props show first), i03g and i03h (PC).
8. Ship dev build N: before and after hub shots to KINETIC.

Wave 2, weapons and characters (Blender on the PC is serialized, so these queue behind each other; code steps can start earlier):
9. pm02b rig run, pm05b fp arms run (Claude, in flight), pm03b gear plus soldier.glb (move from Duet to Claude, new job in i05), pm04b tablet.
10. i04a to i04e consumer code (Duet and PC) while the w01 to w10 Blender sessions run (Claude): w03 magazine and w08 sidearm carry Ethan's overrides.
11. i05 consumer steps, then in game shots of bots, player body and FP arms.
12. k01e then build (Claude, after PC044 to PC047).

Wave 3, rooms and maps:
13. i06 hub concept rooms (Claude, one session per two rooms), then i07 Rooftop Yard (M5416 layout data, c133 builder, D58, then dressing).

Blender and GPU note: texture bakes, prop models and weapon sessions all need the GPU lock; run them one at a time, never while the Strata job holds the lock (wait up to 50 minutes as the launch scripts do).

## Raised budgets (CONFIRMED by the KINETIC lead, Dec 14 2026 12:35 PM ET; Ethan said FPS is no longer a limit)

See specs/render-photoreal-4k.md section 11b. Until the lead confirms, the Blender scripts keep a single BUDGET constant per asset so a raise is a one-line change; LOD1 and LOD2 stay at 50 and 15 percent.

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
- i00d (POST DEMO, check step only, not an adoption; Astra or Claude for the research, Pipeline for the two export builds): check whether the MIT licensed Effekseer plugin for Godot 4 works on Godot 4.8 for both the Windows and the macOS exports. Steps: (1) find the official plugin release, its licence (MIT expected) and the newest Godot version its GDExtension declares (compatibility_minimum, and any 4.8 issues or reports); (2) in a scratch copy of the project that is NOT committed, add the plugin, play one sample effect, and build the Windows x86_64 and the macOS (universal) export with the existing release scripts; both must boot headless and show the effect in a hidden, muted run with no errors. If it works: evaluate it against our GPUParticles3D for muzzle flash, sparks, impacts and blood (look side by side at the same camera, draw calls and frame time, authoring effort, how it reads under the overcast fog) and write a short verdict with stills for the lead. If it does not work on 4.8 for either export: stay on GPUParticles3D and close the step. Third party plugin files (addons/effekseer, the .gdextension and the binaries) must NOT be committed to the repo until the lead and Ethan approve adoption; the check runs in a scratch copy or a git ignored folder.


## Lead decisions (Dec 14 2026 12:35 PM ET)
- Raised budgets confirmed (render-photoreal-4k.md 11b).
- Hub arcade piece removal (i06): UNBLOCKED. Ethan answered the lead's card at 12:35 PM ET: remove jump pads, updraft fans, crumble platforms, boost rings and data shards; keep the parkour course and ziplines. Removal must leave no references in gameplay scripts, tests or the replay gate (grep the class names, groups and scene paths; update or retire replay fixtures that use them).
- SUPERSEDED (Ethan, 12:57 PM, via the lead): the first arsenal is carbine, pistol, SMG and knife ONLY. The shotgun and marksman art jobs are dropped. The SMG gets an art job (w11, after the carbine, pistol and knife; see i08 section 5). Gun feel: weighty like Battlefield, light arcade recoil, full ADS, only a few sights and skins (the proposal is 3 sights: iron, holo, reflex, and 3 skins: black, olive, sand).
- Weapon switching is being built in Pipeline's guns slice; i04e must not duplicate it. i04 swap points coordinate with that job. I could not find that job in the repo or on the job board on Dec 14 1:20 PM (no switch or equip code on godot-port, and the board row for i04 listed weapon_switcher.gd as mine), so i04e is now written as a hook only: the guns slice owns weapon_switcher.gd and the equip sequence, i04 only provides ViewmodelArms.set_weapon_model(id) for it to call.
- DEMO FIRST (Ethan, 12:57 PM): the hub demo is wanted this week, see i08_hub_demo.md. i07 Rooftop Yard is DEFERRED until after the demo. i06's common hangar and lounge are dropped for the demo (a team locker replaces the lounge, the armory moves off the parkour course).
- Soldiers (Ethan, 12:59 PM): light tactical runners built for parkour, not heavy armor; the game is always first person with the full body and legs visible (head hidden); teams are told apart by team lighting plus small team coloured armor accents (this replaces 'team light is the only saturated color').
- Animation feel (Ethan, 12:59 PM): grounded and physical like Mirror's Edge, at high speed. Key moves: wall run, slide, vault, mantle, ziplines, wall climb. No double jump (not even as a gadget). See specs/kimodo-anim-clips.md, section 'Animation feel and move list'.

## Lead decisions and Ethan's answers (Dec 14 2026 1:11 PM ET)
- Sights and skins APPROVED by the lead: 3 sights (iron, holo, reflex) and 3 skins (black, olive, sand). The pistol keeps its RMR red dot and takes the 3 skins (i04, i08n).
- Scripted course runners APPROVED for the demo by the lead. They use a simple hang pose on ziplines until the k04 zipline clips land; k04 comes after the rooms, before Friday if there is room (i08 course_runner).
- Sprint slip NOT accepted by the lead (the runners show it in third person in the demo). A hand authored Blender sprint for 9.4 m/s at 1.6x is in progress in the KINETIC Art lane (run-blender.ps1 only, lower priority than the rooms); it ships when it beats the current clip.
- (b) Ethan: ONE team locker room that tints to the local team, not two mirrored rooms (i08 room_locker).
- (c) Ethan: the SMG gets one reference render for his approval (through the lead) before the full w11 model (i04, i08 section 5).
- (d) Ethan: procedural ambience only for the demo. No Freesound or Sonniss for now; the download steps are dropped and i08l's procedural path is the plan (i08 section 4).
- (f) Ethan: add a distant ridge or tree line silhouette above the hub walls, overcast and hazy: new step i08o (new ridge_silhouette.gd that copies megastructure_skyline.gd's ring pattern but not its boxes; megastructure_skyline.gd and skyline_backdrop.gd stay unwired in the hub) and i08o2 (main.gd PARTS line).
- Judge references and fixed judge cameras for Pipeline's gauntlet loop: docs/kb/specs/hub-judge-angles.md (the stills stay outside the repo).

## Lead decisions (Dec 14 2026 1:33 PM ET)
- Hub navigation: soldiers, technicians and drones move on a baked NavigationRegion3D (Godot NavigationServer3D, built on Recast) with NavigationAgent3D and avoidance on; no hand scripted waypoint paths for them; scripted parkour runners are the exception. Drones use avoidance only movement at a fixed height (the simpler option). Spec and steps: i08 section 3.4, steps i08p, i08p2, i08q, i08q2, i08q3. The landed life scripts on godot-astra-api (c07 ambient_npcs.gd, c08 ambient_drones.gd) use hand paths and are migrated by i08q and i08q2.
- Effekseer: post demo check step i00d (above). Check only, no adoption; GPUParticles3D stays unless the check passes and the lead approves; no third party plugin files in the repo before approval.
- SKIPPED: Godot Voxel (it is for destructible voxel terrain and needs a custom engine build) and ozz-animation (it duplicates what AnimationTree already does). Do not queue either.


## Look v2 queue (Ethan, Dec 14 2026, 1:59 PM ET; added 2:20 PM ET by KINETIC Art)

Direction: the hub should look "kinda like both of these" (yard: wet, foggy, flat grey overcast with mirror puddles and a few hot warm practicals; interiors: low key, lit by red or blue team emissives on polished floors; bridge: team signs by the doors reflecting on wet ground). Spec: specs/hub-look-v2.md. Details per step: i02 brief "Look v2 steps", i01 brief "Look v2 wet steps", i08 section 5 "Look v2". Judge changes: specs/hub-judge-angles.md (per zone luma, new hard fail wording, new rubric lines, new reference stills).

1. hubdemo1, tonight, CHEAP (fog, wet roughness, SSR, bloom, emissive trim), in this order:
   - PC lane: i02g (tuning.gd fog, glow, SSR consts), i02g2 (lighting_pass.gd exposure, saturation, fog, glow), i02g3 (gi_rig.gd cool ambient, SSR roughness quality), i02g4 (overcast_sun_rig.gd soft dim sun), i02g5 (hub_builder.gd moon off), i01k (hub_yard.gd puddles), i08r3 (room_team_locker.gd emissive team strip), then i08r2 (main.gd PARTS line, after i08r lands).
   - Astra API: i01j (material_lib.gd wet rows plus the hub floor tag), i08r (NEW hub_team_emissives.gd, interior LED trim).
   - Check: headless boot, then y01, y02, r01 and one armory frame before and after; LOOK_AUDIT yard median 0.30 to 0.40, neon 0.
2. Lighting gauntlet pass (after hubdemo1): i02h look_zones.gd (Astra API) plus i02h2 (PC, PARTS), i02m LOOK_AUDIT per zone (Astra API; Pipeline mirrors the bands in kinetic_gates.py), i02l flat sky (PC), i02i grade LUT (Astra API), i02j puddle decals and wet asphalt (Astra API), i02k ADS DOF (Astra API). Judge order: y01, r01, a02.
3. Armory and rooms gauntlet pass: i08t1 armory team screen and dimmed key (Astra API), i08s door signage (Astra API), i08u polished floors and metal (Astra API), i08t2 briefing screen (Astra API), i08t3 locker kiosk and key (Astra API). Judge order: a01, a02, a04, then b02, l01 to l03.
4. Yard pass: i08v warm practicals (Astra API), i08w clutter (Astra API). Judge: y01, y04, y05, y02.

Superseded by look v2: i01f (wet patches through wet_surface_material.gd, which is unshaded), the single 0.30 to 0.40 luma band, the "dull amber lamps only" interior rule (interiors are team emissive plus dim neutral white), the white yard floodlights and the extinguished fire barrel.
