# i01_pbr_material_pass: PBR material library applied to every hub and arena surface (target A, rank 1)

Written Dec 14 2026, 12:50 PM ET by KINETIC Art after Ethan's 12:22 PM refocus and his 12:24 PM verdict ("everything looks like grey boxes, the lighting is flat, the guns and characters look bad, too empty"). Branch: code on godot-port (after i00a), docs on kb.
Lane: Claude for i01a, i01b, i01e, i01i (new files, multi-file). PC edit lane for i01c, i01d, i01f, i01g, i01h (one edit each).
Depends on: i00a (merge), i00b batch 2 (hub_columns and hub_cover_props call material_lib). The texture sets are not a dependency: the fallback ships first.

Why: every world surface is a flat color BoxMesh. This brief is the CODE side only. The CC0 texture sets and Godot material resources are being assembled in parallel by the lead in the git-ignored local folder (res://assets/local/textures/<set>/, packing from render-photoreal-4k.md section 10: <set>_albedo.png, <set>_normal.png, <set>_orm.png, optional <set>_mask.png). This code must work with none, some or all of those sets present.

## Design

Surface types (names are the contract; hub_columns.gd and hub_cover_props.gd already call get_material with concrete_wall, metal_painted, metal_rusty, plastic_dark, dirt):

| Surface name | Real look | Tile m | Local set (res://assets/local/textures/<set>/) | Fallback (no files) |
| --- | --- | --- | --- | --- |
| concrete_floor | worn dry floor concrete, joints, oil stains | 4 | concrete_floor | noise albedo 0.30 to 0.38 grey, rough 0.72 |
| concrete_wall | board-formed concrete, stained | 4 | concrete_board | noise albedo 0.34 warm grey, rough 0.78 |
| concrete_dark | soot and scorch stained concrete (near breaches) | 4 | concrete_scorch | albedo 0.18, rough 0.85 |
| asphalt | rooftop and yard surface | 4 | asphalt | albedo 0.15, rough 0.9 |
| metal_painted | chipped olive or grey paint over steel | 2 | metal_painted | albedo olive grey 0.28, rough 0.55, metallic 0.3 |
| metal_stained | stained steel plate, rails, beams | 2 | steel_stained | albedo 0.30, rough 0.5, metallic 0.8 |
| metal_rusty | corroded steel | 2 | steel_rust | albedo rust brown 0.25, rough 0.8, metallic 0.4 |
| gunmetal | dark worn gunmetal fixtures | 1 | gunmetal | albedo 0.12, rough 0.45, metallic 0.9 |
| grate | floor and catwalk grating | 1 | grate | albedo 0.2, rough 0.6, metallic 0.8 |
| rubber | rubber matting, tyres, grips | 1 | rubber | albedo 0.06, rough 0.9 |
| plastic_dark | dark polymer crates, housings | 1 | plastic_dark | albedo 0.08, rough 0.6 |
| wood_pallet | pallets and crates | 1 | wood_pallet | albedo brown 0.28, rough 0.8 |
| fabric_tech | sofas, tarps, bags | 1 | fabric | albedo 0.2, rough 0.95 |
| leather_worn | lounge couches | 1 | leather | albedo brown 0.22, rough 0.55 |
| glass_dirty | dirty clerestory glass | 1 | none | transparent 0.2 alpha, rough 0.15 |
| dirt | ground, dust | 4 | dirt | albedo 0.25 brown |

Every material is a StandardMaterial3D (not a custom shader, so SDFGI, SSR, SSAO and decals all work): uv1_triplanar true and uv1_world_triplanar true with uv1_scale = 1.0 / tile (this removes UV stretch on BoxMesh), normal_enabled with the _normal map, ORM split by setting ao_texture, roughness_texture and metallic_texture to the same _orm.png with the right channel (TEXTURE_CHANNEL_RED, GREEN, BLUE), detail normal (detail_enabled, 1024 detail normal at 0.25 m tile when res://assets/local/textures/detail_<family>/ exists), texture_filter LINEAR_WITH_MIPMAPS_ANISOTROPIC, never unshaded, no emission. The fallback uses a shared FastNoiseLite NoiseTexture2D (seamless, 512) for albedo variation and a second one as a normal map (as_normal_map true, bump_strength 2.0), so even with no files the world shows grain instead of flat color. Luma rule: dry floor albedo luminance at least 0.26, no surface under roughness 0.30 except glass and wet patches (render-photoreal-4k.md section 9). Do not use or fix triplanar_material.gd (unused, broken); delete it in a later cleanup.

Wear and grime: the optional <set>_mask.png (R wetness bias, G grime, B edge wear) is read by the wet and grime layer (i01f), not by the base material.

The pass: a new Node (material_pass.gd, group "material_pass") runs once, deferred two frames after every part is ready (so builders finish), and again on signal "level_built" if a builder emits it. It walks the tree for MeshInstance3D and picks the surface like this, first match wins:
1. meta "surface" on the mesh or its parent (the explicit tag; set with SurfaceTag.set_surface(node, name) from a tiny static helper in surface_tag.gd, or plain set_meta).
2. group "surf_<name>" on the mesh or parent.
3. heuristic from the node: a thin wide horizontal box with top y near 0 is concrete_floor; a tall box (height over 3 m) is concrete_wall; names containing rail, beam, girder, pipe, duct, catwalk, strut go to metal_painted, metal_stained or metal_rusty by a seeded hash of the position; names containing crate or box go to plastic_dark or wood_pallet; the rest by the old albedo luminance: under 0.25 is gunmetal, otherwise concrete_wall.
It SKIPS: any mesh whose material has emission_enabled (team strips, practical lamps), anything in groups "no_material_pass", "viewmodel", "soldier", "tablet", "weapon", "neon", "glass", nodes on visual layer 18 or 20, a mesh whose material_override is a ShaderMaterial, and the sky. It keeps the old albedo as a 0.35 strength tint so hand tuned colors (team zones) still read. It logs one line "MATERIAL_PASS meshes=N tagged=N heuristic=N skipped=N textured_sets=N fallback_sets=N".

Fallback proof: a headless run with the local textures folder renamed must still print MATERIAL_PASS with fallback_sets equal to the number of used surfaces and no error.

## Steps (one edit or one file each)

- i01a (Claude) NEW godot/scripts/visual/material_defs.gd (pure data: the table above as a const Dictionary name -> {set, tile_m, albedo, rough, metallic, tint, detail_family}) and NEW godot/scripts/visual/material_lib.gd with 'static func get_material(name: String) -> Material' (cached, textured or fallback), 'static func has_set(name) -> bool', 'static func names() -> Array'. Also NEW godot/scripts/visual/surface_tag.gd with set_surface(node, name). Check that hub_columns.gd and hub_cover_props.gd actually reach get_material: they test lib.has_method("get_material") on the loaded script resource, which may be false for static functions. If it is, add 'class_name MaterialLib' and note it for i01h. Test: a headless script prints get_material("concrete_wall").get_class().
- i01b (Claude) NEW godot/scripts/visual/material_pass.gd as designed above.
- i01c (PC, main.gd, one edit) add "res://scripts/visual/material_pass.gd" to PARTS directly AFTER "res://scripts/hub/hub_cover_props.gd" (added by i00b) and before the weapon and player parts. Names main.gd on purpose.
- i01d (PC, hub_builder.gd, four single edits, in order, each its own job): (1) _build_floor(): set_meta("surface", "concrete_floor") on the returned body; (2) _build_perimeter(): set_meta("surface", "concrete_wall") on each wall body; (3) _build_parkour_lane(): wall run and block pieces "concrete_wall", ramps "concrete_floor", rails "metal_painted"; (4) _build_range_lane(): booths and baffles "metal_painted", floor "concrete_floor". Do not touch color or emission arguments. Use set_meta so no preload is needed.
- i01e (Claude) NEW godot/scripts/visual/decal_scatter.gd (group "decal_scatter"): after material_pass, places Decal nodes (render-photoreal-4k.md section 9: distance_fade_begin 25 m, upper_fade 0.3, lower_fade 0.3, normal_fade 0.4, at most 96 visible, 2048 atlas) from res://assets/local/textures/decals/ (atlas names used by stencil_decal.gd and poster_wall.gd). Rules: wall base grime every 6 to 10 m of wall length (seeded), water streaks under pipes and vents, scorch and blast marks within 3 m of door and breach positions (Ethan: medium battle wear, a03), cracks and bullet scars on cover boxes, hazard stencils at doors, oil stains on the floor every 12 m; inside the parkour and range keep-clear rects only floor stains are allowed. Fallback when no atlas: 4 procedural decals (noise grime stain, streak, scorch radial gradient, crack lines) as ImageTexture at 256 px. It reuses decal_grime.gd (wired by i00b) as one layer instead of duplicating it. a03's dull amber climb edge paint is applied here as a thin amber decal strip along tagged climbable edges.
- i01f (PC, one edit in lighting_pass.gd or wet_surface_material.gd) wet patches: call WetSurfaceMaterial and FloorWetnessPatch (both RefCounted with static functions, already written) for the floor mesh chosen by lighting_pass._wet_floor: wet look albedo x0.62, roughness lerp to 0.18, coverage by world noise 0.35, never roughness under 0.12 (spec section 9). Keep Tuning.LIGHT_FLOOR_ROUGHNESS 0.7 and METALLIC 0.0 (the old black mirror floor is a bug). If material_pass replaces the floor material, wet patches go on next_pass so SSR still reflects. SUPERSEDED (KINETIC Art, Dec 14 2026, 2:20 PM ET) by i01j, i01k and i02j: wet_surface_material.gd is render_mode unshaded (no lighting, no SSR) and floor_wetness_patch.gd actually registers input actions, so neither can make a wet floor. Do not queue i01f.
- i01g (PC, probe_mode.gd, one edit) print the MATERIAL_PASS line and a flat color census (percent of screen pixels within 3 percent of one color, from the viewport image) into probe.json so the acceptance can state "flat-color area under 15 percent".
- i01h (PC, only if i01a says so) change the two callers to call the library through load(path).call("get_material", name).
- i01i (Claude, later, with Ethan's textures) hero upgrade: 1024 px per m sets on wall run surfaces and anything within 2 m of the player path (render-photoreal-4k.md section 10), chosen by material_pass for meshes near nodes in group wallrun_strip_marker.

### Look v2 wet steps (Ethan, Dec 14 2026, 1:59 PM ET; spec specs/hub-look-v2.md section 3.6)

- i01j (Astra API, CHEAP, hubdemo1; godot/scripts/visual/material_lib.gd and one line in godot/scripts/hub/hub_builder.gd): wet variants. (1) SURFACES rows get an optional 6th element roughness_scale (default 1.0), applied in _build AFTER the ORM block (mat.roughness = roughness_scale when an ORM map is present, else the row roughness). (2) New rows, exactly as the table in hub-look-v2.md 3.6: concrete_floor_wet [4.0, (0.21, 0.21, 0.21), 0.18, 0.0, "concrete_floor", 0.30], asphalt_wet [2.0, (0.14, 0.14, 0.14), 0.22, 0.0, "asphalt_wet", 0.85] (the CC0 library set, ambientCG Asphalt025C), concrete_dark_wet [4.0, (0.12, 0.12, 0.12), 0.22, 0.0, "concrete_scorch", 0.35], dirt_wet [4.0, (0.18, 0.16, 0.13), 0.40, 0.0, "dirt", 0.55], grate_wet [1.0, (0.15, 0.15, 0.15), 0.30, 0.8, "grate", 0.60], puddle [1.0, (0.06, 0.065, 0.07), 0.03, 0.0, "", 0.10] with normal_scale 0.1 for puddle (no noise bump on water). (3) self_test: keys ending in "_wet" and "puddle" are exempt from MIN_ROUGHNESS like glass_dirty; MIN_FLOOR_LUMA stays on concrete_floor only. (4) hub_builder.gd _build_floor: floor_body.set_meta("surface", "concrete_floor_wet"). Result: material_pass paints the whole hub floor wet (the rooms share that floor, which reads as polished indoors). Check: material_lib self_test passes; MATERIAL_PASS line lists concrete_floor_wet; a lamp reflects in the floor in y01 and r01.
- i01k (PC, CHEAP, hubdemo1; godot/scripts/hub/hub_yard.gd, TWO small edits): (1) WET_ROUGHNESS 0.15 to 0.04; (2) in _water, the puddle quad joins group no_material_pass so material_pass stops repainting it as concrete_wall (today "puddle" is not a material_lib key, so it falls back to concrete_wall at roughness 0.78 and the yard puddles are matte): change "_quad(root, pos, ..., "puddle", ...)" to keep the returned MeshInstance3D and call add_to_group(&"no_material_pass") on it.

## Files

May touch: new material_defs.gd, material_lib.gd, surface_tag.gd, material_pass.gd, decal_scatter.gd; edits to main.gd (PARTS line only), hub_builder.gd (meta lines only), lighting_pass.gd or wet_surface_material.gd (wet patch call), probe_mode.gd. Must not touch: anim_controller.gd, gun.gd, viewmodel_arms.gd, soldier_*.gd, project.godot, any .tscn.

## Acceptance (in game, built EXE)

1. Headless boot 600 frames passes; MATERIAL_PASS line printed; the fallback run (textures folder absent) also passes.
2. Before and after, same cameras: the four HUB_ROUTE shots (dev609-s4 to s7 are the before set) plus the extra fixed shots from i00c. After shows visible surface grain on floor, walls and cover (no uniform flat grey slabs), wall base grime, streaks and scorch decals, wet patches near the floor edge, rust on pipes and rails.
3. Flat-color area under 15 percent of the frame on at least 7 of the 8 fixed shots; median luma still 0.30 to 0.40; neon gate 0 percent.
4. Visible decals at most 96; draw calls and frame time are logged only (no limit).
5. Commit message lists the build number and the shot folder.

## Standing rules for this job (all i-briefs)

- Follow docs/kb/01-rules.md. Never use the em dash character anywhere (code, comments, strings, docs, commit messages). Plain ASCII.
- Everything on Ethan's PC runs hidden at background (below normal) priority: no visible window, no focus steal, no mouse grab or confine. RAM floor: 3.5 GB free while Ethan is away, 10 GB while he is present.
- Never open the Godot editor. Headless Godot only for import, --check-only and the export build. Looking at the game means the built dev EXE launched hidden and muted (-- --quiet --probe --probe-out=<dir>), nothing else.
- GPU work (EXE probe runs, Blender, texture bakes) takes the GPU lock first: C:\Users\ethan\kinetic-refs\pipeline\gpu-lock.ps1 (it writes C:\Users\ethan\kinetic-refs\gpu-busy.flag). Release it when done, also on failure.
- Blender only through C:\Users\ethan\kinetic-refs\pipeline\blender\run-blender.ps1 (background). Never blender.exe directly.
- No third-party asset files in the repo (no PNG, JPG, EXR, GLB, GLTF, FBX, BLEND). Only our own Blender output and CC0 sets, kept in the git-ignored local path: C:\Users\ethan\kinetic-refs\assets\... reached in game as res://assets/local/... (textures/<set>/, models/<group>/, anims/). Every code path that reads a local asset checks ResourceLoader.exists and falls back to a procedural look, so a fresh clone still runs and still looks better than flat grey.
- dummies.glb stays git-ignored and out of every shot used for art review. No SM-237 or DissonantVoid assets anywhere near AI tools.
- Never touch godot/scripts/game/anim_controller.gd (or the copy in scripts/anim/) until PC044 to PC047 and k01e have landed. Do not edit .tscn files, project.godot or autoloads unless the step says so. main.gd PARTS may be edited only by the steps that name it.
- No secrets in files or logs. No force-push. Commit message starts with the job id (for example "i01c: ...").
- Art direction: grim hazy overcast, Blade Runner 2049 meets Titanfall, battle-worn. NO neon. Red and blue team light is the main saturated color, plus small team colored armor accents on soldiers (Ethan, Dec 14 2026, 12:59 PM ET); nothing else is saturated. The neon gate (kinetic_gates.py neon, LOOK_AUDIT neon percent) is unchanged and still allows team red and blue hues (it flags only green, cyan, purple and magenta). Median luma follows the per-zone bands in specs/hub-look-v2.md section 6 (yard 0.30 to 0.40, interiors 0.12 to 0.25 with a highlight and team-light check, range 0.18 to 0.30, door shots 0.18 to 0.35; Ethan, Dec 14 2026, 1:59 PM ET) and the neon gate stays at 0 percent. Warm hot practicals (fire, floodlamps) are allowed in the yard only. FPS is no longer a constraint (Ethan, Dec 14 2026, 12:24 PM ET, DLSS 4 planned): spend the budget on quality, but keep the headless boot and the probe run under their time limits.
- Acceptance shots: built dev EXE, hidden, muted, 1920x1080, copied to /workspace/kinetic-review/<job>/ as dev<N>-<shot>.png. Every visual job shows BEFORE and AFTER from the same camera positions (the fixed shot list from i00c; the BEFORE set is the dev609 set in /workspace/kinetic-review/grim-v1/ plus the baseline Pipeline captures with i00c before any i01 to i03 step merges).
- Lane key: PC = PC edit lane (gpt-oss 20b, edits ONE existing file with SEARCH/REPLACE blocks, cannot create files or touch tests/, project.godot, .tscn; keep every step to one or two small edits; multi-edit jobs fail there). Claude = Claude Code heavy lane (multi-file, new files, long sessions, Blender through run-blender.ps1). Duet = Claude Duet inbox (owns scripts/game/*). M5 and M1 = new small files only (M5 skips files that exist on another branch). Strata = Blender models only, slow (about 3.6 tokens per second), use for long model lists that are not urgent.
