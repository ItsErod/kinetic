# Rerouted job map01_facility_blockout

Rerouted from astra because it hit a usage limit (standing rule: limited workers hand their queue to the others). Work on branch godot-duet, same gate, same rules as the rest of your jobs. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.

---

First real map blockout for v0.2.0 (Ethan, round 6): a LARGE map for 6v6, mostly indoor facility corridors, overcast daytime outside, battle-worn. Generate it from code or a .tscn built by a headless script (godot/scripts/maps/facility_alpha.gd with a build() that creates the greybox): two team bases at opposite ends (red side west, blue side east), a long central atrium with a skylight, 3 main corridor lanes (north, middle, south) connected by cross halls, vertical routes (catwalks, vent shafts, stair wells), wall run friendly long walls in at least 4 corridors, vault and mantle props (crates, cargo containers), 2 outdoor courtyard cut outs with overcast light, and spawn rooms with 6 spawn points per team. Target footprint about 160 m by 100 m, 12 m ceiling in the atrium and 4.5 m in corridors. Name regions (RedBase, BlueBase, Atrium, LaneN, LaneM, LaneS, Courtyard) as Node3D groups, add navigation hints for bots (waypoint nodes in group bot_waypoint). Unit test that spawn points and region nodes exist. Commit message starts with map01.
Rules for every job: GDScript for Godot 4.8 under godot/ only, one commit starting with the job id, keep the gate passing (headless script check and import), add a unit test under godot/tests/unit when it makes sense, never open the Godot editor or launch the game on the main desktop (headless commands only), automated runs must use QuietMode (no mouse capture, no focus, no warp). Never use the em dash character anywhere. Read docs/kb/05-decisions.md on the kb branch first for Ethan's decisions (Dec 13 and 14, 2026).


MERGED FROM THE LORE BOARD (Dec 14 2026, the lore job c132 is dropped as duplicate of this one): The layout numbers in docs/kb/briefs/lore-maps.md (Map 01 spec: 160 by 100 m footprint, red spawn hall west at x = -70, blue east at x = +70, six assembly bays per team, atrium with mezzanine and six skylight bays, north, centre and south routes, 2 power rooms, 8 wall run lanes, 12 vault covers, 6 mantle blocks, 4 climb surfaces) win over this brief. Read them from M5415 (godot/scripts/data/maps/map01_layout.gd) when merged, the c132 builder role is part of this job. Use the Strata kit pieces sm050 to sm057 and sm104 to sm109 when their GLBs exist, greybox boxes otherwise.

--- c132_map01_builder brief (from docs/kb/briefs/lore-maps.md) ---
### c132_map01_builder: Map 01 greybox builder from the layout data

Ethan priority: P5 team deathmatch (lore, map 01)
Main file: `godot/scripts/maps/map01_builder.gd`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)
Depends on: M5415 layout data

Read docs/kb/briefs/lore-maps.md (map 01 spec and the Rooftop Yard spec) and docs/kb/lore/conflicts-and-open-questions.md (C5, C6) first. Build map 01 (large indoor overcast facility for 6v6) as a greybox from godot/scripts/data/maps/map01_layout.gd: floors, walls, doors and cover as CSG or box meshes with collision, team spawn bays with the nanobot spawn markers, wall run lanes, vault covers (1.0 m), mantle blocks (1.8 m), climb surfaces, two power switch rooms, one lift, skylight openings with the overcast light. Use the Strata pieces (sm101 to sm109) through a swap point when their GLBs exist (res://assets/local/models/...) and fall back to boxes. Group names: map01, spawn_red, spawn_blue, wallrun_lane, wallclimb. Do not edit the hub scene.

Acceptance: Headless boot of the map for 600 frames, a count of lanes, spawns and covers printed, gate passes.

