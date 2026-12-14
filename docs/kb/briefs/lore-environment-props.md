# Environmental storytelling props

Added Dec 14, 2026 (overnight pass, applies Ethan's card answers). Read first: [../lore/README.md](../lore/README.md), then [../lore/story-bible.md](../lore/story-bible.md) and [../lore/conflicts-and-open-questions.md](../lore/conflicts-and-open-questions.md).

Canon delivery channel (round 1 card): environment storytelling. The base shows its history in props: painted-over NFR insignia, recruit assembly bays, scratched name plates, old scoreboards that still update, propaganda from both corps, PA speakers, training drones, a sealed foundry hatch (the Season 0 finale), and Sato's stall in the hub. The text on every prop comes from [../lore/copy/loading-and-hub-text.md](../lore/copy/loading-and-hub-text.md). Props never reveal a secret held for S1 or later.

Amber rule: ARGUS presence is a single amber status light on terminals, speakers and the foundry hatch. Amber is otherwise not used, because at the end of Season 0 every screen in the Ridge goes amber (canon). Team colours stay red #E3262E and blue #2E7DFF, the Remnant is white.

Model jobs (Blender, Strata) come first, then the small Godot scripts that place text and run screens, then the integration jobs.

## Jobs in this file

| Job | Worker | Title |
| --- | --- | --- |
| sm110_assembly_cradle | Gaming PC (Strata, models only) | Recruit assembly cradle |
| sm111_assembly_bay_sign | Gaming PC (Strata, models only) | Hanging 'Recruit Assembly Bay' sign housing |
| sm112_sealed_foundry_hatch | Gaming PC (Strata, models only) | Sealed foundry hatch (Season 0 finale prop) |
| sm113_facility_screen_wall | Gaming PC (Strata, models only) | Wall mounted facility screen |
| sm114_pa_speaker_grille | Gaming PC (Strata, models only) | PA speaker (ARGUS voice source) |
| sm115_argus_terminal | Gaming PC (Strata, models only) | ARGUS terminal |
| sm116_training_drone | Gaming PC (Strata, models only) | Training drone |
| sm117_kestrel_barricade | Gaming PC (Strata, models only) | Kestrel barricade set |
| sm118_bastion_shield_barrier | Gaming PC (Strata, models only) | Bastion shield barrier |
| sm119_sato_stall | Gaming PC (Strata, models only) | Sato's stall (hero prop) |
| c129_scoreboard_tablet_only | Astra and Claude Code (heavy lane) | Scoreboard lives only in the wrist tablet |
| c130_lore_wiring_a | Astra and Claude Code (heavy lane) | Wire lore data into the tablet and loading screen |
| c131_lore_wiring_b | Astra and Claude Code (heavy lane) | Wire ARGUS announcer, glitch event and facility screens |
| M5408_lore_prop_text | M5 Pro | Environment prop text data |
| G402_hub_signage_label3d | M1 Pro | Hub signage Label3D helper |
| G403_facility_screen_node | M1 Pro | Facility screen node (scoreboard and propaganda) |
| G407_stencil_decal_label | M1 Pro | Stencil text decal node |
| G408_assembly_bay_sign | M1 Pro | Assembly bay sign node |
| G409_name_plate_scratched | M1 Pro | Scratched name plate node |
| G412_poster_wall | M1 Pro | Poster wall node |
| D55_hub_camp_dressing | Claude Duet | Hub camp variant by corp |
| D56_npc_hub_idle | Claude Duet | Hub NPC idle behaviour (Sato at the stall) |

### sm110_assembly_cradle: Recruit assembly cradle

Ethan priority: P0 visuals (lore)
Main file: `godot/tools/blender/models/assembly_cradle.py`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)

Blender job. Blender script, one asset. Follow docs/kb/modeling-reference.md (realism rules, budgets, team mask convention, checklist) and the kinetic_lib.py patterns. Output through run-blender.ps1 only, into the git-ignored kinetic-refs assets folder (GLB with LODs at about 50 and 15 percent, <name>.json with tris per LOD and materials, <name>_preview.png). Real world scale (1 unit = 1 m), applied transforms, matte believable wear, battle worn but readable, no glossy CGI plastic, at most one thin emissive accent, neutral colours (team colour is applied in the engine through COLOR_0 red channel and a material named team_emissive). The nanobot assembly cradle where every contractor is built (canon: players spawn by nanobot assembly, wireframe fills in to solid). An open steel frame about 1.0 m wide, 0.9 m deep and 2.2 m tall that a standing soldier fits inside: floor plate with two foot marks, a back spine rail, two side arms with nozzle rows, overhead emitter ring. Neutral dark steel with dust and wear, no glowing parts except one thin status LED slot (material team_emissive). A separate small object named NamePlate (0.2 m by 0.06 m) on the frame with the plate surface scratched blank (a modelled shallow scratch relief, material slot nameplate). Budget 6k tris. Variants not needed.

RULES FOR THIS JOB: one Blender script for one asset, run only through run-blender.ps1 in the background by the model runner. Never open a Blender window or the Godot editor. Commit only the script and json manifests, never GLB, PNG, JPG or .blend files. Never feed SM-237 or DissonantVoid assets to any tool. Third party asset files never go in the repo. Never use the em dash character. Plain ASCII.

### sm111_assembly_bay_sign: Hanging 'Recruit Assembly Bay' sign housing

Ethan priority: P0 visuals (lore)
Main file: `godot/tools/blender/models/assembly_bay_sign.py`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)

Blender job. Blender script, one asset. Follow docs/kb/modeling-reference.md (realism rules, budgets, team mask convention, checklist) and the kinetic_lib.py patterns. Output through run-blender.ps1 only, into the git-ignored kinetic-refs assets folder (GLB with LODs at about 50 and 15 percent, <name>.json with tris per LOD and materials, <name>_preview.png). Real world scale (1 unit = 1 m), applied transforms, matte believable wear, battle worn but readable, no glossy CGI plastic, at most one thin emissive accent, neutral colours (team colour is applied in the engine through COLOR_0 red channel and a material named team_emissive). Hanging sign housing 1.6 m by 0.4 m by 0.12 m on two chains, steel frame, a front face object named SignFace (flat quad with its own UV, material slot sign_face) for the stencil decal text RECRUIT ASSEMBLY BAY, a thin edge strip for one LED (team_emissive). Chipped paint, one chain link bent. Budget 900 tris.

RULES FOR THIS JOB: one Blender script for one asset, run only through run-blender.ps1 in the background by the model runner. Never open a Blender window or the Godot editor. Commit only the script and json manifests, never GLB, PNG, JPG or .blend files. Never feed SM-237 or DissonantVoid assets to any tool. Third party asset files never go in the repo. Never use the em dash character. Plain ASCII.

### sm112_sealed_foundry_hatch: Sealed foundry hatch (Season 0 finale prop)

Ethan priority: P0 visuals (lore)
Main file: `godot/tools/blender/models/sealed_foundry_hatch.py`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)

Blender job. Blender script, one asset. Follow docs/kb/modeling-reference.md (realism rules, budgets, team mask convention, checklist) and the kinetic_lib.py patterns. Output through run-blender.ps1 only, into the git-ignored kinetic-refs assets folder (GLB with LODs at about 50 and 15 percent, <name>.json with tris per LOD and materials, <name>_preview.png). Real world scale (1 unit = 1 m), applied transforms, matte believable wear, battle worn but readable, no glossy CGI plastic, at most one thin emissive accent, neutral colours (team colour is applied in the engine through COLOR_0 red channel and a material named team_emissive). Massive circular pressure hatch 2.6 m across set in a thick square frame, a central locking wheel with six locking lugs, hazard-free plain grey paint worn at the rim, a recess for one amber status light named StatusLight (material lamp_emissive, off by default). The hatch is sealed during Season 0 and the foundry powers on by itself at the season end (the engine switches the light on and every screen goes amber). Budget 5k tris. Orientation: set in a wall, face toward +Z.

RULES FOR THIS JOB: one Blender script for one asset, run only through run-blender.ps1 in the background by the model runner. Never open a Blender window or the Godot editor. Commit only the script and json manifests, never GLB, PNG, JPG or .blend files. Never feed SM-237 or DissonantVoid assets to any tool. Third party asset files never go in the repo. Never use the em dash character. Plain ASCII.

### sm113_facility_screen_wall: Wall mounted facility screen

Ethan priority: P0 visuals (lore)
Main file: `godot/tools/blender/models/facility_screen_wall.py`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)

Blender job. Blender script, one asset. Follow docs/kb/modeling-reference.md (realism rules, budgets, team mask convention, checklist) and the kinetic_lib.py patterns. Output through run-blender.ps1 only, into the git-ignored kinetic-refs assets folder (GLB with LODs at about 50 and 15 percent, <name>.json with tris per LOD and materials, <name>_preview.png). Real world scale (1 unit = 1 m), applied transforms, matte believable wear, battle worn but readable, no glossy CGI plastic, at most one thin emissive accent, neutral colours (team colour is applied in the engine through COLOR_0 red channel and a material named team_emissive). Wall mounted screen 1.6 m by 0.9 m, thick rugged bezel, small vents, a cable run into the wall, and a slot for a corp trim stripe. The screen surface is a separate quad with a material slot named facility_screen and UV 0 to 1 so the game can put a SubViewport texture on it (scoreboard, propaganda, ARGUS state). Argument --team red|blue|neutral sets only the vertex colour mask on the trim stripe (COLOR_0 red channel 1). Budget 1.8k tris. Concept reference: hub_briefing_room.jpg and hud_final.jpg.

RULES FOR THIS JOB: one Blender script for one asset, run only through run-blender.ps1 in the background by the model runner. Never open a Blender window or the Godot editor. Commit only the script and json manifests, never GLB, PNG, JPG or .blend files. Never feed SM-237 or DissonantVoid assets to any tool. Third party asset files never go in the repo. Never use the em dash character. Plain ASCII.

### sm114_pa_speaker_grille: PA speaker (ARGUS voice source)

Ethan priority: P0 visuals (lore)
Main file: `godot/tools/blender/models/pa_speaker.py`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)

Blender job. Blender script, one asset. Follow docs/kb/modeling-reference.md (realism rules, budgets, team mask convention, checklist) and the kinetic_lib.py patterns. Output through run-blender.ps1 only, into the git-ignored kinetic-refs assets folder (GLB with LODs at about 50 and 15 percent, <name>.json with tris per LOD and materials, <name>_preview.png). Real world scale (1 unit = 1 m), applied transforms, matte believable wear, battle worn but readable, no glossy CGI plastic, at most one thin emissive accent, neutral colours (team colour is applied in the engine through COLOR_0 red channel and a material named team_emissive). Wall or ceiling mounted PA horn speaker with a perforated grille, about 0.35 m by 0.25 m by 0.3 m, with a small round socket for a single amber status lamp named ArgusLamp (material lamp_emissive, off by default). Steel, scuffed, dust on top. Budget 1.5k tris. ARGUS is heard from these (canon: PA announcements, ARGUS is the announcer).

RULES FOR THIS JOB: one Blender script for one asset, run only through run-blender.ps1 in the background by the model runner. Never open a Blender window or the Godot editor. Commit only the script and json manifests, never GLB, PNG, JPG or .blend files. Never feed SM-237 or DissonantVoid assets to any tool. Third party asset files never go in the repo. Never use the em dash character. Plain ASCII.

### sm115_argus_terminal: ARGUS terminal

Ethan priority: P0 visuals (lore)
Main file: `godot/tools/blender/models/argus_terminal.py`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)

Blender job. Blender script, one asset. Follow docs/kb/modeling-reference.md (realism rules, budgets, team mask convention, checklist) and the kinetic_lib.py patterns. Output through run-blender.ps1 only, into the git-ignored kinetic-refs assets folder (GLB with LODs at about 50 and 15 percent, <name>.json with tris per LOD and materials, <name>_preview.png). Real world scale (1 unit = 1 m), applied transforms, matte believable wear, battle worn but readable, no glossy CGI plastic, at most one thin emissive accent, neutral colours (team colour is applied in the engine through COLOR_0 red channel and a material named team_emissive). Standing terminal cabinet 0.7 m wide, 1.1 m tall, 0.5 m deep with an angled screen slot (material slot facility_screen, UV 0 to 1), a keyboard shelf, cable bundles and a single amber status light named StatusLight on top (canon: a single amber status light on every terminal). Dark painted steel, worn. Budget 4k tris.

RULES FOR THIS JOB: one Blender script for one asset, run only through run-blender.ps1 in the background by the model runner. Never open a Blender window or the Godot editor. Commit only the script and json manifests, never GLB, PNG, JPG or .blend files. Never feed SM-237 or DissonantVoid assets to any tool. Third party asset files never go in the repo. Never use the em dash character. Plain ASCII.

### sm116_training_drone: Training drone

Ethan priority: P0 visuals (lore)
Main file: `godot/tools/blender/models/training_drone.py`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)

Blender job. Blender script, one asset. Follow docs/kb/modeling-reference.md (realism rules, budgets, team mask convention, checklist) and the kinetic_lib.py patterns. Output through run-blender.ps1 only, into the git-ignored kinetic-refs assets folder (GLB with LODs at about 50 and 15 percent, <name>.json with tris per LOD and materials, <name>_preview.png). Real world scale (1 unit = 1 m), applied transforms, matte believable wear, battle worn but readable, no glossy CGI plastic, at most one thin emissive accent, neutral colours (team colour is applied in the engine through COLOR_0 red channel and a material named team_emissive). Facility training drone (canon: training drones fly around the facility). Body about 0.6 m across: a central pod with a single sensor lens, four ducted rotors as separate objects named Rotor0 to Rotor3 (pivot at each duct centre) and two short landing feet. Matte grey polymer with chipped yellow training stripes and one small amber LED (lamp_emissive). It must read as an old NFR drone still working. Budget 4k tris.

RULES FOR THIS JOB: one Blender script for one asset, run only through run-blender.ps1 in the background by the model runner. Never open a Blender window or the Godot editor. Commit only the script and json manifests, never GLB, PNG, JPG or .blend files. Never feed SM-237 or DissonantVoid assets to any tool. Third party asset files never go in the repo. Never use the em dash character. Plain ASCII.

### sm117_kestrel_barricade: Kestrel barricade set

Ethan priority: P0 visuals (lore)
Main file: `godot/tools/blender/models/kestrel_barricade.py`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)

Blender job. Blender script, one asset. Follow docs/kb/modeling-reference.md (realism rules, budgets, team mask convention, checklist) and the kinetic_lib.py patterns. Output through run-blender.ps1 only, into the git-ignored kinetic-refs assets folder (GLB with LODs at about 50 and 15 percent, <name>.json with tris per LOD and materials, <name>_preview.png). Real world scale (1 unit = 1 m), applied transforms, matte believable wear, battle worn but readable, no glossy CGI plastic, at most one thin emissive accent, neutral colours (team colour is applied in the engine through COLOR_0 red channel and a material named team_emissive). Kestrel camp and spawn cover: a 3.0 m long, 1.0 m tall jersey barrier with a red tape band along the top and a flat panel for a stencil (slot stencil), plus a stack of three ammo crates with red tape. Team mask on the tape (COLOR_0 red channel 1). Matte worn concrete. Budget 2.5k tris for both. Vault height is exactly 1.0 m.

RULES FOR THIS JOB: one Blender script for one asset, run only through run-blender.ps1 in the background by the model runner. Never open a Blender window or the Godot editor. Commit only the script and json manifests, never GLB, PNG, JPG or .blend files. Never feed SM-237 or DissonantVoid assets to any tool. Third party asset files never go in the repo. Never use the em dash character. Plain ASCII.

### sm118_bastion_shield_barrier: Bastion shield barrier

Ethan priority: P0 visuals (lore)
Main file: `godot/tools/blender/models/bastion_shield_barrier.py`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)

Blender job. Blender script, one asset. Follow docs/kb/modeling-reference.md (realism rules, budgets, team mask convention, checklist) and the kinetic_lib.py patterns. Output through run-blender.ps1 only, into the git-ignored kinetic-refs assets folder (GLB with LODs at about 50 and 15 percent, <name>.json with tris per LOD and materials, <name>_preview.png). Real world scale (1 unit = 1 m), applied transforms, matte believable wear, battle worn but readable, no glossy CGI plastic, at most one thin emissive accent, neutral colours (team colour is applied in the engine through COLOR_0 red channel and a material named team_emissive). Bastion cover: a heavy steel shield barrier 2.0 m wide and 1.2 m tall on two support feet with a chevron plate on the front and a slot for a blue Bastion shield icon (decal slot, team mask on the plate). Angled front, welded seams, scuffs. Budget 2.5k tris. Reads as fortress and checkpoint gear.

RULES FOR THIS JOB: one Blender script for one asset, run only through run-blender.ps1 in the background by the model runner. Never open a Blender window or the Godot editor. Commit only the script and json manifests, never GLB, PNG, JPG or .blend files. Never feed SM-237 or DissonantVoid assets to any tool. Third party asset files never go in the repo. Never use the em dash character. Plain ASCII.

### sm119_sato_stall: Sato's stall (hero prop)

Ethan priority: P0 visuals (lore)
Main file: `godot/tools/blender/models/sato_stall.py`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)

Blender job. Blender script, one asset. Follow docs/kb/modeling-reference.md (realism rules, budgets, team mask convention, checklist) and the kinetic_lib.py patterns. Output through run-blender.ps1 only, into the git-ignored kinetic-refs assets folder (GLB with LODs at about 50 and 15 percent, <name>.json with tris per LOD and materials, <name>_preview.png). Real world scale (1 unit = 1 m), applied transforms, matte believable wear, battle worn but readable, no glossy CGI plastic, at most one thin emissive accent, neutral colours (team colour is applied in the engine through COLOR_0 red channel and a material named team_emissive). Hero prop for the hub: the stall of Sato, the neutral arms dealer who trades in both camps. A 3.0 m counter with a roll shutter above, a back wall rack of weapons (empty racks only, no real weapon models), stacked ammo crates, a hanging work lamp, tool drawers, and a small picture frame object on the counter named PhotoFrame (0.15 m by 0.2 m, the picture is a blank grey card, a face is never modelled, canon-adjacent clue). Sign slot above: SATO. SUPPLIES. NO QUESTIONS. Neutral colours only, no red or blue (Sato takes no side). Budget 10k tris, textures 2048.

RULES FOR THIS JOB: one Blender script for one asset, run only through run-blender.ps1 in the background by the model runner. Never open a Blender window or the Godot editor. Commit only the script and json manifests, never GLB, PNG, JPG or .blend files. Never feed SM-237 or DissonantVoid assets to any tool. Third party asset files never go in the repo. Never use the em dash character. Plain ASCII.

### c129_scoreboard_tablet_only: Scoreboard lives only in the wrist tablet

Ethan priority: P8 tablet (lore)
Main file: `godot/scripts/ui/scoreboard_policy.gd`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)

Round 22 canon: the scoreboard lives only inside the wrist tablet (Tab). Find any always-on or key-held scoreboard overlay in godot/scripts (ui and hud folders) and gate it behind a function scoreboard_policy.allow_overlay() that returns false, so only the tablet SCOREBOARD tab shows scores. Keep the kill feed and the small team score banner (they are not the scoreboard). Add a short test. No other behaviour change.

Acceptance: Gate passes, test passes, list of gated files in the commit message.

RULES FOR THIS JOB: follow docs/kb/01-rules.md. Edit only the files named in this job, with the smallest possible change in existing files. The merge gate must pass. Screenshots only from the built EXE on the private hidden desktop, quiet mode, never the Godot editor, no mouse capture, no focus steal. Never use the em dash character. Plain ASCII. Lore text comes only from docs/kb/lore/.

### c130_lore_wiring_a: Wire lore data into the tablet and loading screen

Ethan priority: P8 tablet (lore)
Main file: `godot/scripts/main.gd`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)
Depends on: M5401 to M5409, G401, D51, D52

Wire what exists of the lore data and widgets (godot/scripts/data/lore/*.gd, loading_lore_label.gd, page_logs collections, page_codex) into the loading screen and the tablet registry using the append-only rules (PARTS list append, one registry line per page). Only wire files that exist (ResourceLoader.exists), list what was missing in the commit message. No new lore text in this job.

Acceptance: Gate passes, smoke test prints SMOKE OK with and without the lore files.

RULES FOR THIS JOB: follow docs/kb/01-rules.md. Edit only the files named in this job, with the smallest possible change in existing files. The merge gate must pass. Screenshots only from the built EXE on the private hidden desktop, quiet mode, never the Godot editor, no mouse capture, no focus steal. Never use the em dash character. Plain ASCII. Lore text comes only from docs/kb/lore/.

### c131_lore_wiring_b: Wire ARGUS announcer, glitch event and facility screens

Ethan priority: P5 team deathmatch (lore)
Main file: `godot/scripts/main.gd`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)
Depends on: M5411, M5412, G403, G404, G410

Wire the ARGUS announcer (M5411) to match events (spawn, match start and end, kills and deaths, score thresholds), the Season 0 glitch event (M5412) to a once or twice per match schedule (never in the first or last minute), the PA player (G404) in the hub, and the facility screens (G403) with the glitch overlay (G410). Everything guarded by ResourceLoader.exists, with a setting to turn the glitch event off. ARGUS shows on screen only as a waveform (G405).

Acceptance: Gate passes, a headless match run logs ARGUS lines with the right cooldowns, hidden EXE screenshot of a facility screen in normal and glitch state.

RULES FOR THIS JOB: follow docs/kb/01-rules.md. Edit only the files named in this job, with the smallest possible change in existing files. The merge gate must pass. Screenshots only from the built EXE on the private hidden desktop, quiet mode, never the Godot editor, no mouse capture, no focus steal. Never use the em dash character. Plain ASCII. Lore text comes only from docs/kb/lore/.

### M5408_lore_prop_text: Environment prop text data

Ethan priority: P6 look (lore)
Main file: `godot/scripts/data/lore/prop_text.gd`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)

Pure data script: extends RefCounted, no class_name, all static, no scene access, plain ASCII. Copy the text from the named copy doc exactly (fix nothing, add nothing). Source: docs/kb/lore/copy/loading-and-hub-text.md section 4b and 4e. static func bay_sign() -> String, static func bay_label(n: int) -> String ("BAY 01" to "BAY 12", clamp), static func name_plate() -> String ("RECRUIT"), static func graffiti(corp: String) -> Array, static func scratch_word() -> String ("LISTEN").

RULES FOR THIS JOB: create only the files named in this job. Do NOT edit main.gd, its PARTS list, scripts/tuning.gd, scripts/input_setup.gd, project.godot or any other existing file. Never use the em dash character or the en dash. Plain ASCII. Guard everything so it works headless. Do not open the Godot editor. Headless test runs only. Lore text comes only from docs/kb/lore/.

### G402_hub_signage_label3d: Hub signage Label3D helper

Ethan priority: P6 look (lore)
Main file: `godot/scripts/hub/hub_signage_label.gd`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)
Depends on: M5406

Small self-contained node or UI script, one file, guarded against missing resources, safe headless. A Node3D that shows a sign using Label3D with a stencil style look (white text, slightly rough, a thin dark backing quad): exports place (String), corp (String); in _ready reads hub_signage.gd for_place(place, corp). Static func make(place, corp, pos, rot) -> Node3D for code built hubs. Font size scaled by sign width, text never blurry (pixel size small, double sided off).

RULES FOR THIS JOB: create only the files named in this job. Do NOT edit main.gd, its PARTS list, scripts/tuning.gd, scripts/input_setup.gd, project.godot or any other existing file. Never use the em dash character or the en dash. Plain ASCII. Guard everything so it works headless. Do not open the Godot editor. Headless test runs only. Lore text comes only from docs/kb/lore/.

### G403_facility_screen_node: Facility screen node (scoreboard and propaganda)

Ethan priority: P6 look (lore)
Main file: `godot/scripts/hub/facility_screen.gd`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)
Depends on: M5407

Small self-contained node or UI script, one file, guarded against missing resources, safe headless. A Node3D with a SubViewport and a quad (or a MeshInstance3D surface named facility_screen) that shows one of: normal (EXERCISE IN PROGRESS, KESTREL and BASTION scores, TIME REMAINING), idle (RECRUIT EVALUATION), propaganda (rotating slogans for a corp). Methods set_mode(mode: String), set_scores(kestrel: int, bastion: int), set_time_left(s: float), set_glitch(on: bool) that swaps callsigns for NFR designations (facility_screens.gd glitch_designation) while on. Amber is reserved for the season finale: do not use amber otherwise.

RULES FOR THIS JOB: create only the files named in this job. Do NOT edit main.gd, its PARTS list, scripts/tuning.gd, scripts/input_setup.gd, project.godot or any other existing file. Never use the em dash character or the en dash. Plain ASCII. Guard everything so it works headless. Do not open the Godot editor. Headless test runs only. Lore text comes only from docs/kb/lore/.

### G407_stencil_decal_label: Stencil text decal node

Ethan priority: P6 look (lore)
Main file: `godot/scripts/hub/stencil_decal.gd`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)

Small self-contained node or UI script, one file, guarded against missing resources, safe headless. A Node3D that places stencil text on a wall or floor using a Decal node when the atlas texture exists (res://assets/local/textures/decals/stencil_atlas.png with stencil_atlas.json rectangles from sm133) and falls back to a Label3D when it does not. exports text_key (String such as RECRUIT ASSEMBLY BAY), size_m (Vector2). static func make(text_key, size_m, pos, rot) -> Node3D. Decals exclude layers 19 and 20.

RULES FOR THIS JOB: create only the files named in this job. Do NOT edit main.gd, its PARTS list, scripts/tuning.gd, scripts/input_setup.gd, project.godot or any other existing file. Never use the em dash character or the en dash. Plain ASCII. Guard everything so it works headless. Do not open the Godot editor. Headless test runs only. Lore text comes only from docs/kb/lore/.

### G408_assembly_bay_sign: Assembly bay sign node

Ethan priority: P6 look (lore)
Main file: `godot/scripts/hub/assembly_bay_sign.gd`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)
Depends on: M5408

Small self-contained node or UI script, one file, guarded against missing resources, safe headless. A Node3D that builds a hanging sign from primitives (frame box, two chains as thin cylinders, a face quad with Label3D text from prop_text.bay_sign()), optionally loads sm111 (res://assets/local/models/assembly_bay_sign/assembly_bay_sign.glb) when it exists. Slight idle sway (0.5 degrees) and a small status LED strip that takes the team colour (export team: String). Chipped look: a slightly dark roughness map is not needed, keep it simple.

RULES FOR THIS JOB: create only the files named in this job. Do NOT edit main.gd, its PARTS list, scripts/tuning.gd, scripts/input_setup.gd, project.godot or any other existing file. Never use the em dash character or the en dash. Plain ASCII. Guard everything so it works headless. Do not open the Godot editor. Headless test runs only. Lore text comes only from docs/kb/lore/.

### G409_name_plate_scratched: Scratched name plate node

Ethan priority: P6 look (lore)
Main file: `godot/scripts/hub/name_plate_scratched.gd`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)
Depends on: M5408

Small self-contained node or UI script, one file, guarded against missing resources, safe headless. A Node3D with a small plate quad and a Label3D showing name_plate() ("RECRUIT") overdrawn by 6 random thin dark scratch lines (ImmediateMesh or thin boxes) so the plate reads as a scratched name. Deterministic with a seed export. Used on the assembly cradles (sm110). No readable name ever appears.

RULES FOR THIS JOB: create only the files named in this job. Do NOT edit main.gd, its PARTS list, scripts/tuning.gd, scripts/input_setup.gd, project.godot or any other existing file. Never use the em dash character or the en dash. Plain ASCII. Guard everything so it works headless. Do not open the Godot editor. Headless test runs only. Lore text comes only from docs/kb/lore/.

### G412_poster_wall: Poster wall node

Ethan priority: P6 look (lore)
Main file: `godot/scripts/hub/poster_wall.gd`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)

Small self-contained node or UI script, one file, guarded against missing resources, safe headless. A Node3D that fills a wall area with a grid of poster quads. exports corp (kestrel, bastion, nfr), cols, rows, seed. Uses the atlas textures from sm135 under res://assets/local/textures/decals/ (kestrel_posters, bastion_posters, nfr_posters with their json rectangles) when present, flat coloured placeholder quads in the corp colour with a Label3D slogan from facility_screens.gd when not. Each poster slightly rotated (up to 3 degrees) and offset, deterministic by seed.

RULES FOR THIS JOB: create only the files named in this job. Do NOT edit main.gd, its PARTS list, scripts/tuning.gd, scripts/input_setup.gd, project.godot or any other existing file. Never use the em dash character or the en dash. Plain ASCII. Guard everything so it works headless. Do not open the Godot editor. Headless test runs only. Lore text comes only from docs/kb/lore/.

### D55_hub_camp_dressing: Hub camp variant by corp

Ethan priority: P6 look (lore)
Main file: `godot/scripts/game/hub_camp_variant.gd`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)
Depends on: M5406, M5410

Godot only, new files only unless stated, no PC shell, tests under tests/duet/. Canon: the hub is your corp's forward camp outside Blackwater Ridge, a Kestrel camp and a Bastion camp. New node that, given the active corp (profile_store active_corp, default kestrel), switches the dressing in the existing hub: banner and tape colours (red or blue), the entrance sign text (hub_signage.gd, place camp_entrance), poster wall corp, and a few props visible or hidden (groups kestrel_only and bastion_only). It only toggles and recolours existing nodes by group, it never creates a second hub.

RULES FOR THIS JOB: Godot only, no PC shell. Follow the tablet page contract and the ownership table in 02-architecture.md. Never use the em dash character or the en dash. Plain ASCII. Guard everything so it works headless. Lore text comes only from docs/kb/lore/.

### D56_npc_hub_idle: Hub NPC idle behaviour (Sato at the stall)

Ethan priority: P1 animations (lore)
Main file: `godot/scripts/game/npc_idle.gd`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)
Depends on: c115 npc_sato.glb optional

Godot only, new files only unless stated, no PC shell, tests under tests/duet/. A small behaviour node for static hub NPCs: idle breathing, slow head turns, and for Sato (hint layer, never confirmed): when the player stands within 3 m for more than 4 seconds, the head turns to follow them and holds for a beat too long before turning away (canon-adjacent hint that the player might be a copy). No dialogue. Works with the capsule placeholder when the model is missing. Parameters exported so Commander Renner and Crane can use it later.

RULES FOR THIS JOB: Godot only, no PC shell. Follow the tablet page contract and the ownership table in 02-architecture.md. Never use the em dash character or the en dash. Plain ASCII. Guard everything so it works headless. Lore text comes only from docs/kb/lore/.


