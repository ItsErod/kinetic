# Rerouted job map02_team_zone_lighting

Rerouted from astra because it hit a usage limit (standing rule: limited workers hand their queue to the others). Work on branch godot-duet, same gate, same rules as the rest of your jobs. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.

---

Team zone lighting. Ethan: team color lights the players AND each team's side of the map. Red team side west gets red accent lighting, blue side east gets blue, fading to neutral white in the middle atrium. Implement in godot/scripts/maps/team_zone_lighting.gd: accent OmniLight3D and SpotLight3D strips along ceilings and floors, emissive trim materials (reuse the team trim textures when present), light energy kept low enough that the atrium reads neutral overcast, and a cap of 12 shadow casting lights per view for the 240 fps target (use baked or no shadow for accent strips). Players keep their illuminated red or blue character lighting. Expose a color and intensity tuning dictionary. Commit message starts with map02.
Rules for every job: GDScript for Godot 4.8 under godot/ only, one commit starting with the job id, keep the gate passing (headless script check and import), add a unit test under godot/tests/unit when it makes sense, never open the Godot editor or launch the game on the main desktop (headless commands only), automated runs must use QuietMode (no mouse capture, no focus, no warp). Never use the em dash character anywhere. Read docs/kb/05-decisions.md on the kb branch first for Ethan's decisions (Dec 13 and 14, 2026).


MERGED FROM THE LORE BOARD (Dec 14 2026, the lore job c128 is dropped as duplicate of this one): This job also covers c128 (team_side_lights.gd role). Read colours and energies from M5417 (godot/scripts/data/team_side_light_config.gd) when merged. Middle third stays neutral grey.

--- c128_team_side_lighting brief (from docs/kb/briefs/lore-maps.md) ---
### c128_team_side_lighting: Team side lighting: each team's side lit in its colour

Ethan priority: P0 visuals (lore, map 01)
Main file: `godot/scripts/visual/team_side_lights.gd`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)

Read docs/kb/briefs/lore-maps.md (map 01 spec and the Rooftop Yard spec) and docs/kb/lore/conflicts-and-open-questions.md (C5, C6) first. Round 6 canon: team colour lights players plus each team's side of the map. New part that places a light rig per side: red lamps and accent strips on the west side, blue on the east side (the existing rule), fading to neutral overcast light in the middle third. Reads its positions and energies from team_side_light_config.gd (M5417) when it exists, otherwise from consts at the top of the file. Uses #E3262E and #2E7DFF. Lights exclude layers 19 and 20 (see 05-decisions visual layers). Append one line to the PARTS list only if the integrator rule allows an append.

Acceptance: Gate passes, hidden EXE screenshot looking west and east shows both sides in their colour.

