# i08_hub_demo: the hub demo (this week), the brief the overhaul serves first

Written Dec 14 2026, 1:15 PM ET by KINETIC Art. Source: Ethan at 12:57 PM and 12:59 PM today (relayed by the KINETIC lead), plus his 12:24 PM verdict (grey boxes, flat light, bad guns, bad characters, too empty). Branch: code on godot-port, docs on kb. Standing rules for every step are the list at the end of i00_audit_and_queue.md (with the 12:59 PM colour rule change); they apply here unchanged.

Demo definition (Ethan, 12:57 PM): a playable hub, wanted THIS WEEK, interior rooms plus an open yard under an overcast day. A few small but rich rooms: a shooting range, an armory with guns on display, a team locker with customization, a briefing room. Lived in: idle soldiers, bots running the parkour course, technicians and drones working, ambient sound. References: Blade Runner 2049 (haze, scale, grim light), CoD Modern Warfare 2019 (grounded military interiors, believable clutter), Battlefield 2042 (scale and set pieces, weight), The Division (dense lived-in dressing, props everywhere). First arsenal: carbine, pistol, SMG and knife only. Gun feel: weighty like Battlefield, light arcade recoil, full ADS, only a few sights and skins. Look: grim hazy overcast, NO neon, FPS is not a constraint. Colour (Ethan, 12:59 PM): red or blue team lighting plus small team coloured armor accents on soldiers; nothing else saturated. The game is always first person with the full body and legs visible when looking down. Soldiers are light tactical runners (i05).

The demo reuses i01 (materials), i02 (lighting), i03 (prop kit), i04 (weapons), i05 (soldiers) and i06 (rooms), re-ordered and trimmed. i06 keeps its room kit but its room table is superseded by section 2 of this brief (the armory moves, the lounge and common hangar are dropped for the demo, a team locker replaces the lounge).

## 0. Status and decisions (updated Dec 14 2026, 1:38 PM ET)

Landed on godot-port (Pipeline report, 1:12 PM; Astra API lane unless noted): i00a duet merge DONE (f632ef9d, Pipeline confirmed; skip it), i02a gi_rig.gd (3188823), i01a material_lib.gd with material_defs folded in (96b84c2), i01b material_pass (9fa26e7), i01e decal_scatter (3655bc4), i02d practical_fixtures.gd (4420b0e), the i03e props crate (f95cd19), door (dc8887f), pickup (a09c7e0) and health pickup (84ae497), i08e room_range.gd (31069a0) and room_armory.gd (4b1588d). In flight on Astra: room_locker, room_briefing, room_social (DEFERRED by this brief, see section 5), yard_dressing, idle soldiers and technicians, drones, course runners, hub_ambience and the hub_rooms loader. The rooms show in a build once PC064 wires hub_rooms.gd into main.gd PARTS. Claude is down until about 4:32 PM, so its wave 1 jobs run on Astra.

Found on review (1:40 PM): room_armory.gd (4b1588d) is built at the OLD i06 spot on top of parkour course B (walls x 40.15 to 57.85, z 4.3 to 21.7, HERO (50.4, 0, 14.45), door in the west wall at z 13.5). That blocks the course (hard fail in specs/hub-judge-angles.md). Fix is step i08a2 in section 5: one parent transform, no rebuild. room_range.gd (31069a0) uses entry z 28, side walls x +-14 and a 6 m roof instead of z 26, +-13 and 7 m; that is fine and stays (the range shots still frame it).

Lead approvals (KINETIC lead, Dec 14 2026, 1:11 PM ET):
- Sights and skins: 3 sights (iron, holo, reflex) and 3 skins (black, olive, sand). Approved as the small call. The pistol keeps its RMR red dot and takes the 3 skins.
- Scripted course runners are APPROVED for the demo (real parkour bots come later). On ziplines they use a simple hang pose (ledge_hang code clip, arms up on the trolley, legs together, slight sway) until the k04 zipline clips land; k04 comes after the rooms, before Friday if there is room.
- The sprint foot slip is NOT accepted (the course runners show it in third person in the demo). A hand authored Blender sprint for 9.4 m/s at 1.6x is in progress in the KINETIC Art lane (run-blender.ps1 only, lower priority than the room work); it ships only when it beats the current clip.

Ethan's answers (Dec 14 2026, 1:11 PM ET, via the lead):
- (b) Team locker: ONE room that tints to the local team (not two mirrored rooms). The west room flips its wash strip, plates and kiosk tint by the local team.
- (c) SMG: one reference render goes to Ethan (through the lead) for approval before the full w11 model is built.
- (d) Ambience: procedural only for the demo. No Freesound and no Sonniss for now. i08l's procedural path is THE plan, not a fallback (section 4).
- (f) Add a distant ridge or tree line silhouette above the hub walls, overcast and hazy: new step i08o (section 5).

Judge references and fixed judge cameras for Pipeline's gauntlet loop: docs/kb/specs/hub-judge-angles.md (references live outside the repo on the box and Ethan's PC).

Look v2 (Ethan, Dec 14 2026, 1:59 PM ET, via the lead: the hub should look "kinda like both of these"): the yard becomes a wet, foggy, flat grey overcast (cool grey volumetric fog hiding everything past 100 to 150 m, desaturated cool grade, soaking wet concrete and asphalt with mirror puddles against matte walls, a few hot warm practicals with strong bloom, dense clutter, DOF on ADS, little motion blur); the armory, locker and briefing become low key rooms lit mainly by red or blue TEAM emissives (big team screens, LED trim, signage) on polished floors and metal, military not cyberpunk (no lanterns, food stalls, ad signs, magenta, green, cyan or purple); red or blue signs by every door out to the yard reflect on the wet ground. Spec with all numbers: [../specs/hub-look-v2.md](../specs/hub-look-v2.md). Steps: section 5 "Look v2" (i08r to i08w) and the i02 brief "Look v2 steps" (i02g to i02m). It supersedes the Light column of the 2.2 table for the armory, locker and briefing, the yard's "extinguished fire barrel" and white floodlights, and the single luma band (now per zone).

Lead calls (KINETIC lead, Dec 14 2026, 1:33 PM ET):
- Hub navigation: soldiers, technicians and drones that move do so on a baked NavigationRegion3D (Godot NavigationServer3D, built on Recast) with NavigationAgent3D and avoidance on. Hand scripted waypoint paths are NOT allowed for them. Scripted parkour runners are the one exception and keep their scripted paths. Spec: section 3.4; steps i08p, i08p2, i08q, i08q2, i08q3 (section 5, wave 3).
- Found on review (1:37 PM): the life scripts that landed on origin/godot-astra-api (they are NOT on godot-port yet; origin/godot-port is still at 4b1588d) move their actors on hand paths: ambient_npcs.gd (c07, 4b1086e) slides its two "walk" technicians back and forth 24 m along z with a fixed time lerp (_walk), and ambient_drones.gd (c08, f257a33) flies the recon drones and the cargo drone along hard coded knot lists with cubic_interpolate and moves the janitor rover around the PERIMETER corners with move_toward. Neither uses NavigationAgent3D. parkour_demo_runners.gd (c09, 3adc218) is scripted, which is allowed. The nav migration steps i08q and i08q2 fix this and must land before c07 and c08 are signed off in a demo build. (i08a2 also landed there as f8d0494.)
- Effekseer (post demo check, i00d) and Godot Voxel and ozz-animation skipped: see i00 lead decisions.

## 1. Demo definition and acceptance

### 1.1 What "done" means (the demo gate)

A person who boots the built dev EXE and walks the hub sees, with no console and no missing-asset errors:

1. The yard: open air, overcast haze, a dressed floor (PBR concrete, stains, cables, barriers), a parked vehicle and containers, the parkour course (east) and ziplines in view, perimeter walls with pipes, towers and razor wire.
2. Four enterable rooms with a roof and a door each: range (south), armory (north east), team locker (west), briefing room (west, north of the locker). Each has at least 12 distinct dressing nodes in view from the doorway and one hero setpiece (range lanes with paper targets, armory racks with the four weapons, a mannequin on a plinth in the locker, a lit map table with a wall screen in the briefing room).
3. Life: at least 8 idle soldiers in believable spots, 3 course runners looping the parkour course, 3 technicians at work, 3 drones on patrols, and sound everywhere (room tones, distant fire, HVAC, radio, drone hum). Every soldier, technician and drone that moves uses the hub navmesh and NavigationAgent3D avoidance (section 3.4, lead 1:33 PM), and in the demo_tour run no agent is stuck on a wall or door for more than 2 s (NAV_STUCK stuck=0).
4. Look gates: median luma per zone (specs/hub-look-v2.md section 6: yard 0.30 to 0.40 with p5 at least 0.05; interiors 0.12 to 0.25 with emissive highlights and 2 to 30 percent team pixels; range 0.18 to 0.30; door shots 0.18 to 0.35), neon 0 percent (LOOK_AUDIT; team red and blue hues stay allowed), DRESSING_COVERAGE at least 90 and rooms_below_min 0, GI_RIG sdfgi=on, headless boot 600 frames passes, bots still path across the hub.
5. First person: the carbine in hand with real textures, the full soldier body and legs visible when looking down (head hidden), tablet raise works. If a GLB is not ready the code fallback shows (never a missing node), but the demo is not signed off until soldier.glb, fp body and the four weapon GLBs are in.

### 1.2 Fixed camera shot list (hidden, muted, 1920x1080 from the built dev EXE)

Taken in three passes: BEFORE (the baseline Pipeline captures with i00c on the current build, copied to /workspace/kinetic-review/baseline-dec14/), PROGRESS (after each wave, folder per job id) and AFTER (the signed off demo build, folder /workspace/kinetic-review/demo-<build>/). Same camera positions in every pass so the pairs compare. Positions are world metres (x east, z south, y up), written as [camera, look target]. They go in a const DEMO_SHOTS array in the new demo_layout.gd (i08a) and are saved as demo_<id>.png. The i00c FIXED_SHOTS (8 shots) stay as they are; these 23 are added.

| Id | Shot | Camera | Target |
| --- | --- | --- | --- |
| y01 | yard overview from the west | (-40, 6.5, 22) | (10, 1.5, -6) |
| y02 | yard to the course (east) | (30, 1.7, 4) | (52, 2.5, 14) |
| y03 | zipline 2 along the span | (-33, 2.0, 24) | (20, 5.0, 20) |
| y04 | motor pool, vehicle and containers | (15, 1.8, 35) | (32, 1.3, 46) |
| y05 | smoke break group (idle soldiers) | (-12, 1.7, 14) | (-18, 1.4, 8) |
| y06 | course runners at the vaults | (38, 2.0, 12) | (52, 1.4, 12) |
| y07 | course runners at the mantles and tunnel | (38, 2.5, 26) | (52, 1.8, 26) |
| y08 | tech bay and docked drones | (-30, 1.8, 36) | (-50, 1.3, 40) |
| r01 | range from the firing line | (0, 1.6, 29.5) | (0, 1.3, 56) |
| r02 | range bench, ammo crates, lane divider | (-11, 1.7, 29) | (-5, 1.0, 40) |
| r03 | range door from the yard | (9, 1.7, 21) | (9, 1.6, 27) |
| a01 | armory door from the yard | (33, 1.7, -24) | (33, 1.5, -36) |
| a02 | armory north wall racks | (33, 1.7, -33) | (33, 1.6, -50) |
| a03 | armory east wall racks, sights and skins | (26, 1.7, -46) | (41, 1.4, -39) |
| a04 | armory display table and armorer | (28, 1.8, -35) | (35, 1.0, -43) |
| l01 | locker door from the yard | (-34, 1.7, 13) | (-50, 1.5, 13) |
| l02 | locker interior, lockers and bench | (-43, 1.7, 6) | (-55, 1.3, 18) |
| l03 | locker mannequin and mirror | (-46, 1.6, 13) | (-53, 1.2, 15) |
| b01 | briefing door from the yard | (-34, 1.7, -16) | (-48, 1.5, -16) |
| b02 | briefing room, screen and officer | (-43, 1.7, -9) | (-54, 1.4, -24) |
| b03 | briefing map table | (-46, 1.8, -12) | (-52, 0.9, -17) |
| d01 | drone over the yard (a drone is placed at its patrol point 3 for this shot) | (0, 2.0, 14) | (0, 6.0, 4) |
| y09 | NEW (1:45 PM): ridge silhouette over the north wall, from the west catwalk deck (i08o check) | (-16, 5.7, 0) | (-16, 14.0, -60) |

Each DEMO_SHOTS row may carry an optional fov (Camera3D.fov, vertical, default 80 as probe_mode uses today); the judge cameras in specs/hub-judge-angles.md set 55, 45 or 38. The locker shots l01 to l03 are taken twice, local team red and blue (demo_l0N_red.png, demo_l0N_blue.png).

Plus the first person shots of i00c --probe-fp (hip, ADS, reload, sprint, pistol, knife, tablet raised red and blue) and one new one: the player looking straight down at his own legs and boots (pitch -80 degrees) in the yard, to prove the full body (i05).

Timing: 23 shots (22 plus y09; the locker pair adds 3) at 1.5 s each is under 40 s plus boot, so the demo probe (below) raises the hard limit to 150 s. The existing probe_mode.gd HARD_LIMIT_MS of 75000 stays for the old route.

### 1.3 Scripted walk path (the fly-through)

probe_mode.gd does NOT support a moving camera: it teleports to a point, waits POINT_TIME (2 s), saves one PNG, and moves on; the player is disabled. So a walk path is a new step:

- i08b (Claude, NEW godot/scripts/debug/demo_tour.gd, group "demo_tour"): activated by "--demo-tour" (and "--probe-out=<dir>" as today). It waits for the first frame and for the group "level_ready" markers (material_pass, prop_scatter, hub_rooms, demo_life), then drives the ProbeCamera (same node pattern as probe_mode: Camera3D, make_current, player process disabled) along a Catmull Rom path through DEMO_WALK (a const array of Vector3 plus a yaw target, in demo_layout.gd) at 1.4 m/s at eye height 1.65 with a 0.9 Hz, 2.5 cm head bob, and saves a frame every 0.25 s as walk_0000.png ... (about 4 fps, at least 900 frames for the 220 m route). Pipeline turns the sequence into walk.mp4 with ffmpeg if the PC has it (otherwise a 6 x 5 contact sheet per 30 frames with a PIL step on the box). Optional second mode: test "--write-movie <file.avi> --fixed-fps 30" (Godot Movie Maker) with the quiet EXE once; if the hidden window still renders and nothing steals focus, use it for a true 30 fps video; if anything pops up, drop it.
- DEMO_WALK route (start at the player spawn (0,0.1,0)): out the north side along lane A (0,1.65,-8) -> east (14,1.65,-12) to the armory door (33,1.65,-27) -> in and along the racks (33,1.65,-38) -> (30,1.65,-46) -> out, east to the course (40,1.65,-20) and along it south (42,1.65,0) -> (42,1.65,22) -> (40,1.65,34) past the motor pool -> the range door (9,1.65,23) -> the firing line (0,1.65,29) -> back north across the yard (-8,1.65,16) -> the smoke break (-14,1.65,10) -> locker door (-40,1.65,13) -> inside to the mannequin (-50,1.65,13) -> out and north to the briefing door (-40,1.65,-16) -> the map table (-50,1.65,-15) -> the screen (-52,1.65,-22) -> out through the door to the yard. Every segment keeps 0.5 m from any wall (checked by a ray at each key in demo_layout.gd, printing DEMO_WALK blocked=N).
- i08c (PC, main.gd, one edit) adds "res://scripts/debug/demo_tour.gd" to PARTS after "res://scripts/debug/probe_mode.gd". It frees itself without --demo-tour like probe_mode does.

### 1.4 Acceptance for each pass (what Pipeline posts)

For the demo sign off Pipeline posts: the 23 y/r/a/l/b/d shots (y09 included) AFTER next to their BEFORE (baseline: grey boxes or empty), the FP shots, walk.mp4 (or the sheets), the LOOK_AUDIT, DRESSING_COVERAGE, GI_RIG and PLAYER_MODEL and FP_WEAPON lines, and the sound list (section 4.1) with the HUB_AMBIENCE line (procedural only for the demo, files=0), plus the judge results per area from specs/hub-judge-angles.md.

## 2. Hub layout

### 2.1 What already occupies the hub (read from godot-port eb43caa; metres, x east, z south)

| Existing thing | Where | Note for the demo |
| --- | --- | --- |
| Floor and walls | floor 120 x 120, HALF 60, walls 8 m high, 1 m thick | the "open yard" is this box; no roof |
| Lane A (hub_builder) | wall run slabs 0.5 x 6 x 14 at x -5 (z -14), x +5 (z -30), x -5 (z -46); keep clear x -8..8, z -55..-5 | stays, north centre |
| Mantle boxes and slide ramp (hub_builder) | boxes (-4, 10) 3 x 1 x 2 and (4, 10) 3 x 2 x 2; ramp (0, 20) 4 x 10, tilt 10 | stay, they are movement tests in the yard |
| Range lane | firing strip z 30, x +-10; target markers z 55, x -8..8; low cover z 42 | the range room wraps this |
| Parkour course B (parkour_course.gd) | origin (52, 0, -14), runs +Z (south), x 45..59, z -14..53.5; world z: start pad -14..-8, wall run corridor -5..3, vaults at 7, 12, 17, mantles 21..25.5, slope 25.5..30.5, tunnel 30.5..37.5, takeoff 37.5..41.5, deck 41.5..43.5, 4 m gap, landing 47.5..53.5 | THE parkour course for the demo; i06 put the armory on top of it (x 40..58, z 4..22), which is a conflict |
| Catwalks (hub_catwalks, wired by i00b) | two decks y 4, x -50..50, z -2.5..2.5 (one 5 m wide bridge), stairs at x +-45 | cross the yard centre; rooms stay off it |
| Columns (hub_columns) | grid x in -40, -20, 20, 40 by z in -40, -20, 20, 40 (minus lane and spawn clear) | rooms put their wall plane flush with a column line or leave the column outside |
| Ziplines (hub_ziplines LINES) | 1: (-20,6.6,0) to (-45,2.6,-48); 2: (-30,5,20) to (30,5.2,20); 3: (52,3.7,51) to (11,5.4,31); 4: (15,2.6,-57) to (55,7.2,-57) | line 3 would pierce the range east wall: i08d moves its end to (17, 5.4, 33) |
| hub_dressing placements | doors (+-30,0), elevators (+-45,-30), pickups (+-20,15), ammo and health (+-16,40), zipline prop (-35,25), crates (+-22,-45) | crate (22,-45) sits next to the armory west wall; keep |
| hub_doorways | frames at (+-12,+-6) and (+-6,-12) | free standing yard frames, keep as yard dressing |
| Glass panes | course lane, catwalk, range back wall (+-12, 59.4) | range back wall panes stay, side walls at +-13 |

### 2.2 The four rooms and the yard (PROPOSED starting numbers; i08a prints DEMO_LAYOUT overlaps=0 against the table above before anything is built)

Room shell for all four comes from i06a (room_kit.gd: walls with door gaps, ceiling slab with optional openings, baseboard, wall panels with joints, surface tags). Doors are plain gaps 3.0 m wide and 3.0 m high with a sliding door leaf (sliding_door.gd) that opens when anyone is within 2.5 m, so bots and the player never get stuck. Nav rule (lead, 1:33 PM): every doorway is at least one agent radius wide, and in practice wider than two agent radii plus 0.2 m (1.0 m with the 0.4 m radius of section 3.4), because the bake shrinks the walkable area by the radius on each side; all door gaps here are 1.6 to 3.0 m. A sliding door leaf must open for nav agents too (step i08q3). Walls 0.4 m thick or more (SDFGI leak rule in i02). Ceiling slabs carry a surface tag and light fixtures from i02d.

| Room | Footprint (x from..to, z from..to) | Height | Doors | Light |
| --- | --- | --- | --- | --- |
| Range | x -13..13, z 26..60 (existing back wall z 60 is the berm wall) | roof y 7 | front wall z 26 with three gaps at x -9, 0, 9; no other | cold white overhead strips (practical 6000 K), three rows; dull amber warning lamps over the gaps (never red or blue); light from the doors |
| Armory | x 24..42, z -50..-30 | roof y 5 | main 3 m gap in the south wall at x 33; side 1.6 m gap in the west wall at z -40 | dull amber work lamp over the table (about 2400 K), white caged lamps, one cold strip over the counter |
| Team locker | x -58..-41, z 4..22 | roof y 4.5 | 3 m gap in the east wall at z 13 | white fluorescent, plus a team coloured ceiling wash strip (red if the local team is red, blue if blue) |
| Briefing | x -58..-41, z -26..-6 | roof y 4.5 | 3 m gap in the east wall at z -16 | dim, projector beam shaft, grey screen glow, one thin team coloured wall stripe |

Look v2 (Ethan, 1:59 PM): the Light column above is superseded for the armory, team locker and briefing by specs/hub-look-v2.md section 4 (team emissives are the main light; white fixtures dimmed to about one third; the armory's dull amber work lamp becomes a neutral 4300 K lamp). The range keeps its cold white strips. Position check (KINETIC Art, 2:20 PM): in code the team locker is at hub_rooms.gd KEEP_CLEAR TeamLocker Rect2(-58, -50, 18, 18), that is x -58..-40, z -50..-32 (room_team_locker.gd STATION (-44, 0, -41)), not at z 4..22 as in this table; zones and judge cameras follow the code.

East walls of the locker and briefing sit at x = -41 so the x = -40 columns stand free outside the wall. The armory column at (40, -40) stays as an interior pillar and (20, -40) stays outside the west wall.

#### Range (shooting range)

- Lanes: five lanes, centres x -8, -4, 0, 4, 8 (the existing target markers). Each lane has a booth: bench 1.4 x 0.9 x 0.6 m at z 28.6 (shooter side, behind the strip), two thin steel divider panels (0.05 x 2.2 x 2.0) between lanes from z 28 to 30.5, a lane number painted on the floor (white stencil, 1 to 5), a score monitor (grey screen, no glow beyond a practical) on the bench.
- Down range: paper targets on stands at z 50 (rubber feet, wooden frame, perforated paper with scorch pocks) in addition to the holo targets at z 55 (recolour in i08z); a rubber trap curtain and a stacked tyre berm at z 58..59.5; ceiling hung steel baffles at z 38 and 46 (y 3.4 to 7, full width) and angled side deflectors on both side walls (3 m tall, 8 m long); target winch rail and motor above each lane; sandbag stacks at the side walls.
- Hero props: range_lane_baffle (ceiling and side), range_paper_target stand x5, lane bench with clutter, score monitor, ammo crates (ammo_can_a stacks x3, crate_steel x2), ear protection hooks with two pairs of muffs, a target cart, a spent brass decal field in front of each booth, a "LIVE FIRE" stencil and a rules board (hub_signage.gd).
- Dressing list (at least 25 nodes): ammo cans, ear muffs, safety glasses box, cleaning kit on the side shelf, first aid box, fire extinguisher, hazard stripe on the firing line (matte, no emission), taped lane sheets, scorch and impact decals on the berm, cable runs and conduit along the ceiling, wall vents, a clock stopped at an odd hour, water stains below the roof vents.
- Life: one range shooter at lane 3 (NpcRangeShooter, section 3), one instructor behind lane 5 with a tablet, and the shots audible from the yard.

#### Armory (guns on display)

- North wall (z -50): three display bays, each 4 m wide, x 26..38. Bay 1 carbine rack, three carbines side by side: standard black, olive skin with holo sight, sand skin with reflex sight. Bay 2 SMG rack, three SMGs: standard black with iron sights, olive with holo, sand with reflex. Bay 3: pistols on a pegboard, four pistols (the RMR red dot at the rear of the slide with the low co-witness front sight is the stock pistol, so the four differ by skin: black, olive, sand, and one worn grey) and a knife board with three knives (black, olive and sand handles). All weapons come from weapon_models.gd build_weapon(id) now (carbine, smg, pistol, knife built in code, carbine, smg and pistol need the sight and skin variants, i08n) and swap to the assembled GLBs (i04) through its existing GLB hook.
- East wall (x 42): a sights board (iron, holo, reflex red dot: three optics mounted on a rail strip with labels) and a skins board (three painted swatch plates matching the skins, labelled in hub_signage.gd). Few options by design (Ethan): 3 sights, 3 skins.
- Centre: a display table 3.0 x 1.2 m under a hanging dull amber work lamp with a field stripped carbine laid out in parts (receiver, barrel and handguard, magazine (the STANAG curve), bolt, optic) and a cleaning mat.
- West wall: workbench 3.2 m long (workbench.gd, vise, parts bins, cleaning kit, a half assembled pistol), pegboard of tools.
- Door end: armory cage (armory_cage, mesh walls) with a counter and a sliding hatch, ammo can stacks (ammo_can_a, ammo_can_b), two crates, a weapon check in sign, a red caged lamp is NOT used; a white caged lamp over the door.
- Hero props: carbine_rack, smg_rack, pistol_board, knife_board, sights_board, skins_board, display_table (with exploded carbine), armory_cage, workbench.
- Armorer: one technician behind the counter (section 3).
- Later (not the demo): the racks become the gunsmith interactable of the tablet.

#### Team locker (customization; ONE room tinted to the local team, Ethan 1:11 PM)

- West wall (x -58): a bank of 10 lockers (locker_bank, 0.6 m wide each, doors dented and a few open with gear inside, small taped photos and number plates in the local team colour). North wall (z 4): 6 lockers. Centre: two long benches with boot racks underneath; a rack of helmets and caps on the south wall shelf; armor pieces (slim plate carrier, gloves, knee pads) on hooks.
- Customization corner (south east, around x -48, z 17): a plinth 1.6 m across and 0.2 m high with a mannequin or soldier posed in a runner stance (weight forward, hands relaxed), slowly rotating (6 degrees per second) while the player is within 4 m, lit by a white spot from above and a team coloured wash strip on the ceiling edge (the room's team bounce for SDFGI); a wall mirror (dark glass, rough 0.15, no holo glow); a kiosk (a slanted counter with a neutral grey screen tinted to the team colour by TabletTheme.accent(); a01) where customization will go later. Today it only displays and cycles through two loadout looks every 8 s (light runner variants from i05).
- The mannequin: soldier_factory.build_soldier(team) with force_state "idle" and a static pose, so it uses soldier.glb the moment it exists; a capsule is not needed because the factory already builds the code soldier.
- Hero props: locker_bank x2, bench x2, mirror, plinth with the soldier, kiosk, helmet shelf, gear hooks.
- Dressing (at least 20): gym bags, a towel, boots, water bottles, a duffel on the bench, a pinned roster sheet, a first aid box, a fire extinguisher, floor drain with a grate, cable run, vent, a dented trash can, stencils "TEAM LOCKER", a bench with a radio.

#### Briefing room

- A small tiered room: three rows of four briefing_chair facing the north wall (z -26), rows at z -12, -14.5 and -17 (chairs 0.55 m wide, 1.0 m spacing).
- North wall screen: 4.2 x 2.3 m wall_tv, neutral grey UI (a plan view of map 01 in greys with a thin team coloured header and route line; tinted to the team colour by a01's accent, never white glow, no neon). Two smaller side screens: ARGUS status in grey.
- Map table: 3.0 x 1.6 m at (-50, 0.9, -16), a printed greyscale terrain map under glass with small red and blue unit tokens (the only saturated bits) and a hanging lamp (practical white).
- West wall (hub wall): recessed fake windows with blinds and a light card behind them so overcast light comes through the slats (a dusty shaft from light_shafts.gd); whiteboard with a hand drawn plan (decal), clipboards, coffee cups, a thermos.
- Ceiling: projector_screen unused, projector hanging with a faint beam shaft (volumetric, dusty, white), cable bundles.
- Officer: one soldier at the screen pointing (talk pose), two soldiers leaning at the back wall.
- Hero props: wall_tv, map table, projector, briefing_chair x12, whiteboard, blinds.

#### The yard

- Motor pool (south east, x 19..41, z 36..57, under zipline 3's start): one box truck 7.0 x 2.5 x 3.2 at (27, 0, 41) yaw 0, one up armored light vehicle 5.0 x 2.2 x 2.2 at (34, 0, 52) yaw 90, two shipping containers 12.2 x 2.44 x 2.59 (single height under the cable) at (27, 0, 54) and (38, 0, 44) yaw 90, four jersey barriers, fuel drums (barrel_steel x5), a floodlight stand (white), pallets, tyre stack. Vehicles are code built (box body, cab, wheel cylinders, wear) from prop_kit with a GLB swap; no emissive except one white work light.
- Yard centre and smoke break (x -24..-12, z 4..14): a folding table, two benches, a radio_set, ammo cans as stools, three idle soldiers (section 3), cigarette-free (no smoke), a burning fire barrel (look v2: warm flicker light and flames, hub-look-v2.md 3.7).
- Course surround (x 38..44): hazard barriers and sandbags along the west edge of course B so the course reads as a training lane, a tall light tower (white work lights, unlit during the day), signage (hub_signage.gd) with dull amber edge paint on climbable edges (a03). Zipline start towers get the caged lamp and a rust stained pole.
- Perimeter: pipes and cable trays (i00b hub_pipes_trays), four corner watch towers (box base, ladder, unlit lamp) at (+-56, 0, +-56) with razor wire along the wall tops, a gantry along the north wall, vents and warm floodlamps on the wall (look v2: about 2700 K sodium white with strong bloom, hub-look-v2.md 3.7). No skyline, no neon, no rain: beyond the walls the haze fades to the overcast sky, and the megastructure skyline stays off in the hub.
- Supply dump (x -40..-24, z 30..54): pallet stacks, crates, a water tank on a stand, a generator with cables toward the tech bay.
- Tech bay (open sided canopy, x -56..-42, z 30..46, roof y 3.4 on 6 posts): two workbenches with parts bins, a welding corner, tool chests, cable reels, a drone dock for two drones, a generator, a parts shelf with spare rotors, task lamps (white).

### 2.3 Prop and surface needs (so i03 and i01 serve the demo first)

i03a prop_catalog gets these demo ids first (the rest of the i03 list follows after the demo): locker_bank, bench_long, boot_rack, wall_mirror, display_table, weapon_rack_wall, pegboard, workbench_clutter, armory_cage, briefing_chair, wall_tv, projector, range_lane_baffle, range_paper_target, lane_bench, ammo_can_a, ammo_can_b, crate_steel, crate_wood_a, barrel_steel, jersey_barrier, sandbag_wall, shipping_container, box_truck, light_vehicle, floodlight_stand, generator, cable_reel, pipe_run_straight, vent_duct_straight, junction_box, fire_extinguisher, wall_sign_panel, folding_table, radio_set, drone_dock. Surfaces: concrete_floor, concrete_wall, metal_painted, metal_stained, metal_rusty, rubber (range berm and mats), fabric_tech, plastic_dark, wood_pallet, glass_dirty. Strata or Blender GLBs only for the hero list (section 5, wave 3); everything else is code built first.

## 3. Life

All of it is built from soldier_factory.build_soldier(team) (group "soldier_factory"): the body is the code soldier until soldier.glb exists and then swaps by itself through player_model_loader.gd (pm06 Godot side, on godot-port now). Nothing needs a capsule. The factory result takes set_anim_state(dict) with the player anim contract keys (speed, vel_local, wish_local, on_floor, crouched, sprinting, sliding, wallrun_side, mantling, mantle_t, vaulting, air_time, look_pitch, turn_rate, aiming, aim_amount, firing, reloading, inspecting, health_ratio, dead, team). AnimController has force_state(s), has_clip(n) and get_clip(n) already (k01 landed). Soldier look for all NPCs (Ethan, 12:59 PM): light tactical runners built for parkour, not heavy armor (i05): slim plate carrier, soft gear, light helmet or cap with a headset, gloves, a lean runner silhouette, plus small team coloured armor accents (red or blue band, helmet or cap patch) and nothing else saturated. NPC soldiers are never in heavy armor. Staff (technicians, armorer) wear neutral grey or olive coveralls with no team accent (they are not on a team; the soldier factory needs a team value of an empty string that turns the accent mask off, see i05c).

### 3.1 Existing clips and what is missing

Retargeted Kimodo clips (C:\Users\ethan\kinetic-refs\assets\anims\kimodo\godot\glb\, 18): walk, walk_strafe_left, walk_strafe_right, walk_backpedal, run, run_start, run_stop, sprint, slide, slide_low_full, wallrun_left, wallrun_left_full, wallrun_right, wallrun_right_full, vault, mantle, wall_climb, tablet_raise. Code clips: idle, crouch, fall, ledge_hang and the rest of AnimClips.LOOPING. There is NO Kimodo idle, lean, talk, work or aim clip, and no zipline clip.

Until k03 lands, NPC idle variety comes from code only: the standard idle, a seeded phase offset, a head turn through anim_aim (look at a point of interest every 4 to 9 s), a yaw turn toward a partner, and a weight shift via the aim layer. That is acceptable for the first demo shots, but the poses in the table below are what makes the rooms feel alive, so k03 is on the queue (my lane, GPU lock).

### 3.2 Proposed Kimodo prompts (round 4, "k03_demo_idles", 10 to 12 s loops, 30 fps, in place; same Kimodo pipeline and loop closing as round 3)

| Clip | Prompt | Constraints and notes |
| --- | --- | --- |
| idle_low_ready | A person stands relaxed holding a rifle at the low ready, shifting weight from one foot to the other, glancing around slowly | both hands pinned to a rifle grip pose (the rifle_reload clip failed without constraints), feet planted |
| idle_lean_wall | A person leans back against a wall with one shoulder, arms crossed, relaxed, looking to the side now and then | back plane at x 0.25 m behind the hips, hand contact free; add a Blender wall plane check like ik_wall.py |
| idle_arms_crossed | A person stands with arms crossed, relaxed posture, sometimes shifting weight and looking at someone | feet planted |
| idle_talk | A person stands talking to someone in front of them, small hand gestures, nodding now and then | two mirrored variants (talk_a, talk_b) so a pair does not move in sync |
| idle_listen_nod | A person stands listening with hands on the vest, occasionally nodding | |
| bench_work | A person bends over a workbench working with both hands on small parts, looking down, small arm movements | hands pinned at 0.95 m height in front of the hips, feet planted, back angle 35 degrees |
| crouch_work | A person crouches beside a low machine and works on it with both hands | hands pinned at 0.4 m, knees at 90 degrees |
| sit_bench_rest | A person sits on a bench with elbows on knees, tired, looking at the floor | seat plane at 0.45 m |
| point_brief | A person stands in front of a screen, points at it with one arm, then looks at the audience and gestures | hand pinned toward the screen for 2 s |
| range_stance | A person stands in a firing stance aiming a rifle down range, small breathing sway, then lowers the rifle slightly | both hands pinned to the rifle grips, shoulders squared to a target 25 m ahead |
| drink_mug | A person stands holding a mug, takes a sip and lowers it | one hand pinned at chest height |

Each clip goes through the round 3 retarget, the twist flip fix, kimodo_validate.gd (deltaFlags 0) and sync-clips.ps1; files stay out of the repo. The Godot side needs an NPC pose API after k01e frees anim_controller.gd: i08m (Duet) adds play_pose(name, loop = true) / clear_pose() to AnimController that plays get_clip(name) over the state machine for NPC soldiers only (the player never calls it). Until then the NPCs only use "idle".

### 3.3 Scripts and lanes

| Script | Lane | What it does |
| --- | --- | --- |
| godot/scripts/data/demo_layout.gd | Claude (i08a) | pure data: room rects, door gaps, keep out table, DEMO_SHOTS, DEMO_WALK, NPC list, drone paths, the overlap check |
| godot/scripts/world/npc_soldier.gd (class NpcSoldier, group "npc") | Claude (i08i) | a soldier from the factory at a spot with a role (stand, lean, talk, work, shoot, guard), team or "" for staff; uses idle now and play_pose later; looks at a point of interest every 4 to 9 s; partner yaw for talk pairs; never blocks a doorway or a navmesh choke point (placed at least 1.5 m from a door gap); a standing NPC carries a NavigationObstacle3D (radius 0.4, avoidance on) so walkers steer around it; an NPC that moves uses NavigationAgent3D on the hub navmesh (section 3.4), never a hand path; collision body (capsule 0.35 x 1.7) so the player cannot walk through; not damageable by the demo |
| godot/scripts/world/demo_life.gd (group "demo_life") | Claude (i08i) | instances the NPC list from demo_layout: 8 soldiers (two at the smoke break talking, one sitting at the locker bench, one officer and two leaners in the briefing room, one range shooter, one gate guard), 3 technicians (two at the tech bench, one at the armory counter), prints DEMO_LIFE npcs=N; each NPC exposes set_mode(), so the replay or shots can freeze them |
| godot/scripts/world/npc_range_shooter.gd | Claude (i08i, same session) | the lane 3 shooter: aiming for 6 to 10 s, then a 3 round burst (muzzle flash via fx/muzzle_flash_fx.gd, shot sound from Sfx, brass eject, a hit puff on the target), reload every 30 rounds; fires blanks only (no damage, no player aggro) |
| godot/scripts/world/course_runner.gd (group "demo_runner") | Claude (i08j) | scripted course runners (below) |
| godot/scripts/data/demo_course_path.gd | Claude (i08j, same session) | the path data in parkour_course local space, from Tuning.COURSE_* so the course tuning stays the single source |
| godot/scripts/world/patrol_drone.gd (group "drone") | Claude (i08k) | drones (below) |
| godot/scripts/world/npc_technician.gd | Claude (i08i) | NpcSoldier subclass: work role, a small tool prop in hand, a flicker light (white, 3500 K, 1 m radius) and tiny spark particles in the welding corner, neutral coveralls, team ""; the drone repair loop (lifts a drone from the dock and puts it back) |
| anim_controller.gd play_pose | Duet (i08m) | after k01e only |

#### Bots on the course (course_runner.gd)

The real bots (bot_agent.gd) only walk, sprint, jump and crouch (its get_anim_state sets sliding, wallrun_side, mantling and vaulting to false), so they cannot run the course; bot_parkour_planner.gd is the later answer. For the demo the runners are scripted and kinematic, which is deterministic and cannot get stuck:

- 3 runners (two red, one blue, so both team accent colours are on screen), staggered 6 s apart, looping.
- Each is a factory soldier moved along a baked Curve3D built from the waypoints in demo_course_path.gd (positions in the course's local space, mapped through the node in group "parkour_course" so a moved origin still works), speed per segment, and the anim_state dict it feeds every frame: start pad: run_start into a sprint (sprinting true, speed 4.0 to 7); wall run corridor: wallrun_side -1 then +1 with a 0.15 s hop between and a roll lean; three vaults at the vault boxes (vaulting true for 0.8 s each); the low mantle at 1.8 m and the high mantle at 2.6 m (mantling true, mantle_t 0 to 1 over 1.1 s and 1.6 s); the slope into the tunnel (sliding true, crouched true); the takeoff deck and the 4 m gap (on_floor false, air_time counting, a ballistic arc), landing and a run to the finish pad; then a walking return along the course's west edge (x 44, northward) and restart.
- Because the soldier root follows a curve, not physics, the runner has no collision body and the player passes through it; mark it group "demo_actor", not "bot", so bot_manager, the kill feed and the match do not count it. The ghost or capsule is never used.
- Foot contact and the 5 cm foot float limit are checked with the probe frame stats like i05.
- Check item: with k01e landed, the clips shown are the Kimodo ones (run, sprint, slide, vault, mantle, wall_climb, wallrun).
- Ziplines (lead, 1:11 PM): a runner that rides a zipline uses a simple hang pose (ledge_hang code clip with the hands on the trolley point, legs together, a 2 degree sway at 0.6 Hz) moved along the cable by the zipline's own path, until the k04 zipline clips land after the rooms. Then course_runner switches to the k04 clips through AnimController.has_clip, no other change.
- Sprint (lead, 1:11 PM): the foot slip at full speed is not accepted; the runners keep the current sprint clip until the hand authored Blender sprint (9.4 m/s at 1.6x) beats it, then the clip file is swapped with no code change.
- A second runner on lane A (hub_builder wall run slabs) is optional (i08j2) and only if the first is done.

#### Drones (patrol_drone.gd)

- Code built quadcopter: 0.55 m body, four arms, four rotor discs (rotation 40 turns per second, translucent blur disc), a camera gimbal, matte gunmetal and dull grey plastic, one thin white status light (team colour for combat drones is not needed here), 5k to 15k triangles when a GLB replaces it (drone_scout sm-script; code fallback first).
- Motion (lead, 1:33 PM, replaces the Curve3D plan): avoidance only movement at a fixed cruise height with NavigationAgent3D (section 3.4). Each drone has a list of goal points (where to go), flies toward the current goal at 2.5 to 4 m/s with the agent's safe velocity, banks 12 degrees into turns, vertical bob 3 cm, looks along its velocity with a gimbal that glances at points of interest, and hovers 2 to 5 s at a goal before it picks the next one. No curve or spline along the goals.
- Drone 1 (yard loop, y 6): (-20, 6, 10) -> (0, 6.5, 22) -> (20, 6, 10) -> (30, 7, -10) -> (0, 6.5, -20) -> (-30, 7, -10) -> back; passes over the catwalk without clipping (catwalk y 4 plus rails).
- Drone 2 (range inspection, y 4): inside the range roof (y 7): (-10, 4, 30) -> (10, 4, 30) -> (10, 4.5, 56) -> (-10, 4.5, 56) -> back, 2 s hover over each lane number.
- Drone 3 (tech bay): docked on the dock pad at (-50, 0.5, 38), lifted and hovered by the repair loop for 12 s every 40 s, then docked; a second docked drone stays on the bench with its shell open (static).
- Optional drone 4: follows course B at y 7 at 3 m/s and films the runners (a tilt gimbal tracks a runner).
- Audio: each drone has an AudioStreamPlayer3D hum (section 4), pitch scaled by speed, max distance 25 m, doppler on. Collision none; keep out of room ceilings (path checked against the room rects in demo_layout). Drones are group "drone" (non-hostile, the bots ignore them).

### 3.4 Navigation for the hub life (lead, Dec 14 2026, 1:33 PM ET)

Rule: soldiers, technicians and drones move on a baked NavigationRegion3D (Godot's NavigationServer3D, which is built on Recast) using NavigationAgent3D with avoidance_enabled = true. Hand scripted waypoint paths (time lerps along a line, Curve3D or knot lists with cubic_interpolate, move_toward between fixed corners) are NOT allowed for them. A list of goal spots (where an actor goes next) is data and is fine; the route between goals must come from the navmesh (ground) or from agent avoidance (drones). Scripted parkour runners (parkour_demo_runners.gd, course_runner) are the exception and keep their scripted paths. The match bots (bot_agent.gd, bot_nav.gd AStar3D graph) are not part of this call.

Navmesh (step i08p, NEW godot/scripts/hub/hub_navmesh.gd, group "hub_nav"):
- One NavigationRegion3D baked at runtime over the hub rooms and the yard, after hub_rooms, yard_dressing and the props exist (wait for their "level_ready" markers or two frames), on a thread with NavigationServer3D.parse_source_geometry_data and bake_from_source_geometry_data_async. Mark "level_ready" when the bake finishes.
- NavigationMesh settings: agent_radius 0.4 (the soldier capsule is 0.35), agent_height 1.8, agent_max_climb 0.25, agent_max_slope 35, cell_size 0.2, cell_height 0.1; set the map to the same cell size and height (NavigationServer3D.map_set_cell_size and map_set_cell_height on get_world_3d().navigation_map) so there is no mismatch warning. parsed_geometry_type static colliders, source_geometry_mode root node children from the current scene. filter_baking_aabb = AABB(Vector3(-59.5, -0.5, -59.5), Vector3(119, 3.5, 119)) so the catwalk decks (y 4) and the room roofs are never walkable; agents walk under the catwalk.
- Parkour lanes are excluded (carved): NavigationMeshSourceGeometryData3D.add_projected_obstruction with carve on for lane A (x -8 to 8, z -55 to -5) and course B with a 1 m margin (x 44 to 60, z -15 to 54.5). The yard mantle boxes and the slide ramp are colliders, so the bake goes around them by itself. Zipline cables have no collider and do not matter.
- Doorways (lead): at least one agent radius wide; in practice wider than two radii plus 0.2 m (1.0 m) so the eroded mesh still connects. Sliding door leaves are left out of the source geometry (their own collision layer) and open for nav agents (i08q3).
- Checks it prints: HUB_NAV polys=N bake_ms=N doors_ok=N/N lanes_clear=yes|no. doors_ok: for every room door (from hub_rooms or demo_layout door data: the three range gaps, the armory south door and 1.6 m side door, the locker door, the briefing door) NavigationServer3D.map_get_path from a point 3 m outside to a point 3 m inside ends within 0.3 m of the inside point. lanes_clear: no navmesh vertex inside the two lane rects.
- Stuck watchdog (same script): every node in group "nav_actor" that has an unfinished target (NavigationAgent3D.is_navigation_finished() false, not in a pause or hover) and moves less than 0.15 m in a 2.0 s window prints NAV_STUCK name=<node> at=<pos> s=<seconds>. At the end of a demo_tour run it prints NAV_STUCK stuck=N max_s=X. i08b demo_tour adds "hub_nav" to the level_ready markers it waits for.

Ground actors (soldiers and technicians that move; step i08q in ambient_npcs.gd, the landed c07 script):
- Each moving NPC gets a NavigationAgent3D child (radius 0.4, height 1.8, max_speed 1.4, path_desired_distance 0.5, target_desired_distance 0.6, avoidance_enabled true, avoidance_layers 1, avoidance_mask 1) and joins group "nav_actor". Movement for a Node3D root: read get_next_path_position(), set agent.velocity to the desired walk velocity (1.2 m/s), and in velocity_computed(safe_velocity) move the root by safe_velocity * delta, turn toward the move direction (TURN_TIME smoothing), keep y on the navmesh with map_get_closest_point, and feed the speed to the stride swing (later set_anim_state speed).
- Goals: a seeded pick from a goal spot list (for example the tech bay bench, the motor pool, the range door, the armory door, the smoke break), never the same twice in a row, snapped to the navmesh with map_get_closest_point, 3 to 8 s pause at each goal. The two landed "walk" technicians (-30.6, 0, 26) and (-29.4, 0, 50) start at their slots and then wander between goals.
- Standing NPCs (sit, idle, talk, lean, tech_work, patrol_guard posts) stay put and get a NavigationObstacle3D (radius 0.4, avoidance_enabled true, avoidance_layers 1) so walkers steer around them. A guard that walks a beat uses the agent and goals like a technician.
- Each moving NPC carries a small AnimatableBody3D capsule (0.35 x 1.7) on the NPC collision layer, so the player cannot walk through it and door triggers can see it.
- The script's self test (the walker z position checks near the end of ambient_npcs.gd) is replaced by a nav test: with a baked map, a walker reaches its first goal within distance / 1.2 m/s plus 50 percent; without a map the test prints NAV skipped and passes.

Drones (step i08q2 in ambient_drones.gd, the landed c08 script). The simpler of the two flying options is picked: AVOIDANCE ONLY AT A FIXED HEIGHT, not a separate nav layer. A second navigation map or a baked layer at drone height would need its own bake, map and region for little gain, because the yard sky has no walls below the room roofs that the drones need to path around.
- Each flying drone gets a NavigationAgent3D (avoidance_enabled true, use_3d_avoidance false, radius 0.6, cargo 1.0, max_speed 4.0, avoidance_layers 2, avoidance_mask 2, so drones avoid drones and drone obstacles but not walkers) and joins group "nav_actor". It does not ask the map for a path: it sets agent.velocity toward its current goal in the horizontal plane and moves by the safe velocity from velocity_computed. Height is fixed per drone (recon 6.0, cargo 5.0, plus the existing small bob) and avoidance never changes it.
- The landed PATROL and FREIGHT knot lists become goal lists; the cubic_interpolate _loop is removed. Hover 2 to 5 s at a goal (the existing scan stop every third knot), then the next goal.
- Room rects and an inset of 1.5 m inside the perimeter walls are static NavigationObstacle3D outlines (vertices) on avoidance layer 2, so a drone never cuts across a room roof. A load time check prints DRONE_NAV goals=N crossings=0: no straight goal to goal leg crosses a room rect (if one does, move or add a goal, never add a curve).
- The janitor rover is a ground machine: it uses the ground navmesh like a technician (NavigationAgent3D radius 0.5, max_speed 0.4, avoidance layer 1), with goals at the four yard corners inset 2 m, replacing the move_toward PERIMETER loop.
- Docked and static drones (tech bay bench) stay static.

Runners (exception): parkour_demo_runners.gd keeps its scripted route. It may add a NavigationObstacle3D (radius 0.4, avoidance layer 1) to each runner so walkers yield where a runner crosses the yard.

Acceptance (all nav steps): HUB_NAV doors_ok=all lanes_clear=yes; DRONE_NAV crossings=0; in the demo_tour run NAV_STUCK stuck=0 (no agent stuck on a wall or door for more than 2 s); grep of ambient_npcs.gd and ambient_drones.gd finds no cubic_interpolate, Curve3D or position lerp along a fixed list for a moving actor; headless boot 600 frames passes with the bake.

## 4. Ambient sound

DEMO DECISION (Ethan, Dec 14 2026, 1:11 PM ET): procedural ambience only for the demo. No Freesound and no Sonniss downloads for now. Every cue below is built procedurally from sfx_recipes.gd; that is the plan, not a fallback. Spec basis otherwise unchanged: specs/audio.md (no raw files in the repo, credits in godot/CREDITS.md if files are ever added). Existing: audio/ambient_loop.gd (generated hum and rain), world/ambience_controller.gd (rain and wind), audio/reverb_zones.gd (outdoor, hangar, corridor presets on the SFX bus), audio/sfx.gd and sfx_recipes.gd (procedural), footstep_surfaces.gd. The hub art direction has no rain, so set the rain intensity to 0 here (rain_intensity export, set by hub_ambience).

### 4.1 What plays where

| Space | Bed (loop) | One shots and events |
| --- | --- | --- |
| Yard | low wind through the structures, a faint industrial rumble, distant generator, distant truck idle, no rain | distant range fire (low passed, 2 to 6 s bursts every 20 to 40 s, positional at the range), a PA click and a short ARGUS style chirp every 90 s (procedural), flag and tarp flaps, crows are not used |
| Range | HVAC fan, fluorescent buzz, a faint tonal ring | shot reports from the NPC shooter (reverb room preset "range": long tail, 0.7 wet), shell casings tinkle, target winch motor, paper target rattle, steel ping on a baffle |
| Armory | fluorescent buzz, small room HVAC, quiet | metal rack handle clinks, a bolt cycling, a magazine set on a table, a cleaning rod scrape |
| Team locker | fluorescent buzz, water pipe knock, low vent | a locker door close every 20 to 40 s, a bench creak, boots on tile, a radio squelch |
| Briefing | projector fan hum, AC rumble | a murmur of low voices (one CC0 crowd murmur or a speech like babble made procedurally), a chair creak, a keyboard, a radio squelch |
| Tech bay | generator hum, compressor cycling | ratchet, grinder, an arc welding hiss (rare, 3 s), a drone lifting (hum pitch up) |
| Everywhere | radio chatter: short squelch then 2 to 4 s of clipped static and a procedural chirp, 3D from the NPCs' shoulders, every 25 to 60 s per NPC; drone hum 3D (loop, pitch with speed) | footsteps by surface (existing) |

### 4.2 Implementation (procedural, the demo plan)

- i08l (Astra or Claude, NEW godot/scripts/audio/hub_ambience.gd, group "hub_ambience"; in flight on Astra per Pipeline 1:12 PM): reads the room rects from demo_layout.gd, makes one Area3D per room, crossfades the "Ambient" bus (yard bed -6 dB inside rooms, room bed up) over 0.8 s, switches the SFX reverb preset through reverb_zones.gd (add presets "range", "armory", "locker", "briefing" there: one edit each in the same step, because reverb_zones.gd is a small file), puts positional AudioStreamPlayer3D beds at fixtures (a buzz at each ceiling strip, max distance 12 m), schedules the events above from seeded timers, and ducks the outdoor bed when the player is in a room. Prints HUB_AMBIENCE beds=N procedural=N files=0.
- Every cue is generated: AudioStreamGenerator or baked AudioStreamWAV buffers built at load from sfx_recipes.gd (filtered noise for wind, HVAC and room tone; detuned sines plus 100 and 120 Hz harmonics for fluorescent buzz and generators; band passed noise bursts for radio squelch and static; short noise clicks and resonant pings for metal clinks, brass, locker doors and rack handles; low passed noise bursts with a long tail for distant fire; a pitched hum with speed for drones; a slow murmur from band passed noise with a syllable rate envelope for the briefing room). Seeded, so the judge and the replay hear the same thing.
- Keep the ResourceLoader.exists("res://assets/local/audio/<group>/<id>.ogg") check in the code as an override hook (no file exists, so it never triggers in the demo), so real files can be dropped in later without code changes.
- No music, no looped songs (audio.md). The outdoor beds stay quiet and wide.
- Acceptance: the 4.1 table plays in each space in the built EXE; the HUB_AMBIENCE line shows files=0; no clipping above -1 dBFS on the master bus in a 60 s probe capture.

### 4.3 Sources (DROPPED for the demo)

Freesound and the Sonniss GDC bundles are not used for the demo (Ethan, 1:11 PM). The download steps, the licence check and the Freesound login question are removed. If real recordings are wanted after the demo, reopen this with a fresh card to Ethan; until then audio.md's CC0 rules apply unchanged to anything new.

## 5. Demo first queue (this week)

Lane key as in i00: PC = PC edit lane (one edit per job, no new files), Claude = heavy lane (multi file, new files, Blender), Duet = scripts/game owner (anim_controller and viewmodel), Strata = Blender models only (slow), Art = KINETIC Art (Kimodo and review). The GPU lock rules in i00 apply to every Blender session and every EXE probe.

Status check before wave 0: i00a is DONE (Pipeline confirmed at 1:12 PM: the duet merge landed at 12:31 PM as f632ef9d and godot-duet was fast forwarded to it). Skip i00a.

LANDED already (godot-port, Astra API lane): i02a (3188823), i01a with material_defs folded in (96b84c2), i01b (9fa26e7), i01e (3655bc4), i02d (4420b0e), i03e crate (f95cd19), door (dc8887f), pickup (a09c7e0), health pickup (84ae497), i08e room_range (31069a0) and room_armory (4b1588d). Strike them from the queues below; the lists keep their names so the order still reads. PC064 (hub_rooms.gd into main.gd PARTS) is at the top of the PC lane.

Wave 0, first (cheap, unblocks everything): i00c shot harness and the BASELINE shots, i00b wiring in three batches, i02a gi_rig.gd (LANDED 3188823) plus i02b (SDFGI on), a01 re-queue (PC032, PC035, PC033).

NEW, top of the PC lane right after PC064 (1:45 PM):
- i08a2 (PC, one edit in hub_rooms.gd where it instances room_armory.gd, or in room_armory.gd _ready if hub_rooms does not exist yet): move the landed armory off parkour course B to the i08 footprint with one parent transform: rotation 90 degrees about +Y, then translate (20, 0, 9). That maps the room centre (49, 13) to (33, -40), the footprint to x 24.3 to 41.7, z -49 to -31, and the west door at z 13.5 to the south wall at x 33.5, which is the i08 layout. In GDScript: armory.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(90.0)), Vector3(20, 0, 9)). Check: DEMO_LAYOUT overlaps=0 and no node of the armory inside x 45 to 59, z -14 to 53.5. The armory judge cameras (a01, a02, a04) need this first.

Wave 1, what the demo rooms need to look right (Claude serial, PC parallel):
- Claude (Astra while Claude is down): i01a material_defs and material_lib (LANDED 96b84c2), i01b material_pass (LANDED 9fa26e7), i03a prop_catalog (demo ids first), i03d prop_kit (code fallbacks for the demo ids), i02d practical_fixtures (LANDED 4420b0e), i08a demo_layout.gd (data, check, shots; add the y09 row and the optional per-shot fov), i06a room_kit and hub_rooms (four rooms only), i03b prop_zones, i03c prop_scatter, i01e decal_scatter (LANDED 3655bc4).
- PC parallel: i01c, i01d (four hub_builder edits), i02c (four edits), i06d arcade removals (six PARTS edits) and i06e (hub_dressing.gd: drop the jump pad placements), i08c demo_tour PARTS line (after i08b), i08d zipline 3 end retarget (hub_ziplines.gd one edit), i08z neutral colours (recolour edits, below), i01f wet patches, i01g flat colour census.
- Art: Kimodo k03 clip generation (GPU lock, between Blender windows).
- Deliverable gate: build N with materials, lighting and prop kit in the hub; the 8 i00c shots plus before and after. KINETIC lead gets the first hub before and after pair here.

Wave 2, the rooms and the yard (Claude, one session per two rooms; PC parallel):
- i08e room_range.gd (LANDED 31069a0) and room_armory.gd (LANDED 4b1588d, needs i08a2); i08f room_locker.gd (ONE room tinted to the local team, Ethan 1:11 PM) and room_briefing.gd (in flight on Astra; this replaces i06's room_lounge and room_social, so the in flight room_social is DEFERRED: land it unwired or park it); i08g yard_dressing.gd (motor pool, smoke break, course surround, towers, supply dump, tech bay canopy) (Claude); i08n weapon display and sight and skin variants for weapon_models.gd (Claude, new weapon_display.gd; no edit to weapon_models.gd beyond the existing GLB hook); i06c (PC, main.gd: hub_rooms.gd and yard_dressing.gd PARTS lines); i03e missing prop scripts (crate, door, pickup, health_pickup: all LANDED f95cd19, dc8887f, a09c7e0, 84ae497); i03h (PC).
- i08o (NEW, Ethan 1:11 PM; Astra or Claude, NEW godot/scripts/hub/ridge_silhouette.gd, group "ridge_silhouette"): a distant ridge and tree line silhouette above the hub walls on all sides, overcast and hazy, no detail. Spec below.
- i08o2 (PC, main.gd, one edit): add "res://scripts/hub/ridge_silhouette.gd" to PARTS next to the other hub parts.
- Gate: build N+1, the 23 fixed demo shots (empty rooms, no life yet), including y09 with the ridge.

Wave 3, life and sound (Claude, then Duet):
- i08i npc_soldier, demo_life, npc_technician, npc_range_shooter (Claude); i08j course_runner and demo_course_path (Claude); i08k patrol_drone (Claude); i08l hub_ambience (Astra, in flight; procedural only, section 4); i08b demo_tour (Claude, can run in wave 1); PC PARTS lines for demo_life, course_runner, patrol_drone, hub_ambience (four main.gd edits, each its own job, named on purpose).
- NEW (lead, 1:33 PM): hub navigation, section 3.4. The landed life scripts (c07 ambient_npcs.gd, c08 ambient_drones.gd on origin/godot-astra-api) use hand paths, so:
  - i08p (Astra API, NEW godot/scripts/hub/hub_navmesh.gd, group "hub_nav"): runtime baked NavigationRegion3D over the rooms and yard, lanes carved, door and lane checks, stuck watchdog. Prints HUB_NAV and NAV_STUCK.
  - i08p2 (PC, main.gd, one edit): add "res://scripts/hub/hub_navmesh.gd" to PARTS after hub_rooms.gd and yard_dressing.gd (after PC064) and before the life parts.
  - i08q (Astra API, nav migration, one file: godot/scripts/hub/ambient_npcs.gd): moving soldiers and technicians on NavigationAgent3D with goals, standing NPCs as NavigationObstacle3D, the self test switched to a nav test. Needs i08p.
  - i08q2 (Astra API, nav migration, one file: godot/scripts/hub/ambient_drones.gd): drones on avoidance only NavigationAgent3D at a fixed height with goal lists and room obstacles; the janitor rover on the ground navmesh. Needs i08p for the rover only.
  - i08q3 (PC, one edit, godot/scripts/props/sliding_door.gd lines 90 and 96): open and close for bodies in group "nav_actor" as well as "player". Cheap and independent.
  - Do them on the branch that carries c07 and c08 (godot-astra-api today) so the merge to godot-port brings nav movement; c07 and c08 movement is not signed off without i08q and i08q2.
- Duet after k01e: i08m play_pose, i02e viewmodel lighting, i04d and i05 swaps below.
- Gate: build N+2 with life; the walk path video; HUB_NAV doors_ok=all lanes_clear=yes and NAV_STUCK stuck=0 in the demo_tour run.

Blender and Kimodo lane (runs next to the code waves, serialized on the PC GPU lock, never while an EXE probe runs): pm01b, pm02b (rig), pm03b (gear: light runner kit, see i05), pm05b (fp arms and fp body, see i05), w01 to w07 (carbine), w08 (pistol), w10 (knife), then the SMG (new job w11, brief below), then the hero prop GLBs: shipping_container, locker_bank, carbine_rack and the weapon racks, briefing_chair, wall_tv, workbench, armory_cage, range_lane_baffle, range_paper_target, display_table, box_truck, light_vehicle, drone_scout (about 14 scripts; Strata for the long tail, Claude for the first six). Every GLB is optional: the code props show first.
- w11 SMG (Ethan 1:11 PM: one reference render goes to him through the lead for approval BEFORE the full model; then the full model): one Blender script like w01 to w07: a compact SMG (about 60k triangles LOD0, folding stock, short barrel, vertical grip optional, ejection port, STANAG compatible magazine in a short 25 round version; concept: none yet, so a reference sheet is built first: I will draw it from the carbine sheet and ask Ethan to approve one render before the full model).

Wave 4, weapons and soldiers into the build (code side, these need their producers): i04b, i04c, i04d (weapon models into the viewmodel, four weapons), the weapon switch hook (below), i05c team accents (small accents only), i05d, i05e, the fp body (full legs), the sign off pass.

Decisions and cuts for the demo (Pipeline: remove these from the active queue):
- DEFER i07 completely (Rooftop Yard: i07a to i07f, rf_d07 megastructure wiring) until after the demo.
- DEFER i06's room_social (common hangar) and room_lounge; the hangar is just the open yard, and the lounge is gone for now.
- DEFER i05f LOD distance (rf_d04) and i05g third person player views (rf_d06): the game is always first person; the player never sees a third person body except in the locker mannequin.
- DEFER the full i03f prop GLB list; only the demo hero list above.
- DEFER the tablet customisation behind the locker kiosk and the gunsmith (display only).
- KEEP a02 (team colour Set A or B), a03 (battle wear and amber edge paint, as i01e decals), a04 (team light fixtures, folded into i02d), k01e then build (needed for the course runners and tablet).
- Weapon switching stays in Pipeline's guns slice (see i04e): this brief adds nothing to it.

### Look v2 (Ethan, Dec 14 2026, 1:59 PM ET; spec specs/hub-look-v2.md)

Lanes: Astra API for new files and multi-line edits, PC for one existing file with one or two blocks. CHEAP steps go into tonight's hubdemo1 cut together with i02g to i02g5, i01j and i01k; the rest go to the lighting and armory gauntlet passes (specs/hub-judge-angles.md).

CHEAP, hubdemo1 (emissive trim):
- i08r (Astra API, NEW godot/scripts/hub/hub_team_emissives.gd, group "hub_team_emissives"): team LED trim inside the armory, locker and briefing. Rooms from hub_rooms.gd KEEP_CLEAR (Armory, Briefing, TeamLocker); waits for rooms_ready, finds each ceiling by a ray up from the room centre (fallback 4.5 m). Per room: ceiling edge strips 0.03 x 0.03 m in a gunmetal channel 0.02 m under the ceiling along all four walls, broken at door gaps, emission 8; baseboard strips 0.03 x 0.02 m at 0.15 m on the two long walls, emission 6; door frame strips 0.04 x 2.8 m inside each door, emission 8; one shadowless OmniLight3D per 4 m of ceiling strip, energy 0.8, range 5. Team colours RED (1.0, 0.12, 0.08), BLUE (0.10, 0.32, 1.0); set_team(team) recolours everything (default red, same source as room_team_locker.gd set_team). Meshes join group "team_emissive" (never the old "neon" group; material_pass already skips emissive surfaces). Counts its lights and stays inside LIGHT_LIMIT 96 together with practical_fixtures.gd. Prints "HUB_TEAM_EMISSIVES rooms=3 strips=N lights=N". self_test builds one room box and checks set_team recolours albedo and emission.
- i08r2 (PC, main.gd, one edit): add "res://scripts/hub/hub_team_emissives.gd" to PARTS right after "res://scripts/hub/hub_rooms.gd".
- i08r3 (PC, godot/scripts/hub/room_team_locker.gd, TWO small edits): (1) the team_strip material becomes emissive: _finish("team_strip", _team_color) gets glow 6.0 (check _finish's parameter order in the file); (2) in set_team, next to "_materials["team_strip"].albedo_color = _team_color", also set ".emission = _team_color". self_test (3 lights, albedo checks) still passes because no light is added.

Lighting and armory gauntlet passes:
- i08s (Astra API, same file hub_team_emissives.gd): the bridge. Above every room door on the yard side (armory door at x 33.5, z -31 per hub_rooms.gd; read the other gaps from the room scripts), a team sign panel 1.6 x 0.35 m with the room name as a dark stencil over team light, emission 8, gunmetal frame; a SpotLight3D under it aimed down and out at 50 degrees, team colour, energy 3.0, range 7, angle 50, shadow off, light_volumetric_fog_energy 1.0. Inner side of each door: a 1.2 x 0.25 m sign, emission 6. The range doors get the yard side sign only. Needs i02j for the puddle on each door apron. Judge shots a01, r03, l01, b01.
- i08t1 (Astra API, godot/scripts/hub/room_armory.gd): team screen 3.0 x 1.2 m over the cage counter (body emission 4, UI lines 6, dark team base, SpotLight3D facing out, angle 70, energy 2.5, range 9); rack backlight panels 0.6 m behind the carbine, SMG and pistol racks, emission 3; neutral key dimmed: BENCH_ENERGY 1.8 to 0.8, SPOT_ENERGY 3.0 to 2.0, the display table lamp neutral 4300 K (1.0, 0.93, 0.84). Judge: a01, a02, a04.
- i08t2 (Astra API, godot/scripts/hub/room_briefing.gd): the north wall screen (SCREEN_SIZE 6.0 x 3.4) becomes the big team screen (dark team base, greyscale map with team lines and header, body emission 4, lines 6, a SpotLight3D facing out, angle 70, energy 2.5, range 9); STRIP_ENERGY 1.6 to 0.7; the projector beam stays white. This replaces i08 2.2's "neutral grey UI" for this screen. Judge: b02, b03.
- i08t3 (Astra API, godot/scripts/hub/room_team_locker.gd): kiosk screen team tinted, emission 4; white strip omni 2.5 to 1.0, station spot 3.0 to 2.0, the amber lamp (1.0, 0.72, 0.35) to neutral (1.0, 0.90, 0.78) at 0.8; update self_test if the light count changes. Judge: l01 to l03 (red and blue).
- i08u (Astra API, godot/scripts/visual/material_lib.gd plus the three room scripts, or one helper in hub_team_emissives.gd): polished interiors: new keys concrete_polished [4.0, (0.16, 0.165, 0.17), 0.12, 0.0, "concrete_floor", 0.20] and metal_polished [2.0, (0.30, 0.30, 0.30), 0.28, 0.85, "steel_stained", 0.55]; a dry polished floor plate 0.01 m above y 0 in each room rect minus 0.4 m (no puddles indoors); racks, lockers and counters retagged metal_polished. Needs i01j's roughness_scale.
- i08v (Astra API, godot/scripts/hub/hub_yard.gd): warm practicals: _flood becomes a SpotLight3D (1.0, 0.72, 0.42), energy 6.0, range 24, angle 38, shadow on, light_volumetric_fog_energy 2.0, lamp head emission (1.0, 0.80, 0.55) at 16; two burning barrels (smoke break, motor pool): OmniLight3D (1.0, 0.52, 0.20), energy 3.5, range 10, flicker 0.75 to 1.25 at about 8 Hz, GPUParticles3D flames emission 12 and grey smoke; optional one warm orange flare, never red. Shadowed lights stay at 12 or fewer in total. Judge: y01, y04, y05.
- i08w (Astra API, godot/scripts/hub/hub_yard.gd, after i08v): clutter: MIN_PROPS 80 to 140; jersey barrier lines (matte dull amber and black stripes, no emission), sand barriers, crate stacks, a second light vehicle, a burnt out car hulk on concrete_dark_wet, rubble at wall bases, cable runs, tarped pallets. Every prop passes the demo_layout keep out check and HUB_NAV doors_ok=all lanes_clear=yes. Judge: y01, y02, y04.

### i08z Neutral colours in the demo's visible pieces (PC lane, one edit each)

Things the demo will show that break the new colour rule (only team red and blue, plus small team accents, are saturated): hub_builder.gd range firing strip Color(1, 0.8, 0.1) with emission 2.0 (make it matte dull amber (0.85, 0.78, 0.63), emission 0); range_targets.gd HOLO_ORANGE (1.0, 0.45, 0.1) (make it a neutral light grey (0.85, 0.87, 0.9) with a thin white hit flash); parkour_course.gd ARROW_COLOR cyan (0.1, 0.9, 1.0), FINISH_COLOR green (0.2, 1.0, 0.4) and FALL_COLOR orange (1.0, 0.45, 0.05) (make them dull amber and white paint, no emission: climbable surfaces use the dull amber edge paint of a03, the finish pad is white); hub_ziplines.gd ARROW_COLOR cyan (make it dull amber, ARROW_GLOW 0). The neon lint passes them today because they are old lines; the demo shots would show them.

### i08o Ridge and tree line silhouette above the hub walls (NEW, Ethan 1:11 PM)

Goal: from anywhere in the yard, a pale, hazy ridge and tree line shows above the 8 m perimeter walls on all four sides, like the hills behind Gun Runner or the flat horizon in Blade Runner 2049's farm shots (judge refs yard_course_06, yard_course_03, lighting_03). No detail: no windows, roads, lights, towers or city. Desaturated grey to grey green only. The megastructure skyline stays OFF in the hub.

Reuse check (godot-port 4b1588d):
- scripts/world/megastructure_skyline.gd (class MegastructureSkyline, 85 lines): REUSE ITS PATTERN, NOT ITS SHAPES. Its seeded ring placement (count, ring_min, ring_max, keep_out_arc_deg, center), the no shadow and GI disabled MeshInstance setup and the visibility_range_end are exactly what the ridge needs. Its geometry (three stacked boxes, 120 to 420 m tall) is a megastructure, which the hub must not show, and its material keeps disable_fog = false, so under the hub fog (LIGHT_FOG_DENSITY 0.012, transmittance about 9 percent at 200 m and near 0 beyond 450 m) it would vanish completely. So do not instance it for this; copy the ring and node pattern into ridge_silhouette.gd.
- scripts/hub/skyline_backdrop.gd: DO NOT USE in the hub. It is the old rainy neon dusk skyline (purple to orange sky, window grids, blinking aircraft lights, neon billboards). Only its idea of materials that skip scene fog and fake their own atmosphere carries over.

Build (all code, seeded, no textures needed):
- Three layers, full 360 degree rings around the hub centre (keep_out_arc 0):
  - Near tree line: 180 to 260 m out. A low ridge crest strip (a ribbon mesh along the ring, crest height 22 to 32 m above the yard floor, noise along the ring at 2 octaves) topped with tree clusters made of instanced low poly cones or alpha cut silhouette cards (8 to 14 m tall, clumped, gaps every 30 to 80 m). MultiMesh for the trees.
  - Mid ridge: 380 to 520 m out, ribbon crest 60 to 100 m, smoother noise, a few saddles.
  - Far ridge: 800 to 1200 m out, ribbon crest 140 to 230 m, very smooth, broad.
- Target: seen from the yard centre at eye height the crest tops sit 7 to 14 degrees above the horizon, so they clear the wall top (about 6 degrees from the centre) by at least 1 degree everywhere; from y09 (catwalk deck) the band shows from 2 degrees up.
- Material per layer: StandardMaterial3D, unshaded or lambert with roughness 1, no emission, disable_fog = true, colour = mix(layer base, horizon fog colour, haze) with base grey green (0.30, 0.32, 0.31) and haze 0.55 near, 0.75 mid, 0.88 far; read the fog colour from the WorldEnvironment at _ready so a fog tweak keeps the ridge in step. A vertical gradient (crest slightly darker than the base, base melting into the fog colour) so there is no hard bottom edge. Contrast against the sky: near 12 to 18 percent, mid 7 to 10, far 3 to 5.
- No shadows, gi_mode disabled, visibility_range_end 1500, no collision, no lights. Triangle budget about 60k total (FPS is not a constraint, but there is no reason to spend more).
- Prints HUB_RIDGE layers=3 trees=N tris=N min_clear_deg=X (min_clear_deg measured against the wall top from the yard centre and from the four yard quarter points).
- Acceptance: y01, y03 and y09 show the ridge above the walls on the west, east and north sides; one extra probe frame looking south over the range roof shows it on the south side; LOOK_AUDIT neon 0 and median luma still 0.30 to 0.40; the judge rubric in specs/hub-judge-angles.md 4.6 passes (no detail, no saturated colour, no hard dark edge).

## 6. Dependencies on other briefs (read before starting a step)

- i01 and i02 supply materials and lighting; every room script tags surfaces (concrete_wall, metal_painted, glass_dirty, rubber) and adds no lights beyond what practical_fixtures asks for (at most 96 lights, 12 shadowed).
- i03 supplies the prop kit; i08 adds the demo ids and the room themes (range, armory, locker, briefing).
- i04 and i05 are re-scoped: four weapons, a few sights and skins, light tactical runners, full body in first person (see those briefs).
- The accent colour comes from team_colors.gd (a02's pick); the demo uses whatever the file says.

## 7. Open questions for the lead or Ethan (all answered Dec 14 2026, 1:11 PM ET)

1. Sights and skins: ANSWERED by the lead: 3 sights (iron, holo, reflex) and 3 skins (black, olive, sand). The pistol keeps its RMR.
2. Team locker: ANSWERED by Ethan: one room tinted to the local team.
3. SMG art: ANSWERED by Ethan: one reference render to approve first (sent to the lead), then the full model.
4. Sound downloads: ANSWERED by Ethan: none for the demo; procedural ambience only (section 4).
5. Scripted runners instead of real parkour bots: ANSWERED by the lead: approved for the demo, with a hang pose on ziplines until k04.
6. Distant ridge or tree line: ANSWERED by Ethan: yes, overcast and hazy; step i08o.
