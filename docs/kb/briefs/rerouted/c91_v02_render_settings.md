# Rerouted job c91_v02_render_settings

Rerouted from astra because it hit a usage limit (standing rule: limited workers hand their queue to the others). Work on branch godot-duet, same gate, same rules as the rest of your jobs. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.

---

c91_v02_render_settings (UPDATED Dec 14 2026 7:50 AM ET, merged with the photoreal 4K spec; Ethan: "the 4k realistic graphics")

Read docs/kb/specs/render-photoreal-4k.md on the kb branch first (git show origin/kb:docs/kb/specs/render-photoreal-4k.md); its numbers win over anything older. Look: grim hazy overcast daytime, brutalist concrete, NO neon.
Edit godot/project.godot (integrator file) so the project defaults are the Max Quality 4K preset; the runtime applier (render_preset_applier.gd, job M5811) switches to the Competitive preset. Confirm every key name against Godot 4.8 ProjectSettings by letting headless Godot load the project: an unknown key is simply ignored, so also read the docs for each key before you add it, and note the real spellings you used in docs/kb/visuals-settings.md on your branch (a table of every setting changed and why).
- Forward+ stays. rendering/anti_aliasing/quality/msaa_3d=2, use_taa=true, screen_space_aa=0. Scaling mode bilinear at 1.0 (native). FSR 2 stays an option, not default (the preset applier turns it on).
- Textures: linear filter with mipmaps, rendering/textures/default_filters/anisotropic_filtering_level=4 (16x), VRAM compression on desktop (s3tc_bptc). Never nearest.
- Shadows: directional_shadow/size=4096, soft_shadow_filter_quality=4 (high), positional_shadow/atlas_size=4096, atlas_quadrant_0..3_subdiv = 4, 16, 16, 64 (spec section 8), positional soft shadow high.
- GI: sdfgi probe_ray_count 3 (64 rays), frames_to_converge 30, frames_to_update_lights every 2 frames, half resolution off. ssao quality 3 (high), ssil quality 2, ssr roughness_quality medium, volumetric_fog volume_size=128 and volume_depth=96 and use_filter on.
- Reflections: sky_reflections roughness_layers 8 and ggx_samples 128, reflection_atlas size 2048.
- Occlusion culling on, bvh_build_quality high. Mesh LOD threshold_pixels 1.0.
- Keep vsync_mode=0 for tests, release default 1 (note in the docs).
Do not change gameplay or physics settings.
Acceptance: gate.ps1 passes, headless boot of main for 600 frames prints no errors, probe screenshots show smooth edges, and FRAMETIME p95 stays within the Max Quality budget in spec section 14 (16.7 ms at 720p in the playtester).
Rules: GDScript and config for Godot 4.8 under godot/ only, one commit starting with c91, never open the Godot editor or launch the game on the main desktop, automated runs use QuietMode. Never use the em dash character. Plain ASCII. No neon, no magenta, cyan or purple light, no rain, no skyline: grim hazy overcast daytime, red and blue team light is the only saturated color (docs/kb/specs/render-photoreal-4k.md on kb, section 0).
