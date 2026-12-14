# Strata briefs: level pieces, camp pieces, textures and decals

Added Dec 14, 2026 (overnight pass, applies Ethan's card answers). Read first: [../lore/README.md](../lore/README.md), then [../lore/story-bible.md](../lore/story-bible.md) and [../lore/conflicts-and-open-questions.md](../lore/conflicts-and-open-questions.md).

These are Blender jobs for the Gaming PC (Strata, models only, briefs sm101 and up; sm001 to sm048 are the earlier queue). They cover the map 01 kit, the camp pieces and the texture and decal sets that carry the battle-worn look. Story props are in [lore-environment-props.md](lore-environment-props.md) (sm110 to sm119) and character modules are in [lore-characters-factions.md](lore-characters-factions.md) (sm140 to sm145). Ordering inside Strata's queue: after the existing sm001 to sm048 weapons, hub props and arena block kit; within this file go in id order, pieces for map 01 first (sm101 to sm109), then textures and decals (sm130 to sm136), then camp pieces (sm120, sm121).

Every brief is one asset, one script, small. Pivots, scale and sockets are written in each brief because the map builder (c132) places pieces by those rules.

## Jobs in this file

| Job | Worker | Title |
| --- | --- | --- |
| sm101_corridor_wall_panel | Gaming PC (Strata, models only) | Corridor wall panel, 3 variants |
| sm102_corridor_blast_door | Gaming PC (Strata, models only) | Blast door and frame, open and closed |
| sm103_corridor_ceiling_light | Gaming PC (Strata, models only) | Caged ceiling light fixture, working and broken |
| sm104_wall_breach_section | Gaming PC (Strata, models only) | Wall section with a blast breach |
| sm105_skylight_bay | Gaming PC (Strata, models only) | Skylight bay for overcast daylight |
| sm106_vault_cover_low | Gaming PC (Strata, models only) | Low vault cover, 1.0 m |
| sm107_mantle_ledge_block | Gaming PC (Strata, models only) | Mantle ledge block, 1.8 m |
| sm108_wallrun_lane_panel | Gaming PC (Strata, models only) | Wall run lane panel |
| sm109_wallclimb_surface | Gaming PC (Strata, models only) | Climbable wall surface (wall climb) |
| sm120_kestrel_camp_bay_piece | Gaming PC (Strata, models only) | Kestrel camp: motor pool bay piece |
| sm121_bastion_camp_wall_segment | Gaming PC (Strata, models only) | Bastion camp: wall and watch post piece |
| sm130_set_scorched_concrete | Gaming PC (Strata, models only) | Texture set: scorched concrete |
| sm131_set_peeling_painted_steel | Gaming PC (Strata, models only) | Texture set: peeling painted steel |
| sm132_decal_scorch_atlas | Gaming PC (Strata, models only) | Decal atlas: scorch and blast marks |
| sm133_decal_stencil_atlas | Gaming PC (Strata, models only) | Decal atlas: facility stencil text |
| sm134_decal_nfr_insignia | Gaming PC (Strata, models only) | Decals: NFR insignia and overpaints |
| sm135_decal_propaganda_posters | Gaming PC (Strata, models only) | Decals: corp propaganda posters |
| sm136_decal_grime_and_marks | Gaming PC (Strata, models only) | Decal atlas: bullet pits, grime, tally marks |

### sm101_corridor_wall_panel: Corridor wall panel, 3 variants

Ethan priority: P0 visuals (lore, map 01)
Main file: `godot/tools/blender/models/corridor_wall_panel.py`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)

Blender job. Blender script, one asset. Follow docs/kb/modeling-reference.md (realism rules, budgets, team mask convention, checklist) and the kinetic_lib.py patterns. Output through run-blender.ps1 only, into the git-ignored kinetic-refs assets folder (GLB with LODs at about 50 and 15 percent, <name>.json with tris per LOD and materials, <name>_preview.png). Real world scale (1 unit = 1 m), applied transforms, matte believable wear, battle worn but readable, no glossy CGI plastic, at most one thin emissive accent, neutral colours (team colour is applied in the engine through COLOR_0 red channel and a material named team_emissive). Modular corridor wall panel, 4.0 m wide, 3.2 m tall, 0.3 m deep, pivot at bottom centre, front face toward +Z. Lower 1.2 m board formed concrete, upper part off white painted steel panels with seams and a few rivet rows (see concept/locked_arena.jpg and material_swatches.jpg). Argument --variant clean|scorched|damaged builds three versions into one GLB as separate objects named Clean, Scorched, Damaged. Scorched: soot geometry is NOT needed, only slightly spalled edges and shallow pits, the soot comes from decals and textures. Damaged: two chipped corners and one shallow bullet-pit cluster modelled as small dents. Budget 2.5k tris per variant at LOD0. Material slots: concrete, painted_steel, trim.

Acceptance: Three variants in one GLB, tris per LOD in the json, preview on mid grey plus one under red light and one under blue light.

RULES FOR THIS JOB: one Blender script for one asset, run only through run-blender.ps1 in the background by the model runner. Never open a Blender window or the Godot editor. Commit only the script and json manifests, never GLB, PNG, JPG or .blend files. Never feed SM-237 or DissonantVoid assets to any tool. Third party asset files never go in the repo. Never use the em dash character. Plain ASCII.

### sm102_corridor_blast_door: Blast door and frame, open and closed

Ethan priority: P0 visuals (lore, map 01)
Main file: `godot/tools/blender/models/corridor_blast_door.py`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)

Blender job. Blender script, one asset. Follow docs/kb/modeling-reference.md (realism rules, budgets, team mask convention, checklist) and the kinetic_lib.py patterns. Output through run-blender.ps1 only, into the git-ignored kinetic-refs assets folder (GLB with LODs at about 50 and 15 percent, <name>.json with tris per LOD and materials, <name>_preview.png). Real world scale (1 unit = 1 m), applied transforms, matte believable wear, battle worn but readable, no glossy CGI plastic, at most one thin emissive accent, neutral colours (team colour is applied in the engine through COLOR_0 red channel and a material named team_emissive). Heavy blast door set for facility corridors. Frame 3.0 m wide by 3.4 m tall, 0.6 m deep, steel with a thick concrete surround lip. A separate object named DoorLeaf (so Godot can slide it) that fits the frame, with heavy hinge blocks, a recessed 0.4 m by 0.15 m plate for a stencilled door number (UV unwrapped square, material slot door_plate), and a hazard-free plain face. Export two files: blast_door_frame and blast_door_leaf. Budget frame 3k, leaf 2.5k tris. Wear: scuffed lower third, chipped paint on edges.

RULES FOR THIS JOB: one Blender script for one asset, run only through run-blender.ps1 in the background by the model runner. Never open a Blender window or the Godot editor. Commit only the script and json manifests, never GLB, PNG, JPG or .blend files. Never feed SM-237 or DissonantVoid assets to any tool. Third party asset files never go in the repo. Never use the em dash character. Plain ASCII.

### sm103_corridor_ceiling_light: Caged ceiling light fixture, working and broken

Ethan priority: P0 visuals (lore, map 01)
Main file: `godot/tools/blender/models/corridor_ceiling_light.py`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)

Blender job. Blender script, one asset. Follow docs/kb/modeling-reference.md (realism rules, budgets, team mask convention, checklist) and the kinetic_lib.py patterns. Output through run-blender.ps1 only, into the git-ignored kinetic-refs assets folder (GLB with LODs at about 50 and 15 percent, <name>.json with tris per LOD and materials, <name>_preview.png). Real world scale (1 unit = 1 m), applied transforms, matte believable wear, battle worn but readable, no glossy CGI plastic, at most one thin emissive accent, neutral colours (team colour is applied in the engine through COLOR_0 red channel and a material named team_emissive). Caged linear fluorescent fixture, 1.2 m long, steel cage with a ceiling mount, surface mounted. A separate tube object named LampTube with material lamp_emissive (neutral white, intensity set by the engine). --variant working|broken: broken has the tube cracked in two and one cage bar bent. Budget 1.5k tris. This is the main interior light on map 01, overcast daylight comes from skylights, so the fixtures are mostly dim.

RULES FOR THIS JOB: one Blender script for one asset, run only through run-blender.ps1 in the background by the model runner. Never open a Blender window or the Godot editor. Commit only the script and json manifests, never GLB, PNG, JPG or .blend files. Never feed SM-237 or DissonantVoid assets to any tool. Third party asset files never go in the repo. Never use the em dash character. Plain ASCII.

### sm104_wall_breach_section: Wall section with a blast breach

Ethan priority: P2 movement (lore, map 01)
Main file: `godot/tools/blender/models/wall_breach_section.py`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)

Blender job. Blender script, one asset. Follow docs/kb/modeling-reference.md (realism rules, budgets, team mask convention, checklist) and the kinetic_lib.py patterns. Output through run-blender.ps1 only, into the git-ignored kinetic-refs assets folder (GLB with LODs at about 50 and 15 percent, <name>.json with tris per LOD and materials, <name>_preview.png). Real world scale (1 unit = 1 m), applied transforms, matte believable wear, battle worn but readable, no glossy CGI plastic, at most one thin emissive accent, neutral colours (team colour is applied in the engine through COLOR_0 red channel and a material named team_emissive). A 4.0 m wide, 3.2 m tall wall section that matches sm101 (same thickness, same lower concrete band) with a blast breach hole about 1.6 m wide and 2.2 m tall, a player can run through it. Spalled concrete, exposed rebar bent outward, scorch is left to decals. Edge is a smooth rounded lip at the bottom so players do not catch. Export a json field collision_boxes listing 4 to 6 box colliders (centre, size) that hug the solid parts. Budget 5k tris.

RULES FOR THIS JOB: one Blender script for one asset, run only through run-blender.ps1 in the background by the model runner. Never open a Blender window or the Godot editor. Commit only the script and json manifests, never GLB, PNG, JPG or .blend files. Never feed SM-237 or DissonantVoid assets to any tool. Third party asset files never go in the repo. Never use the em dash character. Plain ASCII.

### sm105_skylight_bay: Skylight bay for overcast daylight

Ethan priority: P0 visuals (lore, map 01)
Main file: `godot/tools/blender/models/skylight_bay.py`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)

Blender job. Blender script, one asset. Follow docs/kb/modeling-reference.md (realism rules, budgets, team mask convention, checklist) and the kinetic_lib.py patterns. Output through run-blender.ps1 only, into the git-ignored kinetic-refs assets folder (GLB with LODs at about 50 and 15 percent, <name>.json with tris per LOD and materials, <name>_preview.png). Real world scale (1 unit = 1 m), applied transforms, matte believable wear, battle worn but readable, no glossy CGI plastic, at most one thin emissive accent, neutral colours (team colour is applied in the engine through COLOR_0 red channel and a material named team_emissive). Ceiling bay 4.0 m by 2.0 m with a steel frame, four panes, one pane missing and one cracked (cracked glass is just a decal later). Glass material named glass_dirty (rough, slightly green, alpha). Frame has bolt rows and chipped paint. The bay is where overcast daylight enters map 01. Budget 2.5k tris. Leave the light shaft to the engine (a SpotLight3D plus fake shaft, job G209).

RULES FOR THIS JOB: one Blender script for one asset, run only through run-blender.ps1 in the background by the model runner. Never open a Blender window or the Godot editor. Commit only the script and json manifests, never GLB, PNG, JPG or .blend files. Never feed SM-237 or DissonantVoid assets to any tool. Third party asset files never go in the repo. Never use the em dash character. Plain ASCII.

### sm106_vault_cover_low: Low vault cover, 1.0 m

Ethan priority: P2 movement (lore, map 01)
Main file: `godot/tools/blender/models/vault_cover_low.py`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)

Blender job. Blender script, one asset. Follow docs/kb/modeling-reference.md (realism rules, budgets, team mask convention, checklist) and the kinetic_lib.py patterns. Output through run-blender.ps1 only, into the git-ignored kinetic-refs assets folder (GLB with LODs at about 50 and 15 percent, <name>.json with tris per LOD and materials, <name>_preview.png). Real world scale (1 unit = 1 m), applied transforms, matte believable wear, battle worn but readable, no glossy CGI plastic, at most one thin emissive accent, neutral colours (team colour is applied in the engine through COLOR_0 red channel and a material named team_emissive). Low cover block made for vaulting at speed: 2.4 m long, 0.8 m deep, exactly 1.0 m tall, flat top, rounded top edges (about 4 cm bevel), steel plates over concrete, scuffed. Variant arg --variant concrete|crates builds a concrete barrier or a stacked crate block of the same footprint and height. Exact height matters: the vault ability treats 1.0 m as a vault. Budget 1.2k tris.

RULES FOR THIS JOB: one Blender script for one asset, run only through run-blender.ps1 in the background by the model runner. Never open a Blender window or the Godot editor. Commit only the script and json manifests, never GLB, PNG, JPG or .blend files. Never feed SM-237 or DissonantVoid assets to any tool. Third party asset files never go in the repo. Never use the em dash character. Plain ASCII.

### sm107_mantle_ledge_block: Mantle ledge block, 1.8 m

Ethan priority: P2 movement (lore, map 01)
Main file: `godot/tools/blender/models/mantle_ledge_block.py`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)

Blender job. Blender script, one asset. Follow docs/kb/modeling-reference.md (realism rules, budgets, team mask convention, checklist) and the kinetic_lib.py patterns. Output through run-blender.ps1 only, into the git-ignored kinetic-refs assets folder (GLB with LODs at about 50 and 15 percent, <name>.json with tris per LOD and materials, <name>_preview.png). Real world scale (1 unit = 1 m), applied transforms, matte believable wear, battle worn but readable, no glossy CGI plastic, at most one thin emissive accent, neutral colours (team colour is applied in the engine through COLOR_0 red channel and a material named team_emissive). A 3.0 m wide, 2.0 m deep, 1.8 m tall solid block with a clear top lip for mantling (flat, 15 cm wide lip with a rounded edge, no hanging details on the lip). Painted steel on the sides, honest wear, a stencilled height mark 1.8 on the front (material slot stencil). Budget 1.5k tris. The 1.8 m height must be exact (mantle range is 1.15 to 2.2 m in tuning).

RULES FOR THIS JOB: one Blender script for one asset, run only through run-blender.ps1 in the background by the model runner. Never open a Blender window or the Godot editor. Commit only the script and json manifests, never GLB, PNG, JPG or .blend files. Never feed SM-237 or DissonantVoid assets to any tool. Third party asset files never go in the repo. Never use the em dash character. Plain ASCII.

### sm108_wallrun_lane_panel: Wall run lane panel

Ethan priority: P2 movement (lore, map 01)
Main file: `godot/tools/blender/models/wallrun_lane_panel.py`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)

Blender job. Blender script, one asset. Follow docs/kb/modeling-reference.md (realism rules, budgets, team mask convention, checklist) and the kinetic_lib.py patterns. Output through run-blender.ps1 only, into the git-ignored kinetic-refs assets folder (GLB with LODs at about 50 and 15 percent, <name>.json with tris per LOD and materials, <name>_preview.png). Real world scale (1 unit = 1 m), applied transforms, matte believable wear, battle worn but readable, no glossy CGI plastic, at most one thin emissive accent, neutral colours (team colour is applied in the engine through COLOR_0 red channel and a material named team_emissive). A wall panel 6.0 m long, 3.0 m tall, 0.25 m deep made to be run along. Flat face with a recessed guide line (a 6 cm wide groove at 1.5 m height) that carries a thin emissive strip object named LaneStrip (material wallrun_strip, neutral white, engine tints it). No protrusions on the run face. Rounded end caps. Concrete and painted steel, worn. Budget 1.8k tris. This pairs with M5031 wallrun_strip_marker.gd.

RULES FOR THIS JOB: one Blender script for one asset, run only through run-blender.ps1 in the background by the model runner. Never open a Blender window or the Godot editor. Commit only the script and json manifests, never GLB, PNG, JPG or .blend files. Never feed SM-237 or DissonantVoid assets to any tool. Third party asset files never go in the repo. Never use the em dash character. Plain ASCII.

### sm109_wallclimb_surface: Climbable wall surface (wall climb)

Ethan priority: P2 movement (lore, map 01)
Main file: `godot/tools/blender/models/wallclimb_surface.py`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)

Blender job. Blender script, one asset. Follow docs/kb/modeling-reference.md (realism rules, budgets, team mask convention, checklist) and the kinetic_lib.py patterns. Output through run-blender.ps1 only, into the git-ignored kinetic-refs assets folder (GLB with LODs at about 50 and 15 percent, <name>.json with tris per LOD and materials, <name>_preview.png). Real world scale (1 unit = 1 m), applied transforms, matte believable wear, battle worn but readable, no glossy CGI plastic, at most one thin emissive accent, neutral colours (team colour is applied in the engine through COLOR_0 red channel and a material named team_emissive). A climbable wall section 3.0 m wide and 4.0 m tall, readable at speed: a brushed worn steel plate with a field of shallow horizontal grooves every 25 cm, chevron paint marks pointing up along the edges, and a top lip 12 cm deep for the climb to end on. Players will climb this with the wall climb move (round 5, tonight). Colour is neutral steel with a faded yellow chevron (not red or blue, those are team colours). Budget 2.5k tris. Material slots: steel, chevron_paint.

RULES FOR THIS JOB: one Blender script for one asset, run only through run-blender.ps1 in the background by the model runner. Never open a Blender window or the Godot editor. Commit only the script and json manifests, never GLB, PNG, JPG or .blend files. Never feed SM-237 or DissonantVoid assets to any tool. Third party asset files never go in the repo. Never use the em dash character. Plain ASCII.

### sm120_kestrel_camp_bay_piece: Kestrel camp: motor pool bay piece

Ethan priority: P0 visuals (lore, hub)
Main file: `godot/tools/blender/models/kestrel_camp_bay.py`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)

Blender job. Blender script, one asset. Follow docs/kb/modeling-reference.md (realism rules, budgets, team mask convention, checklist) and the kinetic_lib.py patterns. Output through run-blender.ps1 only, into the git-ignored kinetic-refs assets folder (GLB with LODs at about 50 and 15 percent, <name>.json with tris per LOD and materials, <name>_preview.png). Real world scale (1 unit = 1 m), applied transforms, matte believable wear, battle worn but readable, no glossy CGI plastic, at most one thin emissive accent, neutral colours (team colour is applied in the engine through COLOR_0 red channel and a material named team_emissive). Modular piece for the Kestrel forward camp, a seized NFR motor pool on the east slope (story-bible.md section 6): a 6 m by 6 m bay with a steel roof frame 4.5 m high, one old vehicle lift, a tire rack and an oil stained floor patch (a flat decal plane, separate object). Faded NFR paint on the posts (decal slot) with a red Kestrel tape stripe on the lift posts. Neutral base, team mask on the tape stripe. Budget 7k tris.

RULES FOR THIS JOB: one Blender script for one asset, run only through run-blender.ps1 in the background by the model runner. Never open a Blender window or the Godot editor. Commit only the script and json manifests, never GLB, PNG, JPG or .blend files. Never feed SM-237 or DissonantVoid assets to any tool. Third party asset files never go in the repo. Never use the em dash character. Plain ASCII.

### sm121_bastion_camp_wall_segment: Bastion camp: wall and watch post piece

Ethan priority: P0 visuals (lore, hub)
Main file: `godot/tools/blender/models/bastion_camp_wall.py`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)

Blender job. Blender script, one asset. Follow docs/kb/modeling-reference.md (realism rules, budgets, team mask convention, checklist) and the kinetic_lib.py patterns. Output through run-blender.ps1 only, into the git-ignored kinetic-refs assets folder (GLB with LODs at about 50 and 15 percent, <name>.json with tris per LOD and materials, <name>_preview.png). Real world scale (1 unit = 1 m), applied transforms, matte believable wear, battle worn but readable, no glossy CGI plastic, at most one thin emissive accent, neutral colours (team colour is applied in the engine through COLOR_0 red channel and a material named team_emissive). Modular wall piece for the Bastion forward camp, a walled compound around the old gatehouse on the west road: a 6 m straight wall segment 4 m high with a poured concrete base, steel sheeting above, a firing step along the inside, and a corner watch post variant (--variant straight|corner). A recessed plate for a blue Bastion shield icon (decal slot, team mask on the plate). Wear: weld scars, rust bleed under bolts. Budget 6k tris per variant.

RULES FOR THIS JOB: one Blender script for one asset, run only through run-blender.ps1 in the background by the model runner. Never open a Blender window or the Godot editor. Commit only the script and json manifests, never GLB, PNG, JPG or .blend files. Never feed SM-237 or DissonantVoid assets to any tool. Third party asset files never go in the repo. Never use the em dash character. Plain ASCII.

### sm130_set_scorched_concrete: Texture set: scorched concrete

Ethan priority: P0 visuals (lore)
Main file: `godot/tools/blender/models/sets/scorched_concrete_set.py`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)
Depends on: tx01 (make_texture_set.py) merged, otherwise standalone bake

Blender job. Blender script, one asset. Follow docs/kb/modeling-reference.md (realism rules, budgets, team mask convention, checklist) and the kinetic_lib.py patterns. Output through run-blender.ps1 only, into the git-ignored kinetic-refs assets folder (GLB with LODs at about 50 and 15 percent, <name>.json with tris per LOD and materials, <name>_preview.png). Real world scale (1 unit = 1 m), applied transforms, matte believable wear, battle worn but readable, no glossy CGI plastic, at most one thin emissive accent, neutral colours (team colour is applied in the engine through COLOR_0 red channel and a material named team_emissive). Tileable 2048 PBR set (albedo, normal OpenGL, orm, height, preview, json) per docs/kb/briefs/textures.md. Board formed concrete with heavy battle damage: soot gradients climbing from the floor, scorch pits, spalled corners exposing rebar, hairline cracks, tile 2 m. Dark cool palette from concept/locked_arena.jpg. Roughness 0.6 to 0.9, no metallic. Output only to the git-ignored kinetic-refs textures folder. Run the 2 by 2 seam test and note it in the json.

RULES FOR THIS JOB: one Blender script for one asset, run only through run-blender.ps1 in the background by the model runner. Never open a Blender window or the Godot editor. Commit only the script and json manifests, never GLB, PNG, JPG or .blend files. Never feed SM-237 or DissonantVoid assets to any tool. Third party asset files never go in the repo. Never use the em dash character. Plain ASCII.

### sm131_set_peeling_painted_steel: Texture set: peeling painted steel

Ethan priority: P0 visuals (lore)
Main file: `godot/tools/blender/models/sets/peeling_painted_steel_set.py`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)
Depends on: tx01

Blender job. Blender script, one asset. Follow docs/kb/modeling-reference.md (realism rules, budgets, team mask convention, checklist) and the kinetic_lib.py patterns. Output through run-blender.ps1 only, into the git-ignored kinetic-refs assets folder (GLB with LODs at about 50 and 15 percent, <name>.json with tris per LOD and materials, <name>_preview.png). Real world scale (1 unit = 1 m), applied transforms, matte believable wear, battle worn but readable, no glossy CGI plastic, at most one thin emissive accent, neutral colours (team colour is applied in the engine through COLOR_0 red channel and a material named team_emissive). Tileable 2048 PBR set: grey and olive painted steel panels with chipped and peeling paint down to bare metal and rust at the edges and bolt rows, tile 1 m, roughness 0.4 to 0.8, metallic 1 only where bare. Two colourways written as two sets: peeling_steel_grey and peeling_steel_olive. Same output rules as textures.md.

RULES FOR THIS JOB: one Blender script for one asset, run only through run-blender.ps1 in the background by the model runner. Never open a Blender window or the Godot editor. Commit only the script and json manifests, never GLB, PNG, JPG or .blend files. Never feed SM-237 or DissonantVoid assets to any tool. Third party asset files never go in the repo. Never use the em dash character. Plain ASCII.

### sm132_decal_scorch_atlas: Decal atlas: scorch and blast marks

Ethan priority: P0 visuals (lore)
Main file: `godot/tools/blender/models/decals/scorch_atlas.py`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)

Blender job. Blender script, one asset. Follow docs/kb/modeling-reference.md (realism rules, budgets, team mask convention, checklist) and the kinetic_lib.py patterns. Output through run-blender.ps1 only, into the git-ignored kinetic-refs assets folder (GLB with LODs at about 50 and 15 percent, <name>.json with tris per LOD and materials, <name>_preview.png). Real world scale (1 unit = 1 m), applied transforms, matte believable wear, battle worn but readable, no glossy CGI plastic, at most one thin emissive accent, neutral colours (team colour is applied in the engine through COLOR_0 red channel and a material named team_emissive). One 2048 by 2048 decal atlas with 8 scorch and blast marks (radial soot burst, wall streak, floor scorch, door edge scorch, two small bullet scorch clusters, one large breach stain, one smoke plume stain). Files: scorch_atlas_albedo.png with an alpha channel (soot is dark brown black, never pure black), scorch_atlas_normal.png (subtle), scorch_atlas.json with the 8 rectangles in pixels. Output only to kinetic-refs\assets\textures\decals\. For the Godot Decal node. Overcast and indoor lighting: the soot must read on both pale painted steel and dark concrete.

RULES FOR THIS JOB: one Blender script for one asset, run only through run-blender.ps1 in the background by the model runner. Never open a Blender window or the Godot editor. Commit only the script and json manifests, never GLB, PNG, JPG or .blend files. Never feed SM-237 or DissonantVoid assets to any tool. Third party asset files never go in the repo. Never use the em dash character. Plain ASCII.

### sm133_decal_stencil_atlas: Decal atlas: facility stencil text

Ethan priority: P0 visuals (lore)
Main file: `godot/tools/blender/models/decals/stencil_atlas.py`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)

Blender job. Blender script, one asset. Follow docs/kb/modeling-reference.md (realism rules, budgets, team mask convention, checklist) and the kinetic_lib.py patterns. Output through run-blender.ps1 only, into the git-ignored kinetic-refs assets folder (GLB with LODs at about 50 and 15 percent, <name>.json with tris per LOD and materials, <name>_preview.png). Real world scale (1 unit = 1 m), applied transforms, matte believable wear, battle worn but readable, no glossy CGI plastic, at most one thin emissive accent, neutral colours (team colour is applied in the engine through COLOR_0 red channel and a material named team_emissive). Stencil text decal atlas 2048 by 2048, white spray stencil on transparent, slightly broken and scuffed edges. Entries (exact text from docs/kb/lore/copy/loading-and-hub-text.md section 4a): BLAST DOOR 4, SECTOR THREE, LEVEL TWO SECURITY, RECRUIT ASSEMBLY BAY, ARMORY, EXERCISE AREA, LIFT FOUR OUT OF SERVICE, AUTHORIZED PERSONNEL ONLY, FOUNDRY LEVEL: NO ACCESS, EMERGENCY EXIT, MAINTENANCE, TRAINING CONTROL, plus BAY 01 to BAY 12 and the digits 0 to 9 as floor numbers. Use Blender text objects with a condensed stencil font that ships with Blender or a CC0 font, rendered flat. json lists each entry's rectangle. No third party font file goes in the repo.

RULES FOR THIS JOB: one Blender script for one asset, run only through run-blender.ps1 in the background by the model runner. Never open a Blender window or the Godot editor. Commit only the script and json manifests, never GLB, PNG, JPG or .blend files. Never feed SM-237 or DissonantVoid assets to any tool. Third party asset files never go in the repo. Never use the em dash character. Plain ASCII.

### sm134_decal_nfr_insignia: Decals: NFR insignia and overpaints

Ethan priority: P0 visuals (lore)
Main file: `godot/tools/blender/models/decals/nfr_insignia.py`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)

Blender job. Blender script, one asset. Follow docs/kb/modeling-reference.md (realism rules, budgets, team mask convention, checklist) and the kinetic_lib.py patterns. Output through run-blender.ps1 only, into the git-ignored kinetic-refs assets folder (GLB with LODs at about 50 and 15 percent, <name>.json with tris per LOD and materials, <name>_preview.png). Real world scale (1 unit = 1 m), applied transforms, matte believable wear, battle worn but readable, no glossy CGI plastic, at most one thin emissive accent, neutral colours (team colour is applied in the engine through COLOR_0 red channel and a material named team_emissive). Four decals, 1024 each: (1) the Northern Federal Republic insignia, a white five point star over a mountain ridge line (proposed insignia, open question), worn and flaking; (2) the same insignia half painted over with a red Kestrel block logo; (3) the same painted over with a blue Bastion shield; (4) a clean version for archive logs and the tablet. Flat graphics, no real world flag or logo. Output to kinetic-refs\assets\textures\decals\. json notes which one is which. Names: nfr_insignia_worn, nfr_over_kestrel, nfr_over_bastion, nfr_insignia_clean.

RULES FOR THIS JOB: one Blender script for one asset, run only through run-blender.ps1 in the background by the model runner. Never open a Blender window or the Godot editor. Commit only the script and json manifests, never GLB, PNG, JPG or .blend files. Never feed SM-237 or DissonantVoid assets to any tool. Third party asset files never go in the repo. Never use the em dash character. Plain ASCII.

### sm135_decal_propaganda_posters: Decals: corp propaganda posters

Ethan priority: P0 visuals (lore)
Main file: `godot/tools/blender/models/decals/propaganda_posters.py`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)

Blender job. Blender script, one asset. Follow docs/kb/modeling-reference.md (realism rules, budgets, team mask convention, checklist) and the kinetic_lib.py patterns. Output through run-blender.ps1 only, into the git-ignored kinetic-refs assets folder (GLB with LODs at about 50 and 15 percent, <name>.json with tris per LOD and materials, <name>_preview.png). Real world scale (1 unit = 1 m), applied transforms, matte believable wear, battle worn but readable, no glossy CGI plastic, at most one thin emissive accent, neutral colours (team colour is applied in the engine through COLOR_0 red channel and a material named team_emissive). Poster decals, 512 by 768 each, flat graphic design: 6 Kestrel posters (red, text from copy section 4d: PAID IN FULL, CONTRACTS CLOSED, WE COLLECT, FAST. FAIR. FINAL., KESTREL EVALUATIONS TODAY, a plain kestrel bird silhouette) and 6 Bastion posters (blue: HOLD THE LINE, NOTHING GETS IN, SECURE THE PERIMETER, STAND FAST, PERIMETER BREACHES THIS WEEK 0, a shield icon). Plus 2 torn old NFR posters: BLACKWATER RIDGE: DISCIPLINE, SKILL, SERVICE. Corners curled, tape marks, water stains. Pack into two atlases (kestrel_posters, bastion_posters) and one nfr_posters, with json rectangles. Original graphics only.

RULES FOR THIS JOB: one Blender script for one asset, run only through run-blender.ps1 in the background by the model runner. Never open a Blender window or the Godot editor. Commit only the script and json manifests, never GLB, PNG, JPG or .blend files. Never feed SM-237 or DissonantVoid assets to any tool. Third party asset files never go in the repo. Never use the em dash character. Plain ASCII.

### sm136_decal_grime_and_marks: Decal atlas: bullet pits, grime, tally marks

Ethan priority: P0 visuals (lore)
Main file: `godot/tools/blender/models/decals/grime_marks_atlas.py`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)

Blender job. Blender script, one asset. Follow docs/kb/modeling-reference.md (realism rules, budgets, team mask convention, checklist) and the kinetic_lib.py patterns. Output through run-blender.ps1 only, into the git-ignored kinetic-refs assets folder (GLB with LODs at about 50 and 15 percent, <name>.json with tris per LOD and materials, <name>_preview.png). Real world scale (1 unit = 1 m), applied transforms, matte believable wear, battle worn but readable, no glossy CGI plastic, at most one thin emissive accent, neutral colours (team colour is applied in the engine through COLOR_0 red channel and a material named team_emissive). One 2048 atlas with: 6 bullet pit clusters, 4 water stains, 4 soot streaks, 3 hand painted tally mark groups (groups of five), a faint scratched word LISTEN (tiny, scratched into paint), a KESTREL WAS HERE tag in red spray, and a WALL HOLDS tag in blue spray. Albedo with alpha plus normal plus json rectangles. Output to kinetic-refs\assets\textures\decals\.

RULES FOR THIS JOB: one Blender script for one asset, run only through run-blender.ps1 in the background by the model runner. Never open a Blender window or the Godot editor. Commit only the script and json manifests, never GLB, PNG, JPG or .blend files. Never feed SM-237 or DissonantVoid assets to any tool. Third party asset files never go in the repo. Never use the em dash character. Plain ASCII.


