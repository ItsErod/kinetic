# KINETIC Visual Identity & Bevy Render Spec

Target hardware: Windows RTX 5080 (with Competitive Low to Ultra presets planned for v0.2.0).
Art direction: **Blade Runner 2049 meets Titanfall** in a **battle-tested military training facility**, with **high-contrast illuminated red vs blue character lighting** for instant enemy vs friendly readability at high parkour speed.

## 1. Lighting & Atmosphere (Blade Runner 2049 + Titanfall)
- **Physically Based Light Units:** Author directional sun, skylights, and practical facility fixtures in Lux / Lumens with deliberate Kelvin color temperatures (cool overcast industrial skylights vs warm amber hazard/sodium practicals and crisp cyan holo emitters).
- **Cascaded Shadow Maps (CSM) + Soft Shadows:** Tuned cascade splits and shadow bias / slope bias to keep close-range weapon/viewmodel shadows crisp while avoiding peter-panning across long gauntlet sightlines.
- **Ambient Occlusion:** GTAO / SSAO for grounded contact shadowing in concrete corners, wall-run panels, and weapon crevices.
- **IBL & Reflections:** Environment maps / reflection probes across facility bays plus Screen-Space Reflections (SSR) on worn metal decks and concrete puddles.
- **Volumetric Fog & Light Shafts:** Exponential height fog + volumetric fog with motivated light shafts / god rays through brutalist concrete skylights, aerial perspective for depth readability, and subtle floating dust/haze particles.
- **Motivated Practical Lights & Emissives:** Every light has a physical fixture; emissive strips frame wall-runable surfaces, launch gates, and hazard borders.

## 2. Battle-Tested Materials & Surfaces (PBR)
- **Metallic / Roughness PBR Workflow:** Distinct material breakup between poured concrete (high roughness, micro-pitting), brushed/painted steel (medium roughness, metallic edge wear), polymer weapon bodies, and glass optics.
- **Normal + Detail Normal Maps & Roughness Maps:** Combine macro concrete form lines with close-range surface grain so walls look sharp during close wall-runs.
- **Weathering, Edge Wear & Decals:** Deferred/mesh decals for bullet scars on firing range lanes, boot scuff marks along wall-run tracks, chipped paint, grime/dirt masks near floor trims, and stenciled industrial signage.
- **Modular Assets & Beveled Edges:** Chamfered/beveled silhouette edges so specular highlights catch geometry cleanly instead of razor-sharp CGI corners.

## 3. Character & Team Silhouette Readability
- **Red vs Blue Illuminated Lighting:** High-contrast emissive red (enemy) vs blue (friendly) visor lenses, shoulder/chest rig strips, and rim-lit armor accents.
- **Value Hierarchy:** Keep facility concrete/steel in controlled mid-low neutral values so red/blue illuminated silhouettes and cyan/amber targets pop immediately at blistering speed.

## 4. Post-Processing, Camera & Anti-Aliasing
- **HDR Rendering + Tone Mapping:** AgX or ACES Filmic tone mapping with calibrated EV100 exposure so bright emissive team lights and muzzle flashes stay punchy without blowing out concrete highlights.
- **Bloom:** Selective HDR bloom tuned for red/blue character lights, holographic targets, tracers, and grapple energy cables.
- **Anti-Aliasing:** TAA / SMAA / MSAA options exposed in graphics presets, plus optional subtle sharpening and vignette (zero heavy motion blur or chromatic aberration forced on competitive presets).
- **Dynamic Camera:** High FOV (90 to 100 base) with velocity-driven FOV kick, smooth wall-run roll, slide drop, and physical vault dip.

## 5. Game Feel ("Juice") & Spatial Audio
- **Parkour Input Feel:** Coyote time on ledge drops, input buffering on jump/wall-kick/slide/grapple, animation canceling where responsive, and custom easing curves on weapon sway/ADS/recoil.
- **Combat Feedback:** Subtle hit stop / kill flash on target shatter, crisp body vs headshot hitmarker audio + visual distinction, camera impulse + non-looped procedural recoil, and velocity-scaled speed lines.
- **Tactical Spatial Audio (No Music):** Footstep surface detection (concrete, steel grate, wall-run scrape), spatialized gunshots with suppressor acoustic profiles, mechanical reload foley, and facility reverb zones.

## 6. Performance Targets (RTX 5080 + Competitive)
- **Frame Budget:** Lock high-refresh competitive frame rates (240+ FPS target on RTX 5080 at 1440p/4K Ultra, clean scaling down to Competitive Low).
- **Rendering Hygiene:** Frustum culling, GPU instancing for modular concrete/steel panels and brass casings, draw call batching, and built-in FPS / frame-time (ms) / speedrun telemetry overlay (F3) to spot regressions immediately.

## Implemented vertical slice

The client now uses five bundled procedural PBR sets in `assets/textures/`, shared chamfered
architecture, armored red threat targets and blue range holograms, and four multipart weapon
viewmodels with the original attachment sockets and live ammo readout. Simulation collision
and movement tuning are unchanged. Regenerate textures with `python tools/generate_materials.py`.

Rendering uses HDR, AgX, fixed EV100 9.8 exposure, SMAA, thresholded bloom, 3,500 lux cool daylight,
warm 80,000 lumen fixtures, a hemispherical amber/overcast environment, four 2048 px shadow
cascades, exponential distance fog and a bounded height-density volume. Skylight gaps admit
directional shadows and volumetric light. Default quality uses medium SSAO and 24 fog steps.
Set `KINETIC_RENDER_QUALITY=low` before launch to skip SSAO and volumetrics (distance fog,
textures, HDR and SMAA remain). `ultra` uses 48 fog steps and enables SSR. SSR requires the
deferred material path and is limited to visible surfaces. No forced motion blur or camera jitter.
These are starting budgets, the 240 FPS target still requires release-build hardware profiling.

For a reproducible GPU review, run `cargo run -p kinetic-client -- --visual-review`.
The client pauses simulation, captures eight facility/weapon views to `target/visual-review/`,
and exits. `KINETIC_CAPTURE_DIR` overrides the output directory. Set `KINETIC_SAVE_DIR`
to a temporary directory when reviewing to keep normal saves separate. Captures exercise
real materials, cameras and post-processing, including the selected quality preset.
