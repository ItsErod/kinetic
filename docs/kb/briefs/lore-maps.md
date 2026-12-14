# Map briefs (map 01, Rooftop Yard, camps)

Added Dec 14, 2026 (overnight pass, applies Ethan's card answers). Read first: [../lore/README.md](../lore/README.md), then [../lore/story-bible.md](../lore/story-bible.md) and [../lore/conflicts-and-open-questions.md](../lore/conflicts-and-open-questions.md).

Tonight's round 6 answers win: the first map for v0.2.0 is large (6v6), overcast daytime, mostly indoor facility corridors, battle-worn with scorch marks and damage, with each team's side lit in its colour, volumetric fog, reflections and bloom, 240 fps target on the 5080. Map order (Ethan, Dec 14 2026, round 8): map 01 is the Barracks and Assembly wing, the Rooftop Yard is map 02. Season 0 launch maps (round 10): map 01, the Rooftop Yard and the Kill House. First bot match (round 8): 6v6 team deathmatch on map 01, the player plus 11 bots, medium difficulty (round 10).

## Map 01 spec: Barracks and Assembly wing (Ethan, Dec 14 2026, round 8)

Canon (rounds 6 and 12): large for 6v6, overcast daytime, mostly indoor facility corridors, battle-worn with scorch marks and damage, team colour lights each team's side, interactives: power switches that kill the lights and moving platforms and lifts, breakable glass and small props only, ambience: PA announcements, training drones, live scoreboards on facility screens, rival corp propaganda. Spawns are nanobot assembly bays. The scoreboard exists only in the wrist tablet. The player moves at Titanfall pace (see lore-movement-gunplay.md), so rooms are big and corridors are wide enough to wall run.

Proposed layout (numbers are starting values for the layout data job, meters, Y up, red spawn west at negative X, blue spawn east at positive X):

- Footprint about 160 m (X) by 100 m (Z), two floors plus a mezzanine ring in the atrium. Main hall ceiling 9 m, corridor ceiling 3.6 m, corridor width 3.2 m to 4.0 m (never below 3.2 m so a wall run still has room to leave).
- Red spawn hall at x = -70, blue spawn hall at x = +70, each 30 m by 40 m, six assembly bays per team in a row along the back wall (spawn_red and spawn_blue markers, z from -10 to +10).
- Central atrium ("exercise hall") at x = 0: 40 m by 30 m, 9 m high, with a mezzanine at +4.5 m, six skylight bays for the overcast light, a lift (moving platform) between the floor and the mezzanine.
- Three routes between the spawn halls: north corridor at z = -35, centre route through the atrium, south corridor at z = +35, joined by four cross corridors. A flank path through a breach in a wall near each power room (sm104).
- Two power rooms (north at x = -20, z = -45 and south at x = +20, z = +45). A power switch in each kills the lights of the corridor next to it for 20 seconds (proposed duration).
- Wall run lanes (sm108): 8 lanes of 12 m, on both walls of the north and south corridors, on the east and west walls of the atrium, and in two cross corridors.
- Vault covers (sm106, 1.0 m): 12, six in the atrium, two in each spawn hall, one per corridor.
- Mantle blocks (sm107, 1.8 m): 6 spread through the atrium and spawn halls.
- Climb surfaces (sm109, 4 m): 4, two for the atrium mezzanine and one at each spawn hall exit.
- Sight lines: at most 40 m inside corridors, up to 60 m in the atrium. At 10.8 m per second a spawn to spawn crossing takes about 14 seconds.
- Dressing: scorch marks near doors and breaches (decals sm132), stencils (sm133), propaganda screens and posters (sm113, sm135), assembly bay signs and cradles at the spawns (sm110, sm111), PA speakers (sm114), a facility screen scoreboard near each spawn (sm113), training drones (sm116) circling the atrium, the NFR insignia painted over in corp colours on each side (sm134).
- Light: overcast daylight through skylights, dim caged lights (sm103) with a few broken, red lamps and strips on the west side, blue on the east side, neutral grey in the middle third (c128 team side lighting, c127 overcast preset).

## Rooftop Yard spec (canon from round 22, map 02)

Skyline (Ethan, Dec 14, 7:49 AM ET): huge brutalist megastructures fading into the grey fog, silhouettes and haze depth only, no lights or signage. Built by godot/scripts/world/megastructure_skyline.gd (M5822); c133 instances it at the map centre.

Canon: medium size built for 6v6, three lanes, a climbable construction crane as the signature feature, unlit brutalist megastructure skyline (no neon, Dec 14), scoreboard only inside the tablet. Default mood overcast daytime haze, no neon and no rain (Dec 14); older round 12 asked for rainy dusk. Falling off the roof was a grapple save then death; v0.2.0 has no grapple (conflict C4), so the roof edge is plain death.

Proposed layout: footprint 90 m by 60 m, three lanes (left, middle, right) separated by HVAC blocks and low walls, the crane tower in the middle lane with a ladder and a climb path (wall climb) to the boom, a mid-level catwalk linking the lanes, a short stair or climb to each team's spawn, a roof parapet around the edge with kill volumes below it. The skyline is the unlit megastructure set above (the old neon megacity backdrop, c39, is retired).

## Camps (hubs)

Canon: the hub is your corp's forward camp outside Blackwater Ridge, one Kestrel camp, one Bastion camp, walkable, with a firing range and a parkour course. Kestrel (red, west): a seized NFR motor pool on the west road. Bastion (blue, east): a walled compound around the old gatehouse on the east slope (swapped Dec 14 2026 to match red west, blue east). Pieces: sm120 and sm121. The camp variant switch is D55. Hub build target (Ethan, Dec 14 2026, round 8): the concept hub rooms (common hangar, lounge, armory, briefing room, shooting range), not the arcade pieces (jump pads, updraft fans, crumble platforms, boost rings, data shards). How the camp framing fits those rooms is still open.

## Jobs in this file

| Job | Worker | Title |
| --- | --- | --- |
| c127_look_overcast_preset | Astra and Claude Code (heavy lane) | World look preset: overcast daytime, indoor facility |
| c128_team_side_lighting | Astra and Claude Code (heavy lane) | Team side lighting: each team's side lit in its colour |
| c132_map01_builder | Astra and Claude Code (heavy lane) | Map 01 greybox builder from the layout data |
| c133_rooftop_yard_builder | Astra and Claude Code (heavy lane) | Rooftop Yard greybox builder (map 02, after map 01) |
| M5415_map01_layout_data | M5 Pro | Map 01 layout data |
| M5416_rooftop_yard_layout_data | M5 Pro | Rooftop Yard layout data (low priority) |
| M5417_team_side_light_config | M5 Pro | Team side light config data |
| M5423_test_map_layout_data | M5 Pro | Unit test: map layout data |

### c127_look_overcast_preset: World look preset: overcast daytime, indoor facility

Ethan priority: P0 visuals (lore, map 01)
Main file: `godot/scripts/visual/world_look_overcast.gd`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)

Read docs/kb/briefs/lore-maps.md (map 01 spec and the Rooftop Yard spec) and docs/kb/lore/conflicts-and-open-questions.md (C5, C6) first. New file that returns preset values for the existing world_look.gd (the single owner of environment, sun and camera attributes): overcast daytime sky (flat soft light, grey sky, no hard sun shadows, a weak directional light through skylights), volumetric fog on at medium density, SSR reflections on at high steps for wet and polished floors, glow and bloom tuned so lamps and emissives bloom, tonemap and exposure for a grey day. Provide static func get_preset() -> Dictionary and a way to switch between overcast_day (map 01) and rainy_neon_dusk (existing look, kept as a variant). world_look.gd may be edited only to read the preset by name (one small function). Do not change the dusk values.

Acceptance: Gate passes. Probe screenshot (hidden EXE, quiet mode) of the hub under overcast_day, path in the commit message.

RULES FOR THIS JOB: follow docs/kb/01-rules.md. Edit only the files named in this job, with the smallest possible change in existing files. The merge gate must pass. Screenshots only from the built EXE on the private hidden desktop, quiet mode, never the Godot editor, no mouse capture, no focus steal. Never use the em dash character. Plain ASCII. Lore text comes only from docs/kb/lore/.

### c128_team_side_lighting: Team side lighting: each team's side lit in its colour

Ethan priority: P0 visuals (lore, map 01)
Main file: `godot/scripts/visual/team_side_lights.gd`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)

Read docs/kb/briefs/lore-maps.md (map 01 spec and the Rooftop Yard spec) and docs/kb/lore/conflicts-and-open-questions.md (C5, C6) first. Round 6 canon: team colour lights players plus each team's side of the map. New part that places a light rig per side: red lamps and accent strips on the west side, blue on the east side (the existing rule), fading to neutral overcast light in the middle third. Reads its positions and energies from team_side_light_config.gd (M5417) when it exists, otherwise from consts at the top of the file. Uses #E3262E and #2E7DFF. Lights exclude layers 19 and 20 (see 05-decisions visual layers). Append one line to the PARTS list only if the integrator rule allows an append.

Acceptance: Gate passes, hidden EXE screenshot looking west and east shows both sides in their colour.

RULES FOR THIS JOB: follow docs/kb/01-rules.md. Edit only the files named in this job, with the smallest possible change in existing files. The merge gate must pass. Screenshots only from the built EXE on the private hidden desktop, quiet mode, never the Godot editor, no mouse capture, no focus steal. Never use the em dash character. Plain ASCII. Lore text comes only from docs/kb/lore/.

### c132_map01_builder: Map 01 greybox builder from the layout data

Ethan priority: P5 team deathmatch (lore, map 01)
Main file: `godot/scripts/maps/map01_builder.gd`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)
Depends on: M5415 layout data

Read docs/kb/briefs/lore-maps.md (map 01 spec and the Rooftop Yard spec) and docs/kb/lore/conflicts-and-open-questions.md (C5, C6) first. Build map 01 (large indoor overcast facility for 6v6) as a greybox from godot/scripts/data/maps/map01_layout.gd: floors, walls, doors and cover as CSG or box meshes with collision, team spawn bays with the nanobot spawn markers, wall run lanes, vault covers (1.0 m), mantle blocks (1.8 m), climb surfaces, two power switch rooms, one lift, skylight openings with the overcast light. Use the Strata pieces (sm101 to sm109) through a swap point when their GLBs exist (res://assets/local/models/...) and fall back to boxes. Group names: map01, spawn_red, spawn_blue, wallrun_lane, wallclimb. Do not edit the hub scene.

Acceptance: Headless boot of the map for 600 frames, a count of lanes, spawns and covers printed, gate passes.

RULES FOR THIS JOB: follow docs/kb/01-rules.md. Edit only the files named in this job, with the smallest possible change in existing files. The merge gate must pass. Screenshots only from the built EXE on the private hidden desktop, quiet mode, never the Godot editor, no mouse capture, no focus steal. Never use the em dash character. Plain ASCII. Lore text comes only from docs/kb/lore/.

### c133_rooftop_yard_builder: Rooftop Yard greybox builder (map 02, after map 01)

Ethan priority: P5 team deathmatch (lore)
Main file: `godot/scripts/maps/rooftop_yard_builder.gd`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)
Depends on: M5416 layout data and Ethan's answer to question 1
Status note: HOLD, do not start until the dependency named above is settled.

Read docs/kb/briefs/lore-maps.md (map 01 spec and the Rooftop Yard spec) and docs/kb/lore/conflicts-and-open-questions.md (C5, C6) first. Map order answered Dec 14 2026: this is map 02, build it after map 01.md, question 1). Then build the Rooftop Yard greybox from godot/scripts/data/maps/rooftop_yard_layout.gd: medium footprint for 6v6, three lanes, a climbable construction crane, perimeter with a kill volume below the roof edge (no grapple save in v0.2.0, see C4), neon megacity skyline backdrop slot (c39 skyline). Same group naming as c132.

Acceptance: Headless boot for 600 frames, gate passes.

RULES FOR THIS JOB: follow docs/kb/01-rules.md. Edit only the files named in this job, with the smallest possible change in existing files. The merge gate must pass. Screenshots only from the built EXE on the private hidden desktop, quiet mode, never the Godot editor, no mouse capture, no focus steal. Never use the em dash character. Plain ASCII. Lore text comes only from docs/kb/lore/.

### M5415_map01_layout_data: Map 01 layout data

Ethan priority: P5 team deathmatch (lore, map 01)
Main file: `godot/scripts/data/maps/map01_layout.gd`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)

Pure data from docs/kb/briefs/lore-maps.md section Map 01 layout (use the numbers there): static func rooms() -> Array of Dictionaries {id, centre: Vector3, size: Vector3, kind}, static func corridors() -> Array {from, to, width, height}, static func spawns(team: String) -> Array of Vector3, static func wallrun_lanes() -> Array {pos, length, dir}, static func vault_covers() -> Array {pos, rot, size}, static func mantle_blocks() -> Array, static func climb_surfaces() -> Array, static func skylights() -> Array, static func power_switches() -> Array, static func lifts() -> Array. Meters, Y up, red spawn at the west (negative X), blue at the east (positive X). Also static func summary() -> Dictionary with counts.

RULES FOR THIS JOB: create only the files named in this job. Do NOT edit main.gd, its PARTS list, scripts/tuning.gd, scripts/input_setup.gd, project.godot or any other existing file. Never use the em dash character or the en dash. Plain ASCII. Guard everything so it works headless. Do not open the Godot editor. Headless test runs only. Lore text comes only from docs/kb/lore/.

### M5416_rooftop_yard_layout_data: Rooftop Yard layout data (low priority)

Ethan priority: P5 team deathmatch (lore)
Main file: `godot/scripts/data/maps/rooftop_yard_layout.gd`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)
Status note: HOLD, do not start until the dependency named above is settled.

Pure data from docs/kb/briefs/lore-maps.md section Rooftop Yard: same functions as map01_layout.gd plus static func crane() -> Dictionary (base position, height, climb path points). Three lanes, medium footprint for 6v6, roof edge perimeter with kill volumes. Low priority: Ethan has not confirmed the map order yet.

RULES FOR THIS JOB: create only the files named in this job. Do NOT edit main.gd, its PARTS list, scripts/tuning.gd, scripts/input_setup.gd, project.godot or any other existing file. Never use the em dash character or the en dash. Plain ASCII. Guard everything so it works headless. Do not open the Godot editor. Headless test runs only. Lore text comes only from docs/kb/lore/.

### M5417_team_side_light_config: Team side light config data

Ethan priority: P0 visuals (lore, map 01)
Main file: `godot/scripts/data/team_side_light_config.gd`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)

Pure data for team side lighting: static func side(team: String) -> Dictionary with keys colour (#E3262E or #2E7DFF), energy, range, spacing, height, x_from, x_to (west red from negative X to about -15, east blue from about +15 to positive X, neutral middle), plus static func blend_at(x: float) -> Dictionary returning the mixed colour and energy at an X position for the fade through the neutral middle. Meters.

RULES FOR THIS JOB: create only the files named in this job. Do NOT edit main.gd, its PARTS list, scripts/tuning.gd, scripts/input_setup.gd, project.godot or any other existing file. Never use the em dash character or the en dash. Plain ASCII. Guard everything so it works headless. Do not open the Godot editor. Headless test runs only. Lore text comes only from docs/kb/lore/.

### M5423_test_map_layout_data: Unit test: map layout data

Ethan priority: P11 docs (lore, map 01)
Main file: `godot/tests/unit/test_map_layout_data.gd`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)
Depends on: M5415

Unit test file read by tests/run_tests.gd: extends RefCounted, every method named test_* takes no arguments and returns a bool. If the target script does not exist (FileAccess.file_exists on the res:// path), print SKIP target missing and return true. 4 to 8 test methods. Target: godot/scripts/data/maps/map01_layout.gd. Checks: six spawns per team, red spawns have negative X and blue positive X, every corridor width is at least 3.2 m, at least 6 wall run lanes of 10 m or more, at least 10 vault covers of 1.0 m height, at least 3 climb surfaces, at least 2 power switches, summary counts match the arrays.

RULES FOR THIS JOB: create only the files named in this job. Do NOT edit main.gd, its PARTS list, scripts/tuning.gd, scripts/input_setup.gd, project.godot or any other existing file. Never use the em dash character or the en dash. Plain ASCII. Guard everything so it works headless. Do not open the Godot editor. Headless test runs only. Lore text comes only from docs/kb/lore/.
