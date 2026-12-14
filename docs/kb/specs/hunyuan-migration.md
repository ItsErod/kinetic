# Hunyuan migration: which models move from Strata scripts to Hunyuan3D

Written Dec 14 2026, about 4:30 PM ET by KINETIC Art. Queue brief on Ethan's PC: C:\Users\ethan\kinetic-refs\pipeline\briefs\hunyuan_batch3.md (same table). Status: views made, NOT submitted; runs after the Dec 14 evening batch (soldier helmet, technician Paint, lounge couch). Update the manifest (hunyuan-asset-manifest.md) as each model publishes.

Source: Ethan's standing decision at 4:04 PM: Hunyuan makes every model it can handle (characters, props, furniture, weapons, some kit pieces). Strata keeps scripted Blender models ONLY for kit pieces that need exact snapping sizes (wall, floor and door modules, stairs, grid railings). Every Hunyuan model gets a local worker cleanup pass and goes to the gallery. Core list: the 44 Strata jobs Pipeline parked at 4:12 PM (hub-logs\godot\briefs\held-hunyuan\), deduped, plus the hub, yard and Rooftop Yard props from i03, i07, i08 and hub-look-v2.

## When and how
- Queue AFTER tonight's batch (soldier helmet rerun, technician Paint pass, lounge couch). Nothing here is submitted yet.
- GPU rule: builds and tests go first. The Hunyuan server watchdog takes the GPU lock as lane hunyuan (C:\Users\ethan\kinetic-refs\pipeline\gpu-lock.ps1, flag C:\Users\ethan\kinetic-refs\gpu-busy.flag), never breaks another holder's lock, and pauses whenever a build, test or other lane holds it. RAM floor 3.5 GB away, 10 GB present. Everything hidden, background priority.
- Mode: single-image for every job. Input: models-review\<id>\input\views\front_rgba.png (alpha, 1024 square, object at about 86 percent). front.png beside it is the same view flattened on RGB 123,122,120. Characters are a full front A-pose view.
- Settings: octree_resolution 380, num_inference_steps 50, guidance default, seed 1234, faces cap 120000 for characters and 60000 for the rest before cleanup. Hunyuan3D-Paint ON if VRAM allows alongside builds (watchdog pauses Paint for builds; on OOM retry once at a lower texture size, then shape only with a note).
- Submit with the existing flow: models-review\_ps1\hy-submit.ps1 -Only <id;id;...> (add the rows to models-review\_ps1\models.json first: size_m, size_axis, budget, views "F", octree 380). Run hidden.
- Do NOT write meta.json in any models-review\<id>\ folder until the cleaned model passes; the input views alone do not publish anything.

## Job table (in queue order)

| # | id | input | mode | real size (W x D x H) | tri budget | priority | used in | held job and notes |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 0 | prop_ammo_crate (carry-over) | models-review\prop_ammo_crate\input\views\front_rgba.png (batch 1 views) | single-image (front) | 0.80 m long (batch 1 size) | 40000 | P1 | hub armory and yard | batch 1 run 20261214-135816-ee24d4 never produced shape.glb; rerun at the new settings |
| 1 | prop_armory_cage | models-review\prop_armory_cage\input\views\front_rgba.png | single-image | 4.0 x 3.0 x 2.8 m | 40000 | P1 | hub armory (room_armory.gd) | hd28 sm010 + hd14 sm165; Diamond mesh may melt in Hunyuan; cleanup may swap mesh panels for alpha cards on flat planes. Hero spec (hd14) wins over the 3.0 m wall section (hd28). |
| 2 | prop_workbench_hero | models-review\prop_workbench_hero\input\views\front_rgba.png | single-image | 2.4 x 0.8 x 1.9 m | 40000 | P1 | hub armory | hd06 + hd15 sm166; Replaces the batch 1 prop_workbench row (no shape yet) with the hero spec. |
| 3 | prop_carbine_rack | models-review\prop_carbine_rack\input\views\front_rgba.png | single-image | 1.2 x 0.25 x 0.9 m | 40000 | P1 | hub armory wall | hd07 + hd29 sm011; Rifle silhouettes stay simple blocks; no real weapon detail. |
| 4 | prop_ammo_can | models-review\prop_ammo_can\input\views\front_rgba.png | single-image | 0.30 x 0.15 x 0.19 m | 15000 | P1 | hub armory stacks, yard, Sato stall | hd27 sm012 |
| 5 | prop_caged_work_light | models-review\prop_caged_work_light\input\views\front_rgba.png | single-image | 0.35 x 0.20 x 0.20 m | 15000 | P1 | hub armory and interiors (replaces neon fixtures) | hd23 sm168; Cleanup adds socket_light at the lens centre facing -Z and a separate lens material for engine emission. |
| 6 | prop_briefing_chair | models-review\prop_briefing_chair\input\views\front_rgba.png | single-image | 0.50 x 0.50 x 0.85 m | 15000 | P1 | hub briefing room rows | hd05 sm022 + fix2; fix2 (bad box() call) is moot under Hunyuan. Team strip on the back top edge is added as a mask in cleanup if needed. |
| 7 | prop_projector | models-review\prop_projector\input\views\front_rgba.png | single-image | 0.35 x 0.30 x 0.15 m + 0.40 m pole | 15000 | P1 | hub briefing room ceiling | hd19 sm023 |
| 8 | prop_projector_screen | models-review\prop_projector_screen\input\views\front_rgba.png | single-image | 2.4 x 0.12 x 1.8 m | 15000 | P1 | hub briefing room wall | hd20 sm024; Cleanup replaces the screen fabric with one flat quad, UV 0 to 1, material slot screen. |
| 9 | prop_wall_tv | models-review\prop_wall_tv\input\views\front_rgba.png | single-image | 1.45 x 0.06 x 0.85 m | 15000 | P1 | hub briefing and team locker | hd17 sm021; Cleanup adds the screen quad named screen (UV 0 to 1, emissive-ready material). |
| 10 | prop_range_paper_target | models-review\prop_range_paper_target\input\views\front_rgba.png | single-image | 0.60 x 0.04 x 1.70 m | 15000 | P1 | hub range lanes | hd22 sm026; Board face becomes one flat quad in cleanup (target texture applied in engine). |
| 11 | prop_hanging_lamp | models-review\prop_hanging_lamp\input\views\front_rgba.png | single-image | 0.45 dia x 1.2 m | 15000 | P1 | hub armory and Sato stall | hd24 sm014; Cleanup adds a separate disc named bulb at the shade opening. |
| 12 | prop_coffee_machine | models-review\prop_coffee_machine\input\views\front_rgba.png | single-image | 0.35 x 0.45 x 0.50 m | 15000 | P1 | hub team locker / lounge corner | hd26 sm019 + z_lounge coffee_machine + fix2 |
| 13 | prop_counter | models-review\prop_counter\input\views\front_rgba.png | single-image | 2.4 x 0.7 x 1.05 m | 40000 | P1 | hub briefing / team locker counter | z_lounge counter sm020 |
| 14 | prop_ping_pong_table | models-review\prop_ping_pong_table\input\views\front_rgba.png | single-image | 2.74 x 1.525 x 0.76 m | 40000 | P1 | hub common area | z_lounge ping_pong_table sm017 |
| 15 | prop_cargo_crate_scorched | models-review\prop_cargo_crate_scorched\input\views\front_rgba.png | single-image | 1.2 x 1.2 x 1.0 m | 15000 | P1 | hub yard and arena cover (vaultable) | sm053; Exact 1.0 m height (vault). Box collision is authoritative. |
| 16 | prop_pa_speaker | models-review\prop_pa_speaker\input\views\front_rgba.png | single-image | 0.35 x 0.25 x 0.30 m | 15000 | P1 | hub walls and ceilings (ARGUS voice) | sm114 |
| 17 | prop_argus_terminal | models-review\prop_argus_terminal\input\views\front_rgba.png | single-image | 0.7 x 0.5 x 1.1 m | 40000 | P1 | hub rooms | sm115; Cleanup adds the facility_screen quad (UV 0 to 1) and StatusLight object. |
| 18 | prop_sato_stall | models-review\prop_sato_stall\input\views\front_rgba.png | single-image | 3.0 x 1.5 x 2.8 m | 40000 | P1 | hub (Sato, neutral arms dealer) | sm119; No red or blue. PhotoFrame stays a blank card. Sign text comes from a decal. |
| 19 | prop_assembly_cradle | models-review\prop_assembly_cradle\input\views\front_rgba.png | single-image | 1.0 x 0.9 x 2.2 m | 40000 | P1 | hub spawn (nanobot assembly) | sm110; NamePlate and the status LED slot are added in cleanup or by name_plate_scratched.gd. |
| 20 | prop_medkit | models-review\prop_medkit\input\views\front_rgba.png | single-image | 0.40 x 0.25 x 0.30 m | 15000 | P1 | hub pickups | (new, health_pickup.gd) |
| 21 | prop_box_truck | models-review\prop_box_truck\input\views\front_rgba.png | single-image | 7.0 x 2.5 x 3.2 m | 40000 | P1 | hub yard motor pool | (new, i08 motor pool) |
| 22 | prop_armored_vehicle | models-review\prop_armored_vehicle\input\views\front_rgba.png | single-image | 5.0 x 2.2 x 2.2 m | 40000 | P1 | hub yard motor pool | (new, i08 motor pool) |
| 23 | prop_shipping_container | models-review\prop_shipping_container\input\views\front_rgba.png | single-image | 12.2 x 2.44 x 2.59 m | 40000 | P1 | hub yard, Rooftop Yard cover | (new, i08 motor pool) |
| 24 | prop_barrel_steel | models-review\prop_barrel_steel\input\views\front_rgba.png | single-image | 0.58 dia x 0.88 m | 15000 | P1 | hub yard fuel drums, Rooftop Yard | (new, i03 catalog); Replaces the repo third-party barrel_02.glb. |
| 25 | prop_barrel_burning | models-review\prop_barrel_burning\input\views\front_rgba.png | single-image | 0.58 dia x 0.88 m | 15000 | P1 | hub yard burning barrels | (new, hub-look-v2 burning barrel); Fire is an engine particle and light. |
| 26 | prop_crate_wood | models-review\prop_crate_wood\input\views\front_rgba.png | single-image | 1.0 x 0.7 x 0.7 m | 15000 | P1 | hub yard and interiors scatter | (new, i03 catalog); Replaces the repo third-party old_military_crate.glb. |
| 27 | prop_pallet_wood | models-review\prop_pallet_wood\input\views\front_rgba.png | single-image | 1.2 x 1.0 x 0.15 m | 15000 | P1 | hub yard, Rooftop Yard | (new, i03 catalog) |
| 28 | prop_sandbag_wall | models-review\prop_sandbag_wall\input\views\front_rgba.png | single-image | 2.0 x 0.6 x 1.0 m | 40000 | P1 | hub yard, spawn camps | (new, hub_cover_props.gd) |
| 29 | prop_floodlight_stand | models-review\prop_floodlight_stand\input\views\front_rgba.png | single-image | 1.2 x 1.2 x 3.0 m | 40000 | P1 | hub yard motor pool, Rooftop Yard | (new, hub-look-v2 floodlamps) |
| 30 | prop_tyre_stack | models-review\prop_tyre_stack\input\views\front_rgba.png | single-image | 0.9 dia x 1.0 m | 15000 | P1 | hub yard motor pool | (new, i03 catalog) |
| 31 | prop_generator | models-review\prop_generator\input\views\front_rgba.png | single-image | 1.2 x 0.7 x 0.9 m | 40000 | P1 | hub yard, Rooftop Yard | (new, i03 catalog) |
| 32 | prop_utility_cart | models-review\prop_utility_cart\input\views\front_rgba.png | single-image | 1.0 x 0.6 x 0.9 m | 40000 | P1 | hub yard and interiors | (new, hub_cover_props.gd) |
| 33 | prop_hvac_unit_large | models-review\prop_hvac_unit_large\input\views\front_rgba.png | single-image | 3.0 x 2.0 x 1.6 m | 40000 | P2 | Rooftop Yard lane dividers (x12) | (new, i07 Rooftop Yard) |
| 34 | prop_hvac_unit_small | models-review\prop_hvac_unit_small\input\views\front_rgba.png | single-image | 1.0 x 1.0 x 0.8 m | 15000 | P2 | Rooftop Yard | (new, i07 Rooftop Yard) |
| 35 | prop_water_tank | models-review\prop_water_tank\input\views\front_rgba.png | single-image | 2.5 dia x 3.5 m | 40000 | P2 | Rooftop Yard | (new, i07 Rooftop Yard) |
| 36 | prop_satellite_dish | models-review\prop_satellite_dish\input\views\front_rgba.png | single-image | 1.2 x 0.8 x 1.4 m | 15000 | P2 | Rooftop Yard | (new, i07 Rooftop Yard) |
| 37 | prop_cable_reel | models-review\prop_cable_reel\input\views\front_rgba.png | single-image | 0.9 dia x 0.6 m | 15000 | P2 | Rooftop Yard, hub yard | (new, i03 catalog) |
| 38 | prop_megastructure_a | models-review\prop_megastructure_a\input\views\front_rgba.png | single-image | about 60 x 60 x 250 m | 40000 | P2 | Rooftop Yard skyline (fades into fog) | (new, i07 skyline); Far backdrop: cleanup budget can drop to 15k; collision none. |
| 39 | prop_kestrel_barricade | models-review\prop_kestrel_barricade\input\views\front_rgba.png | single-image | 3.0 x 0.8 x 1.0 m (+ crate stack) | 40000 | P3 | Kestrel (red) camp and spawn cover | sm117; Team-specific (red). Vault height exactly 1.0 m. Tape gets the team mask in cleanup. |
| 40 | prop_bastion_shield_barrier | models-review\prop_bastion_shield_barrier\input\views\front_rgba.png | single-image | 2.0 x 0.8 x 1.2 m | 40000 | P3 | Bastion (blue) camp and checkpoints | sm118; Team-specific (blue). Plate gets the team mask; icon is a decal. |
| 41 | wpn_grapple_gadget | models-review\wpn_grapple_gadget\input\views\front_rgba.png | single-image | 0.22 x 0.09 x 0.08 m | 15000 | P3 | player left forearm (first person) | (sm007) + fix3; fix3 folded in: the top picatinny strip carries the team marking (mask in cleanup). |
| 42 | wpn_impulse_grenade | models-review\wpn_impulse_grenade\input\views\front_rgba.png | single-image | 0.06 dia x 0.12 m | 15000 | P3 | player grenade (impulse_grenade.ron) | sm164; Replaces the third-party mk2_grenade.glb. Status ring gets the team mask. |
| 43 | wpn_carbine_ammo_counter | models-review\wpn_carbine_ammo_counter\input\views\front_rgba.png | single-image | 0.06 x 0.03 x 0.04 m | 15000 | P3 | carbine left side (diegetic ammo HUD) | hd09 sm003 + fix4; fix4 folded in: every surface gets a real material; cleanup adds the display quad (own slot) and the team strip mask. |
| 44 | char_sato_cyber_arm | models-review\char_sato_cyber_arm\input\views\front_rgba.png | single-image | 0.80 m arm length | 15000 | P3 | NPC Sato (left arm module on the shared rig) | sm140; Side left by default. Weights onto the shared 19 bone rig in cleanup. |
| 45 | char_sato_face_plate | models-review\char_sato_face_plate\input\views\front_rgba.png | single-image | 0.12 x 0.10 x 0.22 m | 15000 | P3 | NPC Sato (left half face module) | sm141; Fits the head of the base body; never a full face. |
| 46 | char_remnant_plates | models-review\char_remnant_plates\input\views\front_rgba.png | single-image | chest 0.40 m, shoulder 0.20 m, knee 0.15 m | 15000 | P3 | Remnant faction gear (Season 3) | sm144; Check against the modular soldier parts batch (vest slot) to avoid duplicates; each plate split into its own object in cleanup. |
| 47 | char_renner | models-review\char_renner\input\views\front_rgba.png | single-image | 1.82 m tall | 80000 | P3 | Kestrel hub NPC, trailers | (new, lore NPC); Small dull red armband only (team accent). |
| 48 | char_crane | models-review\char_crane\input\views\front_rgba.png | single-image | 1.85 m tall | 80000 | P3 | Bastion hub NPC, trailers | (new, lore NPC); Small dull blue armband only (team accent). |
| 49 | prop_server_rack | models-review\prop_server_rack\input\views\front_rgba.png | single-image | 0.6 x 1.0 x 2.0 m | 40000 | P3 | map01 interiors, hub briefing | (new, i03 catalog) |
| 50 | prop_folding_table | models-review\prop_folding_table\input\views\front_rgba.png | single-image | 1.8 x 0.75 x 0.74 m | 40000 | P3 | camps, map01 | (new, i03 catalog) |
| 51 | prop_cot | models-review\prop_cot\input\views\front_rgba.png | single-image | 1.9 x 0.65 x 0.45 m | 40000 | P3 | camps, map01 barracks | (new, i03 catalog) |
| 52 | prop_fire_extinguisher | models-review\prop_fire_extinguisher\input\views\front_rgba.png | single-image | 0.18 dia x 0.55 m | 15000 | P3 | wall base dressing everywhere | (new, i03 catalog); Kept olive grey instead of red so the only saturated colour stays team light. |
| 53 | prop_rubble_pile | models-review\prop_rubble_pile\input\views\front_rgba.png | single-image | 2.0 x 1.6 x 0.6 m | 40000 | P3 | near breaches, Rooftop Yard | (new, i03 catalog) |

Priority: P1 hub (interiors, armory, yard, motor pool), P2 Rooftop Yard, P3 the rest. Budgets: characters 80k, props 40k, small props 15k (one side under about 1 m, or simple shapes), weapons and gadgets here are small parts at 15k.

## Cleanup pass per model (local workers, CPU)
hy_cleanup.py from hunyuan_cleanup.md section 2 (C:\Users\ethan\kinetic-refs\pipeline\hy_cleanup.py, through run-blender.ps1 -Cpu, or the Xeon CPU), --class character|weapon|prop as in the table, --budget from the table. On top of that script:
1. Real-world scale: scale uniformly so the size in the table is met on its longest axis, then check the other two axes within 10 percent (log the measured W x D x H). Floor at Y = 0, origin at the footprint centre on the floor (wall and ceiling items: origin at the mount point). Exact-height items (prop_cargo_crate_scorched 1.0 m, prop_kestrel_barricade 1.0 m) are scaled to the exact height.
2. Smoothing: voxel remesh plus feature-preserving smooth as in sections 2.3 and 2.4.
3. LODs: LOD0 at the budget, LOD1 50 percent, LOD2 25 percent (Decimate collapse), exported in the same GLB as <id>_LOD0, <id>_LOD1, <id>_LOD2.
4. Collision: one separate mesh named <id>_col: a simple convex hull (at most 64 faces) or a box for box-like props (crates, containers, counters, cabinets, vehicles get 1 to 3 boxes). No collision on prop_megastructure_a (far backdrop).
5. Function objects the engine needs, added in cleanup as separate objects: screen quads (prop_wall_tv "screen", prop_projector_screen "screen", prop_argus_terminal "facility_screen", UV 0 to 1), lamp parts (prop_hanging_lamp "bulb", prop_caged_work_light lens material plus socket_light at the lens centre facing -Z, prop_argus_terminal "StatusLight", prop_pa_speaker "ArgusLamp"), prop_range_paper_target board as one flat quad, team mask (COLOR_0 red channel) on the Kestrel tape, the Bastion plate, the grapple top rail, the grenade status ring and the ammo counter strip.
6. Acceptance as hunyuan_cleanup.md section 3 (IoU, budget, no holes, smoother surface), plus: no neon, no glow, only team red or blue on the two team-specific camp props.

## Publish
- publish.ps1 -Id <id>: turntables (true front as front) and <id>_sheet.png beside model.glb, meta.json written LAST (meta.json.tmp then rename), with "source": "hunyuan", "cleanup": "hy_cleanup v1", "hunyuan_run", dims_m, tris, budget, "held_job" (from the table), status "pending".
- Gallery card keeps source=hunyuan. Add a row per model to docs/kb/specs/hunyuan-asset-manifest.md on branch kb (normal push, no force-push). Credits wording per the manifest spec. Never use outputs to train any model.
- Raw shape.glb stays in hunyuan\out\<id>\. No models or images in the repo.
- Ping KINETIC Art per published model (id, version, tris, IoU, path); Art reviews each sheet once.

## KEEP SCRIPTED (Strata), with reasons
- sm111 assembly_bay_sign: Needs an exact flat SignFace quad with its own UV for the stencil text decal; 900 tris of plain boxes.
- hd21 sm025 range_lane_baffle: Hangs on the range lane grid at fixed lane spacing; plain angled plate, exact size matters more than detail.
- sm112 sealed_foundry_hatch: Sits in a wall module opening and must match the wall grid frame exactly.
- sm113 facility_screen_wall: Needs an exact 0 to 1 UV screen quad for the SubViewport scoreboard and propaganda.
- sm167 blast_door_hero, sm027 blast_door, sm102 corridor blast door: Door modules: the sliding leaf must fit the frame and the door grid exactly.
- sm120 kestrel_camp_bay, sm121 bastion_camp_wall: 6 m modular structure and wall pieces on the camp grid.
- sm143 remnant_patches, sm145 corp_patches: Decals and patch textures, not meshes.
- sm101 corridor_wall_panel, sm104 wall_breach_section: 4.0 m wall modules that tile edge to edge; breach needs listed box colliders.
- sm105 skylight_bay: Ceiling grid module with glass panes.
- sm103 corridor_ceiling_light: Ceiling grid fixture with a separate LampTube emissive object; the Hunyuan look for lights comes from prop_caged_work_light and prop_hanging_lamp.
- sm106 vault_cover_low, sm107 mantle_ledge_block, sm108 wallrun_lane_panel, sm109 wallclimb_surface: Parkour gameplay pieces with exact heights and run faces (1.0 m vault, 1.8 m mantle, flat run face, 25 cm climb grooves).
- sm040 concrete_wall_panel, sm041 concrete_pillar_square, sm042 concrete_barrier_low, sm043 catwalk_straight: Arena block kit: panels, pillars, cover and catwalks that bolt together at exact lengths.
- Stairs, handrail and railing runs, parapet caps, scaffold sections: Grid snapping kit pieces.
- Rooftop Yard crane tower and boom: Climbable signature piece with an exact climb path (i07); lattice also does not suit Hunyuan.
- Pipe, duct and cable tray runs (hub_pipes_trays.gd): Modular runs with exact lengths and elbows that snap along walls.
- door.gd, sliding_door.gd, elevator.gd geometry: Door and lift modules on the grid with moving parts.

## Skipped or folded (dedupe)
- hd08 weapon_rack_spawn: Covered by batch 1 prop_weapon_rack; cleanup scales it to 1.4 x 0.5 x 1.6 m if that is the placed size.
- hd10 carbine_holo_sight: Belongs to the modular gun parts batch (optic slot); not duplicated here.
- hd11 combat_knife, hd12 sidearm, c90_sm001 carbine_body: Done in batch 1 (knife, pistol, carbine). The held briefs were script fixes with no new look spec.
- hd13 sm162 smg_hero: Superseded by SMG v2 (slim MPX, briefs/smg_ref_v2.md), already queued.
- hd16 sm015 locker: Done in batch 1 (prop_locker). Team band and louvres are cleanup and mask items.
- hd18 sm116 training_drone: Done in batch 1 (prop_drone). Cleanup splits Rotor0 to Rotor3 at the duct centres and adds the amber LED object.
- hd25 sm018 lounge_couch, sm000z fix6: Running now in tonight's batch.
- sm000fix2, sm000fix3, sm000fix4: Script bug fixes; their requirements are folded into prop_coffee_machine, prop_briefing_chair, wpn_grapple_gadget and wpn_carbine_ammo_counter.
- hd06 sm000fix workbench, batch 1 prop_workbench: Folded into prop_workbench_hero (hd15 sm166 spec).
- hd29 carbine_rack: Duplicate of hd07; one job prop_carbine_rack.
- Modular soldier parts and modular gun parts (Ethan 4:06 PM): Handled in their own batch; char_remnant_plates must be checked against it before running.

## Input views
Input images live only on Ethan's PC and the art box, never in the repo. Made by KINETIC Art with our own image generator from written specs only (no third-party art, no web images, no SM-237 or DissonantVoid material). Box copies: /workspace/kinetic-review/models/turnarounds/<id>/views/. Contact sheet: /workspace/kinetic-review/models/turnarounds/batch3_inputs_sheet.png. Known soft spots: char_sato_face_plate still shows the nose and lips of the half face (cleanup trims to the plate area); prop_armory_cage mesh panels may melt (alpha cards allowed); prop_counter has no return wing; char_crane arms are nearer a T than a 45 degree A-pose.

Counts: MOVE 54 jobs (53 new views plus the prop_ammo_crate carry-over), KEEP 16 groups.

## Remaining third-party CC0 assets

Ethan's decision (Dec 14 2026): each third-party model in branch godot-port under assets/models/ (Poly Haven, OpenGameArt and any other source that is not ours) is removed ONLY once our own replacement model lands, not before. This table keeps every remaining file in view so each gets replaced eventually.

Rule: remove a file in the same change (commit or PR) that lands its replacement, update its CREDITS.md entry (assets/models/CREDITS.md) in that change, and set its status here to removed (with the commit) then. Do not remove a file with no replacement yet.

Inventory taken Dec 14 2026 from origin/godot-port at 8eccccc0. Sources come from assets/models/CREDITS.md. Every file is a single packed GLB with embedded textures (no loose .gltf, .bin or texture files under assets/models/). No source is unknown. One file (the FPS arms) is CC BY 4.0, not CC0; it is listed here because the same rule applies to it.

| path | source | licence | planned replacement (batch 3 job id) | status | notes |
| --- | --- | --- | --- | --- | --- |
| assets/models/props/barrel_02.glb | Poly Haven, Barrel 02 by Jorge Camacho | CC0 1.0 | prop_barrel_steel | in repo | |
| assets/models/props/old_military_crate.glb | Poly Haven, Old Military Crate by Jack Mava | CC0 1.0 | prop_crate_wood | in repo | |
| assets/models/weapons/mk2_grenade.glb | OpenGameArt, Mk2 Grenade by LonesomeDucky | CC0 | wpn_impulse_grenade | in repo | |
| assets/models/props/ammo_box.glb | Poly Haven, Ammo Box by DanKit | CC0 1.0 | prop_ammo_can | in repo | Same object class (metal ammo can); prop_ammo_crate is the larger crate. |
| assets/models/props/worn_metal_rack.glb | Poly Haven, Worn Metal Rack by Luca B | CC0 1.0 | none yet | in repo | |
| assets/models/props/steel_frame_shelves_01.glb | Poly Haven, Steel Frame Shelves 01 by James Ray Cock | CC0 1.0 | none yet | in repo | |
| assets/models/props/security_camera_01.glb | Poly Haven, Security Camera 01 by Alexander Otterbeck and Yann Kervran | CC0 1.0 | none yet | in repo | |
| assets/models/props/mounted_fluorescent_lights.glb | Poly Haven, Mounted Fluorescent Lights by Ulan Cabanilla | CC0 1.0 | none yet | in repo | Strata sm103 corridor_ceiling_light (KEEP SCRIPTED) may cover it. |
| assets/models/props/wet_floor_sign_01.glb | Poly Haven, Wet Floor Sign 01 by Fran Calvente | CC0 1.0 | none yet | in repo | |
| assets/models/props/fire_alarm.glb | Poly Haven, Fire Alarm by Slinc | CC0 1.0 | none yet | in repo | |
| assets/models/props/utility_box_01.glb | Poly Haven, Utility Box 01 by James Ray Cock | CC0 1.0 | none yet | in repo | |
| assets/models/facility/concrete_road_barrier_02.glb | Poly Haven, Concrete Road Barrier 02 by Amal Kumar | CC0 1.0 | none yet | in repo | Strata sm042 concrete_barrier_low (KEEP SCRIPTED) may cover it. |
| assets/models/facility/rollershutter_door.glb | Poly Haven, Rollershutter Door by MP | CC0 1.0 | none yet | in repo | Door modules stay Strata (KEEP SCRIPTED). |
| assets/models/facility/modular_industrial_pipes_01.glb | Poly Haven, Modular Industrial Pipes 01 by Jorge Camacho | CC0 1.0 | none yet | in repo | Pipe runs stay Strata (hub_pipes_trays.gd, KEEP SCRIPTED). |
| assets/models/facility/modular_airduct_rectangular_01.glb | Poly Haven, Modular Airduct Rectangular 01 by James Ray Cock | CC0 1.0 | none yet | in repo | Duct runs stay Strata (hub_pipes_trays.gd, KEEP SCRIPTED). |
| assets/models/arms/fps_arms_bamen.glb | Sketchfab, FREE [FPS Arms] GameReady - RIGGED by BAMEN | CC BY 4.0 (NOT CC0, credit required) | none yet | in repo | Our own first person arms from the player model or the modular soldier arms and gloves slot would replace it; keep the CC BY credit until then. |

Counts: 16 files (15 CC0, 1 CC BY 4.0); 4 have a planned replacement in batch 3; 12 have none yet; 0 unknown. New replacement jobs for the "none yet" rows go in a later batch; add the job id here when queued.
