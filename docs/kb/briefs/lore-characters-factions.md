# Faction and character visual briefs (feeds pm01 to pm07)

Added Dec 14, 2026 (overnight pass, applies Ethan's card answers). Read first: [../lore/README.md](../lore/README.md), then [../lore/story-bible.md](../lore/story-bible.md) and [../lore/conflicts-and-open-questions.md](../lore/conflicts-and-open-questions.md).

This file feeds the player model jobs (briefs/player-model.md, pm01 to pm07). The player soldier stays the locked concept. These jobs add faction variants and the named NPCs on top of the pm03 gear and the shared humanoid skeleton. Everything about the look keeps the realism bar (modeling-reference.md): grounded, matte, believable wear, one thin emissive accent, team colour applied in the engine from the COLOR_0 mask. Player model and first person arms stay the top priority (pm01 to pm07 first, then the tablet); these jobs run after them and never block them.

## Visual spec per faction and character

Canon facts are tagged (canon). Everything else is proposed art direction that fits the canon.

| Who | Colour | Canon | Look direction (proposed) |
| --- | --- | --- | --- |
| Player contractor | red or blue by corp | A contractor who can sign with either corp, separate progress per corp. Might be a copy: hinted, never confirmed (canon). Spawns by nanobot assembly. | The locked soldier (player_turnaround.jpg). First person only for now, so the visible parts are the arms, the tablet and the weapon. Corp patch on the left shoulder (sm145). |
| Kestrel Tactical | red #E3262E (canon red) | Mercenary, profit driven. | Mismatched aftermarket plates (light plates only, Ethan 12:59 PM: soldiers are light tactical runners), extra pouches, red tape bands on the upper arms, kill tally tags on the carrier, field repairs. Fast and aggressive silhouette. Radio chatter clipped and cynical. |
| Bastion Security | blue #2E7DFF (canon blue) | Defensive, fortress mindset. | Matching plate set, high collar guard, forearm shield bracket, shield and chevron iconography, clean and disciplined, blue band on the upper arms. Radio calm and procedural. |
| The Remnant | white (canon) | Base's original owners, worn patched old NFR military, return in Season 3, goal wipe out the corps, leader Commander Aric Vale (original Halcyon CO, kept alive by nanites), never shown and faceless. | Off-white winter camo gone grey, hand-stitched NFR star patches, cracked visors, mismatched plates, old weapons kept alive with spare parts. Cold white glow. No team mask and no leader model. |
| Commander Dax Renner | red | Scarred ex-NFR soldier who knows more than he says; scars from burning the foundry floor to escape the 2064 breach (canon Dec 14 2026; his Halcyon ties are hinted only); shown in trailers and the Kestrel hub. | Older, lean, field jacket over a carrier, no helmet, scars down the left side of the face and neck (proposed), a worn dog tag, an unreadable expression. |
| Commander Elias Crane | blue | Secretly once trained Task Force Halcyon and hides it; shown in trailers and the Bastion hub. | Older, upright, clean carrier, cap or open helmet, nothing in the kit that gives away the secret, a way of standing the player will later recognise (animation note for Duet: watch how he stands, it matches the player's wall run stance). |
| Sato | none, neutral | Kenji Sato, 58 (canon Dec 14 2026). Neutral arms dealer, trades in both corp camps, secret Halcyon survivor (S3 finale). His LEFT side is rebuilt with cybernetics (arm and half face plate on the left). Quiet and dry. | Quiet, precise, older, work apron over a worn jacket, ceramic and gunmetal half face plate with one mechanical eye, a rebuilt arm, no red or blue anywhere, a photo frame on the counter with the face never shown. |
| ARGUS | cool white, amber status light | Base AI, announcer and guide, calm cold clinical, shown on screen only as an audio waveform (canon). | No face, no avatar. Waveform widget (G405), a single amber light on terminals and speakers. |
| Task Force Halcyon (original) | n/a | Fate unknown (canon). | Never shown in Season 0. |

## Team colour in the engine

Red #E3262E and blue #2E7DFF, only through the COLOR_0 red channel mask and the team_emissive material, never baked. Players glow in their colour and each team's side of the map is lit in that colour (round 6). Colourblind modes for the team glow are an accessibility feature (round 7).

## Jobs in this file

| Job | Worker | Title |
| --- | --- | --- |
| sm140_sato_cyber_arm | Gaming PC (Strata, models only) | Sato cybernetic arm module |
| sm141_sato_face_plate | Gaming PC (Strata, models only) | Sato half face plate and eye module |
| sm142_renner_scar_decal | Gaming PC (Strata, models only) | Renner scar decal set |
| sm143_remnant_patch_set | Gaming PC (Strata, models only) | Remnant patches and insignia pieces |
| sm144_remnant_mismatched_plates | Gaming PC (Strata, models only) | Remnant mismatched armor plates |
| sm145_corp_patches | Gaming PC (Strata, models only) | Kestrel and Bastion shoulder patches |
| c110_pm08_kestrel_gear | Astra and Claude Code (heavy lane) | Kestrel gear variant for the soldier |
| c111_pm09_bastion_gear | Astra and Claude Code (heavy lane) | Bastion gear variant for the soldier |
| c112_pm10_remnant_gear | Astra and Claude Code (heavy lane) | Remnant gear set (white, worn, patched) |
| c113_pm11_npc_renner | Astra and Claude Code (heavy lane) | NPC: Commander Dax Renner |
| c114_pm12_npc_crane | Astra and Claude Code (heavy lane) | NPC: Commander Elias Crane |
| c115_pm13_npc_sato | Astra and Claude Code (heavy lane) | NPC: Sato, the arms dealer |
| M5410_lore_corp_data | M5 Pro | Corp data: names, colours, slogans, commanders |
| D53_tablet_corp_select | Claude Duet | Tablet corp select page (sign with Kestrel or Bastion) |

### sm140_sato_cyber_arm: Sato cybernetic arm module

Ethan priority: P1 animations (lore)
Main file: `godot/tools/blender/models/sato_cyber_arm.py`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)
Depends on: pm01 base body merged, pm02 rig for bone names

Blender job. Blender script, one asset. Follow docs/kb/modeling-reference.md (realism rules, budgets, team mask convention, checklist) and the kinetic_lib.py patterns. Output through run-blender.ps1 only, into the git-ignored kinetic-refs assets folder (GLB with LODs at about 50 and 15 percent, <name>.json with tris per LOD and materials, <name>_preview.png). Real world scale (1 unit = 1 m), applied transforms, matte believable wear, battle worn but readable, no glossy CGI plastic, at most one thin emissive accent, neutral colours (team colour is applied in the engine through COLOR_0 red channel and a material named team_emissive). Module for the NPC Sato (canon: heavily cybernetic, half rebuilt). A full arm replacement on the shared humanoid skeleton bone names: shoulder collar, upper arm with exposed actuators and hydraulic lines, forearm with a worn white ceramic shell and matte gunmetal frame, a mechanical hand with five fingers (skinned, finger bones match the SkeletonProfileHumanoid names). --side left|right (default left; which half is rebuilt is an open question, so keep the script side-agnostic). Materials: gunmetal, ceramic_white_worn, rubber. No emissive larger than one thin accent. Budget 6k tris, 1024 texture. Export arm only as sato_cyber_arm.glb with sockets matching the soldier skeleton.

RULES FOR THIS JOB: one Blender script for one asset, run only through run-blender.ps1 in the background by the model runner. Never open a Blender window or the Godot editor. Commit only the script and json manifests, never GLB, PNG, JPG or .blend files. Never feed SM-237 or DissonantVoid assets to any tool. Third party asset files never go in the repo. Never use the em dash character. Plain ASCII.

### sm141_sato_face_plate: Sato half face plate and eye module

Ethan priority: P1 animations (lore)
Main file: `godot/tools/blender/models/sato_face_plate.py`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)
Depends on: pm01

Blender job. Blender script, one asset. Follow docs/kb/modeling-reference.md (realism rules, budgets, team mask convention, checklist) and the kinetic_lib.py patterns. Output through run-blender.ps1 only, into the git-ignored kinetic-refs assets folder (GLB with LODs at about 50 and 15 percent, <name>.json with tris per LOD and materials, <name>_preview.png). Real world scale (1 unit = 1 m), applied transforms, matte believable wear, battle worn but readable, no glossy CGI plastic, at most one thin emissive accent, neutral colours (team colour is applied in the engine through COLOR_0 red channel and a material named team_emissive). Cybernetic half face plate for Sato: a matte ceramic and gunmetal plate covering one side of the head from brow to jaw, with one mechanical eye (a lens ring, no glow bigger than a thin 2 mm accent), a seam where it meets skin, and a few exposed cable runs at the neck. --side left|right default left. Budget 3k tris, 1024 texture. Realistic, grounded, not a robot mask. Never a full face rebuild: half rebuilt.

RULES FOR THIS JOB: one Blender script for one asset, run only through run-blender.ps1 in the background by the model runner. Never open a Blender window or the Godot editor. Commit only the script and json manifests, never GLB, PNG, JPG or .blend files. Never feed SM-237 or DissonantVoid assets to any tool. Third party asset files never go in the repo. Never use the em dash character. Plain ASCII.

### sm142_renner_scar_decal: Renner scar decal set

Ethan priority: P1 animations (lore)
Main file: `godot/tools/blender/models/decals/renner_scars.py`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)

Blender job. Blender script, one asset. Follow docs/kb/modeling-reference.md (realism rules, budgets, team mask convention, checklist) and the kinetic_lib.py patterns. Output through run-blender.ps1 only, into the git-ignored kinetic-refs assets folder (GLB with LODs at about 50 and 15 percent, <name>.json with tris per LOD and materials, <name>_preview.png). Real world scale (1 unit = 1 m), applied transforms, matte believable wear, battle worn but readable, no glossy CGI plastic, at most one thin emissive accent, neutral colours (team colour is applied in the engine through COLOR_0 red channel and a material named team_emissive). Face and neck scar decals for Commander Dax Renner (canon: scarred ex-NFR soldier; proposed: scars run down the left side of his face and neck, burn and cut texture, healed and pale). One 1024 albedo and normal pair with alpha for the head UV, plus a version for the neck, mirrored variant argument --side left|right default left. Realistic skin tone neutral, no gore. Output to kinetic-refs\assets\textures\decals\.

RULES FOR THIS JOB: one Blender script for one asset, run only through run-blender.ps1 in the background by the model runner. Never open a Blender window or the Godot editor. Commit only the script and json manifests, never GLB, PNG, JPG or .blend files. Never feed SM-237 or DissonantVoid assets to any tool. Third party asset files never go in the repo. Never use the em dash character. Plain ASCII.

### sm143_remnant_patch_set: Remnant patches and insignia pieces

Ethan priority: P1 animations (lore)
Main file: `godot/tools/blender/models/remnant_patches.py`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)

Blender job. Blender script, one asset. Follow docs/kb/modeling-reference.md (realism rules, budgets, team mask convention, checklist) and the kinetic_lib.py patterns. Output through run-blender.ps1 only, into the git-ignored kinetic-refs assets folder (GLB with LODs at about 50 and 15 percent, <name>.json with tris per LOD and materials, <name>_preview.png). Real world scale (1 unit = 1 m), applied transforms, matte believable wear, battle worn but readable, no glossy CGI plastic, at most one thin emissive accent, neutral colours (team colour is applied in the engine through COLOR_0 red channel and a material named team_emissive). Small cloth patch meshes for the Remnant (canon: worn, patched old NFR military, white): a hand-stitched NFR star patch (white star, off-white thread, frayed edge), a rank bar patch, a unit strip patch, each as a thin curved mesh 4 to 8 cm wide with a 512 texture. Slightly crooked stitching, thread loose at one corner. Export one GLB with three objects named PatchStar, PatchRank, PatchUnit. Budget 600 tris each.

RULES FOR THIS JOB: one Blender script for one asset, run only through run-blender.ps1 in the background by the model runner. Never open a Blender window or the Godot editor. Commit only the script and json manifests, never GLB, PNG, JPG or .blend files. Never feed SM-237 or DissonantVoid assets to any tool. Third party asset files never go in the repo. Never use the em dash character. Plain ASCII.

### sm144_remnant_mismatched_plates: Remnant mismatched armor plates

Ethan priority: P1 animations (lore)
Main file: `godot/tools/blender/models/remnant_plates.py`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)
Depends on: pm03 gear script merged for socket names

Blender job. Blender script, one asset. Follow docs/kb/modeling-reference.md (realism rules, budgets, team mask convention, checklist) and the kinetic_lib.py patterns. Output through run-blender.ps1 only, into the git-ignored kinetic-refs assets folder (GLB with LODs at about 50 and 15 percent, <name>.json with tris per LOD and materials, <name>_preview.png). Real world scale (1 unit = 1 m), applied transforms, matte believable wear, battle worn but readable, no glossy CGI plastic, at most one thin emissive accent, neutral colours (team colour is applied in the engine through COLOR_0 red channel and a material named team_emissive). Three mismatched armor plates for the Remnant (worn, patched old NFR military): an old ceramic chest plate, a shoulder plate with a different shape and a dented knee plate, in off-white winter camo gone grey with dirt, with bolt holes and visible repairs. Each is one object named PlateChest, PlateShoulder, PlateKnee at 600 to 1500 tris, sockets matching the soldier gear sockets. The Remnant colour is white: no team mask, no team_emissive (their glow comes from the engine as a cold white). 1024 texture.

RULES FOR THIS JOB: one Blender script for one asset, run only through run-blender.ps1 in the background by the model runner. Never open a Blender window or the Godot editor. Commit only the script and json manifests, never GLB, PNG, JPG or .blend files. Never feed SM-237 or DissonantVoid assets to any tool. Third party asset files never go in the repo. Never use the em dash character. Plain ASCII.

### sm145_corp_patches: Kestrel and Bastion shoulder patches

Ethan priority: P1 animations (lore)
Main file: `godot/tools/blender/models/corp_patches.py`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)

Blender job. Blender script, one asset. Follow docs/kb/modeling-reference.md (realism rules, budgets, team mask convention, checklist) and the kinetic_lib.py patterns. Output through run-blender.ps1 only, into the git-ignored kinetic-refs assets folder (GLB with LODs at about 50 and 15 percent, <name>.json with tris per LOD and materials, <name>_preview.png). Real world scale (1 unit = 1 m), applied transforms, matte believable wear, battle worn but readable, no glossy CGI plastic, at most one thin emissive accent, neutral colours (team colour is applied in the engine through COLOR_0 red channel and a material named team_emissive). Two shoulder patch meshes for the player and NPC soldiers: a Kestrel patch (a plain kestrel bird silhouette, 8 cm by 8 cm, red base) and a Bastion patch (a shield icon, same size, blue base), thin rubber patch with a stitched border. Team mask on the colour field (COLOR_0 red channel 1). Original graphics only, nothing from a real unit. Names PatchKestrel and PatchBastion. Budget 500 tris each, 512 texture.

RULES FOR THIS JOB: one Blender script for one asset, run only through run-blender.ps1 in the background by the model runner. Never open a Blender window or the Godot editor. Commit only the script and json manifests, never GLB, PNG, JPG or .blend files. Never feed SM-237 or DissonantVoid assets to any tool. Third party asset files never go in the repo. Never use the em dash character. Plain ASCII.

### c110_pm08_kestrel_gear: Kestrel gear variant for the soldier

Ethan priority: P1 animations (lore)
Main file: `godot/tools/blender/make_gear_kestrel.py`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)
Depends on: pm03 make_player_gear.py merged

Read docs/kb/briefs/lore-characters-factions.md (faction and character look spec) and docs/kb/modeling-reference.md first. Build the Kestrel Tactical gear variant on top of the pm03 soldier: mercenary look, mismatched aftermarket plates on a plate carrier, extra pouches, a red tape band on the upper arms (team mask), the sm145 Kestrel patch socket on the left shoulder, no heraldry beyond that. Reuse the pm03 module sockets and the team mask convention (COLOR_0 red channel, team_emissive thin accent). Export soldier_kestrel.glb with LODs plus module GLBs under player\gear\kestrel\, previews and json. Budget 8k to 20k tris total.

Acceptance: Headless import OK, tris and textures in the json, preview paths in the commit message, nothing committed except the script and the json manifest.

RULES FOR THIS JOB: follow docs/kb/01-rules.md. Edit only the files named in this job, with the smallest possible change in existing files. The merge gate must pass. Screenshots only from the built EXE on the private hidden desktop, quiet mode, never the Godot editor, no mouse capture, no focus steal. Never use the em dash character. Plain ASCII. Lore text comes only from docs/kb/lore/.

### c111_pm09_bastion_gear: Bastion gear variant for the soldier

Ethan priority: P1 animations (lore)
Main file: `godot/tools/blender/make_gear_bastion.py`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)
Depends on: pm03

Read docs/kb/briefs/lore-characters-factions.md (faction and character look spec) and docs/kb/modeling-reference.md first. Build the Bastion Security gear variant: fortress mindset, heavier front plates, a high collar guard, a forearm shield bracket, uniform clean plate set (disciplined, matching), blue band on the upper arms (team mask), the sm145 Bastion patch socket on the left shoulder. Same rules as c110. Export soldier_bastion.glb and gear modules under player\gear\bastion\.

Acceptance: Same as c110.

RULES FOR THIS JOB: follow docs/kb/01-rules.md. Edit only the files named in this job, with the smallest possible change in existing files. The merge gate must pass. Screenshots only from the built EXE on the private hidden desktop, quiet mode, never the Godot editor, no mouse capture, no focus steal. Never use the em dash character. Plain ASCII. Lore text comes only from docs/kb/lore/.

### c112_pm10_remnant_gear: Remnant gear set (white, worn, patched)

Ethan priority: P1 animations (lore)
Main file: `godot/tools/blender/make_gear_remnant.py`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)
Depends on: pm03, sm143, sm144 if present

Read docs/kb/briefs/lore-characters-factions.md (faction and character look spec) and docs/kb/modeling-reference.md first. Build the Remnant soldier look for Season 3 grunts and later (not shipped in Season 0, keep it ready): worn, patched old NFR military in off-white winter camo gone grey, mismatched plates (use sm144 pieces when they exist, otherwise simple placeholder plates), cracked visor, hand-stitched star patches (sm143). The Remnant colour is white: NO team mask and NO team_emissive, the engine adds a cold white glow. The leader is never shown, so make no leader variant. Export soldier_remnant.glb with LODs. Budget 8k to 20k tris.

Acceptance: Same as c110. The file is staged but not wired into any Season 0 mode.

RULES FOR THIS JOB: follow docs/kb/01-rules.md. Edit only the files named in this job, with the smallest possible change in existing files. The merge gate must pass. Screenshots only from the built EXE on the private hidden desktop, quiet mode, never the Godot editor, no mouse capture, no focus steal. Never use the em dash character. Plain ASCII. Lore text comes only from docs/kb/lore/.

### c113_pm11_npc_renner: NPC: Commander Dax Renner

Ethan priority: P1 animations (lore)
Main file: `godot/tools/blender/make_npc_renner.py`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)
Depends on: c110, sm142

Read docs/kb/briefs/lore-characters-factions.md (faction and character look spec) and docs/kb/modeling-reference.md first. Commander Dax Renner of Kestrel Tactical (canon: scarred ex-NFR soldier who knows more than he says; proposed: scars down the left face and neck). Build from the Kestrel variant: older, lean, field jacket over the carrier, no helmet (so the face shows), the scar decal from sm142 if it exists, a worn NFR style dog tag under the collar (a hint, never explained). He appears in trailers and the Kestrel hub. Budget 15k tris. Export npc_renner.glb with LODs and an idle-ready T or A pose.

Acceptance: Same as c110, plus a preview from the front at head height.

RULES FOR THIS JOB: follow docs/kb/01-rules.md. Edit only the files named in this job, with the smallest possible change in existing files. The merge gate must pass. Screenshots only from the built EXE on the private hidden desktop, quiet mode, never the Godot editor, no mouse capture, no focus steal. Never use the em dash character. Plain ASCII. Lore text comes only from docs/kb/lore/.

### c114_pm12_npc_crane: NPC: Commander Elias Crane

Ethan priority: P1 animations (lore)
Main file: `godot/tools/blender/make_npc_crane.py`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)
Depends on: c111

Read docs/kb/briefs/lore-characters-factions.md (faction and character look spec) and docs/kb/modeling-reference.md first. Commander Elias Crane of Bastion Security (canon: secretly once trained Task Force Halcyon and hides it; proposed: a former training officer). Build from the Bastion variant: older, upright, disciplined, clean plate carrier, cap or open helmet so the face shows, a plain dark collar, no insignia that betrays Halcyon (nothing in his look may reveal the secret). Budget 15k tris. Export npc_crane.glb with LODs.

Acceptance: Same as c113.

RULES FOR THIS JOB: follow docs/kb/01-rules.md. Edit only the files named in this job, with the smallest possible change in existing files. The merge gate must pass. Screenshots only from the built EXE on the private hidden desktop, quiet mode, never the Godot editor, no mouse capture, no focus steal. Never use the em dash character. Plain ASCII. Lore text comes only from docs/kb/lore/.

### c115_pm13_npc_sato: NPC: Sato, the arms dealer

Ethan priority: P1 animations (lore)
Main file: `godot/tools/blender/make_npc_sato.py`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)
Depends on: pm01, sm140, sm141

Read docs/kb/briefs/lore-characters-factions.md (faction and character look spec) and docs/kb/modeling-reference.md first. Assemble Sato from the base body plus the sm140 cyber arm and sm141 half face plate (build simple placeholders if they are missing and replace later). Canon: heavily cybernetic, half rebuilt, neutral, trades in both camps, takes no side (so no red or blue, no team mask). Proposed: quiet, precise, older, plain work apron over a worn jacket, tool pouches. Never show a Halcyon detail. Budget 15k tris. Export npc_sato.glb with LODs.

Acceptance: Same as c113. No team colour anywhere on the model.

RULES FOR THIS JOB: follow docs/kb/01-rules.md. Edit only the files named in this job, with the smallest possible change in existing files. The merge gate must pass. Screenshots only from the built EXE on the private hidden desktop, quiet mode, never the Godot editor, no mouse capture, no focus steal. Never use the em dash character. Plain ASCII. Lore text comes only from docs/kb/lore/.

### M5410_lore_corp_data: Corp data: names, colours, slogans, commanders

Ethan priority: P6 look (lore)
Main file: `godot/scripts/data/lore/corp_data.gd`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)

Pure data script: extends RefCounted, no class_name, all static, no scene access, plain ASCII. Copy the text from the named copy doc exactly (fix nothing, add nothing). Source: docs/kb/lore/story-bible.md sections 4 and 5 and docs/kb/lore/copy/loading-and-hub-text.md section 2. static func corps() -> Array of Dictionaries {id ("kestrel", "bastion", "remnant"), name, short, colour (Color: red #E3262E, blue #2E7DFF, white #F2F2EE), commander (empty for remnant), slogan, playable (true, true, false)}, static func get_corp(id: String) -> Dictionary, static func colour_of(id: String) -> Color.

RULES FOR THIS JOB: create only the files named in this job. Do NOT edit main.gd, its PARTS list, scripts/tuning.gd, scripts/input_setup.gd, project.godot or any other existing file. Never use the em dash character or the en dash. Plain ASCII. Guard everything so it works headless. Do not open the Godot editor. Headless test runs only. Lore text comes only from docs/kb/lore/.

### D53_tablet_corp_select: Tablet corp select page (sign with Kestrel or Bastion)

Ethan priority: P8 tablet (lore)
Main file: `godot/scripts/tablet/page_corp_select.gd`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)
Depends on: M5410, D05 profile_store

Godot only, new files only unless stated, no PC shell, tests under tests/duet/. Canon: the player is a contractor who can sign with either corp and can play both with separate progress. New tablet page with two big cards (Kestrel red, Bastion blue) from corp_data.gd showing name, slogan and commander name, a Sign button that stores the active corp in profile_store (active_corp, plus a separate progress dictionary per corp; add the keys through a small function, do not restructure the store). Switching corp later is allowed and keeps both progress records. No gameplay unlocks (round 4: levels unlock cosmetics only).

RULES FOR THIS JOB: Godot only, no PC shell. Follow the tablet page contract and the ownership table in 02-architecture.md. Never use the em dash character or the en dash. Plain ASCII. Guard everything so it works headless. Lore text comes only from docs/kb/lore/.


