# Hub judge angles: fixed cameras, reference sets and rubric for the gauntlet judge

Written Dec 14 2026, 1:45 PM ET by KINETIC Art for KINETIC Pipeline's gauntlet loop (an improver makes a change, a blind vision judge compares the in-game shot with reference stills, and the change is kept only if the judge prefers it). Lighting and the armory go first. Source of the cameras: briefs/i08_hub_demo.md section 1.2 (DEMO_SHOTS). Art direction: grim, hazy overcast day in a battle-tested military facility, no neon; the only saturated colour is red or blue team light plus small team accents on soldier armor (Ethan, Dec 14 2026, 12:59 PM ET).

## 0. Where the references live (never in the repo)

- Box: /workspace/kinetic-review/refs/<area>/ with SOURCES.md (image URL, page and a one line "judge for" note per file).
- Ethan's PC: C:\Users\ethan\kinetic-refs\refs\judge\<area>\ with the same SOURCES.md.
- Areas: lighting, armory, range, locker, briefing, yard_course, tech_workshop. 37 stills in total (4 to 6 per area).
- They are publisher press and store screenshots (CoD Modern Warfare 2019, Battlefield 2042, The Division 1 and 2) and Blade Runner 2049 film stills. Internal judging only: never commit them, never put them in a build, a kb page, a canvas or a post. This doc names them by filename only.
- No public still shows an exact match for every room (no official armory with weapons on display, no indoor rifle range), so those sets use the closest rooms for light, wear, storage and clutter. The judge scores how the shot reads against the whole set for that camera, never "copy this one image".

## 1. Capture settings (both sides of every comparison)

- Built dev EXE only, launched hidden and muted (-- --quiet --probe --probe-out=<dir>), 1920x1080, GPU lock held. Never the editor.
- Cameras are world metres (x east, z south, y up), written as position and look-at, exactly as the DEMO_SHOTS rows in godot/scripts/data/demo_layout.gd (i08a). Saved as demo_<id>.png. The shot id below is the probe id; y09 is new (add it to DEMO_SHOTS).
- FOV is Camera3D.fov in degrees with Godot's default keep height (vertical FOV). The probe camera defaults to 80; the judge shots set the per-shot value below (add an optional fov field to DEMO_SHOTS rows, default 80 so the old shots are unchanged). 55 is the wide room shot (about 89 degrees horizontal at 16:9), 45 medium, 38 detail.
- Time of day: the hub has no day cycle. Every judge shot is "overcast day, fixed": the overcast_sun_rig sun as tuned by i02c (soft PSSM shadows, volumetric fog energy 1.5), fog and exposure as in the build under test. If a day cycle is ever added, pin it to the same hour on both sides.
- Determinism: freeze life before the frame (demo_life set_mode("freeze") on NPCs, drones at their seeded patrol point, course runners at a fixed path phase, the range shooter between bursts) and use the same seed on both sides, so the judge compares the change, not a moved NPC.
- Armory position: the room_armory.gd that landed on godot-port (4b1588d) is still built at the old i06 spot on top of parkour course B (walls x 40.15 to 57.85, z 4.3 to 21.7, door in the west wall at z 13.5). The armory cameras below use the i08 footprint (x 24 to 42, z -50 to -30, door in the south wall at x 33). Step i08a2 (see i08 section 5) moves it with one parent transform; until it lands, the armory cameras show an empty yard corner and must not be judged.

## 2. Hard fails (any one rejects the candidate, whatever the judge prefers)

Checked by script where possible (LOOK_AUDIT, DRESSING_COVERAGE, demo_layout keep out), by the judge otherwise:

1. Any neon or cyan, or any green, magenta or purple emissive (signage, strips, screens, holograms, UI on props). Team red and blue are allowed only as team light and small soldier accents. Dull amber paint and white or warm white practicals are allowed; amber lamps must be dull (never orange glow).
2. Flat untextured grey surfaces: any wall, floor, ceiling or prop face larger than about 1 m square with one flat colour and no material (no albedo variation, no normal detail, no wear). The old code boxes count.
3. Floating lights: a glow, light cone or light pool with no visible fixture or mount, a fixture that is lit with no light on its surroundings, or a lamp hanging in air with no cable or bracket.
4. Median luma outside 0.30 to 0.40 (Rec.709 luma of the PNG, 0 to 1, from LOOK_AUDIT), or p5 luma under 0.05. Many reference stills are darker than this on purpose (film grade); the judge must never reward a shot for being darker than the gate.
5. Parkour lanes blocked by props: anything inside parkour course B (x 45 to 59, z -14 to 53.5), lane A (x -8 to 8, z -55 to -5), the mantle boxes and slide ramp at z 10 and 20, the catwalk decks and stairs, the zipline cable corridors (1.5 m around each cable) or a door gap narrower than 1.6 m. Script check: demo_layout keep out prints 0 hits.
6. Missing or error content in frame: a magenta missing texture, an error mesh, a capsule or ghost stand in, dummies.glb, a missing node placeholder, z fighting decals or visible clipping through walls.

## 3. Rubric used for every area (scores 1 to 5, the per-area notes below say what to look for)

- R1 Light direction and softness: one believable key (overcast sky through openings, or the room's practicals), soft shadows with contact darkening, bounce on floors and walls, no flat ambient fill.
- R2 Fog depth: haze builds with distance, far planes lose contrast and shift toward the fog colour, light shafts only where a source and dust justify them.
- R3 Material wear: PBR surfaces with grime, chipped paint, scuffs, stains, rust at joints, wet patches outdoors; wear sits where use and weather put it.
- R4 Prop density and storytelling: rooms are full but readable; props say what the room is for and that it was used today.
- R5 Colour discipline: grey, concrete, olive and gunmetal base; red or blue team light as the only saturation; no neon.
- R6 Scale cues: doors, people, stairs, railings, vehicles and repeating fixtures make size readable.
- R7 Lived-in signs: people or their traces (cups, jackets, open lockers, papers, tools left out, cables run by hand).

The judge returns: preferred side (A or B), a 1 to 5 score per rubric line for each side, any hard fail with the reason, and one sentence on the biggest difference. Keep the change only if the candidate is preferred, has no hard fail and does not lose more than 1 point on any line.

## 4. Areas, cameras and reference mapping

### 4.1 Lighting overall (interior and yard), runs first

| Id | Shot | Camera | Look-at | FOV | Time | Probe id |
| --- | --- | --- | --- | --- | --- | --- |
| y01 | yard overview from the west | (-40, 6.5, 22) | (10, 1.5, -6) | 55 | overcast day, fixed | demo_y01 |
| r01 | range from the firing line | (0, 1.6, 29.5) | (0, 1.3, 56) | 55 | overcast day, fixed | demo_r01 |
| a02 | armory north wall racks (after i08a2) | (33, 1.7, -33) | (33, 1.6, -50) | 55 | overcast day, fixed | demo_a02 |

Reference mapping:
- y01: lighting_01_br2049_061.jpg, lighting_02_br2049_036.jpg, lighting_03_br2049_004.jpg, lighting_05_div1ps_13.jpg
- r01: lighting_06_mw2019_013_Vacant_Storage.jpg, range_02_mw2019_016_Vacant_Receiving.jpg, lighting_04_bfea_08.jpg (fog and atmosphere only)
- a02: lighting_06_mw2019_013_Vacant_Storage.jpg, armory_05_mw2019_015_Vacant_Corridor.jpg

Rubric notes:
1. Yard: sourceless overcast with soft, almost shadowless ground, but contact shadows under every prop and wall base (lighting_01, lighting_03).
2. Fog: the far yard walls and towers lose 30 to 50 percent contrast against the near ground; the ridge (i08o) is a pale silhouette, not a sharp edge.
3. Interiors: the key comes from the room's fixtures and the door openings; floors show pooled light under fixtures and falloff between them (lighting_06).
4. Bounce: SDFGI or baked GI visible as warm or grey fill on walls next to lit floors; team light bounce appears only near team fixtures.
5. No flat ambient: corners and under counters are darker than open floor.
6. Colour: overall grey to grey green; the only saturated pixels are team light.

### 4.2 Armory, runs first

| Id | Shot | Camera | Look-at | FOV | Time | Probe id |
| --- | --- | --- | --- | --- | --- | --- |
| a01 | armory door from the yard | (33, 1.7, -24) | (33, 1.5, -36) | 55 | overcast day, fixed | demo_a01 |
| a02 | north wall racks | (33, 1.7, -33) | (33, 1.6, -50) | 45 | overcast day, fixed | demo_a02 |
| a04 | display table and armorer | (28, 1.8, -35) | (35, 1.0, -43) | 38 | overcast day, fixed | demo_a04 |

(a03, the sights and skins wall, joins once i08n lands.) All three need i08a2 first (section 1).

Reference mapping:
- a01: armory_04_div1ps_05.jpg, armory_05_mw2019_015_Vacant_Corridor.jpg
- a02: armory_03_mw2019_Hackney_15_Tire.jpg, armory_05_mw2019_015_Vacant_Corridor.jpg, armory_01_mw2019_13.jpg
- a04: armory_01_mw2019_13.jpg, armory_02_bfea_14.jpg, armory_03_mw2019_Hackney_15_Tire.jpg

Rubric notes:
1. Light: a dull amber work lamp over the table and white caged lamps; light pools on the racks, falloff to darker corners; no flat fill (armory_03, armory_05).
2. Weapons: the four weapons read as real objects (textured receivers, worn edges, the carbine's curved STANAG magazine, the pistol's rear RMR), not grey boxes (armory_01, armory_02).
3. Storage density: racks full, ammo cans stacked, parts bins, pegboard tools, the cage counter with a hatch; every wall has something (armory_04, armory_05).
4. Storytelling: a field stripped carbine on the mat, a half assembled pistol on the bench, a clipboard at the counter.
5. Wear: scuffed floor paint, chipped rack paint, oil stains under the bench.
6. Colour: gunmetal, olive and sand skins are muted; no glowing labels; team colour only if a team light is in frame.
7. Lived in: the armorer behind the counter, a jacket on a hook, a mug on the bench.

Area hard fail add-ons: weapons on display that are flat code boxes; any gun with a coloured glow other than a team strip.

### 4.3 Shooting range

| Id | Shot | Camera | Look-at | FOV | Time | Probe id |
| --- | --- | --- | --- | --- | --- | --- |
| r01 | range from the firing line | (0, 1.6, 29.5) | (0, 1.3, 56) | 55 | overcast day, fixed | demo_r01 |
| r02 | bench, ammo crates, lane divider | (-11, 1.7, 29) | (-5, 1.0, 40) | 45 | overcast day, fixed | demo_r02 |
| r03 | range door from the yard | (9, 1.7, 21) | (9, 1.6, 27) | 45 | overcast day, fixed | demo_r03 |

Note: room_range.gd as landed (31069a0) has its entry at z 28 and side walls at x +-14, roof 6 m; r03 still frames the door gap at x 9.

Reference mapping:
- r01: range_02_mw2019_016_Vacant_Receiving.jpg, range_05_mw2019_019_Vacant_Beauty_4.jpg, range_04_bf2042_08.jpg
- r02: range_01_mw2019_Shoot_House_Beauty_5.jpg, range_02_mw2019_016_Vacant_Receiving.jpg
- r03: range_03_mw2019_Shoot_House_3_Underpass.jpg, range_04_bf2042_08.jpg

Rubric notes:
1. Light rhythm: rows of cold white strips with clear falloff between them down range; the berm end is darker than the firing line (range_02, range_05).
2. Depth: baffles, lane dividers and target stands repeat toward the berm and fade slightly in haze.
3. Wear: brass on the floor in front of each booth, scorch and impact pocks on the berm and baffles, scuffed lane numbers.
4. Props: benches with clutter, ammo cans, ear muffs on hooks, paper targets with holes, a rules board (range_01).
5. Colour: hazard paint is matte dull amber; score monitors are neutral grey; no orange holo targets.
6. Scale: the 3 m door gaps, the 7 m roof and the five booths read as a real facility.
7. Lived in: the lane 3 shooter, the instructor at lane 5, taped sheets at the booths.

### 4.4 Team locker (one room, tinted to the local team; Ethan 1:11 PM)

| Id | Shot | Camera | Look-at | FOV | Time | Probe id |
| --- | --- | --- | --- | --- | --- | --- |
| l01 | locker door from the yard | (-34, 1.7, 13) | (-50, 1.5, 13) | 55 | overcast day, fixed | demo_l01 |
| l02 | lockers and bench | (-43, 1.7, 6) | (-55, 1.3, 18) | 55 | overcast day, fixed | demo_l02 |
| l03 | mannequin and mirror | (-46, 1.6, 13) | (-53, 1.2, 15) | 38 | overcast day, fixed | demo_l03 |

Take each locker shot twice, local team red and local team blue (demo_l0N_red.png and demo_l0N_blue.png); judge both, a candidate fails if either side fails.

Reference mapping:
- l01: locker_02_mw2019_009_Vacant_Locker.jpg, locker_05_br2049_030.jpg
- l02: locker_01_div1_06.jpg, locker_02_mw2019_009_Vacant_Locker.jpg, locker_04_br2049_023.jpg, locker_03_mw2019_012_Vacant_Bathroom.jpg
- l03: locker_05_br2049_030.jpg, locker_04_br2049_023.jpg

Rubric notes:
1. Light: white fluorescent key, plus one team coloured ceiling wash strip whose bounce tints the mannequin and the floor near it; the rest of the room stays neutral.
2. Locker banks: dented doors, a few open with gear inside, number plates, repetition that reads as a bank (locker_01, locker_04).
3. Wear: scuffed floor, tile grime near the drain, chipped paint on benches (locker_03).
4. Props: bags, boots under benches, towels, helmets on the shelf, a roster sheet.
5. Colour: the team wash is the only saturated light; team colour plates are small; no glowing kiosk UI beyond a neutral grey screen with a team tint.
6. Lived in: the seated soldier, an open locker, a radio on the bench.

### 4.5 Briefing room

| Id | Shot | Camera | Look-at | FOV | Time | Probe id |
| --- | --- | --- | --- | --- | --- | --- |
| b01 | briefing door from the yard | (-34, 1.7, -16) | (-48, 1.5, -16) | 55 | overcast day, fixed | demo_b01 |
| b02 | screen and officer | (-43, 1.7, -9) | (-54, 1.4, -24) | 55 | overcast day, fixed | demo_b02 |
| b03 | map table | (-46, 1.8, -12) | (-52, 0.9, -17) | 38 | overcast day, fixed | demo_b03 |

Reference mapping:
- b01: briefing_02_mw2019_008_Vacant_Offices.jpg, briefing_03_mw2019_Hackney_07_Office.jpg
- b02: briefing_04_br2049_013.jpg, briefing_05_mw2019_Gun_Runner_10c.jpg, briefing_01_mw2019_Shoot_House_5_Office.jpg
- b03: briefing_05_mw2019_Gun_Runner_10c.jpg, briefing_01_mw2019_Shoot_House_5_Office.jpg

Rubric notes:
1. Light: dim room, the overcast slats through the blinds and a dusty projector beam are the key; the wall screen glows neutral grey with a thin team header, never white or cyan (briefing_01, briefing_04).
2. Fog: a faint dust haze only where the projector beam and window slats are.
3. Props: twelve chairs in rows, the map table with red and blue tokens, a whiteboard, cups, clipboards, cable bundles on the ceiling (briefing_05).
4. Wear: worn carpet or floor paint, marked whiteboard, scuffed chairs.
5. Colour: screen and tokens are the only colour; tokens stay small.
6. Scale: chairs and the 4.5 m ceiling read as a small room, not a hangar.
7. Lived in: the officer pointing at the screen, two leaners at the back wall, a coffee thermos.

### 4.6 Open yard and parkour course (includes the ridge silhouette, i08o)

| Id | Shot | Camera | Look-at | FOV | Time | Probe id |
| --- | --- | --- | --- | --- | --- | --- |
| y02 | yard to the course (east) | (30, 1.7, 4) | (52, 2.5, 14) | 55 | overcast day, fixed | demo_y02 |
| y06 | course runners at the vaults | (38, 2.0, 12) | (52, 1.4, 12) | 45 | overcast day, fixed | demo_y06 |
| y09 | NEW: ridge over the north wall, from the west catwalk deck | (-16, 5.7, 0) | (-16, 14.0, -60) | 55 | overcast day, fixed | demo_y09 |

y09 stands on the catwalk deck (y 4 plus eye height) so the 8 m north wall, the north gantry and the towers sit low in frame and the ridge band shows above them. y01 and y03 also show sky over the west and east walls and count as ridge checks.

Reference mapping:
- y02: yard_course_01_mw2019_Hackney_09_Cargo.jpg, yard_course_03_mw2019_Gun_Runner_3a.jpg, yard_course_05_mw2019_Gun_Runner_16c.jpg
- y06: yard_course_05_mw2019_Gun_Runner_16c.jpg, yard_course_04_mw2019_Gun_Runner_18.jpg, yard_course_02_mw2019_Hackney_04_Dockyard.jpg
- y09: yard_course_06_mw2019_Gun_Runner_4.jpg, yard_course_03_mw2019_Gun_Runner_3a.jpg, yard_course_04_mw2019_Gun_Runner_18.jpg, lighting_03_br2049_004.jpg

Rubric notes:
1. Light: flat overcast with soft contact shadows; wet patches pick up the sky (yard_course_01).
2. Fog and ridge: haze grows across the 120 m yard; the ridge or tree line is two or three pale grey layers with no detail, near layer darker, far layer barely there (yard_course_06, lighting_03).
3. Wear: oil and water stains on concrete, rust streaks under pipes, chipped barrier paint, debris near walls.
4. Props: containers, the parked vehicles, barriers, sandbags, cable runs, pallets; dense at the edges, the movement space open.
5. Course readability: dull amber edge paint on climbable edges reads at a glance, the vault boxes and mantles are clear of clutter, runners show the line (yard_course_05).
6. Scale: towers, the catwalk, the zipline poles and the 8 m walls read as a large training compound.
7. Lived in: runners on the course, the smoke break group, a drone overhead.

Area hard fail add-ons: the ridge is missing on a side that is visible in y01, y03 or y09; the ridge shows detail (windows, lights, roads), saturated colour, or a hard dark edge with no haze; anything at the ridge reads as a city or megastructure.

### 4.7 Technician and workshop areas

| Id | Shot | Camera | Look-at | FOV | Time | Probe id |
| --- | --- | --- | --- | --- | --- | --- |
| y08 | tech bay and docked drones | (-30, 1.8, 36) | (-50, 1.3, 40) | 45 | overcast day, fixed | demo_y08 |
| d01 | drone over the yard (drone at patrol point 3) | (0, 2.0, 14) | (0, 6.0, 4) | 45 | overcast day, fixed | demo_d01 |

Reference mapping:
- y08: tech_workshop_01_mw2019_Gun_Runner_10a.jpg, tech_workshop_03_mw2019_Gun_Runner_17.jpg, tech_workshop_04_br2049_029.jpg, tech_workshop_02_mw2019_Gun_Runner_9.jpg
- d01: tech_workshop_05_mw2019_018_Vacant_Beauty_3.jpg, lighting_05_div1ps_13.jpg

Rubric notes:
1. Light: the canopy shades the benches; white task lamps make small pools; the welding flicker is white and brief (tech_workshop_04, tech_workshop_02).
2. Props: workbenches with parts bins, tool chests, cable reels, a generator with cables run across the floor, spare rotors on a shelf, the drone dock (tech_workshop_01, tech_workshop_03).
3. Wear: oil stains, scorch marks at the welding corner, scuffed tool chests.
4. Drones: matte gunmetal and grey, one thin white status light, rotor blur, a believable size against people.
5. Colour: no coloured status LEDs except white; yellow or amber only as matte paint.
6. Lived in: two technicians at the bench, the drone lifted by the repair loop, an open drone shell.

## 5. Order for the gauntlet

1. Lighting (y01, r01, then a02 once i08a2 lands).
2. Armory (a01, a02, a04), after i08a2.
3. Range (r01, r02, r03).
4. Yard and course (y02, y06, y09 once i08o lands).
5. Locker and briefing (after room_locker and room_briefing land).
6. Tech bay (after yard_dressing and demo_life land).

Every kept change is posted with the before and after pair and the judge's one line reason; KINETIC Art reviews the kept set daily against these references.
