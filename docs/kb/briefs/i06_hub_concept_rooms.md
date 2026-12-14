# i06_hub_concept_rooms: Hub concept rooms replace the arcade pieces (rank 6)

DEMO UPDATE (Ethan, Dec 14 2026, 12:57 PM): the hub demo is wanted this week, see i08_hub_demo.md. The room table below is SUPERSEDED by i08 section 2: four rooms (range, armory, team locker, briefing room); the armory moves to x 24..42, z -50..-30 because the footprint below (x 40..58, z 4..22) sits on top of the parkour course (parkour_course.gd, origin (52, 0, -14), x 45..59, z -14..53.5); the common hangar and the lounge are dropped for the demo (the hangar is the open yard; the team locker takes the lounge footprint). Steps i06a (room_kit, hub_rooms), i06c, i06d and i06e stay as written. Arcade removal is approved (Ethan, 12:35 PM): jump pads, updraft fans, crumble platforms, boost rings, data shards; keep the parkour course and the ziplines.

Written Dec 14 2026, 12:50 PM ET by KINETIC Art after Ethan's 12:22 PM refocus and his 12:24 PM verdict ("everything looks like grey boxes, the lighting is flat, the guns and characters look bad, too empty"). Branch: code on godot-port (after i00a), docs on kb.
Lane: Claude for the room builders (new files, one session per two rooms). PC edit lane for PARTS and the arcade removal edits. M5 for small data.
Depends on: i00a, i00b, i01a (materials), i02d (fixtures), i03a to i03d (prop kit); prop GLBs optional because every room is built from code fallbacks first.

Why: Ethan's round 8 answer (lore-maps.md, Camps): the hub build target is the concept hub rooms (common hangar, lounge, armory, briefing room, shooting range), not the arcade pieces (jump pads, updraft fans, crumble platforms, boost rings, data shards). Concept images are LOCKED: docs/kb/concept/hub_social_space.jpg, hub_lounge.jpg, hub_armory.jpg, hub_briefing_room.jpg, hub_shooting_range.jpg (palettes and materials in concept/README.md). Today the hub is one 120 m square box with a parkour lane and a range lane.

## What to remove or keep

Remove from PARTS (one edit each, PC lane, main.gd named on purpose): "res://scripts/hub/hub_jump_pads.gd", "hub_updraft_fans.gd", "hub_crumble_platforms.gd", "hub_boost_rings.gd", "hub_data_shards.gd" and "ui/shard_counter.gd". Keep (they are movement tests the hub parkour course uses, and Ethan only named these five arcade pieces): parkour_course.gd, hub_ziplines.gd, hub_glass_panes.gd. Keep the file bodies on disk. Also drop the matching placements in hub_dressing.gd: jump_pad.gd entries at (-25,0,-20) and (25,0,-20) (one edit). If the lead wants jump pads kept as a movement tool, move them into the parkour lane only. Question for Ethan as a card (draft for KINETIC to send): "Remove the five arcade pieces from the hub (jump pads, updraft fans, crumble platforms, boost rings, data shards) and build the five concept rooms? Keep the parkour course and ziplines." If he answers no, skip the removals but still build the rooms.

## Layout (PROPOSED starting numbers, meters; hub HALF is 60, walls 8 m high; read hub_builder.gd constants before building)

Keep-clear stays as in i03: parkour lane x -8 to 8, z -55 to -5; range lane x -10 to 10, z 30 to 58; existing placements at (+-30,0,0) doors, (+-45,0,-30) elevators, (+-20,0,15) pickups, (+-16,0,40) pickups, (-35,0,25) zipline, (+-22,0,-45) crates.

| Room | Concept | Footprint (x, z) | Key pieces (Strata script or code kit) | Light |
| --- | --- | --- | --- | --- |
| Common hangar (center hall) | hub_social_space | x -28 to 28, z 0 to 28, open, no walls, dressed floor | lounge_couch x3, ping_pong_table, locker rows on the north wall, wall_tv, one painted red wall panel on the west end (#B02A2A), clerestory windows with dusty shafts | dirty daylight shafts, fluorescent tubes |
| Lounge | hub_lounge | x -58 to -40, z 4 to 22, three walls and a door gap | leather couch, coffee_machine, counter, wall_tv, mug props, ONE blue lamp (#2E6FD0) | warm low practical plus the blue lamp |
| Armory | hub_armory | x 40 to 58, z 4 to 22, mesh cage walls | armory_cage, carbine_rack x2, ammo_can stacks, workbench with hanging lamp (dull amber #D9C8A0), red lamp over the door | amber work lamp, red door lamp |
| Briefing room | hub_briefing_room | x -58 to -40, z -26 to -6 | briefing_chair rows x4 of 5, projector, projector_screen, blinds on the wall windows, officer NPC placeholder later | projector beam shaft (dusty), red accent |
| Shooting range | hub_shooting_range | the existing range lane x -10 to 10, z 30 to 58 | range_lane_baffle, range_paper_target, benches, brass on the floor (decals), ear protection hooks, harsh overhead strips | cold overhead light |
| Spawn camps | red west, blue east (c128) | existing spawn markers | team banners (team_banner.gd), sandbags, team lamps | team colored practicals |

Room shell: new godot/scripts/hub/room_kit.gd builds walls with door gaps, a ceiling slab with clerestory openings, a baseboard, wall panels with joints, all from boxes with surface tags (concrete_wall, metal_painted, glass_dirty) so material_pass textures them; each room script then dresses it with the pieces above through prop_kit.gd ids (add the room specific ids to prop_catalog: lounge_couch, coffee_machine, ping_pong_table, wall_tv, armory_cage, carbine_rack, workbench, briefing_chair, projector, projector_screen, range_lane_baffle, range_paper_target, locker). Signage text comes from hub_signage.gd and lore data only.

## Steps

- i06a (Claude, NEW) hub/room_kit.gd plus hub/hub_rooms.gd (instances the five room scripts, group "hub_rooms", registers each rect with prop_zones so the scatter dresses them as interiors).
- i06b (Claude, NEW, one file each, two per session) hub/room_social.gd, room_lounge.gd, room_armory.gd, room_briefing.gd, room_range.gd (the range one dresses the existing lane and adds baffles on its sides only, never in the lane).
- i06c (PC, main.gd, one edit) add "res://scripts/hub/hub_rooms.gd" to PARTS after "res://scripts/hub/hub_cover_props.gd".
- i06d (PC, main.gd, up to six single edits) the arcade removals above, each its own job; i06e (PC, hub_dressing.gd, one edit) drop the jump pad placements.
- i06f (Claude, Blender, optional, Strata) the hero pieces as GLBs through the existing Strata scripts (lounge_couch, coffee_machine, ping_pong_table, wall_tv, armory_cage, carbine_rack, workbench, briefing_chair, projector, range_lane_baffle) at the proposed hero budget; a room already works with the code versions.
- i06g (PC, probe_mode.gd, one edit) add one fixed shot per room (look at each concept camera: same composition as the concept JPG) to FIXED_SHOTS.

## Files

May touch: new room_kit.gd, hub_rooms.gd, room_*.gd; edits to main.gd, hub_dressing.gd, probe_mode.gd, prop_catalog.gd. Must not touch: the parkour course geometry, bot waypoints (read only), anim_controller.gd.

## Acceptance (in game, built EXE)

1. Headless boot passes; bots still reach every room (bot probe, no stuck report); parkour course and range still work.
2. One in game shot per room taken from the concept camera angle and a side by side with the concept JPG (concept left, game right) for each of the five, each graded on the concept's caption items (for example lounge: leather couch, coffee machine, wall TV, one blue lamp).
3. Before and after hub shots from the fixed cameras; the arcade pieces are gone from the shots.
4. Median luma 0.30 to 0.40, neon 0 percent, only red and blue (plus practical amber and white) light.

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
