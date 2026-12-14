# i07_rooftop_dressing: Rooftop Yard (map 02): builder, megastructure skyline, weathered rooftop dressing (rank 7)

STATUS: DEFERRED until after the hub demo (Ethan, Dec 14 2026, 12:57 PM, the hub demo is wanted this week; i08_hub_demo.md section 5). Nothing in this brief is queued. The megastructure wiring (rf_d07) is deferred with it. Resume after the demo sign off.

Written Dec 14 2026, 12:50 PM ET by KINETIC Art after Ethan's 12:22 PM refocus and his 12:24 PM verdict ("everything looks like grey boxes, the lighting is flat, the guns and characters look bad, too empty"). Branch: code on godot-port (after i00a), docs on kb.
Lane: M5 for M5416 (data). Claude for c133 (heavy lane). Duet for D58. PC edit lane for PARTS or loader edits. Strata for the prop GLBs.
Depends on: c132 map01 builder (the shared group naming), M5416 layout data, i01 materials, i03 prop kit. The old c133 HOLD is lifted by the Dec 14 map order answer; confirm with KINETIC.

Why: the Rooftop Yard has no code. There is no scripts/maps/ folder, no rooftop_yard_layout.gd (M5416), c133 is on HOLD in lore-maps.md although the map order is now answered (map 01 Barracks and Assembly wing first, Rooftop Yard is map 02), and D58 (wire the megastructures into the Rooftop Yard) has nothing to attach to. megastructure_skyline.gd (M5822) exists and is not instanced anywhere. Map 01 has map01_layout.gd data but no builder either (c132), so the arena dressing of i03 and i01 applies to map 01 the moment c132 lands.

## Spec to build (lore-maps.md, canon round 22)

Medium footprint 90 m by 60 m for 6v6, three lanes (left, middle, right) separated by HVAC blocks and low walls, a climbable construction crane in the middle lane as the signature (tower, ladder, wall climb path to the boom), a mid level catwalk linking the lanes, a short stair or climb to each team's spawn, a roof parapet around the edge with kill volumes below it (plain death, no grapple in v0.2.0). Skyline (Ethan Dec 14 7:49 AM): huge unlit brutalist megastructures fading into grey fog, no lights, no signage, no neon, no rain; mood overcast daytime haze. Team light: red west, blue east.

## Rooftop look

Surfaces: asphalt (i01 asphalt set), board-formed concrete parapets, stained steel, rusted steel, painted metal (olive grey), bitumen and gravel patches, standing water puddles with SSR, drain stains. Fog and haze are the skyline; SDFGI reads the sky for fill; sun is a soft overcast key (overcast_sun_rig.gd) with long shadows off the HVAC. Medium battle wear from a03: scorch near breaches, chipped paint, debris, plus subtle dull amber edge paint on climbable surfaces (crane ladder, mantle edges).

Dressing (props from i03 catalog plus roof specific, ids to add to the catalog and Blender list): hvac_unit_large (6k to 12k tris, 12 on the roof as lane dividers), hvac_unit_small, vent_stack, exhaust_fan, water_tank, antenna_mast, satellite_dish, cable_run_roof, pipe_rack, shipping_container (stacked 2 high, open one side for cover), helipad_markings (decal), roof_access_door, stair_hut, parapet_cap, crane_tower (modular, 20k to 40k proposed), crane_boom, hoist_hook, scaffold_section, tarp_cover, sandbag_wall, jersey_barrier, floodlight_stand (unpowered or white only), puddle_decals, rubble_pile, fallen_sign, cable_reel, pallet_stack, barrel_steel, handrail_run. Scatter uses i03's prop_scatter with keep-clear on lane centers, crane base and spawn paths. At least 90 percent dressing coverage, no empty roof slab larger than 6 m by 6 m outside lane centers.

## Steps

- i07a (M5) godot/scripts/data/maps/rooftop_yard_layout.gd (M5416): same functions as map01_layout.gd plus static func crane() (base, height, climb path points); lanes, HVAC blocks, catwalk, spawns, parapet, kill volumes.
- i07b (Claude, NEW) godot/scripts/maps/rooftop_yard_builder.gd (c133): greybox geometry with surface tags, group naming as c132, spawn markers, kill volume Area3Ds, crane tower as boxes with the climb path.
- i07c (Duet, D58) instance megastructure_skyline.gd from the builder at the map center, fog fading, no lights (verify the file adds none), and a probe shot.
- i07d (Claude, NEW) godot/scripts/maps/rooftop_dressing.gd: roof props, puddle decals, scorch, amber edge paint along climbable edges (tag meta "climbable"), calls prop_scatter with the roof catalog subset.
- i07e (PC, one edit in the map loader, or Claude with the c132 loader) a way to load the Rooftop Yard: a launch option --map=rooftop for the probe and the tablet Map page entry. Without this nothing can screenshot it.
- i07f (Claude Blender or Strata) roof prop GLBs (hvac_unit_large, crane_tower, shipping_container first); code fallbacks from prop_kit first.

## Files

May touch: new rooftop_yard_layout.gd, rooftop_yard_builder.gd, rooftop_dressing.gd, catalog entries, probe_mode.gd (one shot list entry). Must not touch: map01 files, anim_controller.gd, .tscn, project.godot.

## Acceptance (in game, built EXE)

1. Headless boot of --map=rooftop passes; bots reach spawn to spawn; the crane can be climbed (wall climb) in a replay run.
2. Shots: spawn view, lane view, crane base to boom, parapet edge with skyline, a lane with HVAC cover, a puddle with reflection, each before (nothing exists, so before is the empty greybox from i07b) and after (dressed).
3. Skyline shows megastructures fading into fog with no lit windows; luma 0.30 to 0.40; neon 0 percent.
4. DRESSING_COVERAGE pct at least 90.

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
