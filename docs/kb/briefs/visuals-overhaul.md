> **SUPERSEDED, history only (Dec 14 2026).** Current direction: [../04-design-specs.md](../04-design-specs.md) and [../specs/render-photoreal-4k.md](../specs/render-photoreal-4k.md). Do not build any job from this page: every neon, dusk, rain, holo, skyline and purple item below is cancelled. Brightness target: median luminance 0.30 to 0.40.
>
> Original banner: **Superseded Dec 14 2026 7:50 AM ET by docs/kb/specs/render-photoreal-4k.md.** The look is now a grim hazy overcast daytime with NO neon, no purple, no rain and no skyline. Use this page only for the diagnosis history; where it says rainy neon dusk, golden hour or purple fog, follow the new spec.

# Visuals overhaul (priority P0, Ethan Dec 13 2026, 10:16 PM)

Ethan: "the game still looks like shit, we NEED TO FOCUS ON VISUALS." Visuals are priority P0 for every worker, above everything else except the wrist tablet jobs, which alternate with these. Target look: [00-vision.md](../00-vision.md) section on art and lighting: realistic models and materials in Mirror's Edge (2008) style (clean, uncluttered forms, neutral bases, bold red vs blue team accents) with realistic PBR materials and global illumination lighting, Blade Runner 2049 atmosphere (amber haze, wet concrete, neon that really lights things), Titanfall facility wear. The PSX and low poly look is removed entirely (Ethan, 10:20 PM: "get rid of the poly view, I don't like it").

## Look to match: the locked concept art

Ethan approved four concept images at 10:31 PM (arena, soldiers, tablet menu, weapons) as the locked art direction. They and more candidates are on the kb branch in docs/kb/concept/ with a README: [../concept/README.md](../concept/README.md). Every visual job matches it: concrete and white panel architecture, volumetric haze, strong red vs blue key lighting, dark matte armor with team emissive trim strips, worn dark weapons with a thin emissive accent. It refines the palette notes below (amber haze and overcast dusk) wherever they differ: the concept page wins. Every review pass (c96, c99) compares probe screenshots against those images.

## Rules for every visual job

- Never open the Godot engine or editor to look at the game. Looking at the game means launching the dev.N build EXE hidden and muted with --probe --probe-out=<dir> (job c89, 01-rules.md). Headless Godot is for import, build, gate and tests only.
- New visual files live in godot/scripts/visual/ (hub pieces in godot/scripts/hub/). Each is a part: builds its own nodes in _ready(), null safe, no .tscn edits. Only the integrator (Claude Code) edits main.gd PARTS, project.godot and scenes, in the wiring chunks c94 and c97.
- Visual parts keep their tuning consts in one block at the top of their own file (decision 2026-12-13 in 05-decisions.md): tuning.gd is a contested file, so it is split.
- Third party textures (CC0 Poly Haven) live only in the git-ignored godot/assets/thirdparty/pbr/<kind>/ and godot/assets/thirdparty/hdri/. Code checks ResourceLoader.exists and falls back to procedural materials so a fresh clone still looks decent. Never commit them. Never create .glb, .gltf, .fbx or .blend files.
- Visual layers: 19 first person body, 20 third person body (05-decisions.md), 18 viewmodel pass. Decals and probes must exclude 19 and 20 from their cull masks.
- Frame budget: FRAMETIME p95_ms at or under 16.7 on the 5080 at 1920x1080. A part that blows the budget gets turned down, not deleted.
- Every job has acceptance criteria below. The screenshot check is done by the review chunks c96 and c99 from probe screenshots, and by the author when the job says so.
- No em dashes anywhere.

## Diagnosis (why the build looks bad)

Measured from godot-port at f370b64 (code and the five hidden build screenshots in /workspace/kinetic-review/visuals-before/, which are dark, purple, dithered and chunky):

1. **The PSX post process is on by default.** psx_post.gd renders the 3D view at half resolution (scaling_3d_scale 0.5), then the shader re-samples it at 270 px high with nearest filtering, 32 color levels and a Bayer dither. Everything is blurry, crunchy and low resolution before any lighting matters. This is the single biggest problem. (Removed by c90.)
2. **Nearest filtering and no antialiasing everywhere.** project.godot sets default_texture_filter=0 (nearest) and no MSAA, TAA or FXAA, so edges shimmer and the neon strips crawl.
3. **Everything is a flat colored box.** hub_builder._box() makes a BoxMesh with only albedo_color and roughness 0.6: no textures, no normal maps, no UV scale, no trims, no panel lines. Walls are one grey (0.18, 0.18, 0.2). The hub is a 120 by 120 empty room with a few slabs.
4. **No global illumination.** No SDFGI, VoxelGI or LightmapGI, flat ambient color (0.12, 0.08, 0.2) at 0.35, and the only real light is a 0.25 energy moon. Neon strips are emissive but light nothing around them, so there is no bounce, no color bleed, and surfaces have no depth.
5. **The floor is a black mirror.** One 120 m box at roughness 0.12 and metallic 0.4, so SSR reflects a purple sky and nothing else. It reads as black glass, not wet concrete.
6. **Purple synthwave grade, not the vision.** Procedural sky in magenta and indigo, purple fog (0.62, 0.45, 0.85) albedo, purple fog light, purple ambient. The vision doc asks for amber smog, concrete greys and clean contrast. Everything is tinted purple and milky.
7. **Thick milky fog and weak contrast.** Volumetric fog density 0.035 plus depth fog 0.012 washes out contrast and hides distance, with ACES tonemap and no exposure control or color adjustment.
8. **Glow is a smear.** Bloom 0.15 with hdr threshold 0.9 and intensity 0.9 makes the neon bleed over the screen instead of reading as hard light sources.
9. **No reflection probes.** Only SSR, so off screen things never reflect and shiny surfaces go black near the screen edges.
10. **PSX third party props.** hub/psx_props.gd loads low poly PSX packs (isberg, godgoldfear): the exact chunky look Ethan rejected. (Removed by c90.)
11. **First person view is boxes.** The carbine is procedural boxes with flat materials, no arms yet (Duet's body and viewmodel are not wired), one fov for world and weapon, no weapon light on the muzzle flash.
12. **No wear or grime.** No decals, stains, scuffs, puddles or painted markings, so the "battle tested facility" is a clean empty room.
13. **Team lighting is four unshadowed omni lights per side**, which paint colored blobs but give characters no rim light, and there is no color difference you can read from the middle of the room.
14. **Nothing verifies visuals.** The gate checks syntax and frame time only. There is no screenshot review, so regressions and ugliness pass silently. (c89 probe mode plus c96 and c99 review fix that.)

Note on the before screenshots: the capture used PrintWindow on an off screen EXE window and returned only a corner of the frame at the display scale, so treat them as color and mood evidence only. Real hub and arena shots come from probe mode (c89).

## Plan, in order

| Wave | Jobs | Who |
| --- | --- | --- |
| 1 Remove the old look | c90 | Claude |
| 2 Base quality | c91 render settings, c92 world look (sky, tonemap, GI, fog) | Claude |
| 3 Materials and detail | s000_V01 to s000_V10, G201 to G209, M5201 to M5209 | Gaming PC, M1, M5 (all new files) |
| 4 Integration | c93 hub materials, c94 wire parts A, c95 viewmodel shading, c97 wire parts B, c98 quality presets | Claude |
| 5 Review loop | c96 review A, c99 review B and the standing hourly review and fix wave | Claude |
| Characters | D39 to D41 first person body, viewmodel and soldier shading (inbox) | Duet |

Claude alternates these with the wrist tablet chunks c50 to c57, visual first.

## Duet (inbox message, priority next job)

D39 first person body and viewmodel shading: realistic PBR hands and sleeves (soldier_materials.gd kinds when present), viewmodel layer 18 with its own fov, team color rim light, weapon materials from weapon_material.gd. D40 soldier realistic PBR (armor plates, fabric, visor, team strips) and the damage flash and team rim light. D41 remove any low poly or PSX wording and the 350 triangle limit from tests and docs, and make sure nothing uses nearest filtering.


## Claude Code (PC, godot-claude)

### c90_v01_remove_psx: Remove the PSX and low poly render mode completely

Main file: `godot/scripts/main.gd`

Look to match: docs/kb/concept/README.md (the locked concept art, approved by Ethan Dec 13, 10:31 PM: arena, soldiers, tablet menu, weapons). In short: concrete and white panel architecture, volumetric haze, strong red vs blue key lighting, dark matte armor with team emissive trim strips, worn dark weapons with a thin emissive accent. Read that README and open its images before you build anything; where this brief and the concept page disagree on look, the concept page wins.

Ethan (Dec 13, 10:20 PM): "get rid of the poly view, I don't like it". Remove the PSX look entirely, not just disable it. This is the first visuals job.
Delete or strip, then fix every reference until grep finds none (case insensitive) of: psx, render_style, RenderStyle, KINETIC_RENDER_STYLE, vertex_snap, dither, low_res (outside this docs text).
- Delete godot/scripts/psx/psx_post.gd, godot/shaders/psx_post.gdshader and its .uid files, and the psx_post entry in main.gd PARTS. Remove the low-res offscreen upscale (viewport scaling_3d_scale 0.5 and any pixel_height or color_levels shader). Rendering is always native resolution.
- Remove the F7 psx_toggle action from input_setup.gd, the F7 presses in tests/smoke.gd (frames 230 to 252), the PSX toggle in debug/debug_toggles.gd, the PSX readout in debug_menu.gd, the PSX LOOK checkbox and the psx setting in ui/pause_settings.gd, the PSX Look check in ui/settings_menu.gd, the LOOK PSX label in ui/wrist_tablet.gd, the --psx arg in tests/capture.gd and psx_post.gd, and the "psx" key in tests/duet/test_profile_store.gd (rename the key to "fov" so the round trip test still passes). If any of these files has been replaced by the tablet work already, remove the PSX parts in the new file instead.
- Remove nearest filtering: in project.godot delete textures/canvas_textures/default_texture_filter=0 (use linear with mipmaps), and remove the "chunky PSX look, no antialiasing, no font hinting" setup in ui/boot_screen.gd and any CanvasItem.TEXTURE_FILTER_NEAREST in godot/scripts (grep). Fonts use normal hinting and antialiasing.
- Remove the PSX props: take res://scripts/hub/psx_props.gd out of main.gd PARTS and delete the file (the third party packs stay in the git-ignored folder and in builds, nobody references them). Strip PSX placements from hub_dressing.gd so it still loads with no props.
- Gate: delete any PSX checks. Add a gate check (godot/tools/gate.ps1) that fails if the words psx_post, psx_toggle or RenderStyle appear in godot/ text files, so it can never come back.
- Docs: update 02-architecture.md (psx folder, shader folder, F7 key, group psx_post), 04-design-specs.md (PSX lines), godot/README.md, godot/shaders/README.md, godot/assets/README.md and godot/CREDITS.md wording. Record the removal in 05-decisions.md if the KINETIC bot has not.

Acceptance: gate.ps1 passes. grep -ri "psx" godot/ prints nothing except the gate check itself. Smoke test passes. A probe screenshot (--probe) shows native resolution with no dither and no blocky pixels.

### c91_v02_render_settings: Rendering quality settings in project.godot

Main file: `godot/project.godot`

Look to match: docs/kb/concept/README.md (the locked concept art, approved by Ethan Dec 13, 10:31 PM: arena, soldiers, tablet menu, weapons). In short: concrete and white panel architecture, volumetric haze, strong red vs blue key lighting, dark matte armor with team emissive trim strips, worn dark weapons with a thin emissive accent. Read that README and open its images before you build anything; where this brief and the concept page disagree on look, the concept page wins.

Raise the base render quality. Edit godot/project.godot (integrator file). Confirm every key name against Godot 4.8 ProjectSettings by letting headless Godot load the project: an unknown key is simply ignored, so also read the docs for each key before you add it.
- Forward+ stays. Anti aliasing: rendering/anti_aliasing/quality/msaa_3d=2 (2x MSAA) plus rendering/anti_aliasing/quality/use_taa=true, screen_space_aa off. Scaling mode bilinear at 1.0 (native). Leave an FSR 2 option off by default for the quality presets job.
- Textures: default filter linear with mipmaps, rendering/textures/default_filters/anisotropic_filtering_level=4 (16x), texture VRAM compression on desktop on (s3tc_bptc).
- Shadows: rendering/lights_and_shadows/directional_shadow/size=4096, soft_shadow_filter_quality high, positional_shadow/atlas_size=4096, positional soft shadow high.
- GI and AO: rendering/global_illumination/sdfgi quality settings (half resolution off, frames_to_converge 30), rendering/environment/ssao/quality=2 (high), ssil quality 2, ssr roughness_quality medium, volumetric_fog/volume_size=96 and volume_depth=64 (raise later if p95 allows).
- Reflections: rendering/reflections/sky_reflections/roughness_layers 8 and ggx_samples 128, reflection_atlas size 2048.
- Keep vsync_mode=0 for tests but add a note in docs that the release default is 1.
Write a short table of every setting you changed and why into docs/kb/visuals-settings.md on your branch. Do not change gameplay or physics settings.

Acceptance: gate.ps1 passes and the headless boot of main for 600 frames prints no errors. Probe screenshots show smooth edges (no stair stepping on the wall run strips), and FRAMETIME p95_ms stays at or under 16.7 on the 5080 at 1920x1080.

### c92_v03_world_look: One owner for the environment: realistic sky, tonemap, exposure, GI, fog

Main file: `godot/scripts/visual/world_look.gd`

Look to match: docs/kb/concept/README.md (the locked concept art, approved by Ethan Dec 13, 10:31 PM: arena, soldiers, tablet menu, weapons). In short: concrete and white panel architecture, volumetric haze, strong red vs blue key lighting, dark matte armor with team emissive trim strips, worn dark weapons with a thin emissive accent. Read that README and open its images before you build anything; where this brief and the concept page disagree on look, the concept page wins.

Create godot/scripts/visual/world_look.gd (extends Node3D, a part appended to PARTS in main.gd, builds in code). It becomes the single owner of the WorldEnvironment, the sun or moon DirectionalLight3D and CameraAttributes. Remove the environment code from hub_builder.gd (_build_environment, _build_moonlight) and the _tune_environment function from hub/lighting_pass.gd, so there is exactly one WorldEnvironment in the tree. Keep the rain and splashes working.
Target look (docs/kb/00-vision.md section on art and lighting, Mirror's Edge 2008 clarity with Blade Runner 2049 atmosphere, NOT the old purple synthwave): a clean overcast golden hour to dusk. Warm amber smog near the horizon, cool grey blue sky above, soft light, real contrast. Concrete reads as concrete, neon reads as neon.
- Sky: if res://assets/thirdparty/hdri/dusk.exr or .hdr exists (CC0 from Poly Haven, fetched by job s000_V01) use a PanoramaSkyMaterial; otherwise use the sky builder res://scripts/visual/sky_dusk.gd if it exists (M5 job), else a ProceduralSkyMaterial tuned to warm horizon (0.80, 0.52, 0.32), top (0.16, 0.22, 0.34), ground (0.05, 0.045, 0.04). The sky also lights the scene (ambient source SKY, reflected light source SKY).
- Tonemap: AgX (Environment.TONE_MAPPER_AGX, white about 6.0) or Filmic if AgX is missing in 4.8. CameraAttributesPractical with auto exposure on (scale 0.4, speed 0.6, min and max sensitivity 50 to 1600), dof off.
- GI: sdfgi_enabled true, cascades 4, min cell size 0.2, use_occlusion true, energy 1.0. If the GPU headless check says SDFGI is unsupported, fall back to ssil and a high ambient.
- Screen space: ssao on (radius 1.2, intensity 2.0), ssil on, ssr on (max steps 96, fade in 0.15, depth tolerance 0.2), glow on but restrained (blend mode screen, intensity 0.6, bloom 0.05, hdr threshold 1.2, no strong bloom smear).
- Fog: depth fog on with a warm amber light color, density 0.004. Volumetric fog on, density 0.012, albedo near grey white, emission black, anisotropy 0.4, so light shafts show but the image stays crisp.
- Adjustments on: contrast 1.08, saturation 1.05.
- Sun: DirectionalLight3D low angle (about -18 degrees), warm (1.0, 0.72, 0.48), energy 1.4, shadows on with 4 cascades, blend splits, max distance 120, soft shadow size, fade start 0.8.
- All numbers as consts in one block at the top of the file (visual parts keep their consts at the top of their own file, see 05-decisions.md). Expose func set_time_of_day(t: float) (0 to 1, dusk to night) that lerps sun energy and sky, default dusk.

Acceptance: gate passes, exactly one WorldEnvironment in the tree (add a check to the smoke test), no purple cast, probe hub screenshots show warm horizon, soft shadows and visible bounce light on walls near the neon. p95 frame time within budget.

### c93_v04_hub_materials: Replace flat colored boxes with PBR materials in the hub

Main file: `godot/scripts/hub/hub_builder.gd`

Look to match: docs/kb/concept/README.md (the locked concept art, approved by Ethan Dec 13, 10:31 PM: arena, soldiers, tablet menu, weapons). In short: concrete and white panel architecture, volumetric haze, strong red vs blue key lighting, dark matte armor with team emissive trim strips, worn dark weapons with a thin emissive accent. Read that README and open its images before you build anything; where this brief and the concept page disagree on look, the concept page wins.

The hub is a 120 x 120 room made of flat colored BoxMesh. Give every surface a real PBR material through res://scripts/visual/material_lib.gd (Gaming PC job s000_V02: static func get_material(kind: String, uv_scale: float = 1.0, tint: Color = Color.WHITE) -> StandardMaterial3D; kinds: concrete_floor, concrete_wall, metal_panel, metal_painted, metal_rusty, asphalt, rubber, plastic_dark, emissive_red, emissive_blue, emissive_white). If material_lib.gd does not exist yet, write nothing and finish (a later pass repeats this).
- hub_builder._box(): add a param kind: String and use MaterialLib with triplanar (uv1_triplanar true, world triplanar true) and uv scale 1 per 2 meters so box faces never stretch.
- Floor: concrete_floor, roughness 0.55 baseline, with wet patches coming from the wet surface material when res://scripts/visual/wet_surface_material.gd exists (M5 job). Remove the metallic mirror floor (roughness 0.12 metallic 0.4): it is the main reason the floor looks like black glass.
- Perimeter walls concrete_wall, parkour walls (group wallrun) metal_painted with a clear light grey base so they read as the Mirror's Edge runnable surfaces, mantle boxes concrete_wall with a metal_painted edge trim, ramp rubber, range cover concrete_wall.
- Neon strips use emissive_red and emissive_blue materials (energy 4 to 6) and each strip gets a matching low OmniLight3D or SpotLight3D so it actually lights the wall next to it.
- Keep every collision shape and group name exactly as is (smoke test and movement depend on them). No tuning of gameplay numbers.

Acceptance: gate passes, smoke test passes. Probe hub screenshots show textured concrete and metal, no uniform grey slabs, no mirror floor. Before and after pair saved in docs/kb/visual-review-1.md.

### c94_v05_wire_visual_parts_a: Wire the new visual parts (pass A) and merge the environment pieces

Main file: `godot/scripts/main.gd`

Look to match: docs/kb/concept/README.md (the locked concept art, approved by Ethan Dec 13, 10:31 PM: arena, soldiers, tablet menu, weapons). In short: concrete and white panel architecture, volumetric haze, strong red vs blue key lighting, dark matte armor with team emissive trim strips, worn dark weapons with a thin emissive accent. Read that README and open its images before you build anything; where this brief and the concept page disagree on look, the concept page wins.

#REVIEW
Review and merge what the workers produced under godot/scripts/visual/ and godot/scripts/hub/ and godot/scripts/fx/ (cherry pick whatever passes the gate, as in c27). Then wire only what exists, append only in main.gd PARTS, in this order: visual/world_look.gd (already), visual/area_lights.gd, visual/reflection_rig.gd, visual/decal_grime.gd, visual/floor_markings.gd, visual/puddle_decals.gd, visual/ao_blob_decals.gd, visual/ambient_dust.gd, visual/volumetric_fog_zones.gd, hub/hub_columns.gd, hub/hub_catwalks.gd, hub/hub_pipes_trays.gd, hub/hub_doorways.gd, hub/hub_cover_props.gd, visual/hazard_stripes.gd, visual/facility_stencils.gd, visual/lens_fx.gd, visual/light_shafts.gd.
Each part must be null safe. If a part breaks the headless boot or smoke test, leave it out and write the error into docs/kb/questions/ with the file name, and queue a fix job as a new chunk. Remove the old lighting_pass team light code if area_lights.gd now provides the team lights (keep rain and splashes). Check the p95 frame time after each batch of parts; if it goes over 16.7 ms turn the most expensive part down, not off.

Acceptance: gate and full pipeline checks pass, probe hub screenshots show the new details, p95 frame time within budget.

### c95_v06_viewmodel_shading: First person weapon and arm shading and viewmodel rendering

Main file: `godot/scripts/weapons/gun.gd`

Look to match: docs/kb/concept/README.md (the locked concept art, approved by Ethan Dec 13, 10:31 PM: arena, soldiers, tablet menu, weapons). In short: concrete and white panel architecture, volumetric haze, strong red vs blue key lighting, dark matte armor with team emissive trim strips, worn dark weapons with a thin emissive accent. Read that README and open its images before you build anything; where this brief and the concept page disagree on look, the concept page wins.

Make the first person view look right. Edit godot/scripts/weapons/gun.gd and ui/hud.gd only where needed, and wire Duet's viewmodel arms (godot/scripts/game/viewmodel_arms.gd or similar, via has_method checks, as in c27).
- Render the viewmodel in its own pass: viewmodel mesh instances on visual layer 18 (add it to the layer table in 05-decisions.md), drawn with a narrower fov (about 55 degrees) so the weapon is not stretched by the wide gameplay fov, and no clipping into walls (a viewmodel depth trick: render_priority plus a small near plane, or a SubViewport overlay if the first is not possible).
- Replace the box built procedural carbine materials with MaterialLib kinds and weapon_material.gd (M5 job) when present: dark gunmetal with edge wear, polymer grip, anodized rail. Add a subtle team color emissive sight dot.
- The muzzle flash gets a short OmniLight3D (energy 6, range 6, 0.05 s) tinted warm, .
- Lighting on the viewmodel must match the scene: it receives ambient from the sky and the sun, and gets a faint rim light in the team color (red or blue) so the arms read at dusk.

Acceptance: probe screenshot with the weapon visible shows readable metal and polymer, correct reflections, no stretched perspective, and no wall clipping when standing at a wall.

### c96_v07_visual_review_a: Visual review pass A (probe screenshots against the target look)

Main file: `docs/kb/visual-review-1.md`

Look to match: docs/kb/concept/README.md (the locked concept art, approved by Ethan Dec 13, 10:31 PM: arena, soldiers, tablet menu, weapons). In short: concrete and white panel architecture, volumetric haze, strong red vs blue key lighting, dark matte armor with team emissive trim strips, worn dark weapons with a thin emissive accent. Read that README and open its images before you build anything; where this brief and the concept page disagree on look, the concept page wins.

Run the newest dev.N build EXE quietly with --probe --probe-out=<dir>, collect hub_1 to hub_4 and arena shots, and compare them with the diagnosis in docs/kb/briefs/visuals-overhaul.md and the look in 00-vision.md. Write docs/kb/visual-review-1.md: for each shot one line on what is good, what still looks wrong (flat, empty, too dark, too purple, no depth, blurry), and the specific fix. Then append up to 10 new fix jobs: for Claude as new briefs and queue.txt entries, for the small workers as new rows in the V sections of docs/kb/03-job-board.md (the refill script picks them up) with priority 0. Check frame time: FRAMETIME p95_ms must stay at or under 16.7.

Acceptance: docs/kb/visual-review-1.md exists with 4 to 6 shot notes and a fix list, and at least the three worst problems have a queued job.

### c97_v08_wire_visual_parts_b: Wire visual parts (pass B) and apply materials to props

Main file: `godot/scripts/main.gd`

Look to match: docs/kb/concept/README.md (the locked concept art, approved by Ethan Dec 13, 10:31 PM: arena, soldiers, tablet menu, weapons). In short: concrete and white panel architecture, volumetric haze, strong red vs blue key lighting, dark matte armor with team emissive trim strips, worn dark weapons with a thin emissive accent. Read that README and open its images before you build anything; where this brief and the concept page disagree on look, the concept page wins.

#REVIEW
Second wiring pass, same rules as c94. Pick up everything new under godot/scripts/visual and godot/scripts/hub that c94 did not wire. Also apply MaterialLib materials to anything still using flat albedo colors: range targets, ammo pickups, props in hub_dressing.gd, the elevator and sliding door. Targets get a clear high contrast look (white and orange rings on dark) so they read at distance. Add the team color trim (visual/team_trim.gd) to the spawn pads and zone edges.

Acceptance: gate passes, probe screenshots of the range show readable targets, no untextured flat grey surfaces larger than 2 square meters in any hub shot.

### c98_v09_quality_presets: Graphics quality presets (Low, Medium, High, Ultra) on the tablet settings

Main file: `godot/scripts/visual/quality_presets.gd`

Look to match: docs/kb/concept/README.md (the locked concept art, approved by Ethan Dec 13, 10:31 PM: arena, soldiers, tablet menu, weapons). In short: concrete and white panel architecture, volumetric haze, strong red vs blue key lighting, dark matte armor with team emissive trim strips, worn dark weapons with a thin emissive accent. Read that README and open its images before you build anything; where this brief and the concept page disagree on look, the concept page wins.

Create godot/scripts/visual/quality_presets.gd (autoload free: a part appended to PARTS, group "quality_presets") with func apply(preset: String) for Low, Medium, High and Ultra: Low turns off SDFGI, ssil, volumetric fog, MSAA off and FXAA on, shadow size 1024 (this is the GTX 1660 90 fps target in 00-vision.md). Medium: ssao on, MSAA 2x, shadow 2048, volumetric fog low. High: the c91 and c92 settings. Ultra: sdfgi 6 cascades, volumetric fog high, shadow 8192, ssr 128 steps. Save the choice with ConfigFile user://graphics.cfg and apply on launch (default High). Expose func get_preset() -> String and signal preset_changed(name). Another worker adds the tablet settings page that calls it; add a row to the tablet page contract notes only if that doc exists.

Acceptance: gate passes, switching presets at runtime in a probe run changes the frame time in the expected direction and never errors.

### c99_v10_visual_review_b: Visual review pass B and the next fix wave

Main file: `docs/kb/visual-review-2.md`

Look to match: docs/kb/concept/README.md (the locked concept art, approved by Ethan Dec 13, 10:31 PM: arena, soldiers, tablet menu, weapons). In short: concrete and white panel architecture, volumetric haze, strong red vs blue key lighting, dark matte armor with team emissive trim strips, worn dark weapons with a thin emissive accent. Read that README and open its images before you build anything; where this brief and the concept page disagree on look, the concept page wins.

Repeat c96 on the newest build. Compare with visual-review-1.md, mark which fixes landed, write docs/kb/visual-review-2.md, and queue the next 10 visual fix jobs (priority 0 on the board and the small workers' queues, heavy ones as Claude briefs). Keep going: when the queue runs low, the visuals review loop is a standing job, one review and fix wave per hour until Ethan says the game looks good.

Acceptance: visual-review-2.md exists and new fix jobs are queued on every machine.

## Gaming PC (local model, godot-strata)

### s000_V01_fetch_pbr_textures: Tool: download CC0 PBR texture sets and a dusk HDRI

Main file: `godot/tools/fetch_pbr_textures.ps1`

Look to match: docs/kb/concept/README.md (the locked concept art, approved by Ethan Dec 13, 10:31 PM: arena, soldiers, tablet menu, weapons). In short: concrete and white panel architecture, volumetric haze, strong red vs blue key lighting, dark matte armor with team emissive trim strips, worn dark weapons with a thin emissive accent. Read that README and open its images before you build anything; where this brief and the concept page disagree on look, the concept page wins.

Create godot/tools/fetch_pbr_textures.ps1, a PowerShell script that downloads CC0 PBR texture sets from Poly Haven (https://polyhaven.com, public API https://api.polyhaven.com) at 2K, jpg, into the git-ignored folder godot/assets/thirdparty/pbr/<kind>/ with files albedo.jpg, normal.jpg (use the GL normal map), roughness.jpg, ao.jpg when present, metallic.jpg when present. Kinds and what to search for with https://api.polyhaven.com/assets?t=textures&c=<category>: concrete_floor (category concrete, worn floor), concrete_wall (concrete, wall), metal_panel (metal, plates), metal_painted (painted metal), metal_rusty (rusty metal), asphalt, rubber (rubber or tire), plastic_dark. For each kind pick the first asset whose name matches a keyword list inside the script, read https://api.polyhaven.com/files/<asset id> to get the 2k jpg URLs for the maps Diffuse, nor_gl, Rough, AO, Metal, then Invoke-WebRequest each file. Also download one dusk or overcast HDRI at 2k to godot/assets/thirdparty/hdri/dusk.hdr (category hdris, keywords dusk, sunset, overcast). Skip files that already exist, print one line per file, never fail the whole run when one download fails, never write outside godot/assets/thirdparty. Append a CC0 credit line per asset (name, Poly Haven URL, license CC0) to godot/CREDITS.md only if not already there. Run the script once when done. Do not commit anything under godot/assets/thirdparty.

Acceptance: script runs, the folders exist, git status shows no files under assets/thirdparty, gate passes.

### s000_V02_material_lib: Material library with real texture sets and a procedural fallback

Main file: `godot/scripts/visual/material_lib.gd`

Look to match: docs/kb/concept/README.md (the locked concept art, approved by Ethan Dec 13, 10:31 PM: arena, soldiers, tablet menu, weapons). In short: concrete and white panel architecture, volumetric haze, strong red vs blue key lighting, dark matte armor with team emissive trim strips, worn dark weapons with a thin emissive accent. Read that README and open its images before you build anything; where this brief and the concept page disagree on look, the concept page wins.

Create godot/scripts/visual/material_lib.gd (extends RefCounted, static functions only). API: static func get_material(kind: String, uv_scale: float = 1.0, tint: Color = Color.WHITE) -> StandardMaterial3D. Kinds: concrete_floor, concrete_wall, metal_panel, metal_painted, metal_rusty, asphalt, rubber, plastic_dark, glass, emissive_red, emissive_blue, emissive_white. Cache by kind plus scale plus tint in a static Dictionary. For each kind: if res://assets/thirdparty/pbr/<kind>/albedo.jpg exists (ResourceLoader.exists) load albedo, normal (normal_enabled, normal_scale 1.0), roughness (texture_roughness with the green channel), ao (ao_enabled) and metallic textures, else build a procedural fallback so a fresh clone still looks decent: NoiseTexture2D (FastNoiseLite, seamless true, 512 by 512) for albedo variation around a base color, a second noise as roughness, a third as a normal map (as_normal_map true, bump_strength 2.0), with base colors: concrete (0.46, 0.46, 0.45), painted metal light grey (0.62, 0.64, 0.66), rusty metal (0.35, 0.22, 0.15), asphalt (0.12, 0.12, 0.13), rubber (0.06, 0.06, 0.06), dark plastic (0.08, 0.08, 0.09). All materials: uv1_triplanar true, uv1_world_triplanar true, uv1_scale = Vector3.ONE * (0.5 * uv_scale), texture_filter linear with mipmaps and anisotropic, specular 0.5. Glass is transparent alpha with roughness 0.05. Emissive kinds: albedo tinted, emission_enabled with energy 5.0 and the team colors from res://scripts/game/team_colors.gd if it exists (check ResourceLoader.exists) else red (1.0, 0.12, 0.10) and blue (0.10, 0.35, 1.0), white (1, 0.95, 0.9). Also static func has_real_textures(kind: String) -> bool. Unknown kind returns a neutral grey material and prints one warning.

Acceptance: unit test godot/tests/unit/test_material_lib.gd added (every kind returns a StandardMaterial3D, cache returns the same instance, unknown kind does not crash), TESTS OK.

### s000_V03_decal_grime: Grime, scuffs and wear decals for the battle tested facility

Main file: `godot/scripts/visual/decal_grime.gd`

Look to match: docs/kb/concept/README.md (the locked concept art, approved by Ethan Dec 13, 10:31 PM: arena, soldiers, tablet menu, weapons). In short: concrete and white panel architecture, volumetric haze, strong red vs blue key lighting, dark matte armor with team emissive trim strips, worn dark weapons with a thin emissive accent. Read that README and open its images before you build anything; where this brief and the concept page disagree on look, the concept page wins.

Create godot/scripts/visual/decal_grime.gd (extends Node3D, a part). On _ready build 6 procedural decal textures in code (NoiseTexture2D with FastNoiseLite and gradient ramps, alpha from the noise): floor scuff, wall stain streak (vertical, narrow), edge dirt, oil spot, cracked concrete, soot. Scatter Decal nodes deterministically (RandomNumberGenerator seed 7): 60 on the floor of the hub (x and z within 55 meters, y 0.5 above floor, size 2 to 5 m, normal fade 0.3), 40 on the four perimeter walls (rotated to face inward, 6 m wide streaks that start at the top), and 20 around the parkour lane walls. Decal albedo mix 0.6, upper fade 0.2, lower fade 0.2, cull mask excluding the first person layers (19 and 20), distance fade begin 40 m length 20 m so far decals cost nothing. Group "grime_decals". Keep to a total of 120 decals. Expose func set_density(f: float) (0 to 1) to show fewer for presets.

Acceptance: gate passes, a hidden probe shows visible grime on floor and walls but nothing that blocks the wall run strips, frame time unchanged within 0.3 ms.

### s000_V04_hub_columns: Structural columns and ceiling beams for the hub

Main file: `godot/scripts/hub/hub_columns.gd`

Look to match: docs/kb/concept/README.md (the locked concept art, approved by Ethan Dec 13, 10:31 PM: arena, soldiers, tablet menu, weapons). In short: concrete and white panel architecture, volumetric haze, strong red vs blue key lighting, dark matte armor with team emissive trim strips, worn dark weapons with a thin emissive accent. Read that README and open its images before you build anything; where this brief and the concept page disagree on look, the concept page wins.

Create godot/scripts/hub/hub_columns.gd (extends Node3D, a part). Build structure so the hub stops being an empty box: a grid of square concrete columns 0.9 m wide, 8 m tall (the perimeter wall height is 8) at x and z in {-40, -20, 20, 40} but skipping any spot within 6 m of the player spawn (0, 0) and keeping the center lanes free (abs(x) < 10). Each column: a StaticBody3D with a BoxMesh and BoxShape3D, base plinth 0.3 m taller and 0.2 m wider, a steel trim band at 1.0 m, a recessed light strip in the team color on the side facing the center (red for x < 0, blue for x > 0) using emissive materials. Use res://scripts/visual/material_lib.gd get_material when it exists (load it with ResourceLoader.exists, else StandardMaterial3D grey). Add overhead I beams (0.4 m by 0.6 m) between columns at 7.5 m height. Add to group "hub_structure". No beams over the center lane x within 10.

Acceptance: gate passes, smoke test passes (player can still spawn and walk to the range and parkour lane), probe hub shot shows columns and beams.

### s000_V05_hub_catwalks: Catwalks and railings along the hub walls

Main file: `godot/scripts/hub/hub_catwalks.gd`

Look to match: docs/kb/concept/README.md (the locked concept art, approved by Ethan Dec 13, 10:31 PM: arena, soldiers, tablet menu, weapons). In short: concrete and white panel architecture, volumetric haze, strong red vs blue key lighting, dark matte armor with team emissive trim strips, worn dark weapons with a thin emissive accent. Read that README and open its images before you build anything; where this brief and the concept page disagree on look, the concept page wins.

Create godot/scripts/hub/hub_catwalks.gd (extends Node3D, a part). Build two raised steel catwalks along the north and south walls at height 4.0 m, 2.5 m deep, 100 m long, with grated looking floors (use a dark metal material and a thin box lattice every 0.5 m instead of a full slab so light passes), railings (posts every 2 m, a top rail at 1.1 m) and two access stairs (a ramp of boxes, 12 steps of 0.33 m rise) at x = -45 and x = 45. StaticBody3D with real collision so the player can run on them. Add group "wallrun" to the vertical wall facing strips so a catwalk to wall run line works. Hanging service lights every 10 m (small emissive box plus a warm SpotLight3D pointing down, energy 3, range 8, shadow off). Materials from material_lib.gd when it exists.

Acceptance: gate passes, smoke passes, the catwalks are reachable by the stairs, probe shot shows catwalks with railings.

### s000_V06_hub_pipes_trays: Pipes, cable trays and vents along walls and ceiling

Main file: `godot/scripts/hub/hub_pipes_trays.gd`

Look to match: docs/kb/concept/README.md (the locked concept art, approved by Ethan Dec 13, 10:31 PM: arena, soldiers, tablet menu, weapons). In short: concrete and white panel architecture, volumetric haze, strong red vs blue key lighting, dark matte armor with team emissive trim strips, worn dark weapons with a thin emissive accent. Read that README and open its images before you build anything; where this brief and the concept page disagree on look, the concept page wins.

Create godot/scripts/hub/hub_pipes_trays.gd (extends Node3D, a part). Detail pass, visual only, no collision except on pipes below 2 m (use none). Along the perimeter walls at heights 5.5 m, 6.2 m and 6.8 m run horizontal pipe bundles: CylinderMesh radius 0.08 to 0.2, with flanges every 4 m, brackets every 2 m and the occasional valve wheel (a small torus). Add cable trays (open U channels built from three thin boxes, with dark cable bundles inside as thin cylinders) at 4.8 m. Add wall mounted vent grilles 1.2 by 0.8 m every 12 m (a box with a slat pattern made from 6 thin boxes) and a few vertical pipes at the corners. Colors from MaterialLib kinds metal_painted, metal_rusty and plastic_dark when it exists. Deterministic variation using RandomNumberGenerator seed 11. Keep the total mesh instance count under 400 (use MultiMeshInstance3D for repeated brackets).

Acceptance: gate passes, frame time cost under 0.4 ms, probe shot of a wall shows layered pipes and trays.

### s000_V07_hub_doorways: Doorways, shutters and signed bulkheads

Main file: `godot/scripts/hub/hub_doorways.gd`

Look to match: docs/kb/concept/README.md (the locked concept art, approved by Ethan Dec 13, 10:31 PM: arena, soldiers, tablet menu, weapons). In short: concrete and white panel architecture, volumetric haze, strong red vs blue key lighting, dark matte armor with team emissive trim strips, worn dark weapons with a thin emissive accent. Read that README and open its images before you build anything; where this brief and the concept page disagree on look, the concept page wins.

Create godot/scripts/hub/hub_doorways.gd (extends Node3D, a part). Add 6 recessed doorway frames in the perimeter walls (visual only, 3 m wide, 3.4 m tall): a steel frame of boxes, a closed roll up shutter with horizontal slat ribs, a hazard striped header, a small status lamp above each (emissive amber or team color) and a stenciled number plate (Label3D with the text "BAY 1" to "BAY 6", font size 64, pixel size 0.01, no billboard, flat on the wall, outline). Keep them 0.15 m proud of the wall so they do not clip. West wall doorways get red status lamps, east wall blue, north and south white. Add a decorative low wall mounted light above each. Use MaterialLib kinds when available.

Acceptance: gate passes, smoke passes, probe shot shows doorways with readable numbers and no z fighting.

### s000_V08_hub_cover_props: Realistic cover: barriers, crates, jersey blocks, stacked pallets

Main file: `godot/scripts/hub/hub_cover_props.gd`

Look to match: docs/kb/concept/README.md (the locked concept art, approved by Ethan Dec 13, 10:31 PM: arena, soldiers, tablet menu, weapons). In short: concrete and white panel architecture, volumetric haze, strong red vs blue key lighting, dark matte armor with team emissive trim strips, worn dark weapons with a thin emissive accent. Read that README and open its images before you build anything; where this brief and the concept page disagree on look, the concept page wins.

Create godot/scripts/hub/hub_cover_props.gd (extends Node3D, a part). Build realistic cover and clutter from primitives, replacing the old low poly dressing: concrete jersey barriers (a tapered shape made from a box plus two rotated boxes, 3 m long, 0.8 m tall), steel cargo crates 1.2 m with corner trim, wooden pallets with plank gaps, sandbag walls (rounded boxes in a stagger), a parked utility cart. Place 28 pieces deterministically (seed 5) in clusters around the range lane (z 30 to 55) and the sides of the hub (abs(x) > 15), never within 4 m of the spawn, never blocking the wall run lane. Every piece is a StaticBody3D with a matching BoxShape3D, a bevelled look (inset trim box), MaterialLib materials when available (concrete_wall, metal_painted, metal_rusty, plastic_dark), and a little dirt (darker lower third using a second thin box with a darker tint). Group "cover".

Acceptance: gate passes, smoke passes, cover pieces are all reachable and no piece intersects the player spawn or the target spawn markers.

### s000_V09_reflection_rig: Reflection probes for the hub

Main file: `godot/scripts/visual/reflection_rig.gd`

Look to match: docs/kb/concept/README.md (the locked concept art, approved by Ethan Dec 13, 10:31 PM: arena, soldiers, tablet menu, weapons). In short: concrete and white panel architecture, volumetric haze, strong red vs blue key lighting, dark matte armor with team emissive trim strips, worn dark weapons with a thin emissive accent. Read that README and open its images before you build anything; where this brief and the concept page disagree on look, the concept page wins.

Create godot/scripts/visual/reflection_rig.gd (extends Node3D, a part). Place ReflectionProbe nodes so reflections work off screen: one big box probe covering the whole hub (size 124 by 14 by 124 at y 6, interior true, box projection true, update mode once, intensity 1.0, max distance 200, cull mask excluding first person layers) plus four smaller probes (30 by 10 by 30) at the zone centers (-30, 5, -30), (30, 5, -30), (-30, 5, 30), (30, 5, 30) with update mode once and priority 1, plus one at the range (0, 3, 45) size 40 by 8 by 30. Wait 3 frames after the scene builds, then trigger an update. Group "reflection_probes". Expose func refresh() to re-bake after the environment changes, and func set_quality(level: int) which lowers resolution (atlas based, not per probe) for low presets.

Acceptance: gate passes, a hidden probe shot of the floor near the neon shows the neon and walls reflected, not just the sky.

### s000_V10_area_lights: Light rig per area with red and blue rim and accent light

Main file: `godot/scripts/visual/area_lights.gd`

Look to match: docs/kb/concept/README.md (the locked concept art, approved by Ethan Dec 13, 10:31 PM: arena, soldiers, tablet menu, weapons). In short: concrete and white panel architecture, volumetric haze, strong red vs blue key lighting, dark matte armor with team emissive trim strips, worn dark weapons with a thin emissive accent. Read that README and open its images before you build anything; where this brief and the concept page disagree on look, the concept page wins.

Create godot/scripts/visual/area_lights.gd (extends Node3D, a part). It replaces the old team neon omni lights with a proper rig: the west half (x < -10) is the red zone, the east half (x > 10) the blue zone, the center is neutral white. For every zone place 6 SpotLight3D fixtures at 7.2 m height pointing down and slightly inward (energy 12, range 18, spot angle 55, attenuation 1.0, shadows on for 2 per zone only, soft), with colors red (1.0, 0.18, 0.12) and blue (0.12, 0.36, 1.0), center fixtures warm white (1.0, 0.9, 0.75) energy 9. Add rim lights: along each side wall a low OmniLight3D every 12 m at 1.0 m height in the team color with energy 1.5 and range 7 (so characters near a wall get colored edge light), plus 2 cool white fill SpotLights over the range targets. Emissive fixture housings (box with emissive underside) at every light so the lights are visible sources. Group "area_lights". Expose func set_shadow_budget(n: int), func set_intensity(f: float), func flicker(zone: String, seconds: float). Check the group "team_light_rig" and print a note if it exists, but do not remove it (the integrator does that).

Acceptance: gate passes, probe shot toward the red side and toward the blue side shows clear colored light on floor and walls and a visible color difference between zones.

## M1 Pro (godot-mac)

### G201: Floor markings generator

Main file: `godot/scripts/visual/floor_markings.gd`

Look to match: docs/kb/concept/README.md (the locked concept art, approved by Ethan Dec 13, 10:31 PM: arena, soldiers, tablet menu, weapons). In short: concrete and white panel architecture, volumetric haze, strong red vs blue key lighting, dark matte armor with team emissive trim strips, worn dark weapons with a thin emissive accent. Read that README and open its images before you build anything; where this brief and the concept page disagree on look, the concept page wins.

Node3D part, group "floor_markings". Builds flat quads (QuadMesh rotated flat, 0.01 m above the floor at y 0.012, no collision, cast_shadow off) as painted markings with StandardMaterial3D (albedo, roughness 0.8, transparency alpha scissor): lane lines along z at x = -4 and 4 from z -55 to -10 (white, 0.12 m wide, dashed 1.5 m on 1.5 m off), a firing line stripe in yellow at z 30, large arrow chevrons (built from two rotated thin quads) every 10 m along the parkour lane pointing -z in white at 40 percent alpha, a circle spawn ring at the origin (a thin torus laid flat, radius 3), and numbers 1 to 5 on the range lanes using Label3D laid flat (rotation_degrees x -90, font_size 96, pixel_size 0.01). Keep total nodes under 80.

Acceptance: gate passes, nothing collides with the player, no z fighting (all quads sit above the floor).

### G202: Reusable panel light

Main file: `godot/scripts/visual/panel_light.gd`

Look to match: docs/kb/concept/README.md (the locked concept art, approved by Ethan Dec 13, 10:31 PM: arena, soldiers, tablet menu, weapons). In short: concrete and white panel architecture, volumetric haze, strong red vs blue key lighting, dark matte armor with team emissive trim strips, worn dark weapons with a thin emissive accent. Read that README and open its images before you build anything; where this brief and the concept page disagree on look, the concept page wins.

Node3D, group "panel_light". @export color (default warm white), energy (default 6.0), size Vector2 (default 1.2 x 0.3), flicker (bool), flicker_seed (int). In _ready builds a thin emissive box (BoxMesh size.x, 0.04, size.y, material emission energy 8, color) and an OmniLight3D below it (range 8, shadow off) or a SpotLight3D pointing down when the export spot is true. If flicker is on, in _process randomly dips the energy to 20 percent for 0.05 to 0.2 s every 3 to 12 s using a seeded RandomNumberGenerator (the node must be quiet and cheap when flicker is false: set_process(false)). Public funcs set_energy(f), set_color(c), static func create(color: Color, energy: float, size: Vector2) -> Node3D.

Acceptance: gate passes, a Node created with create() builds its children without a tree error and frees cleanly.

### G203: Ambient dust motes

Main file: `godot/scripts/visual/ambient_dust.gd`

Look to match: docs/kb/concept/README.md (the locked concept art, approved by Ethan Dec 13, 10:31 PM: arena, soldiers, tablet menu, weapons). In short: concrete and white panel architecture, volumetric haze, strong red vs blue key lighting, dark matte armor with team emissive trim strips, worn dark weapons with a thin emissive accent. Read that README and open its images before you build anything; where this brief and the concept page disagree on look, the concept page wins.

Node3D part, group "ambient_dust". One GPUParticles3D that follows the player (group "player", find it each second, null safe) in a 24 m wide, 10 m tall, 24 m deep box: amount 600, lifetime 8 s, tiny unshaded quads (0.012 m) with a soft round alpha texture made from a GradientTexture2D radial fill, color warm white at 25 percent alpha, slow random drift velocity 0.05 to 0.15 m/s, slight turbulence, local_coords false, visibility_aabb large enough. A func set_amount_ratio(f: float) for quality presets. Nothing drawn when the player is missing.

Acceptance: gate passes, particles exist and the node costs under 0.2 ms.

### G204: Puddle decals

Main file: `godot/scripts/visual/puddle_decals.gd`

Look to match: docs/kb/concept/README.md (the locked concept art, approved by Ethan Dec 13, 10:31 PM: arena, soldiers, tablet menu, weapons). In short: concrete and white panel architecture, volumetric haze, strong red vs blue key lighting, dark matte armor with team emissive trim strips, worn dark weapons with a thin emissive accent. Read that README and open its images before you build anything; where this brief and the concept page disagree on look, the concept page wins.

Node3D part, group "puddles". Place 18 shallow puddles as Decal nodes (size 1.5 to 4 m wide, height 0.5) on the hub floor at deterministic random spots (seed 3, x and z within 50 m, away from the origin by at least 5 m) using a procedural round irregular mask made with NoiseTexture2D (FastNoiseLite, a radial GradientTexture2D multiplied is not possible, so use the noise alpha and a falloff ramp) as the albedo alpha, and a ORM like effect through the Decal texture_orm set to a texture that is dark (low roughness, so the floor looks wet and reflects). Add subtle rain ripples: a small animated GPUParticles3D ring flash is optional, skip it. Cull mask excludes layers 19 and 20. func set_wetness(f: float) scales the albedo mix of all puddles from 0 to 1.

Acceptance: gate passes, a hidden probe shot shows reflective puddles on the floor.

### G205: Team trim helper

Main file: `godot/scripts/visual/team_trim.gd`

Look to match: docs/kb/concept/README.md (the locked concept art, approved by Ethan Dec 13, 10:31 PM: arena, soldiers, tablet menu, weapons). In short: concrete and white panel architecture, volumetric haze, strong red vs blue key lighting, dark matte armor with team emissive trim strips, worn dark weapons with a thin emissive accent. Read that README and open its images before you build anything; where this brief and the concept page disagree on look, the concept page wins.

Node3D with static func attach_to(target: Node3D, team: String, thickness: float = 0.04) -> void that reads the first MeshInstance3D child's AABB and adds four thin emissive box strips along the top edges of that box (red for "red", blue for "blue", white otherwise; use emission energy 4.0 and the colors red (1.0, 0.18, 0.12), blue (0.12, 0.36, 1.0)). Also func trim_rect(size: Vector3, team: String) -> Node3D that returns a free standing frame of strips. Null safe, no collisions, shadow casting off. Add static func team_color(team: String) -> Color.

Acceptance: gate passes, attach_to on a BoxMesh body adds exactly 4 children.

### G206: Subtle lens effects (vignette, film grain, tiny chromatic edge)

Main file: `godot/scripts/visual/lens_fx.gd`

Look to match: docs/kb/concept/README.md (the locked concept art, approved by Ethan Dec 13, 10:31 PM: arena, soldiers, tablet menu, weapons). In short: concrete and white panel architecture, volumetric haze, strong red vs blue key lighting, dark matte armor with team emissive trim strips, worn dark weapons with a thin emissive accent. Read that README and open its images before you build anything; where this brief and the concept page disagree on look, the concept page wins.

CanvasLayer (layer 98, group "lens_fx") with one full screen ColorRect and a canvas_item shader written as a String and set with Shader.new() (shader_type canvas_item). Effects, all subtle and clean (this is NOT a retro look, no pixelation, no dithering, no color quantizing): soft vignette (strength 0.25), fine film grain (strength 0.015, animated by TIME, luminance only), and a very small chromatic aberration toward the screen edges (0.0008). Mouse filter ignore. Public: func set_enabled(on: bool), func set_strength(f: float) (scales all three, 0 to 1). Default on. In headless mode (DisplayServer.get_name() == "headless") free yourself.

Acceptance: gate passes, no pixelation: output keeps the full screen resolution (uses hint_screen_texture with linear filtering).

### G207: Hazard stripe generator

Main file: `godot/scripts/visual/hazard_stripes.gd`

Look to match: docs/kb/concept/README.md (the locked concept art, approved by Ethan Dec 13, 10:31 PM: arena, soldiers, tablet menu, weapons). In short: concrete and white panel architecture, volumetric haze, strong red vs blue key lighting, dark matte armor with team emissive trim strips, worn dark weapons with a thin emissive accent. Read that README and open its images before you build anything; where this brief and the concept page disagree on look, the concept page wins.

Node3D part with static func make_strip(length: float, width: float) -> MeshInstance3D that returns a flat quad with a diagonal black and yellow hazard pattern drawn by a small spatial shader written as a String (stripe frequency by length, worn edges using noise, roughness 0.7). In _ready add 10 strips at deterministic places: the edges of the mantle boxes at (-4, 0.0, 10) and (4, 0.0, 10) region, the base of the elevator area if group "elevator" exists, the edges of the slide ramp near (0, 0.6, 20), and the lower edge of the east and west walls. Visual only, no collision.

Acceptance: gate passes, the shader compiles in a headless load without errors.

### G208: Facility stencils and floor numbers

Main file: `godot/scripts/visual/facility_stencils.gd`

Look to match: docs/kb/concept/README.md (the locked concept art, approved by Ethan Dec 13, 10:31 PM: arena, soldiers, tablet menu, weapons). In short: concrete and white panel architecture, volumetric haze, strong red vs blue key lighting, dark matte armor with team emissive trim strips, worn dark weapons with a thin emissive accent. Read that README and open its images before you build anything; where this brief and the concept page disagree on look, the concept page wins.

Node3D part, group "stencils". Place about 30 Label3D stencils on walls and floor: sector names ("SECTOR 1" to "SECTOR 4"), "NO ENTRY", "AUTHORIZED ONLY", arrows, bay numbers and small serial strings ("MH-0417"), in off white at 70 percent alpha, bold system font, outline 6, pixel_size 0.008, double_sided true, shaded false, no billboard. Use fixed positions along the perimeter walls (y 1.8 for wall text, 3 cm off the wall) and a few on the floor (rotation x -90). Seeded variation only. No text may use the em dash character. Cap at 40 labels.

Acceptance: gate passes, all labels sit off the walls and are readable in a probe shot.

### G209: Fake light shafts for spotlights

Main file: `godot/scripts/visual/light_shafts.gd`

Look to match: docs/kb/concept/README.md (the locked concept art, approved by Ethan Dec 13, 10:31 PM: arena, soldiers, tablet menu, weapons). In short: concrete and white panel architecture, volumetric haze, strong red vs blue key lighting, dark matte armor with team emissive trim strips, worn dark weapons with a thin emissive accent. Read that README and open its images before you build anything; where this brief and the concept page disagree on look, the concept page wins.

Node3D part, group "light_shafts". For every SpotLight3D found in the tree group "area_lights" (and any in the first 2 seconds, null safe), add a child cone MeshInstance3D (CylinderMesh with top_radius 0.1, bottom_radius from the spot angle and range, height equal to the range up to 10 m) using an unshaded additive shader written as a String: fades with height and with the view angle (fresnel) and uses the light color at alpha 0.06. Cull when farther than 40 m (visibility_range_end). Func set_enabled(on) hides all. Keep it cheap: shared mesh and material per color.

Acceptance: gate passes, cones are additive and never write depth (no sorting artifacts: depth_draw never).

## M5 Pro (godot-m5)

### M5201: Triplanar PBR shader material with wear mask

Main file: `godot/scripts/visual/triplanar_material.gd`

Look to match: docs/kb/concept/README.md (the locked concept art, approved by Ethan Dec 13, 10:31 PM: arena, soldiers, tablet menu, weapons). In short: concrete and white panel architecture, volumetric haze, strong red vs blue key lighting, dark matte armor with team emissive trim strips, worn dark weapons with a thin emissive accent. Read that README and open its images before you build anything; where this brief and the concept page disagree on look, the concept page wins.

RefCounted with static func make(albedo: Texture2D, normal: Texture2D, rough: Texture2D, uv_scale: float = 0.5, wear: float = 0.3, tint: Color = Color.WHITE) -> ShaderMaterial. The Shader is created in code from a String (shader_type spatial): world space triplanar sampling of albedo, normal (blend by normal weights, whiteout blending), roughness, an edge and grime wear mask from two noise textures sampled triplanar (darken and roughen where the mask is high, wear uniform scales it), height based blending is not needed. Null textures fall back to a mid grey albedo, flat normal and roughness 0.7 via 1x1 ImageTexture. Also static func make_plain(color: Color, rough: float = 0.6, metal: float = 0.0) -> ShaderMaterial for the same shader with no textures.

Acceptance: gate passes, the shader code compiles on a headless load, make_plain returns a ShaderMaterial with a valid shader.

### M5202: Wet surface material with puddle mask and rain ripples

Main file: `godot/scripts/visual/wet_surface_material.gd`

Look to match: docs/kb/concept/README.md (the locked concept art, approved by Ethan Dec 13, 10:31 PM: arena, soldiers, tablet menu, weapons). In short: concrete and white panel architecture, volumetric haze, strong red vs blue key lighting, dark matte armor with team emissive trim strips, worn dark weapons with a thin emissive accent. Read that README and open its images before you build anything; where this brief and the concept page disagree on look, the concept page wins.

RefCounted with static func make(base_albedo: Color = Color(0.2,0.2,0.2), wetness: float = 0.6) -> ShaderMaterial built from a String shader (shader_type spatial). Uses a seamless NoiseTexture2D (FastNoiseLite, cellular or simplex, 512) generated in code as a puddle mask in world xz space: where mask above a threshold roughness goes to 0.03 and the albedo darkens by 35 percent, elsewhere roughness 0.55. In puddles add animated ring ripples to the NORMAL from TIME and a hashed grid (a grid of 1.2 m cells, each cell has one ripple ring that expands and fades with its own phase). uniform float wetness controls the amount. Add static func set_wetness(mat: ShaderMaterial, f: float).

Acceptance: gate passes, shader compiles headless, wetness 0 gives a fully dry look (no puddles).

### M5203: Realistic dusk sky builder

Main file: `godot/scripts/visual/sky_dusk.gd`

Look to match: docs/kb/concept/README.md (the locked concept art, approved by Ethan Dec 13, 10:31 PM: arena, soldiers, tablet menu, weapons). In short: concrete and white panel architecture, volumetric haze, strong red vs blue key lighting, dark matte armor with team emissive trim strips, worn dark weapons with a thin emissive accent. Read that README and open its images before you build anything; where this brief and the concept page disagree on look, the concept page wins.

RefCounted with static func make_sky(kind: String = "dusk") -> Sky. Kinds: "dusk" (warm amber horizon (0.80, 0.52, 0.32), cool grey blue top (0.16, 0.22, 0.34), ground (0.05, 0.045, 0.04), sky curve 0.12, ground curve 0.08, sun angle max 30, sun curve 0.15), "overcast" (flat grey blue), "night" (deep blue with faint horizon glow). If res://assets/thirdparty/hdri/dusk.hdr exists (ResourceLoader.exists) and kind is "dusk", return a Sky with PanoramaSkyMaterial using it (load, filter on). Set radiance_size to 256 on the Sky. Also static func apply_to(env: Environment, kind: String) that sets background_mode sky, ambient_light_source sky and reflected_light_source sky.

Acceptance: gate passes, make_sky returns a Sky for every kind and unknown kind returns dusk.

### M5204: Camera attributes helper (auto exposure, subtle depth of field)

Main file: `godot/scripts/visual/camera_look.gd`

Look to match: docs/kb/concept/README.md (the locked concept art, approved by Ethan Dec 13, 10:31 PM: arena, soldiers, tablet menu, weapons). In short: concrete and white panel architecture, volumetric haze, strong red vs blue key lighting, dark matte armor with team emissive trim strips, worn dark weapons with a thin emissive accent. Read that README and open its images before you build anything; where this brief and the concept page disagree on look, the concept page wins.

RefCounted with static func make_attributes(profile: String = "game") -> CameraAttributesPractical. Profiles: "game" (auto_exposure_enabled true, auto_exposure_scale 0.4, auto_exposure_speed 0.6, exposure_sensitivity min 50 max 1600... use auto_exposure_min_sensitivity and auto_exposure_max_sensitivity, dof_blur_far_enabled false), "tablet" (dof_blur_far_enabled false, dof_blur_near_enabled true, near distance 0.3, near transition 0.2, amount 0.1: the blurred background used when the tablet is up), "menu" (auto exposure off, exposure_multiplier 1.0). Also static func apply_profile(env_owner: Node, profile: String) which finds the WorldEnvironment in the tree and sets camera_attributes, null safe.

Acceptance: gate passes, all profiles return a valid CameraAttributesPractical.

### M5205: Weapon materials with wear

Main file: `godot/scripts/visual/weapon_material.gd`

Look to match: docs/kb/concept/README.md (the locked concept art, approved by Ethan Dec 13, 10:31 PM: arena, soldiers, tablet menu, weapons). In short: concrete and white panel architecture, volumetric haze, strong red vs blue key lighting, dark matte armor with team emissive trim strips, worn dark weapons with a thin emissive accent. Read that README and open its images before you build anything; where this brief and the concept page disagree on look, the concept page wins.

RefCounted with static func make(part: String, wear: float = 0.25) -> Material. Parts: "metal" (gunmetal albedo (0.12,0.12,0.13), metallic 1.0, roughness 0.35), "polymer" (dark, metallic 0, roughness 0.65, clearcoat 0.1), "anodized" (blue grey, metallic 0.9, roughness 0.3), "glass" (sight lens, transparent, roughness 0.05, slight blue), "emissive_dot" (team color sight dot, emission 6). Wear uses a seamless noise (NoiseTexture2D, 256) as the roughness texture and as a lighter edge albedo variation: wear 0 is factory clean, 1 is heavily scuffed. Use StandardMaterial3D with texture_filter linear mipmap anisotropic, specular 0.5. static func make_team_dot(team: String) -> Material.

Acceptance: gate passes, every part name returns a Material, unknown part returns the metal material.

### M5206: Armor, fabric, rubber and visor materials for soldiers and arms

Main file: `godot/scripts/visual/soldier_materials.gd`

Look to match: docs/kb/concept/README.md (the locked concept art, approved by Ethan Dec 13, 10:31 PM: arena, soldiers, tablet menu, weapons). In short: concrete and white panel architecture, volumetric haze, strong red vs blue key lighting, dark matte armor with team emissive trim strips, worn dark weapons with a thin emissive accent. Read that README and open its images before you build anything; where this brief and the concept page disagree on look, the concept page wins.

RefCounted with static func make(kind: String, tint: Color = Color.WHITE) -> StandardMaterial3D. Kinds: "armor_plate" (hard composite, neutral grey, metallic 0.2, roughness 0.5, subtle noise normal), "fabric" (dark woven look from a noise based normal map with high frequency, roughness 0.9, rim enabled 0.2), "rubber" (glove and boot, roughness 0.85), "visor" (glossy dark transparent with a faint reflective tint, roughness 0.05, metallic 0.0, alpha 0.85), "skin_hand" (realistic neutral skin tone, subsurface scattering enabled with strength 0.3, roughness 0.55). static func team_strip(team: String) -> StandardMaterial3D (emissive strip red or blue). All use linear mipmap filtering. These are used by Duet's soldier and viewmodel arms.

Acceptance: gate passes, every kind returns a StandardMaterial3D and team_strip returns an emissive one.

### M5207: Volumetric fog zones per area

Main file: `godot/scripts/visual/volumetric_fog_zones.gd`

Look to match: docs/kb/concept/README.md (the locked concept art, approved by Ethan Dec 13, 10:31 PM: arena, soldiers, tablet menu, weapons). In short: concrete and white panel architecture, volumetric haze, strong red vs blue key lighting, dark matte armor with team emissive trim strips, worn dark weapons with a thin emissive accent. Read that README and open its images before you build anything; where this brief and the concept page disagree on look, the concept page wins.

Node3D part, group "fog_zones". The global volumetric fog is thin; this adds local FogVolume nodes (shape box) for mood: a warm amber haze volume (size 40 by 6 by 40, density 0.02, albedo (0.9,0.7,0.5), emission black) at the hub center low to the floor (y 3), a red tinted volume in the west zone at (-35, 4, 0) size 30 by 8 by 60 density 0.015 albedo (1.0, 0.45, 0.40), a blue tinted volume in the east at (35, 4, 0) albedo (0.40, 0.55, 1.0), and a thin dense low mist (height 1.2) along the parkour lane. Keep it subtle: never obscure targets farther than 60 m. func set_density_scale(f: float), func set_enabled(on: bool).

Acceptance: gate passes, FogVolume nodes exist after _ready and set_enabled(false) hides them.

### M5208: Team emissive materials with correct energy and optional flicker

Main file: `godot/scripts/visual/emissive_materials.gd`

Look to match: docs/kb/concept/README.md (the locked concept art, approved by Ethan Dec 13, 10:31 PM: arena, soldiers, tablet menu, weapons). In short: concrete and white panel architecture, volumetric haze, strong red vs blue key lighting, dark matte armor with team emissive trim strips, worn dark weapons with a thin emissive accent. Read that README and open its images before you build anything; where this brief and the concept page disagree on look, the concept page wins.

RefCounted with static func neon(team_or_color: Variant, energy: float = 5.0) -> StandardMaterial3D (team strings "red", "blue", "white", "amber" or a Color), static func panel(color: Color, energy: float = 3.0) -> StandardMaterial3D, and a small Node helper class defined as an inner class EmissiveFlicker (extends Node) that takes a material and flickers its emission_energy_multiplier with a seeded RandomNumberGenerator (dip to 15 percent for 0.04 to 0.15 s every 4 to 15 s), with set_process(false) when not flickering. Colors: red (1.0, 0.12, 0.10), blue (0.10, 0.35, 1.0), amber (1.0, 0.65, 0.2), white (1.0, 0.95, 0.9).

Acceptance: gate passes, neon("red") returns an emissive material with energy 5 and the flicker helper never errors when its material is freed.

### M5209: Soft contact shadow blobs under props

Main file: `godot/scripts/visual/ao_blob_decals.gd`

Look to match: docs/kb/concept/README.md (the locked concept art, approved by Ethan Dec 13, 10:31 PM: arena, soldiers, tablet menu, weapons). In short: concrete and white panel architecture, volumetric haze, strong red vs blue key lighting, dark matte armor with team emissive trim strips, worn dark weapons with a thin emissive accent. Read that README and open its images before you build anything; where this brief and the concept page disagree on look, the concept page wins.

Node3D part, group "ao_blobs". Grounds props visually: for every StaticBody3D in group "cover" or "hub_structure" (find them after 2 frames, null safe) add a Decal under it, sized 1.3 times its footprint (use the AABB of its MeshInstance3D child, rotate with the body), albedo a soft radial dark blob (GradientTexture2D radial from black alpha 0.55 at center to alpha 0 at the edge), upper_fade 0.1, lower_fade 0.4, cull mask without the first person layers 19 and 20. Cap at 80 decals, nearest first to the origin. func rebuild() re-scans.

Acceptance: gate passes, rebuild() is safe to call twice, never errors when no cover nodes exist.
