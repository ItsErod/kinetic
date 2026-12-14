# Photoreal 4K render spec (Godot 4.8, Forward+, RTX 5080)

Written Dec 14 2026, 7:50 AM ET by the KINETIC bot. Authorized by Ethan ("I meant moreso the 4k realistic graphics", Dec 14, 7:27 AM ET), with art direction locked at 7:31 AM ET ("Drop the whole neon stuff", "Just make it a grim place like blade runner").
Supersedes the look sections of VISUAL_AND_RENDER_SPEC.md, docs/kb/briefs/visuals-overhaul.md and the c92 to c99 briefs wherever they disagree. Concept art in [../concept/](../concept/README.md) still wins on shapes and materials; this page wins on mood, light and numbers.

## 0. Art direction (read this first)

**A grim, hazy, brutalist military facility in the daytime, the Blade Runner 2049 mood without the neon.** Overcast sky, dusty hazy air, heavy brutalist concrete, stained and corroded steel, a muted desaturated palette of greys, browns and dull amber, thick volumetric grey or amber fog with depth falloff, oppressive scale, a worn abandoned-looking battle-tested base. Reference: the compacademyvfx clip (grading, fog shafts, wet mirror-like surfaces, grain, vignette), taken for fidelity only, not for its night, rain or colors.

**The red vs blue team lighting is the main saturated color (plus small team colored armor accents on soldiers, Ethan, Dec 14 2026, 12:59 PM ET) in the scene.** Everything else sits at low saturation. UPDATE (Ethan, Dec 14 2026, 12:59 PM ET): teams are told apart by red or blue team lighting plus SMALL team colored armor accents on the soldiers (shoulder or arm band, helmet band or cap patch, carrier edge strip, forearm sleeve band; at most about 3 percent of a soldier's visible surface, emission energy at most 1.5). This replaces the old rule that team light is the only saturated color: nothing else may be saturated (no signs, screens, props, fixtures, targets, floor paint, particles). The look gates are unchanged: the neon gate (kinetic_gates.py neon, LOOK_AUDIT, share of strongly saturated pixels that are not red or blue hue at most 1 percent) already allows team red and blue (blue sits at hue 200 to 260 degrees, red at 350 to 20; it flags only green 75 to 165, cyan 165 to 200, purple 260 to 300 and magenta or pink 300 to 340), so team accents pass; a02's candidate team hexes must stay inside those red and blue hue bands. Team color lights the players and each team's side of the map (red west, blue east, neutral white-grey in the middle atrium).

**The scene must read clearly.** Fog is for mood and depth, never for darkness. Hard readability floor (checked by the playtester, section 14): median luminance of the 3D view between 0.30 and 0.40 (sRGB 0 to 1, the median of the per-shot means across gameplay shots; lead decision Dec 14 2026), 5th percentile luminance at least 0.05, floors, walls and the held weapon distinguishable from each other at a glance. Ethan on dev.545: "I feel like I can barely see anything". That is the bug this spec fixes first.

### 0.1 Hard rule: no neon (Ethan, Dec 14, 7:31 AM ET)

Forbidden everywhere (hub, arena, rooftop, ready room, menus' 3D backdrops, props, decals, particle effects, tests, docs, briefs):

- the neon night city skyline, glowing window towers, aircraft warning lights on towers, haze sheets and billboards (skyline_backdrop.gd and its Tuning SKYLINE_* constants). Only exception: the unlit Rooftop Yard megastructure silhouettes in section 0.1 below
- magenta, cyan, purple, pink or teal light or emissive color in the world (strip lights, signs, fog tint, ambient, sky, reflections)
- floating neon signs, neon tubes, floating holo panels and holo billboards in the world (diegetic screens mounted on real walls or on the wrist tablet are fine)
- the purple or night sky, the dusk gradient, storm lightning, sweeping searchlights
- rain particles, rain splashes, rain ripples and rain audio. Wetness comes from leaks, condensation, puddles and washed concrete, never from falling rain.
- chromatic aberration (any amount) and heavy motion blur

Allowed light sources: the overcast sky and a soft overcast sun, practical industrial lights (fluorescent tubes, caged work lights, hanging sodium-style lamps in dull amber 2700 K to 3200 K, cool white 5000 K tubes), emergency amber beacons used sparingly, and the team red and blue key lights. Any new emissive that is not team red, team blue, warm white or dull amber needs Ethan's OK.

Wrist tablet and HUD UI (Ethan, Dec 14, 7:49 AM ET): the thin cyan UI lines are gone. Tablet UI lines, borders, selection bars and highlights use the local player's team color, read from existing game state (player meta "team", or team_manager.team_of). UI accents: red Color(0.93, 0.33, 0.32), blue Color(0.38, 0.62, 1.0), off-white Color(0.92, 0.94, 0.96) when the team is unknown. It must stay clear to read: thin 1 to 2 px lines, no glow, no bloom spill, screen emission energy at most 1.0 and below the glow threshold, and the tablet never casts colored light into the world (no OmniLight or SpotLight). Jobs: G820 (tablet_theme.gd accent), M5821 (tablet_team_tint.gd), Duet D57 (pages and device).

Rooftop Yard skyline (Ethan, Dec 14, 7:49 AM ET): the only allowed skyline anywhere. Huge brutalist megastructures (stacked and cantilevered concrete slabs, 120 to 420 m tall, 260 to 900 m out) that fade into the grey fog. Silhouettes and haze depth only: no lights, no windows, no signage, no aircraft warning lights, no emission. Low poly (box meshes or CSG, under 2000 triangles total), one matte concrete material with fog enabled, no shadows, node group "megastructure_skyline" (never "skyline" or "neon"). Jobs: M5822 (megastructure_skyline.gd), G821 (test), Duet D58 (wire into the Rooftop Yard builder and a probe shot).

Palette (linear-ish sRGB targets for large surfaces): concrete greys #888B8A #AAADAE #545553, warm smog browns #413D36 #716C67, dull amber #B07A38 (practical lamps only), stained steel #4A4E4D, rust #6B4A33. Team colors: PENDING (round 8, Dec 14 2026): red #E3262E, blue #2E7DFF here vs #ff2a3a / #2a7bff in code; Ethan picks from a side by side in the next build. Anything above 0.35 HSV saturation must be a team color.

## 1. Pipeline basics

- Renderer: Forward+ on Vulkan (project.godot rendering/renderer/rendering_method="forward_plus"), D3D12 not used.
- Color: HDR 2D off, 3D in linear. Texture filter linear with mipmaps and 16x anisotropic (rendering/textures/default_filters/anisotropic_filtering_level=4 means 16x). Never TEXTURE_FILTER_NEAREST.
- VRAM texture compression on for desktop (s3tc_bptc): albedo BC7, ORM BC7 (non-sRGB), normal maps BC5 (import as Normal Map).
- Occlusion culling on (rendering/occlusion_culling/use_occlusion_culling=true, bvh_build_quality High) with OccluderInstance3D boxes in every room and corridor.
- Mesh LOD on: rendering/mesh_lod/lod_change/threshold_pixels = 1.0 (Max) and 2.0 (Competitive).
- Verify every ProjectSettings key name by booting headless Godot 4.8: an unknown key is silently ignored, so read the 4.8 docs before adding a key. Keys below are the intended 4.8 names; a worker who finds a different spelling uses the real one and notes it in docs/kb/visuals-settings.md.

## 2. Global illumination: SDFGI (decision)

**Choice: SDFGI** for the whole facility, because the 6v6 map is large (about 160 m by 110 m), mostly interior, has no baked-light workflow (the editor is off limits for workers, so LightmapGI is out), and SDFGI gives dynamic bounce from the moving team lights, doors and the sun. **VoxelGI is the fallback only** for a small hero interior (armory, ready room) if SDFGI shows light leaks: one VoxelGI per room, subdiv 128 (Max) or 64 (Competitive), size to the room bounds plus 1 m, interior true, energy 1.0.

SDFGI Environment properties:

| Property | Max Quality 4K | Competitive |
| --- | --- | --- |
| sdfgi_enabled | true | true |
| sdfgi_cascades | 4 | 3 |
| sdfgi_min_cell_size | 0.25 | 0.40 |
| sdfgi_cascade0_distance | derived (16 m) | derived (25.6 m) |
| sdfgi_max_distance | 128 m | 102.4 m |
| sdfgi_y_scale | 75 percent (SDFGI_Y_SCALE_75_PERCENT) | 50 percent |
| sdfgi_use_occlusion | true | true |
| sdfgi_read_sky_light | true | true |
| sdfgi_bounce_feedback | 0.55 | 0.40 |
| sdfgi_energy | 1.0 | 1.0 |
| sdfgi_normal_bias | 1.1 | 1.1 |
| sdfgi_probe_bias | 1.1 | 1.1 |
| project: rendering/global_illumination/sdfgi/probe_ray_count | 3 (64 rays) | 1 (16 rays) |
| project: .../sdfgi/frames_to_converge | 30 | 10 |
| project: .../sdfgi/frames_to_update_lights | every 2 frames | every 8 frames |
| project: .../gi/use_half_resolution | false | true |

Emissive team strips and practical lamps feed SDFGI through emission energy of 4 or more on their materials; keep emissive surfaces large and few rather than many tiny ones.

## 3. Screen space effects

| Effect | Max Quality 4K | Competitive |
| --- | --- | --- |
| SSAO | radius 1.5, intensity 2.0, power 1.6, detail 0.5, horizon 0.06, sharpness 0.9, light_affect 0.25, ao_channel_affect 0.5; project ssao quality 3 (High), half_size false | radius 1.2, intensity 1.6, power 1.5, detail 0.3; quality 1 (Low), half_size true |
| SSIL | radius 5.0, intensity 1.0, sharpness 0.98, normal_rejection 1.0; quality 2 (Medium) | off |
| SSR | enabled, max_steps 128, fade_in 0.15, fade_out 2.0, depth_tolerance 0.2; project roughness_quality Medium | enabled, max_steps 48, fade_in 0.15, fade_out 2.0, depth_tolerance 0.25; roughness_quality Disabled or Low |

SSR is for wet concrete, puddles, glass and polished steel, not for a black mirror floor: floors never go below roughness 0.30 outside puddles (section 9).

## 4. Fog and haze (mood, not darkness)

Depth fog plus volumetric fog plus a ground haze layer. All colors are grey or dull amber, never tinted purple or blue.

| Property | Max Quality 4K | Competitive |
| --- | --- | --- |
| fog_enabled | true | true |
| fog_mode | FOG_MODE_EXPONENTIAL | FOG_MODE_EXPONENTIAL |
| fog_light_color | (0.58, 0.55, 0.50) warm grey | same |
| fog_light_energy | 1.0 | 1.0 |
| fog_density | 0.004 | 0.003 |
| fog_sun_scatter | 0.08 | 0.04 |
| fog_aerial_perspective | 0.35 | 0.25 |
| fog_sky_affect | 0.45 | 0.45 |
| fog_height / fog_height_density | height 1.5 m, density 0.03 (ground haze) | height 1.5 m, density 0.02 |
| volumetric_fog_enabled | true | true |
| volumetric_fog_density | 0.018 | 0.014 |
| volumetric_fog_albedo | (0.66, 0.63, 0.58) | same |
| volumetric_fog_emission / energy | (0.015, 0.013, 0.010) / 1.0 | same |
| volumetric_fog_anisotropy | 0.45 | 0.40 |
| volumetric_fog_length | 90 m | 64 m |
| volumetric_fog_detail_spread | 2.0 | 2.0 |
| volumetric_fog_gi_inject | 0.6 | 0.3 |
| volumetric_fog_ambient_inject | 0.25 | 0.15 |
| volumetric_fog_sky_affect | 0.5 | 0.5 |
| temporal reprojection | on, amount 0.9 | on, amount 0.9 |
| project volume_size / volume_depth | 128 / 96 | 64 / 48 (fx04 may raise to 80 / 64 if the fog slice of 0.5 ms allows) |

Add FogVolume nodes (shape box, material density 0.04 to 0.08, albedo grey, emission black) in corridors, the atrium and under skylights for light shafts. Dust motes: ambient_dust.gd stays, tint warm grey, 60 percent of current count in Competitive. The fog albedo luminance must stay at least 0.55 so fog lifts shadows slightly instead of darkening the view.

## 5. Tonemapper, exposure and color grading

- **Tonemapper: AgX** (Environment.TONE_MAPPER_AGX), not ACES. AgX keeps desaturated, filmic highlight roll-off, which suits a grey muted palette and stops bright reds and blues from clipping to neon. ACES stays as the fallback if AgX is missing. tonemap_white 6.0 (if the AgX white/contrast properties exist in 4.8, use agx_white 6.0, agx_contrast 1.1).
- **Exposure:** Environment.tonemap_exposure 1.6 for the overcast day (the old 1.0 produced the dark frames). CameraAttributesPractical: Max Quality auto_exposure_enabled true, auto_exposure_scale 0.4, auto_exposure_speed 0.8, auto_exposure_min_sensitivity 80, auto_exposure_max_sensitivity 1800, exposure_multiplier 1.1. Competitive: auto exposure off (stable aim), exposure_multiplier 1.0.
- **Adjustments:** adjustment_enabled true, brightness 1.06, contrast 1.06, saturation 0.82 (the LUT below does the fine work).
- **Grading LUT:** build a 32x32x32 ImageTexture3D in code (grade_lut.gd) and assign it to Environment.adjustment_color_correction. Direction: desaturated and high contrast with a readable toe. Recipe applied per texel in this order: (1) saturation 0.78; (2) filmic S-curve around mid grey 0.5, strength 0.12; (3) black point 0.025 (blacks sit at about 0.03 to 0.04 sRGB, not 0), so the frame can be read; (4) split tone: shadows toward cool grey (0.97, 1.00, 1.04), highlights toward dull warm (1.04, 1.00, 0.94), strength 0.10; (5) hue-selective pop: for pixels within 25 degrees of red (hue 355) or blue (hue 215) multiply saturation by 1.20 and clamp so red and blue stay the loudest colors; (6) everything else keeps saturation at or below 0.45.
- Wide bloom (glow): glow_enabled, glow_levels 2 to 6 set to 0.0, 0.5, 1.0, 0.8, 0.5, 0.2, 0.0 (wide soft), glow_intensity 0.5, glow_strength 1.0, glow_bloom 0.03, glow_blend_mode GLOW_BLEND_MODE_SCREEN, glow_hdr_threshold 1.1, glow_hdr_scale 1.5, glow_hdr_luminance_cap 12. Competitive: only levels 3 and 4 at 1.0 and 0.8, intensity 0.4. Bloom comes from practical lamps, team strips and sky highlights, never from a smear over the whole frame.
- Lens: film grain intensity 0.035 (static size 1.0 px, animated), vignette 0.25 radius 0.85 softness 0.6, chromatic aberration 0.0 always (lens_fx.gd default of 0.0008 must be set to 0), no motion blur, camera sway only (the light sway in camera_look.gd, 0.4 degrees max, no roll).
- DoF only when aiming down sights: CameraAttributesPractical dof_blur_far_enabled true, dof_blur_far_distance 30 m, dof_blur_far_transition 25 m, dof_blur_amount 0.06, ease in and out 0.12 s; near blur off. Off in Competitive.

## 6. Sky, sun and ambient fill (the overcast day)

- Sky: ProceduralSkyMaterial, flat overcast. sky_top_color (0.42, 0.46, 0.50), sky_horizon_color (0.64, 0.65, 0.64), sky_curve 0.12, ground_horizon_color (0.50, 0.48, 0.45), ground_bottom_color (0.22, 0.21, 0.20), sky_energy_multiplier 1.1. Later a CC0 overcast HDRI from Poly Haven (git-ignored, loaded only if present) can replace it as a PanoramaSkyMaterial.
- Ambient: ambient_light_source SKY, ambient_light_sky_contribution 1.0, ambient_light_energy 1.0; reflected_light_source SKY; this is the fill that lifts shadows. Min bounce comes from SDFGI plus SSIL.
- Sun (soft overcast key through skylights): DirectionalLight3D color (0.84, 0.88, 0.95), energy 1.2, rotation (-62, 35, 0), light_angular_distance 4.0 (soft, diffuse shadows), shadow on, PSSM 4 splits, max distance 120 m (Competitive 90 m, 3 splits), shadow blur 1.2, light_indirect_energy 1.0. Interiors are lit by SDFGI bounce, skylight slits and practicals, not by hard sun.
- Interior practicals: fluorescent tubes (5000 K, color (0.92, 0.95, 1.0) at 0.92 saturation scale, energy 3), hanging lamps and caged work lights (dull amber (1.0, 0.78, 0.50), energy 5), as spot or omni lights with shadows only in hero rooms. Emergency beacons: amber only, at most one per room.

## 7. Anti-aliasing and upscaling

| Setting | Max Quality 4K | Competitive (1440p) |
| --- | --- | --- |
| Resolution | 3840x2160 | 2560x1440 |
| Scaling | Native: scaling_3d_mode bilinear scale 1.0, MSAA 2x plus TAA. Or FSR 2 Quality: scaling_3d_mode FSR2, scale 0.667, fsr_sharpness 0.2 (MSAA off, TAA ignored) | Native, scale 1.0 |
| Anti-aliasing | rendering/anti_aliasing/quality/msaa_3d=2, use_taa=true (native) | MSAA off, TAA off, screen_space_aa SMAA if the enum exists in 4.8, else FXAA |
| Mipmap bias | with FSR 2: texture_mipmap_bias -0.585 (viewport property) | 0 |
| Fallback | if p1 low under 144 fps: switch to FSR 2 Quality at 0.667 | same |

Target frame rates: Max Quality 60 to 120 fps (native 4K 60 floor, FSR Quality 120). Competitive holds 240 fps average at 1440p with 1 percent lows of 144 or more.

## 8. Shadows and lights

| Setting | Max Quality 4K | Competitive |
| --- | --- | --- |
| directional_shadow/size | 4096 | 2048 |
| directional soft_shadow_filter_quality | High (4) | Low (1) |
| positional_shadow/atlas_size | 4096 | 2048 |
| atlas_quadrant_0..3_subdiv | 4, 16, 16, 64 | 16, 16, 64, Disabled |
| positional soft_shadow_filter_quality | High | Low |
| shadowed omni/spot lights visible at once | 12 | 6 |
| unshadowed lights visible at once | 96 | 48 |
| light distance_fade (begin / length / shadow) | 40 / 25 / 25 m | 28 / 16 / 16 m |
| decals visible | 96 | 48 |

Light rules for every worker: (1) every light has a physical fixture; (2) team key lights are OmniLight3D or SpotLight3D with shadows off unless in a hero room, energy 4, range 14, red (1.0, 0.12, 0.10) and blue (0.14, 0.40, 1.0); (3) no light may exceed the caps above, a light_budget.gd part (job M5816) enforces the caps by distance and turns off shadows on the farthest lights; (4) prefer large emissive surfaces plus SDFGI over many omnis; (5) lights are never magenta, cyan, purple, pink or teal; (6) set distance_fade on every light; (7) never add a light without a shadow decision written in its comment.

## 9. Wet surfaces, grime and wear

- Wetness is condensation, leaks and washed concrete, not rain. Wet look: albedo multiplied by 0.62, roughness lerped to 0.18, specular 0.5, normal strength kept. Coverage mask: world-space noise at 0.35 coverage, stronger near drains and floor edges, blended with a mask map (below).
- Dry concrete floor: albedo at least 0.26 luminance, roughness 0.62 to 0.80, metallic 0. Wet patch and puddle floor: roughness 0.12 to 0.30, never below 0.08 and never metallic above 0.1. The old black mirror floor (albedo 0.08, roughness 0.08, metallic 0.5 in lighting_pass.gd) is a bug.
- Mask map (RGB, 1024, tileable, R8G8B8 linear): R wetness bias, G grime and dirt accumulation, B edge wear and chipping. Triplanar world-space, tile 4 m.
- Decals (Decal nodes): atlas 2048, albedo plus normal plus ORM, sets: scorch and blast marks, water stains and streaks, rust and corrosion, stencils and hazard marks, cracks, bullet scars. upper_fade 0.3, lower_fade 0.3, normal_fade 0.4, distance_fade_begin 25 m, length 10 m, at most 96 visible (Competitive 48). Place along wall bases, under pipes, at door frames and around vents; skip the center of walk lanes so parkour surfaces stay readable.

## 10. Textures, texel density and packing

- **Texel density:** world architecture 512 px/m (a 2048 tile covers 4 m), hero surfaces within 2 m of the player path and all wall-run surfaces 1024 px/m (2048 tile per 2 m or 4096 tile per 4 m), background and far skyline-free walls 256 px/m. First person weapon and arms 2048 to 4096 per part. Players and bots 2048 body, 1024 per armor piece (unchanged).
- **Resolution rules:** tileable sets 2048 by default, 4096 for the five hero sets (board-formed concrete, stained steel, worn gunmetal, worn polymer, rubber grip). Never author below 2048 for anything the player touches or reads at under 3 m. The current repo textures in assets/textures (concrete, steel, gunmetal, polymer, grip, all 512x512) are placeholders and are replaced by the upgrade passes below.
- **Packing:** <name>_albedo.png (sRGB, BC7), <name>_normal.png (OpenGL, BC5), <name>_orm.png (R ambient occlusion, G roughness, B metallic, BC7 non-sRGB), <name>_height.png (optional), <name>_emissive.png only when needed, <name>_mask.png (RGB mask map above) for wear sets, <name>_team.png when a vertex mask is too coarse.
- **Detail normal maps:** a tileable 1024 detail normal per material family (concrete grain, brushed steel, polymer, rubber) at 0.25 m tile through BaseMaterial3D detail_enabled, detail_blend_mode MIX, detail_uv_layer 2 or triplanar scale 4. Detail kicks in at under 4 m (fade by distance in the shader).
- **Local asset location:** generated sets go to kinetic-refs\assets\textures\<set>\ (git-ignored), loaded through the tx02 loader as res://assets/local/textures/<set>/. Never commit PNG, JPG or GLB. Code checks ResourceLoader.exists and falls back to the procedural material so a fresh clone still runs.
- VRAM budget: Max Quality 4K at most 10 GB of the 16 GB, Competitive at most 6 GB.

## 11. Poly budgets, LODs and level pieces

Updated budgets (replace the Budgets table in modeling-reference.md, which now mirrors this list). Confirmed by Ethan on Dec 14 2026 (round 8):

| Asset | LOD0 triangles | Textures |
| --- | --- | --- |
| FP carbine and SMG (hero weapons) | 35k each | 4096 body, 2048 attachments |
| FP sidearm | 20k | 4096 |
| FP knife, grenade, gadget | 12k, 6k, 15k | 2048 |
| FP arms with tablet cradle | 25k | 4096 |
| FP arms plus current weapon on screen | at most 60k | |
| Soldier (body plus gear, rigged) | 30k to 40k | 2048 body, 1024 per armor piece |
| Hero props (armory cage, workbench, blast door, locker bank, ceiling light fixtures near spawn) | 10k to 20k | 2048 |
| Standard props | 3k to 8k | 1024 to 2048 |
| Modular level pieces (wall panel, pillar, catwalk, door frame, vent, pipe run) | 1k to 6k | shared tiling sets |
| Practical light fixtures (fluorescent, caged work light, hanging lamp) | 600 to 4k | 1024 |

Headline budgets at the 4K level (Ethan, Dec 14 2026, also in 05-decisions.md): soldier 30k to 40k triangles, first person arms plus the current weapon at most 60k. The older lighter numbers (soldier 8k to 20k, arms plus carbine 20k) are void wherever an older brief still quotes them.

Third-party assets: CC0 only (Ethan, Dec 14 2026; rule 2 in 01-rules.md). Sources: ambientCG, Poly Haven, Blender's CC0 Human Base Meshes, or our own Blender scripts. Downloads go to the git-ignored local areas (C:\Users\ethan\kinetic-refs\assets\..., reached as res://assets/local/, or godot/assets/thirdparty/) and are never committed; every asset gets a row in godot/assets/textures/cc0/MANIFEST.txt (or the models SOURCES.md) and godot/CREDITS.md with URL, license and date. Anything not CC0 is rejected, even if free. Shipping CC0 files inside exported builds is fine.

LODs: LOD1 at 50 percent, LOD2 at 15 percent, plus LOD3 at 5 percent for props over 5k. Weapons keep LOD0 in first person and use LOD1 as the world and third person model. Visibility ranges (visibility_range_end) on props: small props (under 0.5 m) 35 m, medium 70 m, large 150 m, margin 5 m, fade mode self. Scene triangle budget in view: Max Quality 12M, Competitive 4M. Draw calls: Max 3500, Competitive 1800 (merge repeated props with MultiMesh). Hero props: 2048 maps with at most 3 materials.

## 12. Presets

| | Max Quality 4K | Competitive |
| --- | --- | --- |
| Target | 4K native or FSR 2 Quality, 60 to 120 fps | 2560x1440 native, 240 fps average, 1 percent lows at least 144 fps |
| GI | SDFGI 4 cascades, SSIL on | SDFGI 3 cascades half res, SSIL off |
| Reflections | SSR 128 steps plus reflection probes | SSR 48 steps, probes baked low (reflection atlas 1024) |
| AO | SSAO High | SSAO Low half size |
| Fog | 128x96 volumetric, density 0.018 | 64x48 volumetric, density 0.014 |
| Shadows | 4096 atlases, High filter | 2048 atlases, Low filter |
| AA | MSAA 2x plus TAA or FSR 2 | none or SMAA, no TAA |
| Post | grain, vignette, wide bloom, ADS DoF, auto exposure | grain 0.02, vignette, narrow bloom, no DoF, fixed exposure |
| Lights | 12 shadowed, 96 total | 6 shadowed, 48 total |
| LOD | threshold 1.0 px | threshold 2.0 px |
| Menu | Settings, Graphics, Render preset: Max 4K or Competitive (the existing Low, Medium, High, Ultra names stay as extra rows and map to subsets) | same toggle |

Implementation: the preset data lives in one table (render_preset_data.gd, job M5810); one applier sets viewport, Environment, project-level runtime properties and light caps (render_preset_applier.gd, M5811); the tablet Graphics page has a toggle row (G810); the choice is saved in user://graphics.cfg through the existing quality_presets.gd. world_look.gd (c127) builds the Environment and reads the active preset.

## 13. Implementation order

1. dev.547+: the brightness and neon-removal quick jobs (M5801, G801, G802, G803, G804, M5802): overcast sky and sun, exposure, ambient fill, SDFGI, lifted floor and walls, no skyline, no rain, no magenta or cyan strips, readable weapon.
2. Priority 2: render presets (M5810, M5811, G810), c91 project settings, c127 world_look.gd, look audit (M5817), neon retirement (M5818).
3. Priority 3: grade LUT, wet shader, grime decals, PBR upgrade pass, light budget, ADS DoF, perf budget presets, Strata texture sets, weapon and hero prop passes, practical light models.

Bugs, the player model, FP arms and the tablet stay ahead of everything except the two quick brightness jobs Ethan flagged.

## 14. Playtester perf and look checks per preset

Phase C (build-probe.ps1 --playtest) runs on the hidden desktop at 1280x720, so absolute 4K numbers cannot be measured there. Per preset it must:

1. Launch with --render-preset=max4k, then --render-preset=competitive (job pt04), apply the preset, run the same scripted course.
2. Record avg frame ms, p95, 1 percent low fps, draw calls, triangles in view, shadowed and total light counts, visible decal count, VRAM used.
3. Competitive pass criteria at 720p: avg at most 2.5 ms (a quarter of the pixels of 1440p, so well inside the 4.17 ms budget), p95 at most 4.17 ms, shadowed lights at most 6, total at most 48, decals at most 48, triangles at most 4M.
4. Max Quality pass criteria at 720p: avg at most 8.3 ms, p95 at most 16.7 ms, shadowed lights at most 12, total at most 96, triangles at most 12M.
5. Look audit (look_audit.gd, job M5817), printed as LOOK_AUDIT lines and parsed by probe-report.py: median luminance 0.30 to 0.40 (target, Dec 14 2026), p5 luminance at least 0.05, no node in groups neon, rain or skyline, no GPUParticles3D named like rain, no light whose color is magenta, cyan or purple (hue 170 to 330 degrees at saturation over 0.35 except UI), no shader or material with chromatic aberration above 0, share of strongly saturated pixels (S over 0.5) that are not red or blue hue at most 1 percent. Hub update (Ethan, Dec 14 2026, 1:59 PM ET): the band is per zone in the hub (yard 0.30 to 0.40, interiors 0.12 to 0.25, range 0.18 to 0.30, door shots 0.18 to 0.35), see specs/hub-look-v2.md section 6.
6. A failing check files a bug job at the front of Astra's queue (existing rule). The real 1440p 240 fps and 4K 60 to 120 fps checks are Ethan's morning playtest or a night run on the PC while no fullscreen app is open.

## 15. Dedupe notes (jobs merged into existing ones)

- c91_v02_render_settings gets this page's project.godot numbers (merged, not duplicated).
- c127_look_overcast_preset becomes world_look.gd (single owner of WorldEnvironment, sun, camera attributes) using section 0 to 6; the rainy_neon_dusk variant is deleted. c92_v03_world_look is cancelled (superseded).
- fx01 (fog) uses section 4 values, fx02 (reflections) section 3 and 9, fx03 (bloom) section 5, fx04 (240 fps pass) section 8, 11 and 14 and now also owns the perf_presets.gd Competitive preset values.
- M5202 wet_surface_material.gd and G204 puddle_decals.gd stay; the wet shader and grime decal jobs extend them.
- c98 quality_presets.gd stays and gains the two new presets.

## 11b. Raised budgets (KINETIC Art, Dec 14 2026; CONFIRMED by the KINETIC lead at 12:35 PM ET)

Ethan said at 12:24 PM that FPS is no longer a constraint (DLSS 4 is planned) and that guns, characters and the world look bad. The lead confirmed these numbers at 12:35 PM ET on Dec 14 2026; they replace the 4K level numbers in section 11. The Blender scripts keep one BUDGET constant per asset, so a decision is a one line change, and LOD1 and LOD2 stay at 50 and 15 percent (plus 5 percent LOD3 for far bots and big props).

| Asset | Section 11 (current) | PROPOSED LOD0 | Textures (proposed) |
| --- | --- | --- | --- |
| Soldier (body plus gear, rigged) | 30k to 40k | 60k to 80k | 4096 body, 2048 per armor piece |
| FP arms with tablet cradle | 25k | 40k | 4096 |
| FP carbine and SMG | 35k each | 60k each | 4096 body, 2048 attachments |
| FP sidearm | 20k | 35k | 4096 |
| FP knife, grenade, gadget | 12k, 6k, 15k | 20k, 10k, 25k | 2048 to 4096 |
| FP arms plus current weapon on screen | at most 60k | 100k to 150k | |
| Hero props | 10k to 20k | 20k to 40k | 4096 |
| Standard props | 3k to 8k | 5k to 15k | 2048 |
| Modular level pieces | 1k to 6k | 2k to 12k | shared tiling sets 2048 to 4096 |
| Practical light fixtures | 600 to 4k | 2k to 8k | 1024 to 2048 |
| Scene triangles in view, Max Quality | 12M | 24M | |
| World texel density | 512 px/m, hero 1024 | 1024 px/m, hero 2048 | |
| VRAM, Max Quality | 10 GB of 16 | 14 GB of 16 | |

Priority after Ethan's 12:24 PM verdict: look quality is first. The Competitive preset and its perf pass criteria in section 14 are paused (not deleted); the fps limits there no longer gate a build. The look gates stay: median luma 0.30 to 0.40, p5 luma at least 0.05, neon 0 percent. Implementation order replaces section 13 steps 2 and 3 with: i00 (wire and shots), i01 (materials), i02 (lighting), i03 (dressing), then weapons (i04) and characters (i05), rooms (i06), Rooftop Yard (i07). Briefs: docs/kb/briefs/i00_audit_and_queue.md and i01 to i07.
