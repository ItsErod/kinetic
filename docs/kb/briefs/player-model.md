# Player model (pm01 to pm07), added Dec 13, 2026 about 11 PM ET by the KINETIC bot

Read first: [docs/kb/modeling-reference.md](../modeling-reference.md) for the locked modeling references, tri and texture budgets, realism rules and the team trim mask convention.

Ethan's order (Dec 13, 2026): the FIRST Blender job is his player model, with first person arms and the wrist tablet, built from the approved soldier and tablet concepts, and the Blender jobs are delegated to the coding workers.

## Art direction update (Ethan, Dec 14, 2026, about 7:31 AM ET): overrides anything below that says otherwise

- NO neon at all. No glowing signs, no neon strip lights, no cyan or pink glow trim.
- Grim, hazy Blade Runner 2049 style military facility: overcast, dusty haze, brutalist concrete, stained steel. Muted, desaturated palette.
- Worn, battle-tested gear: matte technical fabric, scuffed plates, faded straps, dirt and edge wear. Nothing glossy or clean.
- Red and blue team lighting (hex values pending Ethan's side by side pick, round 8) are the main saturated colours (plus small team colored armor accents on soldiers, Ethan, Dec 14 2026, 12:59 PM ET); nothing else is saturated. Show them as thin illuminated team-colour accents on the suit (shoulder bands, helmet band, carrier edge, forearm sleeve) through the COLOR_0 red channel mask and the team_emissive material, nothing else glowing.
- First person arms need a LEFT wrist tablet (rugged, strapped to the left forearm, material slot tablet_screen, ScreenAnchor at the screen centre). The tablet UI is tinted to the player's team colour in game (Ethan's pick), so the screen itself stays neutral in the model.
- The rig and the FP arms must support the coming animation pass (full pass: walk, run, parkour moves, wall run with one hand on the wall, wrist tablet raise, reload and inspect later): give each hand a hand_ik_target bone or empty so a hand can be pinned to a wall plane, keep clean shoulder and forearm deformation for a straight arm pressed to a wall at the side, and make the left forearm and wrist rotate freely to bring tablet_mount up into the camera view for the tablet raise.

## Character answers (Ethan, Dec 14, 2026, 12:59 PM ET): override anything in this file that says otherwise

- LIGHT TACTICAL RUNNERS, not heavy armor. The soldier is built for parkour: slim plate carrier (soft armor panels, plates at most 6 cm thick, no pauldrons, no bulky shoulders or backpack), soft technical gear (combat shirt, fitted tactical trousers, slim knee pads), a light helmet or a cap with a headset (low profile, small visor or none, no full face cover, no NVG tower), gloves, light boots, small flat pouches. Lean, athletic, long legged runner silhouette that reads at 40 m. Wording above that says 'layered armor', 'plates', 'heavier' is read as 'light': pm03 builds the slim kit; armor_heavy.jpg is NOT the player look (parked for a later faction variant, lore-characters-factions.md Kestrel's mismatched plates are toned down to light plates).
- TEAM ID: red or blue team lighting plus SMALL team coloured armor accents. Allowed accents: an upper arm band, a helmet band or a cap patch, a carrier edge strip, a forearm sleeve band; at most about 3 percent of the visible surface, thin emissive through the team_emissive material and the COLOR_0 red mask, emission energy at most 1.5, no rim glow. Everything else is neutral (charcoal #2C2C31, slate #454A56, olive #4A4F3A, dull sand #8C8470). Nothing else on the soldier is saturated. This changes the old rule that team light is the only saturated colour.
- ALWAYS FIRST PERSON. The player sees his full body and legs when looking down. The first person body is the real soldier mesh (soldier.glb) with the head (and helmet or cap) hidden (Head bone scaled to 0.001 on layer 19, a shadow only full copy on layer 20, the body's own arms hidden on layer 19 because the viewmodel arms on layer 18 carry the hands, weapon and wrist tablet). Camera 8 to 10 cm forward of the neck, near plane 0.03 m, torso pitch follows look pitch up to 35 degrees. The rig and the gear must therefore look right from above and behind at 0.5 m (boots, knees, thighs, belt, carrier hem): no open back faces, no missing inner geometry on the legs, no clipping of the carrier into the thighs when the hips fold in a slide or a vault. See briefs/i05_soldier_on_bots.md (i05h).
- Animation feel: grounded and physical like Mirror's Edge at high speed, see specs/kimodo-anim-clips.md, 'Animation feel and move list'. No double jump.

## Concept references (box copies for the KINETIC bot, repo paths for workers)

| Image (docs/kb/concept/) | What it defines |
| --- | --- |
| player_turnaround.jpg | Front, side, back and A pose of the player. Main body, armor and proportion reference. White bands are the team trim mask areas. |
| forearm_tablet_mount.jpg | Left forearm tablet cradle, straps, buckles, quick release. |
| locked_soldiers.jpg | Approved soldier look: layered armor, team trim, forearm tablets (realism pass: lighter, fewer glowing strips). |
| helmet_closeup.jpg | Matte helmet with a small visor. |
| armor_variants.jpg, armor_heavy.jpg, armor_camos.jpg | Armor and camo variations. Use the soft vest scout and slim carrier rifleman looks; the heavier plated gunner and armor_heavy.jpg are NOT the player look (Ethan, 12:59 PM). |
| locked_tablet_menu.jpg, tablet_loadout.jpg, tablet_customize.jpg | Tablet screen content (UI will be team tinted, no glow). |
| parkour_wallrun_redblue.jpg, parkour_vault.jpg, parkour_slide.jpg | Poses and silhouettes in motion. |
| visor_hud.jpg | Visor HUD. |

Box copies: /workspace/kinetic-lore/kinetic/docs/kb/concept/ (all concept JPGs).

## Real status (checked Dec 14, 2026, about 8:10 AM ET by the KINETIC bot)

Correction to the job board below: Codex (Astra) marked pm01 and pm02 as pass on Dec 13 at 11:36 PM and 11:44 PM, but it could only write the scripts. Its sandbox could not download the base mesh, write outside the repo or run Blender, so no model came out of it.

| Job | Real status |
| --- | --- |
| pm01_base_body | Script on godot-port (commit 8c67401). The bot ran it on the PC on Dec 14, 2026 at 7:56 AM (background Blender through run-blender.ps1): base_body.glb, .blend, .json and preview exist in assets/models/player, 7800 tris, 2048 maps, CC0 Human Base Meshes v1.4.1. One fix needed in the repo script (export_image_format PNG to AUTO for Blender 5.3), see pm01b. Not yet reviewed in Godot, not merged. |
| pm02_rig | Script and bone map committed (a01e305), never run. Needs a real run (pm02b). |
| pm03_player_gear | Duet inbox M7, no commits and no gear script yet. |
| pm04_tablet | Duet inbox M7, no commits and no tablet model yet. Fallback pm04b queued for Claude. |
| pm05_fp_arms | Failed twice on Astra (gate failure, then out of credits). New job pm05b. |
| pm06_godot_wiring, pm07_preview_gallery | Claimed on Astra, never ran. New jobs pm06b, pm07b. |

Worker state: Claude Code hit its 5 hour limit at 7:33 AM and resets at 11:30 AM. Astra's Codex has been timing out since about 4:37 AM. Blender work needs a worker that can run on the PC outside a sandbox, so the live queue order for Claude is now pm01b_body_fix, pm02b_rig_run, pm05b_fp_arms, pm04b_tablet_fallback, pm06b_godot_wiring, pm07b_preview_gallery (queue backup: hub-logs/godot/claude/queue.txt.bak-pm2-*). Blender work is batched into one long session per job so the GPU guard does not unload Strata repeatedly.

Blender runner for this work: C:\Users\ethan\kinetic-refs\pipeline\blender\player-stage holds the scripts with kinetic_lib.py and kinetic_mats.py beside them (Blender does not honor PYTHONPATH), and hub-logs\player-model\pm-run.ps1 runs one of them through run-blender.ps1.

## Look

Approved for the look: docs/kb/concept/locked_soldiers.jpg and locked_tablet_menu.jpg (also helmet_closeup.jpg, armor_variants.jpg). Ethan wants it LESS AI looking: grounded like real special forces, light armor plates over technical fabric, matte helmet with a small visor, gloves, knee pads, boots, pouches, only a thin team emissive accent, and a rugged tablet strapped to the LEFT forearm. Matte materials, believable wear, restrained palette, red (#E3262E) and blue (#2E7DFF) light as the main colour.

Model references (Dec 13, 11:05 PM ET, candidate): docs/kb/concept/player_turnaround.jpg (front, side, back, A pose; the plain white bands on the shoulders, around the helmet and on the carrier edge are the team trim mask areas) and docs/kb/concept/forearm_tablet_mount.jpg (left forearm tablet cradle, straps, buckles, quick release). Use these as the main shape and proportion reference for the body, armor, FP arms and tablet mount. See docs/kb/concept/README.md.

## Pipeline facts

- Blender 5.3.1 portable on the Gaming PC, ALWAYS through C:\Users\ethan\kinetic-refs\pipeline\blender\run-blender.ps1 (forces --background, pauses Ollama, serializes runs). Never blender.exe directly, never a window, never the Godot editor (headless Godot only for import; screenshots only with the built EXE hidden and muted on the private hidden desktop, no mouse capture, no focus steal).
- Library: godot/tools/blender/ (kinetic_lib.py, kinetic_mats.py) on branch blender-pipeline. New scripts go next to them.
- Base body: Blender's CC0 Human Base Meshes asset bundle (blender.org), fallback MakeHuman CC0. CC0 assets may ship in builds but stay OUT of the public repo: source files in C:\Users\ethan\kinetic-refs\assets\source\.
- Outputs: embedded-texture .glb only, in C:\Users\ethan\kinetic-refs\assets\models\<group>\, read by the game through the git-ignored junction godot/assets/local/models (res://assets/local/models/). The tablet also gets res://assets/models/tablet/tablet.glb (the tablet spec swap point) through a git-ignored junction. Never commit GLB, PNG, JPG, .blend or source assets; only scripts, json manifests and text docs.
- Every export: <name>_preview.png via kinetic_lib.render_preview and <name>.json (tris per LOD, materials, texture sizes, source, license, date).
- Rig: bone names map one to one onto Godot SkeletonProfileHumanoid so Kimodo or Mixamo style animations retarget with a BoneMap. Sockets: camera_socket, weapon_r, weapon_l, tablet_mount.
- Team colour: mask in vertex colour COLOR_0 red channel (1 = team tinted) plus a material named team_emissive for the thin accent. Tablet screen material slot: tablet_screen; screen centre marker: ScreenAnchor.

## Budgets

Ethan's 4K numbers (Dec 14 2026, round 8; see modeling-reference.md): full soldier 30k to 40k tris, FP arms plus current weapon at most 60k (arms with tablet cradle up to 25k). Body texture 2048, 1024 per armor piece. LODs at about 50 and 15 percent.

These numbers win over every older figure further down this page (the job texts for pm01, pm03, pm05 and pm07 still quote 8k to 20k for the soldier and 20k for arms plus carbine: read those as 30k to 40k and 60k). Third-party assets are CC0 only and never committed (render-photoreal-4k.md section 11, 01-rules.md rule 2).

## Jobs and acceptance

### pm01_base_body

PLAYER MODEL pm01 (Claude Code): base body. (Common rules: see Pipeline facts.)
Task: download Blender's CC0 Human Base Meshes asset bundle from blender.org (demo files, asset bundles) into C:\Users\ethan\kinetic-refs\assets\source\human_base_meshes\ (outside the repo). If it is unavailable, use a MakeHuman CC0 export instead. Write godot/tools/blender/make_player_body.py: append the realistic male base mesh, shape it athletic and neutral (special forces build, not a superhero), set a neutral A pose (arms about 45 degrees down), clean UVs for one 2048 body texture set, keep it in the 8k to 20k tris budget for the final soldier (body under the gear about 6k to 9k), and save base_body.blend plus base_body.glb and preview to C:\Users\ethan\kinetic-refs\assets\models\player\. Add godot/tools/blender/models/SOURCES.md with source URL, license (CC0) and date.
Acceptance: (1) base_body.glb opens in a headless Godot import with no errors; (2) tri count logged in base_body.json and inside budget; (3) A pose, realistic proportions, about 1.80 m tall, feet on origin, facing -Z (Godot forward); (4) preview path in the commit message body; (5) no source asset in git. When pm01 is merged to blender-pipeline, post a kb inbox note so Duet can start pm03.

### pm02_rig

PLAYER MODEL pm02 (Claude Code): humanoid rig. (Common rules: see Pipeline facts.)
Task: write godot/tools/blender/make_player_rig.py: build or adapt an armature on base_body.blend whose bones map one to one onto Godot SkeletonProfileHumanoid (Root, Hips, Spine, Chest, UpperChest, Neck, Head, LeftEye, RightEye, Jaw, LeftShoulder, LeftUpperArm, LeftLowerArm, LeftHand, all finger bones, LeftUpperLeg, LeftLowerLeg, LeftFoot, LeftToes and the Right side), so Kimodo or Mixamo style animations retarget with a BoneMap. Skin weights clean at elbows, shoulders, knees, hips. Add socket bones or empties: camera_socket (between the eyes), weapon_r (RightHand grip), weapon_l (LeftHand support), tablet_mount (LeftLowerArm, back of the forearm, 6 cm from the wrist). Save rig into player_rigged.blend and export player_rigged.glb (A pose rest, no animations required) plus a godot/tools/blender/models/bone_map_humanoid.json listing the mapping.
Acceptance: (1) headless Godot import with a BoneMap using SkeletonProfileHumanoid reports every required bone mapped (log the count); (2) a short test script plays one retargeted idle or test pose without broken limbs (headless, log OK); (3) sockets present by name; (4) preview render in a T or A pose; (5) commit message lists the bone count and preview path.

### pm05_fp_arms

PLAYER MODEL pm05 (Claude Code): first person arms. (Common rules: see Pipeline facts.)
Depends on pm02 (rig) and Duet's pm03 (gear) and pm04 (tablet). If pm03 or pm04 is not merged yet, build with the parts that exist, list what is missing in the commit message, and keep going.
Task: write godot/tools/blender/make_fp_arms.py: a separate arms only mesh (hands, forearms, upper arms to just past the shoulder) cut from the same body and gear (gloves, sleeves of technical fabric, forearm plate details), with the wrist tablet attached at tablet_mount on the LEFT forearm, a camera_socket bone, weapon_r and weapon_l sockets, same humanoid bone names as pm02. Budget: up to 20k tris for arms plus carbine together (arms about 8k to 10k), 2048 texture. Export fp_arms.glb to C:\Users\ethan\kinetic-refs\assets\models\player\ with LOD meshes at about 50 percent and 15 percent, plus preview from the first person camera angle with the left arm raised as in the ready room.
Acceptance: (1) headless import OK; (2) tris logged per LOD; (3) tablet screen surface keeps the material slot named tablet_screen; (4) sockets present; (5) preview path in the commit message body.

### pm06_godot_wiring

PLAYER MODEL pm06 (Claude Code): Godot wiring. (Common rules: see Pipeline facts.)
Task: create the junction godot\assets\local\models pointing at C:\Users\ethan\kinetic-refs\assets\models (assets/local/ is already git-ignored; verify). Add swap points that load the GLB when present and fall back to the current code-built meshes when missing: fp_body.gd and soldier_body.gd -> res://assets/local/models/player/soldier.glb, viewmodel_arms.gd -> res://assets/local/models/player/fp_arms.glb, wrist_tablet.gd / tablet_device.set_model_path -> res://assets/models/tablet/tablet.glb (screen quad kept at Marker3D ScreenAnchor, SubViewport texture applied to the tablet_screen surface). Duet owns those body and arms scripts: touch only a small load_model or swap function and its call, nothing else. Team colour: read the team mask (vertex colour COLOR_0 red channel, 1 = team tinted) in a small shader or material override and drive it from the team (red #E3262E, blue #2E7DFF), including the thin team_emissive accent. LODs: use the exported LOD meshes with visibility ranges (or Godot import LOD generation if simpler), log which is used. Attach the weapon to weapon_r and the camera to camera_socket where the code already expects those points.
Acceptance: (1) smoke test prints SMOKE OK and the full gate passes both with and without the GLBs present; (2) with the GLBs present, one hidden EXE screenshot of the ready room raised tablet and one of a red and a blue soldier in the hub at 1920x1080, paths in the commit message body; (3) no GLB in git; (4) no mouse capture in probe and automated modes.

### pm07_preview_gallery

PLAYER MODEL pm07 (Claude Code): previews and budget report. (Common rules: see Pipeline facts.)
Task: render or refresh previews for every player model export (base_body, player_rigged, soldier LOD0 to LOD2, fp_arms, tablet, each gear module) with kinetic_lib.render_preview, plus one contact sheet player_contact_sheet.png in C:\Users\ethan\kinetic-refs\assets\models\player\. Write godot/tools/blender/models/budget_report.md (committed, text only): tris per asset and LOD against the budgets (soldier 8k to 20k, fp arms plus carbine up to 20k, body texture 2048, armor pieces 1024, LODs about 50 and 15 percent), texture sizes, pass or fail. If the site upload helper exists, push the previews to the bots.erod.dev models gallery, otherwise leave them in place for the KINETIC bot to sync.
Acceptance: every export has a preview, the contact sheet exists, the report lists pass or fail per asset.

### pm03_player_gear and pm04_tablet (Claude Duet, inbox, priority now)

Ethan's order (Dec 13, about 11 PM ET): the first Blender job is HIS PLAYER MODEL from the locked soldier and tablet concepts. Full plan and acceptance criteria: docs/kb/briefs/player-model.md (branch kb). Two jobs are yours, priority now:

pm04 tablet (start now, no dependencies): godot/tools/blender/make_tablet.py builds the rugged wrist tablet (dark polymer and gunmetal frame with bumper corners, a few physical buttons, strap and forearm mount, screen surface with a material slot named exactly tablet_screen and an empty or bone named ScreenAnchor at the screen centre, screen aspect 1280 x 800, about 1.5k to 3k tris, 1024 texture, LODs about 50 and 15 percent). Export embedded-texture GLB to C:\Users\ethan\kinetic-refs\assets\models\tablet\tablet.glb, then make godot\assets\models\tablet a junction to that folder and add godot/assets/models/tablet/ to .gitignore so the swap point res://assets/models/tablet/tablet.glb works and no GLB is ever committed. Preview with kinetic_lib.render_preview.

pm03 gear (after Claude's pm01 base body lands on blender-pipeline, use pm02's rig if it is there, otherwise bind later with a weight transfer): godot/tools/blender/make_player_gear.py builds modular gear on base_body.blend: technical fabric combat suit, light front and back armor plates on a plate carrier, matte helmet with a small visor, gloves, knee pads, boots, pouches, the left forearm tablet mount (socket tablet_mount), team mask as vertex colour COLOR_0 red channel (1 = team tinted) on a few trim areas, and a material named team_emissive for only a thin accent. Export the full soldier (body plus gear, rigged) as C:\Users\ethan\kinetic-refs\assets\models\player\soldier.glb with LODs about 50 and 15 percent, 8k to 20k tris total, 2048 body texture, 1024 per armor piece, plus each module as its own GLB under player\gear\ and previews for all.

Look: grounded real special forces, NOT glossy AI: matte materials, believable wear, restrained palette, red and blue light as the main colour. Blender only through C:\Users\ethan\kinetic-refs\pipeline\blender\run-blender.ps1 (background, pauses Ollama). Never open the Godot editor or a Blender window. Never commit GLB, images, .blend or CC0 source assets. Claude owns pm01, pm02, pm05 fp arms, pm06 Godot wiring and pm07 previews, so do not edit fp_body.gd, soldier_body.gd, viewmodel_arms.gd or wrist_tablet.gd for this job. Acceptance: headless import OK, tris and texture sizes in a <name>.json next to each GLB, preview paths in your commit message bodies. No em dashes.

## Job board

| Job | Machine | Title | Depends on | Status |
| --- | --- | --- | --- | --- |
| pm01_base_body | Claude Code | CC0 base body, athletic neutral A pose, UVs | none | base built Dec 14 7:56 AM, repo fix pm01b queued |
| pm02_rig | Claude Code | Humanoid rig mapped to SkeletonProfileHumanoid, sockets | pm01 | script only, never run, pm02b queued |
| pm03_player_gear | Claude Duet | Modular gear, team mask, tablet mount, soldier.glb with LODs | pm01 (pm02 for weights) | inbox M7, not started |
| pm04_tablet | Claude Duet | Rugged wrist tablet GLB, tablet_screen slot, ScreenAnchor | none | inbox M7 not started, pm04b fallback queued |
| pm05_fp_arms | Claude Code | FP arms only mesh with tablet, camera and weapon sockets | pm02, pm03, pm04 | failed twice on Astra, pm05b queued |
| pm06_godot_wiring | Claude Code | Swap points, team colour from mask, LODs, hidden EXE screenshots | pm04, pm05, pm03 | pm06b queued |
| pm07_preview_gallery | Claude Code | Previews of every export, contact sheet, budget report | pm06 | pm07b queued |

Local workers (Gaming PC model, M1, M5): no jobs for now; Blender runs are serialized on the Gaming PC, so the coding is with Claude Code and Duet.
